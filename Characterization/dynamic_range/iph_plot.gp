# Plots the photocurrent DC sweep: front-end node voltages and their slope per decade.
# Run after Xyce tb_iph_set_point_dc.sp and python3 dr.py:   gnuplot iph_plot.gp     (writes iph_plot.png)
# iph.csv: 1 = log10(Iph), 2 = Vpr, 3 = VprAmp, 4 = VprBuff, 5 = Vpd
# dr_slopes.csv: 1 = log10(Iph), 2..4 = slope of Vpr, VprAmp, VprBuff in mV per decade
set terminal pngcairo size 1000,1300
set output "iph_plot.png"
set datafile separator ","

set grid
set logscale x
set format x "10^{%L}"
set autoscale xfix
set lmargin at screen 0.11
set rmargin at screen 0.95
set key top left nobox
set arrow 1 from 20e-12, graph 0 to 20e-12, graph 1 nohead dt 3 lc rgb "#555555"

set multiplot title "Photocurrent DC sweep (dotted line: 20 pA, the NCT test level)" noenhanced

# ---- tri: the light level in decades above 10 fA (log10(Iph) + 14, as in the Idark = 1e-14 tests) ----
set tmargin at screen 0.93
set bmargin at screen 0.76
set title "tri (decades above 10 fA)" noenhanced
set ylabel "decades"
plot 'iph.csv' skip 1 using (10**$1):($1 + 14) with lines lw 2 lc rgb "black" title "tri"

set tmargin at screen 0.71
set bmargin at screen 0.41
set title "Node voltages" noenhanced
set ylabel "V"
plot 'iph.csv' skip 1 using (10**$1):2 with lines lw 2 title "Vpr", \
     'iph.csv' skip 1 using (10**$1):3 with lines lw 2 title "VprAmp", \
     'iph.csv' skip 1 using (10**$1):4 with lines lw 2 title "VprBuff", \
     'iph.csv' skip 1 using (10**$1):5 with lines lw 2 title "Vpd"

set tmargin at screen 0.36
set bmargin at screen 0.06
set title "Slope" noenhanced
set xlabel "Photocurrent (A)"
set ylabel "mV per decade"
plot 'dr_slopes.csv' skip 1 using (10**$1):2 with lines lw 2 title "Vpr", \
     'dr_slopes.csv' skip 1 using (10**$1):3 with lines lw 2 title "VprAmp", \
     'dr_slopes.csv' skip 1 using (10**$1):4 with lines lw 2 title "VprBuff"

unset multiplot
set output
