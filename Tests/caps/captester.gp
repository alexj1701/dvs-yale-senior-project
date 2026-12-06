# Usage: gnuplot captester.gp
# captester.csv columns: 1=FREQ 2=vbias 3=C varactor 4=C pmos 5=C mim
# II() is negative (current flows out of the source), so C is negated for plotting.

set terminal pngcairo size 900,600
set output 'captester.png'
set datafile separator ','

set title 'Varactor vs PMOS vs MIM Capacitance (1 kHz)'
set xlabel 'Gate bias Vg (V)'
set ylabel 'Capacitance (fF)'
set format y '%.1f'
set grid
set key top right


plot 'captester.csv' skip 1 using 2:(-$3*1e15) with linespoints pt 7 lw 2 title 'cap\_var\_lvt (w=5, l=1.6) #', \
     ''              skip 1 using 2:(-$5*1e15) with linespoints pt 9 lw 2 title 'cap\_mim\_m3\_1 (w=5, l=1.6)', \
     ''              skip 1 using 2:(-$6*1e15) with linespoints pt 5 lw 2 title 'pfet\_01v8 (3.3V, W=10.125, L=3.375)', \
     ''              skip 1 using 2:(-$4*1e15) with linespoints pt 5 lw 2 title 'pfet\_01v8 (1.8V, W=10.125, L=3.375)'
