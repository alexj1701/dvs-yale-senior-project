#!/bin/bash
# LVS one layout cell against its subcircuit in pixel.spice.
# Run inside the container:   scripts/lvs.sh <cell> [subckt]
#   <cell>   name of the .mag file in mag/cells (no extension)
#   [subckt] subcircuit name in pixel.spice (defaults to <cell>)
# Set FLAT=1 to extract the cell flattened (FLAT=1 scripts/lvs.sh preamp). Needed when a transistor in a
# subcell sits in an isolated p-well (deep n-well) that is wired in the parent: hierarchical extraction
# cannot connect the subcell's body to the parent's isolated well, flattening can.
# Set JOINPORTS=1 to treat top-cell ports with the same name as one pin (JOINPORTS=1 FLAT=1 scripts/lvs.sh pixel),
# e.g. RA pieces that a row rail joins outside the cell. LVS then does not check that join; check it in the
# row/array LVS. Labels below the top cell are still made unique, so opens inside subcells are still reported.
# Results: mag/cells/<cell>.ext and <cell>.spice (Magic writes these beside the .mag)
#          mag/lvs/<cell>/{extract.log,netgen.log,lvs.out}
# Note: this rewrites <cell>.ext and <cell>.spice from the saved .mag file,
# so save in Magic first.

set -e
CELL="$1"
SUBCKT="${2:-$1}"
if [ -z "$CELL" ]; then
  echo "usage: $0 <cell> [subckt-in-pixel.spice]"; exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PDK="${PDK_ROOT:-/home/user/share/pdk}/sky130A/libs.tech"
OUT="$ROOT/mag/lvs/$CELL"
mkdir -p "$OUT"
cd "$ROOT/mag/cells"

if [ ! -f "$CELL.mag" ]; then
  echo "error: $ROOT/mag/cells/$CELL.mag not found"; exit 1
fi
if ! grep -q "^\.subckt $SUBCKT[ ]" "$ROOT/pixel.spice"; then
  echo "error: no .subckt $SUBCKT in pixel.spice"; exit 1
fi

# 1. extract the saved layout and write the netlist (all in this folder)
# This Magic uses the PDK rc file, and the project .magicrc paths are relative to the project folder
# (this script runs in mag/cells). So take every "addpath ./something" line from .magicrc and make it
# absolute: new cell folders only need to be added to .magicrc.
FLATCMD=""; TOP="$CELL"
if [ -n "$FLAT" ]; then FLATCMD="flatten ${CELL}_flat
load ${CELL}_flat"; TOP="${CELL}_flat"; fi
JOINCMD=""
if [ -n "$JOINPORTS" ]; then JOINCMD="extract do unique notopports"; fi
{
  grep -E '^addpath +\./' "$ROOT/.magicrc" | sed -E "s#^addpath +\./#addpath $ROOT/#"
  cat <<EOF
load $CELL
${FLATCMD}
select top cell
${JOINCMD}
extract all
ext2spice lvs
ext2spice
quit -noprompt
EOF
} > /tmp/lvs_$$.tcl
magic -dnull -noconsole -norcfile -rcfile "$PDK/magic/sky130A.magicrc" \
      -T sky130A < /tmp/lvs_$$.tcl > "$OUT/extract.log" 2>&1 || {
  echo "magic extraction failed, see mag/lvs/$CELL/extract.log"; exit 1; }
rm -f /tmp/lvs_$$.tcl
# Magic exits normally even when a subcell file is missing, and then the .spice is written from the
# old .ext files. Stop here instead of comparing a stale netlist.
if grep -q -E "couldn't be read|Failure to read entire subtree|Failed on cell" "$OUT/extract.log"; then
  echo "extraction FAILED (the netlist would be stale):"
  grep -E "couldn't be read|Failed on cell" "$OUT/extract.log"
  echo "see mag/lvs/$CELL/extract.log"; exit 1
fi

# 2. compare against the schematic netlist
# The schematic has C_per_node_* capacitors (modelled node capacitance, for simulation only); the
# layout can't contain them, so compare against a copy of pixel.spice without those lines.
#
# Capacitors listed in scripts/lvs_caps.txt are drawn in the layout as MIM devices, so they are rewritten
# as that device (same W and L) instead of being compared as plain capacitors.
#
# Also dropped: the parasitic pw2dn diodes (Dpw2dn_*), which prs2net adds for transistors whose body is not
# the plain substrate. Magic does not extract an explicit diode, so the layout can never contain them.
#
# Also dropped: the test_ack instance (the handshake testbench that drives RA/CA in simulation). It is
# not part of the pixel layout, but comment_for_layout.py uncomments it together with the caps.
#
# pixel.spice uses Vdd and GND inside subcircuits that don't list them as ports (e.g. pr__stack_33_76_72_4 in
# the preamp), so netgen would treat each such GND as a net local to that instance. scripts/lvs_power.py
# adds them as ports to the subcircuits below the one being compared and passes them in. (A .global line
# does the same, but also adds Vdd/GND pins to the compared cell, which then fails pin matching.)
{
grep -v -E '^C_per_node|^Dpw2dn|^x.* test_ack[[:space:]]*$' "$ROOT/pixel.spice" | awk -v capfile="$ROOT/scripts/lvs_caps.txt" '
  BEGIN { while ((getline ln < capfile) > 0) { if (ln ~ /^#/ || ln ~ /^[ \t]*$/) continue
            split(ln, f, " "); w[f[1]] = f[2]; l[f[1]] = f[3]; sw[f[1]] = f[4] } }
  ($1 in w) && NF >= 4 {
    a = $2; b = $3; if (sw[$1] == "swap") { a = $3; b = $2 }
    print "X" $1, a, b, "sky130_fd_pr__cap_mim_m3_1 w=" w[$1] " l=" l[$1]; next }
  { print }'
} | python3 "$ROOT/scripts/lvs_power.py" "$SUBCKT" > "$OUT/schematic.spice"
# The photodiode extracts as a ps2dn diode (anode GND, cathode Vpd). The schematic has no photodiode, so
# netgen is told to ignore that diode class in the layout, on top of the PDK setup.
cat > "$OUT/setup.tcl" <<EOF
source $PDK/netgen/sky130A_setup.tcl
ignore class "-circuit1 sky130_fd_pr__model__parasitic__diode_ps2dn"
EOF
netgen -batch lvs "$TOP.spice $TOP" "$OUT/schematic.spice $SUBCKT" \
       "$OUT/setup.tcl" "$OUT/lvs.out" > "$OUT/netgen.log" 2>&1 || true

echo "---- $CELL vs $SUBCKT ----"
grep -E "Final result|Number of (devices|nets)|Circuit.*pins|do not match|match uniquely" "$OUT/lvs.out" | head -20
echo "full report: mag/lvs/$CELL/lvs.out"
