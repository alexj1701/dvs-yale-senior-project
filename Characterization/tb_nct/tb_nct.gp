# Plots the SciDVS-style NCT step runs from run_nct.sh / analyze_nct.py: Vdiff after the test step for each contrast (ON and OFF),
# and the response latency against contrast.
# Files: nct_on_<C>.csv, nct_off_<C>.csv, nct_null_0.csv (columns: 1 = time, 2 = tri, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = nRstChAmp)
#        and nct_summary.csv from analyze_nct.py (pol, C, responded, latency_ms, first_event_polarity, events_in_window, events_before_step)
# The time axis is time since the test step (the step is at 20.001 ms by default).
#
# Run:   gnuplot tb_nct.gp                  (after python3 analyze_nct.py)
# Zoom:  gnuplot -e "w0=-5; w1=10" tb_nct.gp
if (!exists("w0")) w0 = -5
if (!exists("w1")) w1 = 21
if (!exists("tstep")) tstep = 20.001      # test step time in ms (STEP_MS + 0.001); override with -e "tstep=30.001"

oncs  = system("awk -F, '$1 == \"on\"  { printf \"%s \", $2 }' nct_summary.csv")
offcs = system("awk -F, '$1 == \"off\" { printf \"%s \", $2 }' nct_summary.csv")

set terminal pngcairo size 1200,1500
set output "tb_nct.png"
set datafile separator ","
set style data lines
set grid
set key outside right nobox spacing 1.2
set lmargin at screen 0.09
set rmargin at screen 0.80

set multiplot title "NCT step protocol: 60% reset pulse, then a test step of contrast C (response within the window)"

# ---- ON steps ----
set tmargin at screen 0.94
set bmargin at screen 0.67
set xrange [w0:w1]
set title "Vdiff after an ON step (+C)"
set ylabel "Vdiff (V)"
set format x ""
unset xlabel
plot for [c in oncs] 'nct_on_'.c.'.csv' skip 1 using ($1*1e3 - tstep):3 lw 2 title sprintf("C = %.2f%%", c*100), \
     'nct_null_0.csv' skip 1 using ($1*1e3 - tstep):3 lw 2 dt 2 lc rgb "black" title "no step (C = 0)"

# ---- OFF steps ----
set tmargin at screen 0.61
set bmargin at screen 0.34
set title "Vdiff after an OFF step (-C)"
set ylabel "Vdiff (V)"
set xlabel "Time since the test step (ms)"
set format x "%g"
plot for [c in offcs] 'nct_off_'.c.'.csv' skip 1 using ($1*1e3 - tstep):3 lw 2 title sprintf("C = %.2f%%", c*100), \
     'nct_null_0.csv' skip 1 using ($1*1e3 - tstep):3 lw 2 dt 2 lc rgb "black" title "no step (C = 0)"

# ---- latency vs contrast ----
unset xrange
set tmargin at screen 0.27
set bmargin at screen 0.06
set title "Response latency vs contrast (log scale; latencies under 1 ms are driven by the step, longer ones are drift-aided)"
set xlabel "Contrast C (%)"
set ylabel "latency (ms)"
set autoscale y
set logscale y
set format y "10^{%L}"
set key outside right nobox
plot 'nct_summary.csv' skip 1 using (strcol(1) eq "on"  && $3 == 1 ? $2*100 : NaN):4 with linespoints lw 2 pt 7 lc rgb "#9467bd" title "ON", \
     'nct_summary.csv' skip 1 using (strcol(1) eq "off" && $3 == 1 ? $2*100 : NaN):4 with linespoints lw 2 pt 5 lc rgb "#17becf" title "OFF"

unset multiplot
set output
