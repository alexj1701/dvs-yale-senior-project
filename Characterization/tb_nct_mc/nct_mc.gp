# S-curve plot in the style of the SciDVS NCT figure: fraction of mismatched pixels responding against contrast, ON and
# OFF, with the 50% nominal contrast threshold (NCT) of each. The numbers are the ones analyze_mc.py prints.
#
# Response rule used here: a correct-polarity event within 1 ms of the step (the "step" column of analyze_mc.py).
# The "window" column is not used: pixels also fire with no light change (see the null run), so almost any pixel gets an
# ON event somewhere in a 20 ms window and the ON curve would not mean anything.
#
# Contrast is plotted in e-folds, as in the SciDVS figure: ON step ln(1 + C), OFF step -ln(1 - C), where C is the
# fractional change in light that run_mc.py applied.
#
# Run from this folder:  gnuplot nct_mc.gp                                  (uses mc_results.csv, writes nct_mc.png)
# Other results file:    gnuplot -e "in='mc_test.csv'; out='x.png'" nct_mc.gp
if (!exists("in")) in = "mc_results.csv"
if (!exists("out")) out = "nct_mc.png"
iph = "20 pA"      # baseline photocurrent of ../tb_nct/tb_nct.sp (Iph0)

# analyze_mc.py's printed tables, turned into rows of: polarity, C (%), pixels, responding (%)
run = "python3 analyze_mc.py " . in
T = "nct_mc_curves.txt"
system(run . " | awk '/^ON steps/ {p=\"on\"} /^OFF steps/ {p=\"off\"} /^null run/ {p=\"\"} p != \"\" && $1 ~ /^[0-9.]+$/ {print p, $1, $2, $3+0}' > " . T)
# the 50% NCT (C in %) of each polarity, step-driven
nct(p) = real(system(run . " | awk '/^ON steps/ {p=\"on\"} /^OFF steps/ {p=\"off\"} p == \"" . p . "\" && /NCT, step-driven/ {print $4+0}'"))
on = nct("on")
off = nct("off")
npix = int(system("awk '{print $3; exit}' " . T))

efold_on(c)  = log(1 + c/100.0)
efold_off(c) = -log(1 - c/100.0)
x_on = efold_on(on)
x_off = efold_off(off)
print sprintf("NCT ON %.2f%% (%.4f e-fold), OFF %.2f%% (%.4f e-fold), %d pixels", on, x_on, off, x_off, npix)

set terminal pngcairo size 900,760 enhanced font "Arial,15"
set output out

green = "#008000"
red = "#ff0000"
set xrange [0:0.07]
set yrange [-0.04:1.05]
set xtics 0.01
set ytics 0.2
set mxtics 2
set grid lc rgb "#dddddd"
set xlabel "Contrast (e-fold)"
set ylabel "Fraction of pixels responding"
set bmargin 5
unset key

# 50% line and one vertical line at each threshold
set arrow 1 from graph 0, first 0.5 to graph 1, first 0.5 nohead dt 2 lc rgb "black"
set arrow 2 from first x_off, graph 0 to first x_off, graph 1 nohead dt 2 lc rgb "black"
set arrow 3 from first x_on,  graph 0 to first x_on,  graph 1 nohead dt 2 lc rgb "black"

set label 1 "Pre-amp enabled" at 0.036, 0.86 font "Arial,24" front
set label 2 sprintf("Monte Carlo, %d mismatched pixels", npix) at 0.036, 0.79 front
set label 3 "(simulation)" at 0.036, 0.735 front

set label 4 "Nominal Contrast" at 0.040, 0.43 tc rgb "blue" font "Arial,19" front
set label 5 "Threshold (NCT):" at 0.040, 0.365 tc rgb "blue" font "Arial,19" front
set label 6 sprintf("OFF: %.2f%%", off) at 0.040, 0.28 tc rgb red font "Arial,24" front
set label 7 sprintf("ON: %.2f%%", on) at 0.040, 0.19 tc rgb green font "Arial,24" front
# leader lines from each 50% point to its value
set arrow 4 from first x_off, first 0.5 to first 0.039, first 0.28 nohead lc rgb "black" front
set arrow 5 from first x_on,  first 0.5 to first 0.039, first 0.19 nohead lc rgb "black" front

set label 8 sprintf("on-chip illuminance: 40 lx") at screen 0.02, screen 0.05 font "Arial,19"
set label 9 "response: event within 1 ms of the step" at screen 0.02, screen 0.02 font "Arial,19"

plot T using (strcol(1) eq "off" ? efold_off($2) : 1/0):($4/100.0) with linespoints lc rgb red pt 7 ps 0.9 lw 1.5, \
     T using (strcol(1) eq "on"  ? efold_on($2)  : 1/0):($4/100.0) with linespoints lc rgb green pt 7 ps 0.9 lw 1.5

set output
