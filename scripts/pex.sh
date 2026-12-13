#!/bin/bash
# Extract a layout cell WITH parasitics (for simulation, not for LVS).
#   scripts/pex.sh <cell> [dir]          capacitance only
#   RC=1 scripts/pex.sh <cell> [dir]     resistance and capacitance (full RC extraction of the flattened cell)
#
# [dir] is the directory holding <cell>.mag, relative to the project root or absolute (default: mag/cells),
# e.g. scripts/pex.sh preamp mag/analog. Magic writes the .ext files (and, with RC=1, the flattened
# <cell>_rc.mag) into that directory.
#
# Capacitance only (default):
#   mag/pex/<cell>.spice       hierarchical netlist (one subckt per subcell, caps split between levels)
#   mag/pex/<cell>_flat.spice  everything in one subckt: use this one to read total capacitances
#   mag/pex/<cell>.log
#
# RC=1:
#   <project>/<cell>_rc.spice  one subckt named <cell>_rc, written next to pixel.spice so the tests can include it
#   mag/pex/<cell>_rc.log
#   The cell is flattened first (as FLAT=1 does for LVS: a subcell transistor in an isolated p-well that is
#   wired in the parent only connects when flattened). Top-cell ports with the same name (e.g. the RA and RR
#   pieces that the row rail joins) become one pin; the rail's own resistance is not included.
#   If pixel.spice has a .subckt <cell>, the pins are put in the same order as there, so a test can swap
#   "<cell>" for "<cell>_rc" on its instance line without reordering anything.
#
# Magic writes the .ext files next to the .mag files, as scripts/lvs.sh does, so run scripts/lvs.sh
# again afterwards if you need a fresh LVS (it re-extracts anyway). Save in Magic first.

set -e
CELL="$1"
if [ -z "$CELL" ]; then
  echo "usage: [RC=1] $0 <cell> [dir]   (dir defaults to mag/cells)"; exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PDK="${PDK_ROOT:-/home/user/share/pdk}/sky130A/libs.tech"
