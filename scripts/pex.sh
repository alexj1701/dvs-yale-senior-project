#!/bin/bash
# Extract a layout cell WITH parasitic capacitance (for simulation, not for LVS).
#   scripts/pex.sh <cell>
# Result: mag/pex/<cell>.spice       hierarchical netlist (one subckt per subcell, caps split between levels)
#         mag/pex/<cell>_flat.spice  everything in one subckt: use this one to read total capacitances
#         mag/pex/<cell>.log
# Magic writes the .ext files next to the .mag files, as scripts/lvs.sh does, so run scripts/lvs.sh
# again afterwards if you need a fresh LVS (it re-extracts anyway). Save in Magic first.

set -e
CELL="$1"
if [ -z "$CELL" ]; then
  echo "usage: $0 <cell>"; exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PDK="${PDK_ROOT:-/home/user/share/pdk}/sky130A/libs.tech"
OUT="$ROOT/mag/pex"
mkdir -p "$OUT"
cd "$ROOT/mag/cells"
[ -f "$CELL.mag" ] || { echo "error: $ROOT/mag/cells/$CELL.mag not found"; exit 1; }

{
  grep -E '^addpath +\./' "$ROOT/.magicrc" | sed -E "s#^addpath +\./#addpath $ROOT/#"
  cat <<EOF
load $CELL
select top cell
extract do capacitance
extract do coupling
extract all
ext2spice lvs off
ext2spice cthresh 0
ext2spice rthresh infinite
ext2spice format ngspice
ext2spice -o $OUT/$CELL.spice
ext2spice hierarchy off
ext2spice -o $OUT/${CELL}_flat.spice
quit -noprompt
EOF
} > /tmp/pex_$$.tcl
magic -dnull -noconsole -norcfile -rcfile "$PDK/magic/sky130A.magicrc" \
      -T sky130A < /tmp/pex_$$.tcl > "$OUT/$CELL.log" 2>&1 || {
  echo "magic extraction failed, see mag/pex/$CELL.log"; exit 1; }
rm -f /tmp/pex_$$.tcl
echo "wrote mag/pex/$CELL.spice and mag/pex/${CELL}_flat.spice"
