# Plots tb_drift.csv from tb_drift.sp: VprBuff, VprAmp, Vmirr1 and X (champ node a) with VIprMirr = 0.3 V. All voltages in mV.
# NOTE: device-current columns (and xob0 node a) were dropped from the netlist, so the column numbers in the list below are the originals and no longer match the csv.
# Columns: 1 = time, 2 = VprBuff, 3 = VprAmp, 4 = Vmirr1, 5 = X
#
# Full run:  gnuplot tb_drift.gp
# Zoom:      gnuplot -e "t0=0; t1=5; out='tb_drift_zoom.png'" tb_drift.gp
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 100
if (!exists("out")) out = "tb_drift.png"

set terminal pngcairo size 1100,1500
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.12
set rmargin at screen 0.82
set format y "%.1f"

set multiplot title "Drift test: VIprMirr = 0.3 V, light 3 decades (10 pA) + ramp 10-12 ms, full pixel"

# ---- VprBuff ----
set tmargin at screen 0.940
set bmargin at screen 0.760
set title "VprBuff (OTA buffer output)"
set ylabel "VprBuff (mV)"
set format x ""
unset xlabel
plot 'tb_drift.csv' skip 1 using ($1*1e3):($2*1e3) lw 2 lc rgb "#bcbd22" title "VprBuff"

# ---- VprAmp ----
set tmargin at screen 0.720
set bmargin at screen 0.540
set title "VprAmp (preamp output)"
set ylabel "VprAmp (mV)"
plot 'tb_drift.csv' skip 1 using ($1*1e3):($3*1e3) lw 2 lc rgb "#e377c2" title "VprAmp"

# ---- Vmirr1 ----
set tmargin at screen 0.500
set bmargin at screen 0.320
set title "Vmirr1 (preamp mirror gate node)"
set ylabel "Vmirr1 (mV)"
plot 'tb_drift.csv' skip 1 using ($1*1e3):($4*1e3) lw 2 lc rgb "#d62728" title "Vmirr1"

# ---- X ----
set tmargin at screen 0.280
set bmargin at screen 0.100
set title "X (champ node a, between the two change-amplifier caps)"
set ylabel "X (mV)"
set format x "%g"
set xlabel "Time (ms)"
plot 'tb_drift.csv' skip 1 using ($1*1e3):($5*1e3) lw 2 lc rgb "#1f77b4" title "X"

unset multiplot
set output
