# Plots tb_ota_ac.csv from tb_ota_ac.sp: Bode plot of the OTA buffer for each VIprBuff step, and the -3 dB corner (f_cut)
# against VIprBuff.
# Columns: 1 = frequency, 2 = VIprBuff (Re v(swn)), 3 = Im (unused), 4 = gain (dB), 5 = phase (deg), 6 = magnitude
# f_cut comes from Xyce's .measure: tb_ota_ac.sp.ma0 ... one file per step, in the same order as vals.
#
# vals must list the same VIprBuff values as the .step line in tb_ota_ac.sp.
vals = "0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4"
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
step(i, c) = (abs(column(2) - real(word(vals, i))) < 1e-4 ? column(c) : 1/0)
lbl(i) = sprintf("VIprBuff = %s V", word(vals, i))

# f_cut of step i: last field of the one-line measure file tb_ota_ac.sp.ma<i-1> ("FCUT = 2.3e+00")
fcut(i) = real(system(sprintf("awk '{print $3}' tb_ota_ac.sp.ma%d", i - 1)))

set multiplot title "OTA buffer: AC response vs VIprBuff (unity-gain follower, C_L = 200 fF)"

# ---- gain ----
set tmargin at screen 0.94
set bmargin at screen 0.70
set title "Gain (dB)"
set ylabel "|out / in| (dB)"
set logscale x
set format x ""
set yrange [-40:5]
plot for [i=1:words(vals)] 'tb_ota_ac.csv' skip 1 using 1:(step(i, 4)) lw 2 title lbl(i), \
     -3 with lines dt 2 lc rgb "black" title "-3 dB"

# ---- phase ----
set tmargin at screen 0.64
set bmargin at screen 0.40
set title "Phase (deg)"
set ylabel "phase (deg)"
set yrange [*:*]
set format x "10^{%L}"
set xlabel "Frequency (Hz)"
plot for [i=1:words(vals)] 'tb_ota_ac.csv' skip 1 using 1:(step(i, 5)) lw 2 title lbl(i)

# ---- f_cut vs VIprBuff ----
set print $FC
do for [i=1:words(vals)] { print sprintf("%s,%e", word(vals, i), fcut(i)) }
unset print

set tmargin at screen 0.30
set bmargin at screen 0.06
set title "OTA buffer f_{cut} (-3 dB) vs VIprBuff (dashed: sciDVS lowest f_{cut}, 3.5 Hz)"
set ylabel "f_{cut} (Hz)"
set xlabel "VIprBuff (V)"
unset logscale x
set xrange [*:*]
set logscale y
set format y "10^{%L}"
set format x "%g"
plot $FC using 1:2 with linespoints lw 2 pt 7 title "f_{cut} (AC)", \
     3.5 with lines dt 2 lc rgb "red" title "3.5 Hz"

unset multiplot
set output
