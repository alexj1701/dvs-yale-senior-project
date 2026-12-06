# Plots tb_vmirr.csv from tb_vmirr.sp: one curve per VIprMirr step, light at 3 decades, ramping up 0.0074 decade from 10 to 12 ms.
# Columns: 1 = time, 2 = VIprMirr, 3 = Vpd, 4 = Vpr, 5 = VprAmp, 6 = Vdiff, 7 = VON, 8 = VnOFF, 9 = reset, 10 = id of xM6_Npass (negative: netlist drain is GND), plotted as -id,
#          11 = rstMirrAmp, 12 = nRstChAmp, 13 = RA, 14 = CA, 15 = Vmirr1, 16 = id of xM3_Npass (plotted as |id|), 17 = VprBuff
#
# vals must list the same VIprMirr values as the .step line in tb_vmirr.sp.
#
# Full run:  gnuplot tb_vmirr.gp
# Zoom:      gnuplot -e "t0=0; t1=5; out='tb_vmirr_zoom.png'" tb_vmirr.gp
vals = "0.35"
if (!exists("t0")) t0 = 10
if (!exists("t1")) t1 = 30
if (!exists("out")) out = "tb_vmirr.png"

set terminal pngcairo size 1200,800
set output out
set datafile separator ","

# Vmirr1 min/max within the plotted window (must run before set xrange)
stats 'tb_vmirr.csv' skip 1 using ($1*1e3 >= t0 && $1*1e3 <= t1 ? $3 : 1/0) name "V" nooutput

set style data lines
set grid
set xrange [t0:t1]
set key outside right nobox spacing 1.3

set multiplot layout 2,1 margins 0.08,0.88,0.08,0.90 spacing 0,0.07 title "Vmirr1 Over Usable Range"

# ---- Tri ----
set title "Tri"
set ylabel "Tri (Dec)"
set format x ""
unset xlabel
plot for [i=1:words(vals)] 'tb_vmirr.csv' skip 1 using ($1*1e3):2 lw 2 title "tri"

# ---- Vmirr1 ----
set title "Vmirr1 (preamp mirror gate node)"
set ylabel "Vmirr1 (V)"
set format x "% g"
set xlabel "Time (ms)"
set label 1 sprintf("max = %.0f mV\nmin = %.0f mV", V_max * 1000, V_min* 1000) at graph 0.02, graph 0.92 left front
plot for [i=1:words(vals)] 'tb_vmirr.csv' skip 1 using ($1*1e3):3 lw 2 title "Vmirr1"

unset multiplot
set output
