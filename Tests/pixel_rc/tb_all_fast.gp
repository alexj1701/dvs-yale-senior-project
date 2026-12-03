# Plots tb_all_fast.csv from tb_all_fast.sp.
# Columns: 1 = time, 2 = v(tri), 3 = i(Bph), 4 = Vpd, 5 = Vpr, 6 = Vdiff, 7 = VON, 8 = VnOFF, 9 = nRstChAmp, 10 = reset, 11 = RR, 12 = RA, 13 = CA, 14 = rstMirrAmp, 15 = VprAmp, 16 = Vmirr1
# Panels (shared time axis): photocurrent, Vpr and Vpd, Vdiff, comparator outputs, reset signals.
#
# Time window to show, in ms. Zoom on one edge to look for ringing, e.g. t0 = 11.9, t1 = 12.4
# (edges are at 12, 22, 32, 42, 52, 62 ms).
t0 = 0
t1 = 72

set terminal pngcairo size 1200,1500
set output "tb_all_fast.png"
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.80

set multiplot title "Fast photocurrent steps, full pixel"

# ---- photocurrent (log scale) ----
set tmargin at screen 0.95
set bmargin at screen 0.81
set title "Photocurrent"
set ylabel "Photocurrent (A)"
set logscale y
set format y "10^{%L}"
set format x ""
unset xlabel
plot 'tb_all_fast.csv' skip 1 using ($1*1e3):(abs($3)) lw 2 lc rgb "#8c564b" title "I_{ph}"

# ---- Vpr (left axis) and Vpd (right axis) ----
set tmargin at screen 0.7625
set bmargin at screen 0.5925
set title "Vpr (left) and Vpd (right)"
set ylabel "Vpr (V)"
set y2label "Vpd (V)"
unset logscale y
set format y "%g"
set ytics nomirror
set y2tics
plot 'tb_all_fast.csv' skip 1 using ($1*1e3):5 axes x1y1 lw 2 lc rgb "#1f77b4" title "Vpr", \
     'tb_all_fast.csv' skip 1 using ($1*1e3):4 axes x1y2 lw 2 lc rgb "#ff7f0e" title "Vpd"
unset y2label
unset y2tics
set ytics mirror

# ---- Vdiff ----
set tmargin at screen 0.545
set bmargin at screen 0.415
set title "Vdiff"
set ylabel "Vdiff (V)"
plot 'tb_all_fast.csv' skip 1 using ($1*1e3):6 lw 2 lc rgb "#2ca02c" title "Vdiff"

# ---- comparator outputs ----
set tmargin at screen 0.3675
set bmargin at screen 0.2375
set title "VON and VnOFF"
set ylabel "Voltage (V)"
plot 'tb_all_fast.csv' skip 1 using ($1*1e3):7 lw 2 lc rgb "#9467bd" title "VON", \
     'tb_all_fast.csv' skip 1 using ($1*1e3):8 lw 2 lc rgb "#17becf" title "VnOFF"

# ---- reset signals ----
set tmargin at screen 0.19
set bmargin at screen 0.06
set title "VnRstChAmp, rstMirrAmp, Vreset"
set xlabel "Time (ms)"
set ylabel "Voltage (V)"
set format x "%g"
plot 'tb_all_fast.csv' skip 1 using ($1*1e3):9 lw 2 lc rgb "#8c564b" title "VnRstChAmp", \
     'tb_all_fast.csv' skip 1 using ($1*1e3):14 lw 2 lc rgb "#e377c2" title "rstMirrAmp", \
     'tb_all_fast.csv' skip 1 using ($1*1e3):10 lw 3 lc rgb "red" title "Vreset"

unset multiplot
set output
