# Plots tb_leak_path_rc.csv from tb_leak_path_rc.sp: Vmirr1 and the leakage current leaving it, split by path, at each temperature.
# Columns: 1 = time, 2 = temperature/1000, 3 = Vmirr1, 4 = Vmirr0, 5 = is(X38), 6 = id(X38), 7 = ib(X38), 8 = ig(X38), 9 = ig(X6)
# xM7 = X38, xM4 = X6, xM8 = X29 in pixel_rc.spice. Column 6 is the switch terminal on Vmirr1.
#
# All currents are leaving Vmirr1 in fA (positive = discharging the node), averaged over time bins because the transient
# terminal currents have a noise floor of about 10 fA (much larger than the leakage):
#   droop (total)            = -Chold * dVmirr1/dt    (linear fit of Vmirr1 over the bin)
#   switch source junction   = -jf * ib(xM7)          (jf = 0.5 with the body at GND, 1 with the body tied to Vmirr0; see below)
#   switch channel + gate    = is(xM7) + jf * ib(xM7)
#   Mmirr (xM4) gate         = ig(xM4)
#   varactor (xM8) and rest  = droop - the three above (the varactor is a subcircuit with no terminal current of its own)
# implied_C = (junction + channel+gate + Mmirr gate) / -dVmirr1/dt: the total node capacitance if the varactor itself leaks nothing.
#   If it is well above Chold, the node has more capacitance than the varactor alone (Mmirr gate, switch parasitics) and the
#   'varactor + rest' remainder at Chold is not a real current.
# Chold is the varactor capacitance at about 0.35 V from Tests/caps/captester.csv (43 fF) plus the 1.66 fF of extracted
# parasitic capacitance on preamp_0.Vmirr1 in pixel_rc.spice. The varactor capacitance varies with voltage, so the droop total
# and the varactor remainder are only as good as that number.
#
# vals must list the same temperatures as the .step line in tb_leak_path_rc.sp.
#
# Run:  gnuplot tb_leak_path_rc.gp
# Change the averaging bins (ms) with:  gnuplot -e "tb0=10; bw=10" tb_leak_path_rc.gp
vals = "27"
Chold = 44.66e-15
# jf = fraction of ib(xM7) that is the leakage of the junction on Vmirr1: 0.5 with the switch body at GND (the drain and source
# junctions leak equally); 1 with the body tied to Vmirr0 (the drain junction then sits at zero bias, so all of ib is the source junction).
jf = 1
if (!exists("tb0")) tb0 = 10
if (!exists("bw")) bw = 10
tw0 = 20; tw1 = 95
tend = 100
nb = int((tend - tb0) / bw)
if (!exists("out")) out = "tb_leak_path_rc.png"
F = 'tb_leak_path_rc.csv'

set datafile separator ","

# calc computes the path averages over T, a <= t(ms) < z: sl, jn, ch, gt, tc (droop), vr (varactor remainder)
cnd = "abs($2*1e3-T)<1e-3 && $1*1e3>=a && $1*1e3<z"
calc = "stats F skip 1 using (".cnd." ? $1 : 1/0):(".cnd." ? $3 : 1/0) nooutput; sl = STATS_slope; stats F skip 1 using (".cnd." ? -$7*jf*1e15 : 1/0) nooutput; jn = STATS_mean; stats F skip 1 using (".cnd." ? ($6+$7*jf)*1e15 : 1/0) nooutput; ch = STATS_mean; stats F skip 1 using (".cnd." ? $9*1e15 : 1/0) nooutput; gt = STATS_mean; tc = -Chold*sl*1e15; vr = tc - jn - ch - gt; stats F skip 1 using (".cnd." ? $8*1e15 : 1/0) nooutput; g7 = STATS_mean; ci = (jn+ch+gt)/(-sl)"

# ---- table over the whole window ----
print sprintf("Average leakage out of Vmirr1 over %g to %g ms (fA, positive = discharging):", tw0, tw1)
print "  T(C)    droop   junction   channel+gate   Mmirr_gate   varactor+rest   xM7_gate   implied_C(fF)"
do for [k=1:words(vals)] {
    T = real(word(vals, k)); a = tw0; z = tw1
    eval calc
    print sprintf("  %-6s %7.3f %10.3f %14.3f %12.3f %15.3f %10.3f %14.1f", word(vals, k), tc, jn, ch, gt, vr, g7, ci)
}

# ---- per-bin averages into a data block: T, bin centre (ms), droop, junction, channel+gate, gate, varactor+rest ----
set print $BIN
do for [k=1:words(vals)] {
    T = real(word(vals, k))
    do for [b=1:nb] {
        a = tb0 + (b-1)*bw; z = a + bw
        eval calc
        print sprintf("%g %g %g %g %g %g %g", T, a + bw/2.0, tc, jn, ch, gt, vr)
    }
}
set print

set terminal pngcairo size 1200,1800
set output out
set style data lines
set grid
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.78
set datafile separator whitespace

set multiplot title "Leakage out of the mirror hold node Vmirr1 (pixel_rc, dark)"

# ---- Vmirr1 ----
set tmargin at screen 0.955
set bmargin at screen 0.795
set title "Vmirr1"
set ylabel "Vmirr1 (mV)"
set format x ""
unset xlabel
set datafile separator ","
plot for [k=1:words(vals)] F skip 1 using (abs($2*1e3-real(word(vals,k)))<1e-3 ? $1*1e3 : 1/0):($3*1e3) lw 2 title sprintf("%s C", word(vals, k))
set datafile separator whitespace

# ---- leakage by path, one panel per temperature ----
do for [k=1:words(vals)] {
    top = 0.745 - (k-1) * 0.245
    set tmargin at screen top
    set bmargin at screen top - 0.19
    set title sprintf("Leakage by path, T = %s C (averaged over %g ms bins)", word(vals, k), bw)
    set ylabel "Current leaving Vmirr1 (fA)"
    if (k == words(vals)) { set xlabel "Time (ms)"; set format x "%g" } else { unset xlabel; set format x "" }
    T = real(word(vals, k))
    plot $BIN using (abs($1-T)<1e-6 ? $2 : 1/0):3 lw 3 lc rgb "black"   title "droop (total)", \
         $BIN using (abs($1-T)<1e-6 ? $2 : 1/0):4 lw 2 lc rgb "#d62728" title "switch junction", \
         $BIN using (abs($1-T)<1e-6 ? $2 : 1/0):5 lw 2 lc rgb "#1f77b4" title "switch channel + gate", \
         $BIN using (abs($1-T)<1e-6 ? $2 : 1/0):6 lw 2 lc rgb "#2ca02c" title "Mmirr gate", \
         $BIN using (abs($1-T)<1e-6 ? $2 : 1/0):7 lw 2 lc rgb "#9467bd" title "varactor + rest"
}

unset multiplot
set output
