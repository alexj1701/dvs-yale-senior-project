# Plots tb_photodiode_cap.csv from tb_photodiode_cap.sp: photodiode capacitance versus reverse bias, against the 50 fF used in photoreceptor.act.
# Columns: 1 = FREQ, 2 = vbias, 3 = II/(2 pi f) in farads (negative in Xyce's convention, so the magnitude is plotted)
#
# Run:  gnuplot tb_photodiode_cap.gp      (writes tb_photodiode_cap.png and prints the value at Vpd = 0.7 V)
# Change the compared bias or cap with:  gnuplot -e "Vpd0=0.69; Cact=50" tb_photodiode_cap.gp
if (!exists("Vpd0")) Vpd0 = 0.7
if (!exists("Cact")) Cact = 50
if (!exists("out")) out = "tb_photodiode_cap.png"
F = 'tb_photodiode_cap.csv'

set datafile separator ","

# value at the bias of interest (nearest sweep point)
stats F skip 1 using (abs($2-Vpd0)<0.051 ? abs($3)*1e15 : 1/0) nooutput
cpd = STATS_mean
print sprintf("Photodiode capacitance near Vpd = %.2f V: %.1f fF (the cap<50> in photoreceptor.act is %g fF, ratio %.2f)", Vpd0, cpd, Cact, cpd/Cact)

set terminal pngcairo size 900,650
set output out
set style data linespoints
set grid
set key top right box
set title "Photodiode capacitance vs reverse bias"
set xlabel "Reverse bias Vpd (V)"
set ylabel "Capacitance (fF)"
set xrange [0:1.8]
set yrange [0:*]

set arrow 1 from Vpd0, graph 0 to Vpd0, graph 1 nohead dt 2 lc rgb "gray40"
set label 1 sprintf("Vpd = %.2f V", Vpd0) at Vpd0+0.03, graph 0.05 textcolor rgb "gray30"

plot F skip 1 using 2:(abs($3)*1e15) lw 2 pt 7 lc rgb "#1f77b4" title "photodiode (extracted wrapper)", \
     Cact lw 2 dt 2 lc rgb "#d62728" title sprintf("%g fF (cap<50> in photoreceptor.act)", Cact)

set output
