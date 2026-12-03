# Plots tb_vdiff_drift.csv from tb_vdiff_drift.sp: how Vdiff drifts at constant light, at each temperature, and what causes it.
# NOTE: device-current columns (and xob0 node a) were dropped from the netlist, so the column numbers in the list below are the originals and no longer match the csv.
# Columns: 1 = time, 2 = temperature/1000, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = VprAmp, 7 = Vmirr1, 8 = X (champ node a)
# Voltages are plotted in mV, except VON and VnOFF (V).
#
# vals must list the same temperatures as the .step line in tb_vdiff_drift.sp.
#
# Also prints a table of the fitted drift rates (mV/ms) over the window tw0 to tw1 (ms), where the node is only drifting:
#   dVdiff/dt, dVprAmp/dt, dVmirr1/dt, and the ratio dVdiff/dVprAmp (the change-amplifier gain seen by the drift).
# Choose the window by:  gnuplot -e "tw0=20; tw1=60" tb_vdiff_drift.gp
#
# Run:  gnuplot tb_vdiff_drift.gp
vals = "27 55 85"
if (!exists("tw0")) tw0 = 20
if (!exists("tw1")) tw1 = 95
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 100
if (!exists("out")) out = "tb_vdiff_drift.png"
F = 'tb_vdiff_drift.csv'

set datafile separator ","

# ---- drift rates by linear fit, table ----
print sprintf("Fitted drift over %g to %g ms (mV/ms):", tw0, tw1)
print "  T(C)    Vdiff     VprAmp    Vmirr1    Vdiff/VprAmp"
do for [k=1:words(vals)] {
    T = real(word(vals, k))
    stats F skip 1 using (abs($2*1e3-T)<1e-3 && $1*1e3>=tw0 && $1*1e3<=tw1 ? $1*1e3 : 1/0):(abs($2*1e3-T)<1e-3 && $1*1e3>=tw0 && $1*1e3<=tw1 ? $3*1e3 : 1/0) nooutput
    sd = STATS_slope
    stats F skip 1 using (abs($2*1e3-T)<1e-3 && $1*1e3>=tw0 && $1*1e3<=tw1 ? $1*1e3 : 1/0):(abs($2*1e3-T)<1e-3 && $1*1e3>=tw0 && $1*1e3<=tw1 ? $6*1e3 : 1/0) nooutput
    sa = STATS_slope
    stats F skip 1 using (abs($2*1e3-T)<1e-3 && $1*1e3>=tw0 && $1*1e3<=tw1 ? $1*1e3 : 1/0):(abs($2*1e3-T)<1e-3 && $1*1e3>=tw0 && $1*1e3<=tw1 ? $7*1e3 : 1/0) nooutput
    sm = STATS_slope
    print sprintf("  %-6s %8.4f %9.4f %9.4f %11.1f", word(vals, k), sd, sa, sm, (abs(sa) > 0 ? sd/sa : 0))
}

set terminal pngcairo size 1100,1500
set output out
set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.12
set rmargin at screen 0.82

# keep only the rows that belong to temperature k (column 2 holds temperature/1000)
sel(k, v) = (abs($2*1e3 - real(word(vals, k))) < 1e-3 ? v : 1/0)
lbl(k) = sprintf("%s C", word(vals, k))

set multiplot title "Vdiff drift at constant light (3 decades, 10 pA), no events, full pixel"

# ---- Vdiff ----
set tmargin at screen 0.940
set bmargin at screen 0.760
set title "Vdiff (change amplifier output)"
set ylabel "Vdiff (mV)"
set format y "%.0f"
set format x ""
unset xlabel
plot for [k=1:words(vals)] F skip 1 using ($1*1e3):(sel(k, $3*1e3)) lw 2 title lbl(k)

# ---- VON (solid) and VnOFF (dashed) ----
set tmargin at screen 0.720
set bmargin at screen 0.540
set title "VON (solid) and VnOFF (dashed): when the comparators trip"
set ylabel "Voltage (V)"
set format y "%.2f"
plot for [k=1:words(vals)] F skip 1 using ($1*1e3):(sel(k, $4)) lw 2 lc k title "VON, ".lbl(k), \
     for [k=1:words(vals)] F skip 1 using ($1*1e3):(sel(k, $5)) lw 2 dt 2 lc k title "VnOFF, ".lbl(k)

# ---- VprAmp ----
set tmargin at screen 0.500
set bmargin at screen 0.320
set title "VprAmp (preamp output)"
set ylabel "VprAmp (mV)"
set format y "%.1f"
plot for [k=1:words(vals)] F skip 1 using ($1*1e3):(sel(k, $6*1e3)) lw 2 title lbl(k)

# ---- Vmirr1 ----
set tmargin at screen 0.280
set bmargin at screen 0.100
set title "Vmirr1 (preamp mirror hold node)"
set ylabel "Vmirr1 (mV)"
set format x "%g"
set xlabel "Time (ms)"
plot for [k=1:words(vals)] F skip 1 using ($1*1e3):(sel(k, $7*1e3)) lw 2 title lbl(k)

unset multiplot
set output
