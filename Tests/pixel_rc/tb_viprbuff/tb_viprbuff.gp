# Plots tb_viprbuff.csv from tb_viprbuff.sp: the DVS handshake triangle test repeated for each VIprBuff step
# (one curve per step), with the number of ON and OFF events and the VprAmp range per step.
# Columns of the csv: 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset,
#          9 = RR, 10 = CRON, 11 = CROFF, 12 = RA, 13 = CA,
#          14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp, 18 = Vmirr1
# The csv has no column for the stepped value, but time restarts at 0 for each step, so the steps are numbered here by
# detecting those restarts. The step order is the order of the .STEP list in tb_viprbuff.sp.
#
# vals must list the same VIprBuff values as the .STEP line in tb_viprbuff.sp.
#
# Full run:  gnuplot tb_viprbuff.gp
# Zoom:      gnuplot -e "t0=100; t1=200; out='tb_viprbuff_zoom.png'" tb_viprbuff.gp
vals = "0.05 0.07 0.1 0.15 0.2 0.3 0.4"
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 200
if (!exists("out")) out = "tb_viprbuff.png"

csv = 'tb_viprbuff.csv'

# ---- helper files: the csv with a step number added as column 1, and per-step event counts ----
# tb_viprbuff_steps.csv columns: 1 = step, 2 = time, 3 = tri, 4 = Vpd, 5 = Vpr, 6 = Vdiff, 7 = VON, 8 = VnOFF, 9 = reset,
#          10 = RR, 11 = CRON, 12 = CROFF, 13 = RA, 14 = CA, 15 = VprAmp, 16 = VprBuff, 17 = rstMirrAmp, 18 = nRstChAmp, 19 = Vmirr1
system("awk -F, 'NR==1 { next } { if (NR > 2 && $1+0 < tp) s++; tp = $1+0; print s+0\",\"$0 }' " . csv . " > tb_viprbuff_steps.csv")
# tb_viprbuff_counts.csv columns: 1 = step, 2 = ON events, 3 = OFF events, 4 = min VprAmp, 5 = max VprAmp (after 20 ms)
# an ON (OFF) event is one falling edge of CRON (CROFF) through 0.9 V
system("awk -F, '{ s = $1+0; if (!(s in seen)) { seen[s] = 1; ord[++n] = s; pon[s] = 1.8; poff[s] = 1.8; amin[s] = 9; amax[s] = -9 } if (pon[s] > 0.9 && $11 <= 0.9) on[s]++; if (poff[s] > 0.9 && $12 <= 0.9) off[s]++; pon[s] = $11; poff[s] = $12; if ($2*1e3 > 20) { if ($15 < amin[s]) amin[s] = $15; if ($15 > amax[s]) amax[s] = $15 } } END { for (i = 1; i <= n; i++) { s = ord[i]; print s \",\" on[s]+0 \",\" off[s]+0 \",\" amin[s] \",\" amax[s] } }' tb_viprbuff_steps.csv > tb_viprbuff_counts.csv")
ns = real(system("awk 'END { print NR }' tb_viprbuff_counts.csv"))
if (ns > words(vals)) ns = words(vals)
print sprintf("%d steps found in %s", ns, csv)

# rows of step i only
s(i, c) = ($1 == i-1) ? column(c) : NaN
lbl(i) = sprintf("VIprBuff = %s V", word(vals, i))
bias(k) = real(word(vals, int(k) + 1))

set terminal pngcairo size 1200,2300
set output out
set datafile separator ","

set style data lines
set grid
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.80
set xrange [t0:t1]

# panel k (1..6): top and bottom margins
ptop(k) = 0.955 - (k-1)*0.1555
pbot(k) = ptop(k) - 0.115

set multiplot title "DVS pixel: VIprBuff sweep, triangle light with handshake, full pixel"

# ---- 1: light level ----
set tmargin at screen ptop(1)
set bmargin at screen pbot(1)
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
unset xlabel
plot 'tb_viprbuff_steps.csv' using ($2*1e3):(s(1, 3)) lw 2 lc rgb "#8c564b" title "tri"

# ---- 2: VprAmp ----
set tmargin at screen ptop(2)
set bmargin at screen pbot(2)
set title "Preamp output (VprAmp)"
set ylabel "VprAmp (V)"
set yrange [0:1.8]
plot for [i=1:ns] 'tb_viprbuff_steps.csv' using ($2*1e3):(s(i, 15)) lw 2 title lbl(i)

# ---- 3: VprBuff ----
set tmargin at screen ptop(3)
set bmargin at screen pbot(3)
set title "OTA buffer output (VprBuff)"
set ylabel "VprBuff (V)"
set yrange [0:1.8]
plot for [i=1:ns] 'tb_viprbuff_steps.csv' using ($2*1e3):(s(i, 16)) lw 2 title lbl(i)

# ---- 4: Vdiff ----
set tmargin at screen ptop(4)
set bmargin at screen pbot(4)
set title "Vdiff"
set ylabel "Vdiff (V)"
set autoscale y
plot for [i=1:ns] 'tb_viprbuff_steps.csv' using ($2*1e3):(s(i, 6)) lw 2 title lbl(i)

# ---- 5: ON and OFF events per step ----
# panels 5 and 6 plot against VIprBuff (log axis spanning the swept values)
set xrange [real(word(vals, 1))/1.3 : real(word(vals, words(vals)))*1.3]
set tmargin at screen ptop(5)
set bmargin at screen pbot(5)
set title "Events per run (falling edges of CRON and CROFF)"
set ylabel "events"
unset xlabel
set format x "%g"
set logscale x
set autoscale y
set yrange [0:*]
plot 'tb_viprbuff_counts.csv' using (bias($1)):2 with linespoints lw 2 pt 7 lc rgb "#9467bd" title "ON events (CRON)", \
     'tb_viprbuff_counts.csv' using (bias($1)):3 with linespoints lw 2 pt 7 dt 2 lc rgb "#17becf" title "OFF events (CROFF)"

# ---- 6: VprAmp range per step ----
set tmargin at screen ptop(6)
set bmargin at screen pbot(6)
set title "VprAmp range per run (after 20 ms)"
set ylabel "VprAmp (V)"
set xlabel "VIprBuff (V)"
set yrange [0:1.8]
plot 'tb_viprbuff_counts.csv' using (bias($1)):4 with linespoints lw 2 pt 7 lc rgb "#e377c2" title "min VprAmp", \
     'tb_viprbuff_counts.csv' using (bias($1)):5 with linespoints lw 2 pt 7 dt 2 lc rgb "#e377c2" title "max VprAmp"

unset multiplot
set output
