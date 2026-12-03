# Plots tb_bright.csv from tb_bright.sp: DVS pixel, small fast steps with the AER handshake.
# NOTE: device-current columns (and xob0 node a) were dropped from the netlist, so the column numbers in the list below are the originals and no longer match the csv.
# Columns: 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset,
#          9 = RR, 10 = CRON, 11 = CROFF, 12 = RA, 13 = CA,
#          14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp, 18 = IprMirr (xM6_Npass)
#
# Full run:       gnuplot tb_bright.gp
# Zoom on events: gnuplot -e "t0=5.99; t1=6.15 (edit to any event); out='tb_bright_zoom.png'"  tb_bright.gp
if (!exists("t0")) t0 = 8
if (!exists("t1")) t1 = 40
if (!exists("out")) out = "tb_bright.png"

set terminal pngcairo size 1200,2300
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.80

set multiplot title "DVS pixel: small fast steps with handshake, full pixel"

# ---- light level ----
set tmargin at screen 0.960
set bmargin at screen 0.880
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
unset xlabel
plot 'tb_bright.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "#8c564b" title "tri"

# ---- Vpr (left) and Vpd (right) ----
set tmargin at screen 0.8435
set bmargin at screen 0.7635
set title "Vpr (left) and Vpd (right)"
set ylabel "Vpr (V)"
set y2label "Vpd (V)"
set ytics nomirror
set y2tics
plot 'tb_bright.csv' skip 1 using ($1*1e3):4 axes x1y1 lw 2 lc rgb "#1f77b4" title "Vpr", \
     'tb_bright.csv' skip 1 using ($1*1e3):3 axes x1y2 lw 2 lc rgb "#ff7f0e" title "Vpd"
unset y2label
unset y2tics
set ytics mirror

# ---- VprAmp and VprBuff ----
set tmargin at screen 0.727
set bmargin at screen 0.647
set title "Preamp output (VprAmp) and OTA buffer output (VprBuff)"
set ylabel "Voltage (V)"
plot 'tb_bright.csv' skip 1 using ($1*1e3):14 lw 2 lc rgb "#e377c2" title "VprAmp", \
     'tb_bright.csv' skip 1 using ($1*1e3):15 lw 2 dt 2 lc rgb "#bcbd22" title "VprBuff"

# ---- IprMirr (xM6_Npass drain current; negated because Xyce reports it as flowing into the drain) ----
set tmargin at screen 0.6105
set bmargin at screen 0.5305
set title "IprMirr (xM6_Npass)"
set ylabel "IprMirr (A)"
set format y "%.1e"
# (plot removed: it used a column dropped from the netlist)
set format y "% h"

# ---- Vdiff ----
set tmargin at screen 0.494
set bmargin at screen 0.414
set title "Vdiff"
set ylabel "Vdiff (V)"
plot 'tb_bright.csv' skip 1 using ($1*1e3):5 lw 2 lc rgb "#2ca02c" title "Vdiff"

# ---- comparator outputs ----
set yrange [-0.1:1.95]
set tmargin at screen 0.3775
set bmargin at screen 0.2975
set title "VON and VnOFF"
set ylabel "Voltage (V)"
plot 'tb_bright.csv' skip 1 using ($1*1e3):6 lw 2 lc rgb "#9467bd" title "VON", \
     'tb_bright.csv' skip 1 using ($1*1e3):7 lw 2 dt 2 lc rgb "#17becf" title "VnOFF"

# ---- handshake ----
set tmargin at screen 0.261
set bmargin at screen 0.181
set title "RA and CA"
plot 'tb_bright.csv' skip 1 using ($1*1e3):12 lw 2 lc rgb "#7f7f7f" title "RA", \
     'tb_bright.csv' skip 1 using ($1*1e3):13 lw 2 lc rgb "#8c564b" title "CA"

# ---- reset and request outputs ----
set tmargin at screen 0.1445
set bmargin at screen 0.0645
set title "reset, rstMirrAmp, nRstChAmp, RR, CRON, CROFF"
set xlabel "Time (ms)"
set format x "%g"
plot 'tb_bright.csv' skip 1 using ($1*1e3):8  lw 3 lc rgb "red"     title "reset", \
     'tb_bright.csv' skip 1 using ($1*1e3):16 lw 2 lc rgb "#e377c2" title "rstMirrAmp", \
     'tb_bright.csv' skip 1 using ($1*1e3):17 lw 2 dt 2 lc rgb "#8c564b" title "nRstChAmp"
     #, \
#     'tb_bright.csv' skip 1 using ($1*1e3):9  lw 2 lc rgb "#1f77b4" title "RR", \
#     'tb_bright.csv' skip 1 using ($1*1e3):10 lw 2 lc rgb "#2ca02c" title "CRON", \
#     'tb_bright.csv' skip 1 using ($1*1e3):11 lw 2 lc rgb "#ff7f0e" title "CROFF"

unset multiplot
set output
