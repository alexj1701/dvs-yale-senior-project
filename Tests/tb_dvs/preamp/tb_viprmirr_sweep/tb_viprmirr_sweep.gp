# Plots tb_viprmirr_sweep.csv from tb_viprmirr_sweep.sp: one curve per VIprMirr step, light at 3 decades, ramping up 0.0074 decade from 10 to 12 ms.
# Columns: 1 = time, 2 = VIprMirr, 3 = Vpd, 4 = Vpr, 5 = VprAmp, 6 = Vdiff, 7 = VON, 8 = VnOFF, 9 = reset, 10 = id of xM6_Npass (negative: netlist drain is GND), plotted as -id,
#          11 = rstMirrAmp, 12 = nRstChAmp, 13 = RA, 14 = CA, 15 = Vmirr1, 16 = id of xM3_Npass (plotted as |id|), 17 = VprBuff
#
# vals must list the same VIprMirr values as the .step line in tb_viprmirr_sweep.sp.
#
# Full run:  gnuplot tb_viprmirr_sweep.gp
# Zoom:      gnuplot -e "t0=0; t1=5; out='tb_viprmirr_sweep_zoom.png'" tb_viprmirr_sweep.gp
vals = "0.3 .325 0.35 .4"
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 100
if (!exists("out")) out = "tb_viprmirr_sweep.png"

set terminal pngcairo size 1200,2500
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.1
set rmargin at screen 0.80

# keep only the rows that belong to step i (column 2 holds the step's VIprMirr value)
step(i, c) = (abs(column(2) - real(word(vals, i))) < 1e-4 ? column(c) : 1/0)
lbl(i) = sprintf("VIprMirr = %s V", word(vals, i))

# y range of the current panel that leaves out the spikes on events: the span of the steady-state (quartile) values of every
# step, for both curves, padded by 15 %. Quartiles are not moved by the short spikes.
ilo = 1e30; ihi = -1e30
do for [i=1:words(vals)] {
    stats 'tb_viprmirr_sweep.csv' skip 1 using (-step(i, 10)) nooutput
    ilo = (STATS_lo_quartile < ilo) ? STATS_lo_quartile : ilo
    ihi = (STATS_up_quartile > ihi) ? STATS_up_quartile : ihi
    stats 'tb_viprmirr_sweep.csv' skip 1 using (abs(step(i, 16))) nooutput
    ilo = (STATS_lo_quartile < ilo) ? STATS_lo_quartile : ilo
    ihi = (STATS_up_quartile > ihi) ? STATS_up_quartile : ihi
}
ipad = 0.15 * (ihi - ilo)

set multiplot title "VIprMirr sweep, light 3 decades (10 pA), +0.0074 decade ramp 10-12 ms, full pixel"

# ---- Vpr ----
set tmargin at screen 0.960
set bmargin at screen 0.881
set title "Vpr"
set ylabel "Vpr (V)"
set format x ""
unset xlabel
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 4)) lw 2 title lbl(i)

# ---- VprAmp ----
set tmargin at screen 0.841
set bmargin at screen 0.762
set title "VprAmp (solid) and OTA buffer output VprBuff (dashed)"
set ylabel "VprAmp (V)"
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 5)) lw 2 lc i title "VprAmp, ".lbl(i), \
     for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 17)) lw 2 dt 2 lc i title "VprBuff, ".lbl(i)

# ---- Vmirr1 ----
set tmargin at screen 0.722
set bmargin at screen 0.644
set title "Vmirr1 (preamp mirror gate node)"
set ylabel "Vmirr1 (V)"
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 15)) lw 2 title lbl(i)

# ---- IprMirr ----
set tmargin at screen 0.604
set bmargin at screen 0.525
set title "IprMirr (xM6_Npass, solid) and xM3_Npass current (dashed)"
set ylabel "Current (A)"
set format y "%.2e"
set yrange [ilo - ipad : ihi + ipad]
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(-step(i, 10)) lw 2 lc i title "IprMirr, ".lbl(i), \
     for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(abs(step(i, 16))) lw 2 dt 2 lc i title "xM3_Npass, ".lbl(i)
set format y "% h"
set autoscale y

# ---- Vdiff ----
set tmargin at screen 0.485
set bmargin at screen 0.406
set title "Vdiff"
set ylabel "Vdiff (V)"
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 6)) lw 2 title lbl(i)

# ---- VON (solid) and VnOFF (dashed) ----
set yrange [-0.1:1.95]
set tmargin at screen 0.366
set bmargin at screen 0.287
set title "VON (solid) and VnOFF (dashed)"
set ylabel "Voltage (V)"
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 7)) lw 2 lc i title "VON, ".lbl(i), \
     for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 8)) lw 2 dt 2 lc i title "VnOFF, ".lbl(i)

# ---- RA (solid) and CA (dashed) ----
set yrange [-0.1:1.95]
set tmargin at screen 0.248
set bmargin at screen 0.169
set title "RA (solid) and CA (dashed)"
set ylabel "Voltage (V)"
plot for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 13)) lw 2 lc i title "RA, ".lbl(i), \
     for [i=1:words(vals)] 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(i, 14)) lw 2 dt 2 lc rgb "#e377c2" title "CA, ".lbl(i)

# ---- reset ----
set yrange [-0.1:1.95]
set tmargin at screen 0.129
set bmargin at screen 0.050
set format x "%g"
set xlabel "Time (ms)"
set ylabel "Voltage (V)"
set title "reset, rstMirrAmp, nRstChAmp"
plot 'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(1, 9)) lw 2 lc rgb "red" title "reset", \
     'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(1, 11)) lw 2 lc rgb "#e377c2" title "rstMirrAmp", \
     'tb_viprmirr_sweep.csv' skip 1 using ($1*1e3):(step(1, 12)) lw 2 dt 2 lc rgb "#8c564b" title "nRstChAmp"

unset multiplot
set output
