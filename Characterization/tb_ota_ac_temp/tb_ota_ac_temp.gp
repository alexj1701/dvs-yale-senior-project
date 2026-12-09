# Plots the temperature sweep from tb_ota_ac_temp.sp: the OTA buffer's -3 dB corner (f_cut) against VIprBuff, one curve per
# temperature, with a table of the values.
# tag_steps.awk first writes tb_ota_ac_temp_tagged.csv:
# Columns: 1 = frequency, 2 = temperature (C), 3 = VIprBuff, 4 = |VprBuff|, 5 = phase of VprBuff (deg),
#          6 = |VprAmp|, 7 = phase of VprAmp (deg)
# The OTA response is H = V(VprBuff) / V(VprAmp). f_cut is the frequency where its gain falls 3 dB below its low-frequency
# value, interpolated on a log-frequency axis.
#
# temps and vals must list the same values as the two .step lines in tb_ota_ac_temp.sp.
temps = "27 55 85"
vals = "0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4"
if (!exists("out")) out = "tb_ota_ac_temp.png"
F = "tb_ota_ac_temp_tagged.csv"
system("awk -f tag_steps.awk tb_ota_ac_temp.sp.res tb_ota_ac_temp.csv > ".F)

set terminal pngcairo size 1500,700
set output out
set datafile separator ","
set style data lines
set grid

# f_cut of temperature t, bias step i (empty when the gain never falls 3 dB within the sweep)
fcs(t, i) = system(sprintf("awk -F, -v T=%s -v v=%s 'NR>1 && ($2-T)<1e-3 && (T-$2)<1e-3 && ($3-v)<1e-4 && (v-$3)<1e-4 { g=20*log($4/$6)/log(10); f=$1; if (!n) { g0=g; n=1 } else if (!done && g < g0-3) { lf1=log(pf)/log(10); lf2=log(f)/log(10); x=lf1+(pg-(g0-3))/(pg-g)*(lf2-lf1); print 10^x; done=1 } pf=f; pg=g }' %s", word(temps, t), word(vals, i), F))
fcut(t, i) = strlen(fcs(t, i)) > 0 ? real(fcs(t, i)) : NaN
hz(f) = f != f ? "-" : (f >= 1000 ? sprintf("%.3g kHz", f/1000) : sprintf("%.3g Hz", f))

# ---- f_cut vs VIprBuff, one curve per temperature ----
set print $FC
do for [i=1:words(vals)] {
    row = word(vals, i)
    do for [t=1:words(temps)] { row = row . sprintf(",%e", fcut(t, i)) }
    print row
}
unset print

# the same table as on the plot, to stdout, tab-separated so it pastes into a spreadsheet as columns of numbers (all in Hz).
# (gnuplot's print goes to stderr unless redirected with "-")
set print "-"
row = "VIprBuff (V)"
do for [t=1:words(temps)] { row = row . "\t" . sprintf("fcut %s C (Hz)", word(temps, t)) }
# ratio columns: how many times bigger f_cut is than at the first (coldest) temperature (55 / 27, 85 / 27)
do for [t=2:words(temps)] { row = row . "\t" . sprintf("%s C / %s C (x)", word(temps, t), word(temps, 1)) }
print row
do for [i=1:words(vals)] {
    row = word(vals, i)
    do for [t=1:words(temps)] {
        f = fcut(t, i)
        row = row . "\t" . (f != f ? "-" : sprintf("%.3f", f))
    }
    do for [t=2:words(temps)] {
        r = fcut(t, i) / fcut(1, i)
        row = row . "\t" . (r != r ? "-" : sprintf("%.2f", r))
    }
    print row
}
set print

# table of the values to the right of the panel
#set label 100 "VIprBuff" at screen 0.74, screen 0.85 left
#do for [t=1:words(temps)] {
#    set label (100+t) sprintf("%s C", word(temps, t)) at screen 0.80 + (t-1)*0.065, screen 0.85 left
#}
#do for [i=1:words(vals)] {
#    y = 0.85 - i * 0.045
#    set label (200+i) sprintf("%s V", word(vals, i)) at screen 0.74, screen y left
#    do for [t=1:words(temps)] {
#        set label (300+10*i+t) hz(fcut(t, i)) at screen 0.80 + (t-1)*0.065, screen y left
#    }
#}

set lmargin at screen 0.06
set rmargin at screen 0.92
set tmargin at screen 0.92
set bmargin at screen 0.10
set title "OTA buffer f_{cut} (-3 dB) vs VIprBuff and temperature (dashed: sciDVS lowest f_{cut}, 3.5 Hz)"
set ylabel "f_{cut} (Hz)"
set xlabel "VIprBuff (V)"
set xrange [-0.01:0.41]
set xtics 0,0.05,0.4
set yrange [*:*]
set logscale y
set format y "10^{%L}"
set format x "%g"
set key inside left top nobox
plot for [t=1:words(temps)] $FC using 1:(column(t+1)) with linespoints lw 2 pt 7 title sprintf("%s C", word(temps, t)), \
     3.5 with lines dt 2 lc rgb "red" title "3.5 Hz"

set output
