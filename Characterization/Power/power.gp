# Plots power.csv from power.sp: the three cases (idle, low light, bright) side by side on one time axis, with the
# average power of each.
# Xyce writes the runs one after another into power.csv; the awk line below numbers them (a new run starts when time drops)
# into power_tagged.csv. Columns: 1 = run, 2 = time, 3 = photocurrent, 4 = V(vdd), 5 = I(vpwr0), 6 = -I(vpwr0), 7 = CA
# Only t0 to t1 of each run is plotted and averaged (the start-up reset before t0 is left out).
#
# Run:  gnuplot power.gp      (writes power.png and prints the averages)
if (!exists("out")) out = "power.png"
# names must follow the row order of the .data table in power.sp
names = "'Idle (20 pA)' 'Low light (from 1 fA, 3 dec ramp)' 'Bright Light (from 20 pA, 3 dec ramp)'"
nr = words(names)
t0 = 5      # ms, same window as the .measure lines in power.sp
t1 = 50
W = t1 - t0
F = "power_tagged.csv"
system("awk -F, 'NR==1 { print \"RUN,\" $0; next } /^[0-9]/ { if (!n || $1+0 < p) n++; p = $1+0; print n \",\" $0 }' power.csv > ".F)

# average power (uW) of run k: trapezoidal integral of Vdd * -I(vpwr0) from t0 to t1
avg(k) = real(system(sprintf("awk -F, -v k=%d -v a=%g -v b=%g 'NR>1 && $1==k && $2*1e3>=a && $2*1e3<=b { y=$4*$6; if (n++) { q+=(y+py)/2*($2-pt); T+=$2-pt } py=y; pt=$2 } END { print q/T*1e6 }' %s", k, t0, t1, F)))
# events in run k: rising edges of CA inside the window
events(k) = int(system(sprintf("awk -F, -v k=%d -v a=%g -v b=%g 'NR>1 && $1==k && $2*1e3>=a && $2*1e3<=b { h=($7>0.9); if (n++ && h && !ph) c++; ph=h } END { print c+0 }' %s", k, t0, t1, F)))

array P[nr]
array E[nr]
set print "-"
print "case\taverage power (uW)\tevents\tenergy per event (nJ)"
do for [k=1:nr] {
    P[k] = avg(k)
    E[k] = events(k)
    # energy per event: power above the idle run (run 1) times the window, shared among the events (uW * ms = nJ)
    per = E[k] > 0 ? sprintf("%.3f", (P[k] - P[1]) * W / E[k]) : "-"
    print sprintf("%s\t%.4f\t%d\t%s", word(names, k), P[k], E[k], per)
}
set print

set terminal pngcairo size 1500,760
set output out
set datafile separator ","

set style data lines
set grid
set xrange [0:nr*W]
unset key
set lmargin at screen 0.08
set rmargin at screen 0.97

# time axis: the runs are placed one after another, W ms each. Tics show the time within each run.
X(k) = (k-1)*W
x = "(($2*1e3 >= t0 && $2*1e3 <= t1) ? ($1-1)*W + $2*1e3 - t0 : 1/0)"
set xtics ("5" 0)
do for [k=1:nr] {
    do for [tt=10:40:10] { set xtics add (sprintf("%d", tt) X(k) + tt - t0) }
}
# dashed lines between the runs
do for [k=2:nr] { set arrow k from first X(k), graph 0 to first X(k), graph 1 nohead dt 2 lw 2 lc rgb "black" front }

set multiplot title "DVS Pixel Power: Idle, Low Light, Bright Light"

# ---- photocurrent ----
set tmargin at screen 0.895
set bmargin at screen 0.658
set title "Photocurrent (from light incident on the pixel)"
set ylabel "I_{Bph} (pA)"
set format x ""
set logscale y
set yrange [0.0005:50000]
# explicit tics, every other decade (1 fA to 20 nA)
set ytics (0.001, 0.1, 10, 1000)
do for [k=1:nr] { set label k word(names, k) at first X(k) + W/2.0, graph 0.9 center front }
plot F skip 1 using (@x):($3*1e12) lw 2 lc rgb "#8c564b"
unset label
set ytics autofreq

# ---- power, with the average of each run as a black line ----
set tmargin at screen 0.553
set bmargin at screen 0.105
set title "Power (log scale; black line and label: average over the run)"
set ylabel "Power (uW)"
set yrange [*:*]
set format y "%g"
set xlabel "Time within each run (ms)"
set format x "%h"
do for [k=1:nr] {
    set arrow (100+k) from first X(k), first P[k] to first X(k) + W, first P[k] nohead lw 3 lc rgb "black" front
    set label k sprintf("average %.4g uW, %d event(s)", P[k], E[k]) at first X(k) + W/2.0, graph 0.93 center front
}
plot F skip 1 using (@x):($4*$6*1e6) lw 2 lc rgb "#1f77b4"

unset multiplot
set output
