# Usage: gnuplot captran.gp
# captran.csv columns: 1=time 2=varactor 3=PMOS gate 4=MIM (node voltages charged by 200 pA)

set terminal pngcairo size 900,600
set output 'captran.png'
set datafile separator ','

set title 'Cap node voltage charged by 200 pA (0.3 V to 0.8 V)'
set xlabel 'Time (us)'
set ylabel 'Voltage (V)'
set grid
set key top left
set yrange [0.25:0.85]

plot 'captran.csv' skip 1 using ($1*1e6):2 with lines lw 2 title 'cap\_var\_lvt (w=4, l=1.5)', \
     ''            skip 1 using ($1*1e6):3 with lines lw 2 title 'pfet\_01v8 (W=10.125, L=3.375)', \
     ''            skip 1 using ($1*1e6):4 with lines lw 2 title 'cap\_mim\_m3\_1 (6.3 x 6.3, ~80 fF)'
