# Plots tb_iprmirr_light.csv from tb_iprmirr_light.sp: light level (0 -> 6 -> 0 decades) and IprMirr.
# NOTE: device-current columns (and xob0 node a) were dropped from the netlist, so the column numbers in the list below are the originals and no longer match the csv.
# Columns: 1 = time, 2 = tri (decades), 3 = IprMirr (xM6_Npass drain current; negated because Xyce reports it as flowing into the drain)
#
# Run: gnuplot tb_iprmirr_light.gp

set terminal pngcairo size 1000,800
set output 'tb_iprmirr_light.png'
set datafile separator ","

set style data lines
set grid
set xrange [0:604]
set key off
set lmargin at screen 0.11
set rmargin at screen 0.95

set multiplot title "Full pixel: light 0 -> 6 -> 0 decades, and IprMirr (xM6\\_Npass)"

# ---- light level ----
set tmargin at screen 0.90
set bmargin at screen 0.55
set title "Light level"
set ylabel "tri (decades above Idark)"
set format x ""
unset xlabel
plot 'tb_iprmirr_light.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "#8c564b"

# ---- IprMirr ----
set tmargin at screen 0.47
set bmargin at screen 0.10
set title "IprMirr"
set ylabel "IprMirr (A)"
set xlabel "Time (ms)"
set format x "%g"
set format y "%.1e"
# (plot removed: it used a column dropped from the netlist)

unset multiplot
set output
