# Plots upper_limit.csv from upper_limit.sp
# Columns: 1 = Vpr (input), 2 = VprBuff, 3 = ota_buff_0.aa, 4 = ota_buff_0.b__1
# Run:  gnuplot upper_limit.gp      (writes upper_limit.png)

set terminal pngcairo size 1200,800
set output "upper_limit.png"
set datafile separator ","

set style data lines
set grid
set xrange [1.2:1.8]
set key outside right nobox spacing 1.3

set multiplot layout 2,1 margins 0.08,0.83,0.08,0.90 spacing 0,0.07 title "OTA Buffer Upper Limit"

# ---- output vs input ----
set title "Output"
set ylabel "Voltage (V)"
set format x ""
unset xlabel
plot 'upper_limit.csv' skip 1 using 1:2 lw 2 title "VprBuff", \
     '' skip 1 using 1:1 lw 1 dt 2 title "Vpr (ideal)"

# ---- internal nodes ----
set title "Internal nodes"
set format x "% g"
set xlabel "Vpr (V)"
plot 'upper_limit.csv' skip 1 using 1:3 lw 2 title "a", \
     '' skip 1 using 1:4 lw 2 title "b\\_1"

unset multiplot
set output
