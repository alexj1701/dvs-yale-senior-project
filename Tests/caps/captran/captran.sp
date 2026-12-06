* Charge-up test: each cap is driven by its own 200 pA current source (0.3 V start, charged to 0.8 V) and the node voltage is recorded.
* dV/dt = I/C, so a smaller cap climbs faster, and the voltage-dependent caps (varactor, PMOS) change slope as they charge.
* This is a separate netlist from captester.sp because Xyce runs one analysis type per netlist (.AC there, .TRAN here).
*
* Run from this folder (as the container user):
*   Xyce captran.sp
*   gnuplot captran.gp      (writes captran.png)

.options device gmin=1e-15

.global vdd
.global gnd

vpwr0 vdd 0 dc 1.8v
vpwr1 gnd 0 dc 0.0v

.lib /home/user/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.inc ../vartest.spice
.inc ../pmoscap.spice

* Vmirr1 (and the other cap nodes) swing from 0.3 V to 0.8 V. .ic holds each node at 0.3 V for the DC operating point
* (a current source into a floating cap node would otherwise sit at I/gmin). The sources are 0 until 1 us, then step to 200 pA.
.ic v(g)=0.3 v(Vmirr1)=0.3 v(mim)=0.3
.param Icharge = 200p
Ivar  0 g      PWL 0 0  1u 0  1.001u {Icharge}
Ipmos 0 Vmirr1 PWL 0 0  1u 0  1.001u {Icharge}
Imim  0 mim    PWL 0 0  1u 0  1.001u {Icharge}

* same devices as captester.sp
Xvar g 0 0 sky130_fd_pr__cap_var_lvt w=5 l=1.6
Xmim mim 0 sky130_fd_pr__cap_mim_m3_1 w=6.3 l=6.3

* time for each node to reach 0.8 V (written to captran.sp.mt0)
.measure tran t_var  when v(g)=0.8
.measure tran t_pmos when v(Vmirr1)=0.8
.measure tran t_mim  when v(mim)=0.8

* columns: 1 = time, 2 = varactor, 3 = PMOS gate, 4 = MIM
.print tran file=captran.csv format=csv v(g) v(Vmirr1) v(mim)

* 500 mV at 200 pA: about 200 us for the 80 fF MIM; the run is 300 us. Increase it if the PMOS is slower.
.tran 1u 300u

.end
