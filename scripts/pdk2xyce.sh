#!/bin/bash
# Build a Xyce-compatible copy of the PDK's ngspice libraries: libs.tech/xyce, a duplicate of libs.tech/ngspice
# in which the parasitic diode models use level = 2 instead of level = 3 (Xyce's diode supports levels 1 and 2 only).
# The original libs.tech/ngspice is left untouched.
# Run it with:  bash pdk2xyce.sh
# Then point the netlists at the copy, in common.inc:
#   .lib /home/user/share/pdk/sky130A/libs.tech/xyce/sky130.lib.spice tt
# The copy lives in the container image, so rerun the script after the container is rebuilt. It is safe to rerun.

base=/home/user/share/pdk/sky130A/libs.tech
src=$base/ngspice
dst=$base/xyce

if [ ! -d "$src" ]; then
  echo "cannot find $src"; exit 1
fi

# 1. duplicate the directory (only the first time, so a rerun does not overwrite the copy)
if [ ! -d "$dst" ]; then
  cp -r "$src" "$dst" || { echo "copy failed"; exit 1; }
  echo "copied $src to $dst"
fi

# 2. if any file in the copy refers to the original by absolute path, point it at the copy,
#    otherwise the copied lib would still load the unpatched ngspice files
grep -rl "libs.tech/ngspice" "$dst" 2>/dev/null | xargs -r sed -i 's#libs.tech/ngspice#libs.tech/xyce#g'

# 3. patch the diode models in the copy from level = 3 to level = 2 (the pattern does not match level = 30, 3.5, etc.)
n=0
for f in $(find "$dst" -type f -name "*diode*.spice"); do
  if grep -q "level *= *3\(\.0*\)\?\([^0-9.]\|$\)" "$f"; then
    sed -i 's/level *= *3\(\.0*\)\?\([^0-9.]\|$\)/level = 2\2/' "$f"
    n=$((n+1))
  fi
done
echo "patched $n diode model files in $dst"
