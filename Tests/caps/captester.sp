.options device gmin=1e-15

.global vdd
.global gnd

vpwr0 vdd 0 dc 1.8v
vpwr1 gnd 0 dc 0.0v
vpwr2 vdd1 0 dc 3.3v


.lib /home/user/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.inc vartest.spice
.inc pmoscap.spice

.param vbias = 0.8
Vb g 0 DC {vbias} AC 1
Xvar g 0 0 sky130_fd_pr__cap_var_lvt w=5 l=1.6
* PMOS cap (xM8_Npass in pmoscap.spice): gate on Vmirr1, drain/source/bulk on Vdd (1.8 V, AC ground)
Vm Vmirr1 0 DC {vbias} AC 1
Vm1 Vmirr2 0 DC {vbias} AC 1
* 80 fF MIM cap: sky130_fd_pr__cap_mim_m3_1 is about 2 fF/um^2, so W = L = 6.3 um (39.7 um^2) gives about 80 fF
Vmim mim 0 DC {vbias} AC 1
Xmim mim 0 sky130_fd_pr__cap_mim_m3_1 w=5 l=1.6
.AC DEC 1 1k 1k
.STEP vbias 0.3 1 0.05
.PRINT AC file=captester.csv format=csv {vbias} {II(Vb)/(2*3.14159*1e3)} {II(Vm)/(2*3.14159*1e3)} {II(Vmim)/(2*3.14159*1e3)} {II(Vm1)/(2*3.14159*1e3)}

.end