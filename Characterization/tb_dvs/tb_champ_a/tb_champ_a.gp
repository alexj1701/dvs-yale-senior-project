# Plots tb_champ_a.csv from tb_champ_a.sp: the light level tri, the change amplifier node a, and Vdiff.
# NOTE: device-current columns (and xob0 node a) were dropped from the netlist, so the column numbers in the list below are the originals and no longer match the csv.
# Columns: 1 = time, 2 = tri, 3 = a, 4 = Vdiff
#
# Full run:  gnuplot tb_champ_a.gp
# Zoom:      gnuplot -e "t0=9; t1=12; out='tb_champ_a_zoom.png'" tb_champ_a.gp
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 40
if (!exists("out")) out = "tb_champ_a.png"

set terminal pngcairo size 1200,1100
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key off
set lmargin at screen 0.09
set rmargin at screen 0.95

set multiplot title "Brightness staircase, full pixel"

# ---- tri ----
set tmargin at screen 0.920
set bmargin at screen 0.700
set title "tri (decades above Idark)"
set ylabel "tri"
set format x ""
unset xlabel
plot 'tb_champ_a.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "dark-green"

# ---- a ----
set tmargin at screen 0.640
set bmargin at screen 0.420
set title "Change amplifier node a"
set ylabel "a (V)"
plot 'tb_champ_a.csv' skip 1 using ($1*1e3):3 lw 2 lc rgb "blue"

# ---- Vdiff ----
set tmargin at screen 0.360
set bmargin at screen 0.080
set title "Vdiff"
set ylabel "Vdiff (V)"
set format x "%g"
set xlabel "Time (ms)"
plot 'tb_champ_a.csv' skip 1 using ($1*1e3):4 lw 2 lc rgb "red"

unset multiplot
set output
