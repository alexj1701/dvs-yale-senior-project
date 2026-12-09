#!/bin/sh
# Runs ONE case of power.sp and appends it to power.csv, so the cases already there are not re-run.
# Usage (from this folder):  sh run_case.sh <Iph0> <dstep>        e.g.  sh run_case.sh 500p 3
# The previous power.csv is kept as power.csv.bak. Running the same case twice appends it twice.
# power.gp labels the runs in the order they are in power.csv (see its "names" line).
set -e
[ $# -eq 2 ] || { echo "usage: sh run_case.sh <Iph0> <dstep>"; exit 1; }
[ -f power.csv ] || { echo "no power.csv to append to: run Xyce power.sp first"; exit 1; }

# a copy of power.sp whose .data table holds only this case, writing to its own csv
awk -v i="$1" -v d="$2" '
    /^\.data/    { print; print "+ Iph0   dstep"; print "+ " i "   " d; skip = 1; next }
    /^\.enddata/ { skip = 0 }
    !skip        { sub(/file=power\.csv/, "file=power_case.csv"); print }
' power.sp > power_case.sp

rm -f power_case.csv
${XYCE:-Xyce} power_case.sp

cp power.csv power.csv.bak
tail -n +2 power_case.csv >> power.csv
rm -f power_case.sp power_case.sp.res power_case.csv
echo "appended Iph0=$1 dstep=$2 to power.csv"
