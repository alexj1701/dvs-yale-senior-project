# Plots off_events.csv from tb_off_events.sp: OFF events as the offset between VIoff and VIdiff is stepped (one curve per step).
# Columns of the csv: 1 = time, 2 = tri, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = nRstChAmp, 7 = RR, 8 = VIon, 9 = VIoff, 10 = VIdiff
# The csv has no column for the stepped value, but time restarts at 0 for each step, so the steps are numbered here by detecting those
# restarts, and each step's offset is read from the data (VIdiff - VIoff).
#
# An event is a falling edge of nRstChAmp through 0.9 V after the ramp starts (t > 10 ms); edges less than 0.3 ms after the previous event are
# the same reset and are not counted again. Two NCT values are plotted for each offset:
#   first event:  the light change d (decades) since the start of the ramp. With the thresholds centred on the settled idle Vdiff this is the
#                 NCT threshold; it would include Vdiff drift if the thresholds sat close to the idle level.
#   second event: the light change d between the first and second events. It includes the light change during the ~1.8 ms the pixel
#                 needs to recover after the first event, so it is larger than the threshold (it is a throughput effect).
# NCT in percent: light decreasing (OFF): 100*(1 - 10^-d)
#
# Full run:  gnuplot tb_off_events.gp
# Zoom:      gnuplot -e "t0=10; t1=22; out='off_events_zoom.png'" tb_off_events.gp
if (!exists("t0")) t0 = 0
if (!exists("t1")) t1 = 22
if (!exists("out")) out = "off_events.png"

csv = 'off_events.csv'

# ---- helper files ----
# off_events_steps.csv: the csv with a step number added as column 1
# columns: 1 = step, 2 = time, 3 = tri, 4 = Vdiff, 5 = VON, 6 = VnOFF, 7 = nRstChAmp, 8 = RR, 9 = VIon, 10 = VIoff, 11 = VIdiff
system("awk -F, 'NR==1 { next } { if (NR > 2 && $1+0 < tp) s++; tp = $1+0; print s+0\",\"$0 }' " . csv . " > off_events_steps.csv")
# off_events_summary.csv columns: 1 = step, 2 = offset (V), 3 = first event time (ms, -1 if none), 4 = light change d at the first event since the
# ramp start (decades, -1 if none), 5 = second event time (ms, -1 if none), 6 = light change d between the first and second events (decades, -1 if none)
system("awk -F, '{ s = $1+0; if (!(s in seen)) { seen[s] = 1; ord[++n] = s; off[s] = $11 - $10; pn[s] = 1.8 } if ($2*1e3 > 10 && pn[s] > 0.9 && $7 <= 0.9 && $2*1e3 - lt[s] > 0.3) { cnt[s]++; lt[s] = $2*1e3; if (cnt[s] == 1) { t1[s] = $2*1e3; tr1[s] = $3 } if (cnt[s] == 2) { t2[s] = $2*1e3; tr2[s] = $3 } } pn[s] = $7 } END { for (i = 1; i <= n; i++) { s = ord[i]; printf \"%d,%g,\", s, off[s]; if (cnt[s] >= 1) printf \"%g,%g,\", t1[s], 3 - tr1[s]; else printf \"-1,-1,\"; if (cnt[s] >= 2) printf \"%g,%g\\n\", t2[s], tr1[s] - tr2[s]; else printf \"-1,-1\\n\" } }' off_events_steps.csv > off_events_summary.csv")
ns = real(system("awk 'END { print NR }' off_events_summary.csv"))
print sprintf("%d steps found in %s", ns, csv)
print "step, offset (V), first event (ms), d at first event (decades), second event (ms), d between events (decades):"
print system("cat off_events_summary.csv")

# rows of step i only
s(i, c) = ($1 == i-1) ? column(c) : NaN
off(i) = real(system(sprintf("awk -F, '$1 == %d { print $2 }' off_events_summary.csv", i-1)))
lbl(i) = sprintf("VIdiff - VIoff = %.2f V", off(i))

# NCT (%) from the light change d in decades
nct(d) = 100.0*(1 - 10**(-d))

set terminal pngcairo size 1200,1800
set output out
set datafile separator ","

set style data lines
set grid
set key outside right nobox spacing 1.3
set lmargin at screen 0.09
set rmargin at screen 0.78

ptop(k) = 0.955 - (k-1)*0.185
pbot(k) = ptop(k) - 0.135

set multiplot title "OFF events: VIoff offset from VIdiff, light ramping down"

# ---- 1: light level ----
set xrange [t0:t1]
set tmargin at screen ptop(1)
set bmargin at screen pbot(1)
set title "Light level (tri, decades above 10 fA)"
set ylabel "tri (decades)"
set format x ""
unset xlabel
plot 'off_events_steps.csv' using ($2*1e3):(s(1, 3)) lw 2 lc rgb "#8c564b" title "tri"

# ---- 2: Vdiff ----
set tmargin at screen ptop(2)
set bmargin at screen pbot(2)
set title "Vdiff"
set ylabel "Vdiff (V)"
plot for [i=1:ns] 'off_events_steps.csv' using ($2*1e3):(s(i, 4)) lw 2 title lbl(i)

# ---- 3: comparator output ----
set tmargin at screen ptop(3)
set bmargin at screen pbot(3)
set title "VnOFF"
set ylabel "Voltage (V)"
set yrange [-0.1:1.95]
plot for [i=1:ns] 'off_events_steps.csv' using ($2*1e3):(s(i, 6)) lw 2 title lbl(i)

# ---- 4: reset pulses ----
set tmargin at screen ptop(4)
set bmargin at screen pbot(4)
set title "nRstChAmp (low = reset after an event)"
set ylabel "Voltage (V)"
set yrange [-0.1:1.95]
set xlabel "Time (ms)"
set format x "%g"
plot for [i=1:ns] 'off_events_steps.csv' using ($2*1e3):(s(i, 7)) lw 2 title lbl(i)

# ---- 5: NCT at the first two events vs offset ----
unset xrange
set tmargin at screen ptop(5)
set bmargin at screen pbot(5)
set title "NCT (% contrast) at the first two events vs offset"
set xlabel "VIdiff - VIoff (V)"
set ylabel "NCT (%)  = 100*(1 - 10^{{-d}})"
set autoscale y
set yrange [0:*]
set key top left nobox
plot 'off_events_summary.csv' using 2:($4 >= 0 ? nct($4) : NaN) with linespoints lw 2 pt 7 lc rgb "#1f77b4" title "first event (since ramp start)", \
     'off_events_summary.csv' using 2:($6 >= 0 ? nct($6) : NaN) with linespoints lw 2 pt 5 lc rgb "#d62728" title "second event (since first event, includes recovery time)"

unset multiplot
set output
