# Plots tb_dvs_handshake_small.csv from tb_dvs_handshake_small.sp: DVS pixel, small fast steps with the AER handshake.
# Columns: 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset,
#          9 = RR, 10 = CRON, 11 = CROFF, 12 = RA, 13 = CA,
#          14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp, 18 = Vmirr1
#
# Full run:       gnuplot tb_dvs_handshake_small.gp
# Zoom on events: gnuplot -e "t0=5.99; t1=6.15 (edit to any event); out='tb_dvs_handshake_small_zoom.png'"  tb_dvs_handshake_small.gp
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 660
if (!exists("out")) out = "tb_dvs_handshake_small.png"

set terminal pngcairo size 1200,1762
set output out
set datafile separator ","

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.80

set multiplot title "Full Pixel with RC: Small Fast Steps with Handshake over 6.3 Decades of Light"

# ---- light level ----
set tmargin at screen 0.953
set bmargin at screen 0.842
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
unset xlabel
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):2 lw 2 lc rgb "#8c564b" title "tri"

# ---- Vpr (left) and Vpd (right) ----
set tmargin at screen 0.795
set bmargin at screen 0.683
set title "Vpr (left) and Vpd (right)"
set ylabel "Vpr (V)"
set y2label "Vpd (V)"
set ytics nomirror
set y2tics
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):4 axes x1y1 lw 2 lc rgb "#1f77b4" title "Vpr", \
     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):3 axes x1y2 lw 2 lc rgb "#ff7f0e" title "Vpd"
unset y2label
unset y2tics
set ytics mirror

# ---- VprAmp and VprBuff ----
set tmargin at screen 0.637
set bmargin at screen 0.525
set title "Preamp output (VprAmp) and OTA buffer output (VprBuff)"
set ylabel "Voltage (V)"
# y range fitted to the min and max of both traces over the plotted time window, with 5% padding
stats 'tb_dvs_handshake_small.csv' skip 1 using (($1*1e3>=t0 && $1*1e3<=t1) ? $14 : 1/0) nooutput
amp_lo = STATS_min; amp_hi = STATS_max
stats 'tb_dvs_handshake_small.csv' skip 1 using (($1*1e3>=t0 && $1*1e3<=t1) ? $15 : 1/0) nooutput
amp_lo = (STATS_min < amp_lo) ? STATS_min : amp_lo
amp_hi = (STATS_max > amp_hi) ? STATS_max : amp_hi
amp_pad = 0.05 * (amp_hi - amp_lo)
set yrange [amp_lo - amp_pad : amp_hi + amp_pad]
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):14 lw 2 lc rgb "#e377c2" title "VprAmp", \
     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):15 lw 2 lc rgb "#bcbd22" title "VprBuff"
set autoscale y
#     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):18 lw 2 dt 2 lc rgb "#d62728" title "Vmirr1"

# ---- Vdiff ----
set tmargin at screen 0.478
set bmargin at screen 0.367
set title "Vdiff"
set ylabel "Vdiff (V)"
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):5 lw 2 lc rgb "#2ca02c" title "Vdiff"

# ---- comparator outputs ----
set yrange [-0.1:1.95]
# half-height panels from here down: three y tics are enough
set ytics 0,0.9,1.8
set tmargin at screen 0.320
set bmargin at screen 0.264
set title "VON and VnOFF"
set ylabel "Voltage (V)"
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):6 lw 2 lc rgb "#9467bd" title "VON", \
     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):7 lw 2 dt 2 lc rgb "#17becf" title "VnOFF"

# ---- handshake ----
set tmargin at screen 0.217
set bmargin at screen 0.161
set title "RA and CA"
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):12 lw 2 lc rgb "#7f7f7f" title "RA", \
     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):13 lw 2 lc rgb "#8c564b" title "CA"

# ---- reset and request outputs ----
set tmargin at screen 0.115
set bmargin at screen 0.058
# set title "reset, rstMirrAmp, nRstChAmp, RR, CRON, CROFF"
set title "reset, rstMirrAmp, nRstChAmp"
set xlabel "Time (ms)"
set format x "%g"
plot 'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):8  lw 3 lc rgb "red"     title "reset", \
     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):16 lw 2 lc rgb "#e377c2" title "rstMirrAmp", \
     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):17 lw 2 dt 2 lc rgb "#8c564b" title "nRstChAmp"
     #, \
#     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):9  lw 2 lc rgb "#1f77b4" title "RR", \
#     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):10 lw 2 lc rgb "#2ca02c" title "CRON", \
#     'tb_dvs_handshake_small.csv' skip 1 using ($1*1e3):11 lw 2 lc rgb "#ff7f0e" title "CROFF"

unset multiplot
set output
