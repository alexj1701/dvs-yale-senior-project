#!/bin/sh
# Runs tb_nct.sp once per contrast and polarity, all in parallel, and leaves one csv per run (nct_<pol>_<C>.csv).
# Each run is the same netlist with SLEVEL (the test-step level in decades), TSTOP and the csv name rewritten.
# Run from this folder:  sh run_nct.sh          (set XYCE=/path/to/Xyce if Xyce is not on the PATH)
# Options:  WIN_MS=200 sh run_nct.sh            (response window after the step in ms; default 20)
#           NULL_WIN_MS=200 sh run_nct.sh      (window for the C = 0 run only; default 200, the paper's response window)
#           STEP_MS=20 sh run_nct.sh            (time of the test step in ms; default 20. The pulse ends at 15 ms, so STEP_MS - 15 is the wait.)
#           ON_C="" OFF_C="0.05 0.06 0.08 0.1" NULL=0 KEEP=1 sh run_nct.sh   (only these contrasts; NULL=0 skips the C = 0 run;
#                                                                      KEEP=1 keeps the other nct_*.csv instead of deleting them)
#           VION=0.4308 VIOFF=0.3909 sh run_nct.sh   (override the comparator biases in tb_nct.sp; see center_thresholds.py)
XYCE=${XYCE:-Xyce}
WIN_MS=${WIN_MS:-20}
NULL_WIN_MS=${NULL_WIN_MS:-200}
STEP_MS=${STEP_MS:-20}
# contrasts to test (fractions: 0.02 = 2%). The null run (C = 0) is run once.
ON_C=${ON_C-"0.005 0.0075 0.01 0.0125 0.015 0.0155 0.016 0.0165 0.017 0.0175 0.02 0.025 0.03 0.04"}
OFF_C=${OFF_C-"0.005 0.0075 0.01 0.0125 0.013 0.0135 0.014 0.0145 0.015 0.0175 0.02 0.025 0.03 0.04"}

# run to the end of the window plus 1 ms
TSTOP_MS=$(awk -v s="$STEP_MS" -v w="$WIN_MS" 'BEGIN { printf "%.4f", s + w + 1 }')
NULL_TSTOP_MS=$(awk -v s="$STEP_MS" -v w="$NULL_WIN_MS" 'BEGIN { printf "%.4f", s + w + 1 }')
STEPB_MS=$(awk -v s="$STEP_MS" 'BEGIN { printf "%.4f", s + 0.001 }')

run_one() {
  pol=$1; c=$2; tag="${pol}_${c}"
  if [ "$pol" = null ]; then tstop=$NULL_TSTOP_MS; else tstop=$TSTOP_MS; fi
  # step level in decades: ON +C -> log10(1+C), OFF -C -> log10(1-C), null -> 0
  lvl=$(awk -v c="$c" -v p="$pol" 'BEGIN { if (p == "on") v = log(1 + c) / log(10); else if (p == "off") v = log(1 - c) / log(10); else v = 0; printf "%.6f", v }')
  sed -e "s/SLEVEL/$lvl/g" -e "s/TSTOP/${tstop}m/g" -e "s/TSTEPA/${STEP_MS}m/g" -e "s/TSTEPB/${STEPB_MS}m/g" -e "s/file=nct_run\.csv/file=nct_${tag}.csv/" tb_nct.sp > "nct_${tag}.sp"
  # optional bias overrides (VION / VIOFF in V)
  if [ -n "$VION" ];  then sed -i "s/^\.param VIon_val .*/.param VIon_val = $VION/"   "nct_${tag}.sp"; fi
  if [ -n "$VIOFF" ]; then sed -i "s/^\.param VIoff_val .*/.param VIoff_val = $VIOFF/" "nct_${tag}.sp"; fi
  if "$XYCE" "nct_${tag}.sp" > "nct_${tag}.log" 2>&1; then echo "done  $tag (step level $lvl decade)"; else echo "FAILED $tag, see nct_${tag}.log"; fi
  rm -f "nct_${tag}.sp" "nct_${tag}.sp.res"
}

if [ -z "$KEEP" ]; then rm -f nct_*.csv; fi
rm -f nct_summary.csv
for c in $ON_C;  do run_one on  "$c" & done
for c in $OFF_C; do run_one off "$c" & done
[ "${NULL:-1}" = 0 ] || run_one null 0 &
wait
rm -f nct_*.log
echo "all runs finished (step at $STEP_MS ms, window $WIN_MS ms, null window $NULL_WIN_MS ms)"
