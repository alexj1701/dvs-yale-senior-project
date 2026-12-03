# Idle supply current and power of the full DVS pixel from power_idle.csv (power_idle.sp, constant light, no events).
# Columns: 1 = time, 2 = tri, 3 = V(vdd), 4 = I(vpwr0), 5 = -I(vpwr0)
#
# Run:  gnuplot power_idle.gp      (prints the idle numbers, writes power_idle.png)
# Averaging window starts at tavg (seconds), after the 1 ms reset and the start-up settling:
#       gnuplot -e "tavg=2e-3" power_idle.gp
if (!exists("tavg")) tavg = 3e-3
if (!exists("out")) out = "power_idle.png"

set datafile separator ","

# ---- idle numbers: mean over the settled window ----
stats 'power_idle.csv' skip 1 using ($1>tavg ? $5 : 1/0) nooutput
Iidle = STATS_mean
stats 'power_idle.csv' skip 1 using ($1>tavg ? $3 : 1/0) nooutput
Vsup = STATS_mean
Pidle = Iidle*Vsup
print sprintf("Idle (t > %g ms):  I = %.4g uA   V(vdd) = %.4g V   P = %.4g uW", tavg*1e3, Iidle*1e6, Vsup, Pidle*1e6)

# ---- plot: trace with the mean overlaid, to check it is flat ----
set terminal pngcairo size 1000,500
set output out

set style data lines
set grid
set key outside right nobox
set lmargin at screen 0.10
set rmargin at screen 0.78

set title sprintf("Idle supply current (mean %.3g uA, %.3g uW)", Iidle*1e6, Pidle*1e6)
set xlabel "Time (ms)"
set ylabel "-I(vpwr0) (uA)"
set yrange [0:*]
set arrow 1 from tavg*1e3, graph 0 to tavg*1e3, graph 1 nohead dt 2 lc rgb "#7f7f7f"
plot 'power_idle.csv' skip 1 using ($1*1e3):($5*1e6) lw 2 lc rgb "#d62728" title "-I(vpwr0)", \
     Iidle*1e6 lw 1 dt 2 lc rgb "#1f77b4" title "mean"

set output