OUT="$ROOT/mag/pex"
mkdir -p "$OUT"
DIR="${2:-mag/cells}"
case "$DIR" in /*|[A-Za-z]:*) ;; *) DIR="$ROOT/$DIR" ;; esac
[ -d "$DIR" ] || { echo "error: directory $DIR not found"; exit 1; }
DIR="$(cd "$DIR" && pwd)"
cd "$DIR"
[ -f "$CELL.mag" ] || { echo "error: $DIR/$CELL.mag not found"; exit 1; }

if [ -n "$RC" ]; then
  LOG="$OUT/${CELL}_rc.log"
  NET="$ROOT/${CELL}_rc.spice"
  BODY="load $CELL
flatten ${CELL}_rc
load ${CELL}_rc
select top cell
extract do capacitance
extract do coupling
extract do resistance
extract do unique notopports
extract all
ext2spice lvs off
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice extresist on
ext2spice format ngspice
ext2spice -o $NET"
else
  LOG="$OUT/$CELL.log"
  BODY="load $CELL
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
ext2spice -o $OUT/${CELL}_flat.spice"
fi

{
  grep -E '^addpath +\./' "$ROOT/.magicrc" | sed -E "s#^addpath +\./#addpath $ROOT/#"
  echo "$BODY"
  echo "quit -noprompt"
} > /tmp/pex_$$.tcl
magic -dnull -noconsole -norcfile -rcfile "$PDK/magic/sky130A.magicrc" \
      -T sky130A < /tmp/pex_$$.tcl > "$LOG" 2>&1 || {
  echo "magic extraction failed, see ${LOG#$ROOT/}"; exit 1; }
rm -f /tmp/pex_$$.tcl

if [ -z "$RC" ]; then
  echo "wrote mag/pex/$CELL.spice and mag/pex/${CELL}_flat.spice"
  exit 0
fi

[ -s "$NET" ] || { echo "no netlist written, see ${LOG#$ROOT/}"; exit 1; }
# Put the pins in the order of the schematic subckt (names compared without case, as SPICE does).
python3 - "$NET" "$ROOT/pixel.spice" "$CELL" <<'EOF'
import re, sys
net, sch, cell = sys.argv[1], sys.argv[2], sys.argv[3]

def subckt_pins(lines, name):
    """Return (first line index, last line index, pins) of .subckt <name>, following + continuation lines."""
    for i, l in enumerate(lines):
        f = l.split()
        if len(f) >= 2 and f[0].lower() == ".subckt" and f[1].lower() == name.lower():
            j, pins = i, f[2:]
            while j + 1 < len(lines) and lines[j + 1].startswith("+"):
                j += 1
                pins += lines[j][1:].split()
            return i, j, [p for p in pins if "=" not in p]
    return None

lay = open(net).read().splitlines()

# Resistance extraction (extresist) leaves the anode of the photodiode's ps2dn diode on an unnamed substrate
# node (e.g. w_572_3368#) that only reaches GND through coupling capacitors, while the plain extraction puts it
# on GND (the p-substrate). Put that node back on GND, and drop capacitors that end up GND-to-GND.
subs = set()
for l in lay:
    f = l.split()
    if f and f[0][0] in "Dd" and len(f) >= 4 and "ps2dn" in f[3].lower() and f[1].endswith("#"):
        subs.add(f[1])
if subs:
    fixed = []
    for l in lay:
        f = l.split()
        if f and f[0][0] in "XxDdCcRr" and not l.startswith(("+", "*", ".")):
            f = ["GND" if t in subs else t for t in f]
            if f[0][0] in "Cc" and f[1] == f[2] == "GND":
                continue
            l = " ".join(f)
        fixed.append(l)
    lay = fixed
    print(f"photodiode substrate node {', '.join(sorted(subs))} renamed to GND")

# Net names from ACT arrays keep their brackets (e.g. preamp_0.pr__stack_33_76_72_4_0.x(1), in(0)). Xyce reads
# parentheses as grouping and then miscounts the device terminals, so replace ()[] in node names with _.
def clean(tok):
    return tok if "=" in tok else re.sub(r"[()\[\]]", "_", tok)
lay = [" ".join(clean(t) for t in l.split()) if l[:1] in "XxDdCcRr" else l for l in lay]

# Magic does not write nrs/nrd (source/drain series resistance in squares), so the sky130 models default them to 0.
# With zero S/D resistance and the extracted junction areas, Xyce cannot solve the DC operating point. prs2net
# gives every schematic transistor nrs=1 nrd=1, so do the same here (one square of diffusion on each side).
lay = [l + " nrs=1 nrd=1" if l[:1] in "Xx" and re.search(r"sky130_fd_pr__[np]fet", l)
       and not re.search(r"\bnr[sd]=", l) else l for l in lay]

# Magic's sky130A extraction writes only area= for the photodiode's ps2dn diode, but the model also has a sidewall
# term (jsw*pj) that is about 3/4 of its leakage (22 fA from area, 84 fA with the perimeter). The photodiode is
# 19 um x 19 um (area 361), so pj = 76 um, the same as photodiode.spice. Only diodes with area=361 are patched,
# so any other ps2dn diode added later is left alone (give it its own pj by hand).
lay = [l + " pj=76" if l[:1] in "Dd" and "ps2dn" in l.lower() and re.search(r"\barea=361(\.0*)?(\s|$)", l)
       and not re.search(r"\bpj=", l) else l for l in lay]

found = subckt_pins(lay, cell + "_rc")
if not found:
    sys.exit(f"error: no .subckt {cell}_rc in {net}")
i, j, lpins = found
try:
    s = subckt_pins(open(sch).read().splitlines(), cell)
except FileNotFoundError:
    s = None
if not s:
    print(f"note: no .subckt {cell} in pixel.spice, pins left in the extracted (port number) order")
    sys.exit(0)
spins = s[2]
by_lower = {p.lower(): p for p in lpins}
missing = [p for p in spins if p.lower() not in by_lower]
extra = [p for p in lpins if p.lower() not in {q.lower() for q in spins}]
if missing or extra:
    sys.exit(f"error: layout and schematic pins differ (missing in layout: {missing}, only in layout: {extra}). "
             "Fix the ports (scripts/lvs.sh should match) and extract again.")
ordered = [by_lower[p.lower()] for p in spins]
out = lay[:i] + [f".subckt {cell}_rc " + " ".join(ordered)] + lay[j + 1:]
open(net, "w", newline="\n").write("\n".join(out) + "\n")
print(f"pins of {cell}_rc put in the order of .subckt {cell} in pixel.spice")
EOF
echo "wrote ${NET#$ROOT/} ($(grep -c '^R' "$NET") resistors, $(grep -c '^C' "$NET") capacitors, $(grep -c '^[XD]' "$NET") devices)"
