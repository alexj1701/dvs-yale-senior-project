# Plots tb_all_one_event.csv from tb_all_one_event.sp: one ON event and one OFF event.
# Columns: 1 = time, 2 = v(tri), 3 = i(Bph), 4 = Vpd, 5 = Vpr, 6 = Vdiff, 7 = VON, 8 = VnOFF,
#          9 = nRstChAmp, 10 = reset, 11-19 = bias voltages (Vcasc, Vg_fb, VIpr, VIdiff, VIon, VIoff, Vref, VIprMirr, VIprBuff),
#          20 = RR, 21 = RA, 22 = CA, 23 = rstMirrAmp, 24 = VprAmp, 25 = Vmirr1, 26 = CRON, 27 = CROFF
# Panels (shared time axis): light level, Vpr (with Vpd), Vdiff, comparator outputs, row and column requests, reset signals.
#
# Time window to show, in ms. Zoom on an event with e.g. t0 = 5.9, t1 = 9 (ON) or t0 = 19.9, t1 = 23 (OFF).
t0 = 1
t1 = 1.1

set terminal pngcairo size 1200,1700
set output "tb_all_one_event.png"
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.80

set multiplot title "One ON event and one OFF event, full pixel"

# ---- light level ----
set tmargin at screen 0.95
set bmargin at screen 0.83
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
unset xlabel
plot 'tb_all_one_event.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "#8c564b" title "tri"

# ---- Vpr (left) and Vpd (right) ----
set tmargin at screen 0.78
set bmargin at screen 0.66
set title "Vpr (left) and Vpd (right)"
set ylabel "Vpr (V)"
set y2label "Vpd (V)"
set ytics nomirror
set y2tics
plot 'tb_all_one_event.csv' skip 1 using ($1*1e3):5 axes x1y1 lw 2 lc rgb "#1f77b4" title "Vpr", \
     'tb_all_one_event.csv' skip 1 using ($1*1e3):4 axes x1y2 lw 2 lc rgb "#ff7f0e" title "Vpd"
unset y2label
unset y2tics
set ytics mirror

# ---- Vdiff ----
set tmargin at screen 0.61
set bmargin at screen 0.49
set title "Vdiff"
set ylabel "Vdiff (V)"
plot 'tb_all_one_event.csv' skip 1 using ($1*1e3):6 lw 2 lc rgb "#2ca02c" title "Vdiff"

# ---- comparator outputs ----
set tmargin at screen 0.44
set bmargin at screen 0.34
set title "VON and VnOFF"
set ylabel "Voltage (V)"
set yrange [0:1.9]
plot 'tb_all_one_event.csv' skip 1 using ($1*1e3):7 lw 2 lc rgb "#9467bd" title "VON", \
     'tb_all_one_event.csv' skip 1 using ($1*1e3):8 lw 2 dt 2 lc rgb "#17becf" title "VnOFF"

# ---- row and column requests (active low: the pixel pulls them down, the off-pixel pull-ups hold them high) ----
set tmargin at screen 0.29
set bmargin at screen 0.19
set title "Requests: RR (row), CRON and CROFF (column), active low"
set ylabel "Voltage (V)"
set yrange [0:1.9]
plot 'tb_all_one_event.csv' skip 1 using ($1*1e3):26 lw 2 lc rgb "#d62728" title "CRON", \
     'tb_all_one_event.csv' skip 1 using ($1*1e3):27 lw 2 dt 3 lc rgb "#2b179c" title "CROFF"

# ---- reset signals ----
set tmargin at screen 0.14
set bmargin at screen 0.04
set title "Reset: Vreset, VnRstChAmp and rstMirrAmp"
set xlabel "Time (ms)"
set ylabel "Voltage (V)"
set format x "%g"
plot 'tb_all_one_event.csv' skip 1 using ($1*1e3):10 lw 3 lc rgb "red" title "Vreset", \
     'tb_all_one_event.csv' skip 1 using ($1*1e3):9 lw 2 lc rgb "#8c564b" title "VnRstChAmp", \
     'tb_all_one_event.csv' skip 1 using ($1*1e3):23 lw 2 lc rgb "#e377c2" title "rstMirrAmp"

unset multiplot
set output
