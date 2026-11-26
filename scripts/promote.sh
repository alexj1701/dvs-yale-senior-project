#!/bin/bash
# Copy a generated cell to mag/cells as an editable "<cell>_mod" and point a parent at it.
#   scripts/promote.sh <cell> [parent] [-f]
#     <cell>    generated cell name, as in wiring_map.md (file mag/generated/<cell>.mag, no extension)
#     [parent]  cell in mag/cells (no extension) whose "use <cell>" lines should switch to the copy
#     -f        overwrite an existing copy
#   SUFFIX=_edit scripts/promote.sh ...    uses another suffix (default _mod)
# Run with Magic closed (it would overwrite the files).
#
# The copy keeps the original name inside it, so it is easy to tell which generated cell it came
# from. "use" lines in the copy (and in the parent) lose their stored folder, so Magic finds
# every cell through the addpath lines in .magicrc instead of a stale relative path.
# A backup of the parent is saved as /tmp/<parent>.mag.bak.

set -e
SUFFIX="${SUFFIX:-_mod}"
FORCE=0
ARGS=()
for a in "$@"; do
  if [ "$a" = "-f" ]; then FORCE=1; else ARGS+=("$a"); fi
done
CELL="${ARGS[0]}"
PARENT="${ARGS[1]}"
if [ -z "$CELL" ]; then
  echo "usage: $0 <cell> [parent] [-f]"; exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/mag/generated/$CELL.mag"
NEW="$CELL$SUFFIX"
DST="$ROOT/mag/cells/$NEW.mag"

[ -f "$SRC" ] || { echo "error: $SRC not found"; exit 1; }
if [ -f "$DST" ] && [ "$FORCE" -ne 1 ]; then
  echo "error: mag/cells/$NEW.mag already exists (use -f to overwrite it)"; exit 1
fi

# drop the stored folder (4th word) from every "use" line so the search path is used
strip_paths() {
  awk '$1=="use" && NF>=4 {print $1" "$2"  "$3; next} {print}' "$1"
}

strip_paths "$SRC" > "$DST"
echo "copied mag/generated/$CELL.mag -> mag/cells/$NEW.mag"

if [ -n "$PARENT" ]; then
  P="$ROOT/mag/cells/$PARENT.mag"
  [ -f "$P" ] || { echo "error: $P not found"; exit 1; }
  if ! grep -q "^use $CELL " "$P"; then
    echo "note: $PARENT.mag has no 'use $CELL' line, nothing changed in the parent"
  else
    cp "$P" "/tmp/$PARENT.mag.bak"
    awk -v old="$CELL" -v new="$NEW" '
      $1=="use" && $2==old {print $1" "new"  "$3; n++; next}
      $1=="use" && NF>=4   {print $1" "$2"  "$3; next}
      {print}
      END {printf "parent: switched %d instance(s) to %s\n", n, new > "/dev/stderr"}' \
      "/tmp/$PARENT.mag.bak" > "$P"
    echo "backup of the parent: /tmp/$PARENT.mag.bak"
  fi
fi
