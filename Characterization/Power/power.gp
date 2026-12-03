# Plots power.csv from power.sp: supply current and power of the full DVS pixel during the light triangle.
# Columns: 1 = time, 2 = tri, 3 = V(vdd), 4 = I(vpwr0), 5 = -I(vpwr0)
#
# Run:  gnuplot power.gp      (writes power.png)
# Zoom: gnuplot -e "t0=50; t1=120; out='power_zoom.png'" power.gp
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 50
if (!exists("out")) out = "power.png"

set terminal pngcairo size 1000,1000
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox
set lmargin at screen 0.10
set rmargin at screen 0.82

set multiplot title "DVS pixel: supply current and power"

# ---- light level ----
set tmargin at screen 0.93
set bmargin at screen 0.72
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
plot 'power.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "#8c564b" title "tri"

# ---- supply current (sign flipped: positive = current drawn from the supply) ----
set tmargin at screen 0.66
set bmargin at screen 0.45
set title "Supply current"
set ylabel "I_{vpwr0} (uA)"
plot 'power.csv' skip 1 using ($1*1e3):($5*1e6) lw 2 lc rgb "#d62728" title "-I(vpwr0)"

# ---- power = V(vdd) * supply current ----
set tmargin at screen 0.39
set bmargin at screen 0.08
set title "Power"
set ylabel "Power (uW)"
set xlabel "Time (ms)"
set format x "%g"
plot 'power.csv' skip 1 using ($1*1e3):($3*$5*1e6) lw 2 lc rgb "#1f77b4" title "V(vdd) * -I(vpwr0)"

unset multiplot
set output
