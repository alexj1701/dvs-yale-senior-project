# Plots tb_ota_ac.csv from tb_ota_ac.sp: Bode plot of the OTA buffer inside the RC-extracted pixel for each VIprBuff step,
# and the -3 dB corner (f_cut) against VIprBuff.
# Columns: 1 = frequency, 2 = VIprBuff (Re v(swn)), 3 = Im (unused), 4 = |VprBuff|, 5 = phase of VprBuff (deg),
#          6 = |VprAmp|, 7 = phase of VprAmp (deg)
# The OTA response is H = V(VprBuff) / V(VprAmp): gain = 20*log10($4/$6), phase = $5 - $7.
# f_cut is the frequency where the gain falls 3 dB below its low-frequency value (first row of each step), interpolated
# on a log-frequency axis from the csv.
#
# vals must list the same VIprBuff values as the .step line in tb_ota_ac.sp.
vals = "0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4"
if (!exists("out")) out = "tb_ota_ac.png"

set terminal pngcairo size 1200,1500
set output out
set datafile separator ","

set style data lines
set grid
set key outside right nobox spacing 1.3
set lmargin at screen 0.1
set rmargin at screen 0.80

# keep only the rows that belong to step i (column 2 holds the step's VIprBuff value)
sel(i) = (abs($2 - real(word(vals, i))) < 1e-4)
lbl(i) = sprintf("VIprBuff = %s V", word(vals, i))
gain(i) = sel(i) ? 20*log10($4/$6) : 1/0
# phase difference wrapped to +-180 deg (VprBuff and VprAmp phases are each wrapped on their own)
wrap(x) = x - 360*floor((x + 180)/360)
phase(i) = sel(i) ? wrap($5 - $7) : 1/0

# f_cut of step i: awk walks the rows of that step, remembers the first (low-frequency) gain, and interpolates the -3 dB crossing
# (empty when the gain never falls 3 dB below its low-frequency value within the sweep)
fcs(i) = system(sprintf("awk -F, -v v=%s 'NR>1 && ($2-v)<1e-4 && (v-$2)<1e-4 { g=20*log($4/$6)/log(10); f=$1; if (!n) { g0=g; n=1 } else if (!done && g < g0-3) { lf1=log(pf)/log(10); lf2=log(f)/log(10); x=lf1+(pg-(g0-3))/(pg-g)*(lf2-lf1); print 10^x; done=1 } pf=f; pg=g }' tb_ota_ac.csv", word(vals, i)))
fcut(i) = strlen(fcs(i)) > 0 ? real(fcs(i)) : NaN

set multiplot title "OTA buffer in the RC-extracted pixel: AC response vs VIprBuff"

# ---- gain ----
set tmargin at screen 0.94
set bmargin at screen 0.70
set title "Gain (dB)"
set ylabel "|VprBuff / VprAmp| (dB)"
set logscale x
set format x ""
set yrange [-40:5]
plot for [i=1:words(vals)] 'tb_ota_ac.csv' skip 1 using 1:(gain(i)) lw 2 title lbl(i), \
     -3 with lines dt 2 lc rgb "black" title "-3 dB"

# ---- phase ----
set tmargin at screen 0.64
set bmargin at screen 0.40
set title "Phase (deg)"
set ylabel "phase (deg)"
set yrange [-180:180]
set format x "10^{%L}"
set xlabel "Frequency (Hz)"
plot for [i=1:words(vals)] 'tb_ota_ac.csv' skip 1 using 1:(phase(i)) lw 2 title lbl(i)

# ---- f_cut vs VIprBuff ----
set print $FC
do for [i=1:words(vals)] { print sprintf("%s,%e", word(vals, i), fcut(i)) }
unset print
print "VIprBuff (V), f_cut (Hz):"
print $FC

# minimum f_cut over the sweep (steps with no -3 dB crossing in the sweep are NaN and skipped)
stats $FC using 2 nooutput
fmin = STATS_min
vmin = word(vals, STATS_index_min + 1)
print sprintf("Minimum f_cut = %.4g Hz at VIprBuff = %s V", fmin, vmin)
set label 1 sprintf("min f_{cut} = %.3g Hz at VIprBuff = %s V", fmin, vmin) at graph 0.03, graph 0.92 front

set tmargin at screen 0.30
set bmargin at screen 0.06
set title "OTA buffer f_{cut} (-3 dB) vs VIprBuff (dashed: sciDVS lowest f_{cut}, 3.5 Hz)"
set ylabel "f_{cut} (Hz)"
set xlabel "VIprBuff (V)"
unset logscale x
# room on both sides so the end-point value labels are not clipped
set xrange [-0.05:0.42]
set xtics 0,0.05,0.4
# reset the y range left over from the phase panel (it cut off the high-bias points)
set yrange [*:*]
set logscale y
set format y "10^{%L}"
set format x "%g"
# value of f_cut written next to each point (above-left, clear of the rising line)
hz(f) = f >= 1000 ? sprintf("%.3g kHz", f/1000) : sprintf("%.3g Hz", f)
plot $FC using 1:2 with linespoints lw 2 pt 7 title "f_{cut} (AC)", \
     $FC using 1:2:(hz($2)) with labels right offset -0.7,0.6 notitle, \
     3.5 with lines dt 2 lc rgb "red" title "3.5 Hz"

unset multiplot
set output
