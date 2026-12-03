# Plots tb_recenter_bright.csv from tb_recenter_bright.sp: the mirror capacitor current (from the slope of Vmirr1), and the recentering of VprAmp and Vdiff after each event.
# NOTE: device-current columns (and xob0 node a) were dropped from the netlist, so the column numbers in the list below are the originals and no longer match the csv.
# Columns: 1 = time, 2 = tri, 3 = VprAmp, 4 = Vdiff, 5 = xM7_Npass id (not plotted; below the solver noise floor),
#          6 = Vmirr1, 7 = rstMirrAmp, 8 = nRstChAmp, 9 = VON, 10 = VnOFF, 11 = RA, 12 = CA, 13 = Vpr
#
# Full run:  gnuplot tb_recenter_bright.gp
# Zoom on the event (recentering time = time from the event to VprAmp / Vdiff returning to their start value):
#   gnuplot -e "t0=18; t1=40; out='tb_recenter_bright_zoom.png'" tb_recenter_bright.gp
if (!exists("t0")) t0 = 5
if (!exists("t1")) t1 = 100
if (!exists("out")) out = "tb_recenter_bright.png"

set terminal pngcairo size 1200,2200
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.11
set rmargin at screen 0.80

set multiplot title "Recentering at a bright (5.8 decades) light level, one event, full pixel"

# ---- light level ----
set tmargin at screen 0.96
set bmargin at screen 0.875
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
unset xlabel
plot 'tb_recenter_bright.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "#8c564b" title "tri"

# ---- Vpr ----
set tmargin at screen 0.835
set bmargin at screen 0.75
set title "Vpr (photoreceptor output)"
set ylabel "Vpr (mV)"
set format y "%.2f"
plot 'tb_recenter_bright.csv' skip 1 using ($1*1e3):($12*1e3) lw 2 lc rgb "#1f77b4" title "Vpr"

# ---- current into the mirror capacitor, estimated from the slope of Vmirr1 ----
# I = Chold * dVmirr1/dt. The xM7_Npass drain current (column 5) is below the solver's noise floor here, so it is not plotted.
# The slope is taken between every Nth CSV row (N = 50 rows is about 1 ms at the 20 us max step) to average out the print resolution.
# Chold is the varactor (xM8, cap_var_lvt w=5 l=1.6) at about 0.35 V from Tests/caps/captester.csv; it varies with voltage.
# Spikes at the reset and event edges are clipped by the y range below; edit it to see them.
Chold = 43e-15
tp = 0; vp = 0
ddt(t, v) = (dtt = t - tp, dvv = v - vp, ok = (tp > 0 && dtt > 0), tp = t, vp = v, ok ? dvv/dtt : 1/0)
set tmargin at screen 0.71
set bmargin at screen 0.625
set title "Current into the mirror capacitor (Chold * dVmirr1/dt, Chold = 43 fF)"
set ylabel "I cap (fA)"
set format y "%.2f"
set yrange [-3:3]
plot 'tb_recenter_bright.csv' skip 1 every 50 using ($1*1e3):(Chold*ddt($1, $5)*1e15) lw 2 lc rgb "#d62728" title "I cap"
set yrange [*:*]

# ---- VprAmp ----
set tmargin at screen 0.585
set bmargin at screen 0.5
set title "VprAmp (recentering)"
set ylabel "VprAmp (mV)"
set format y "%.1f"
plot 'tb_recenter_bright.csv' skip 1 using ($1*1e3):($3*1e3) lw 2 lc rgb "#e377c2" title "VprAmp"

# ---- Vdiff ----
set tmargin at screen 0.46
set bmargin at screen 0.375
set title "Vdiff (recentering)"
set ylabel "Vdiff (mV)"
plot 'tb_recenter_bright.csv' skip 1 using ($1*1e3):($4*1e3) lw 2 lc rgb "#2ca02c" title "Vdiff"

# ---- Vmirr1 ----
set tmargin at screen 0.335
set bmargin at screen 0.25
set title "Vmirr1 (preamp mirror gate)"
set ylabel "Vmirr1 (mV)"
plot 'tb_recenter_bright.csv' skip 1 using ($1*1e3):($5*1e3) lw 2 lc rgb "#1f77b4" title "Vmirr1"

# ---- events and reset ----
set yrange [-0.1:1.95]
set tmargin at screen 0.21
set bmargin at screen 0.05
set title "VON, VnOFF, rstMirrAmp, nRstChAmp"
set ylabel "Voltage (V)"
set format y "% h"
set format x "%g"
set xlabel "Time (ms)"
plot 'tb_recenter_bright.csv' skip 1 using ($1*1e3):8  lw 2 lc rgb "#9467bd" title "VON", \
     'tb_recenter_bright.csv' skip 1 using ($1*1e3):9 lw 2 dt 2 lc rgb "#17becf" title "VnOFF", \
     'tb_recenter_bright.csv' skip 1 using ($1*1e3):6  lw 2 lc rgb "#e377c2" title "rstMirrAmp", \
     'tb_recenter_bright.csv' skip 1 using ($1*1e3):7  lw 2 dt 2 lc rgb "#8c564b" title "nRstChAmp"

unset multiplot
set output
