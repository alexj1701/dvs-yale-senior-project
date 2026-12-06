# Reads bias.plot written by BiasHarness.sp. Column 2 = time, then in .print order:
#  3 Vcasc  4 Vg_fb  5 VIpr  6 VIdiff  7 VIon  8 VIoff  9 Vreset  10 Vpd
# 11 Vpr  12 Vdiff  13 VON  14 VnOFF  15 i(Bph) photocurrent  16 nRstChAmp  17 rstMirrAmp
# Image size in pixels: very wide so the x axis has a lot of detail. Change it with, for example:
#   gnuplot -e "W=12000" bias_plot.gp       (wider)       gnuplot -e "W=3000; xt=10" bias_plot.gp
# Zoom on a time window (ms) with:  gnuplot -e "tmin=40; tmax=80" bias_plot.gp
if (!exists("W")) W = 8000
if (!exists("H")) H = 1800
if (!exists("tmin")) tmin = 0
if (!exists("tmax")) tmax = 200
if (!exists("xt")) xt = 2        # major x tick spacing in ms
set terminal pngcairo size W,H font ",14"
set output "bias_plot.png"

set style data lines
set xrange [tmin:tmax]
set xtics xt
set mxtics 4
set grid xtics mxtics ytics
set key outside right nobox spacing 1.3

# Fixed left/right edges so every panel has the same plot width. The margins are set in pixels
# (about 120 on the left for the y-axis label, 260 on the right for the legend) and converted to screen fractions,
# so the plot area grows with W instead of leaving a fifth of the image empty.
set lmargin at screen 120.0/W
set rmargin at screen 1.0 - 260.0/W

set multiplot title "Pixel behavior with full circuit attached"

# ---- top: pixel signals ----
set tmargin at screen 0.93
set bmargin at screen 0.71
set title "Pixel signals"
set ylabel "Voltage (V)"
set format x ""
unset xlabel
plot 'bias.plot' using ($2*1e3):13 title 'VON'   lw 2 lc rgb "#AE40DE", \
    'bias.plot' using ($2*1e3):14 title 'VnOFF' lw 2

# ---- Vdiff: its own panel, between the pixel signals and the reset panel ----
set tmargin at screen 0.675
set bmargin at screen 0.56
set title "Vdiff"
set ylabel "Voltage (V)"
set format x ""
unset xlabel
plot 'bias.plot' using ($2*1e3):12 title 'Vdiff' lw 2 lc rgb "#2ca02c"

# ---- reset signals: a short panel (about 0.4 of the top one's height) under Vdiff ----
set tmargin at screen 0.525
set bmargin at screen 0.43
set title "Reset: Vreset, VnRstChAmp and rstMirrAmp"
set ylabel "Voltage (V)"
set yrange [0:1.9]
set ytics 0,0.6,1.8
plot 'bias.plot' using ($2*1e3):9  title 'Vreset' \
    lw 2 lc rgb "red", \
    'bias.plot' using ($2*1e3):16 title 'VnRstChAmp' lw 2 lc rgb "#8c564b", \
    'bias.plot' using ($2*1e3):17 title 'rstMirrAmp' lw 2 lc rgb "#e377c2"
set autoscale y
set ytics autofreq

# ---- middle: bias voltages and Vpd node ----
set tmargin at screen 0.395
set bmargin at screen 0.215
set autoscale y
set title "Bias voltages and Vpr, Vpd nodes"
plot 'bias.plot' using ($2*1e3):3  title 'Vcasc'      lw 2, \
     'bias.plot' using ($2*1e3):4  title 'Vg\_fb'     lw 2, \
     'bias.plot' using ($2*1e3):5  title 'VIpr'       lw 2, \
     'bias.plot' using ($2*1e3):6  title 'VIdiff'     lw 2, \
     'bias.plot' using ($2*1e3):7  title 'VIon'       lw 2, \
     'bias.plot' using ($2*1e3):8  title 'VIoff'      lw 2, \
     'bias.plot' using ($2*1e3):10 title 'Vpd (node voltage)' lw 2 dt 2 lc rgb "black", \
     'bias.plot' using ($2*1e3):11 title 'Vpr'   lw 2

# ---- bottom: photocurrent (log scale), carries the x-axis label ----
set tmargin at screen 0.18
set bmargin at screen 0.075
set title "Photocurrent"
set ylabel "Photocurrent (A)"
set xlabel "Time (ms)"
set format x "%g"
set logscale y
set format y "10^{%L}"
plot 'bias.plot' using ($2*1e3):(abs($15)) title 'I_{ph}' lw 2 lc rgb "#8c564b"

unset multiplot
set output
