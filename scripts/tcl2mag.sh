#!/bin/bash
# Batch-convert tcl/*.tcl to mag/generated/*.mag with Magic (no GUI).
cd "$(dirname "$0")/.."
PDK="${PDK_ROOT:-/home/user/share/pdk}/sky130A/libs.tech/magic/sky130A.magicrc"
magic -dnull -noconsole -norcfile -rcfile "$PDK" -T sky130A < scripts/tcl2mag.tcl 2>&1 \
  | grep -E "saved|FAILED|rror"

# one relabeled copy per instance (pin labels -> net names from pixel.def)
if [ -f pixel.def ]; then
  python3 scripts/relabel_from_def.py
else
  echo "pixel.def not found, skipping relabel (run interact_create_layout first)"
fi
