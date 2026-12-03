#!/bin/sh
# Fraction of mismatched pixels stuck in reset against VIoff (short C = 0 runs only; same seeds, so same pixels at every VIoff).
# Run from this folder in the container:  XYCE=/path/to/Xyce sh sweep_vioff.sh        (PIXELS=40 VALUES="..." to change)
PIXELS=${PIXELS:-40}
VALUES=${VALUES:-"0.3976 0.394 0.390 0.385 0.378 0.370"}
for v in $VALUES; do
  python3 -u run_mc.py --pixels "$PIXELS" --batch 5 --jobs 4 --on "" --off "" --null-win 5 --vioff "$v" --out "vioff_$v.csv" > "vioff_$v.log" &
done
wait
echo "VIoff (V)  pixels  stuck  stuck %"
for v in $VALUES; do
  awk -F, -v v="$v" 'NR > 1 { n++; if ($4 == "stuck") s++ } END { if (n) printf "%-9s  %6d  %5d  %6.0f%%\n", v, n, s, 100 * s / n; else print v, "no results" }' "vioff_$v.csv"
  grep PROBLEM "vioff_$v.log"
  rm -f "vioff_$v.log"
done
