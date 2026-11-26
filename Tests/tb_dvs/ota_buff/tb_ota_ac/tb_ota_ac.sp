* AC analysis of the OTA buffer with a VIprBuff (tail bias) sweep: the small-signal response of the unity-gain follower
* gives its -3 dB corner (f_cut) directly. The OTA is built here from sky130 devices, matching ota_buff.act with the
* NMOS pair (PMOS mirror load, NMOS pair with the right gate tied to the output, NMOS tail biased by VIprBuff).
* Sizes are in um (W= and L= on the sky130 devices); the default is the current ota_buff.act size <48,200> = 3.6 / 15 um
* for every transistor.
*
* The output is loaded with Cload (the change-amplifier input, 200 fF in the sciDVS schematic).
*
* Run from this folder (as the container user):
*   Xyce tb_ota_ac.sp
*   gnuplot tb_ota_ac.gp      (writes tb_ota_ac.png)
* If you change the .step list below, change the vals list at the top of tb_ota_ac.gp to match.

* options, supplies, models, pixel.spice
.inc ../../../../common.inc

* ---- OTA sizes (um) ----
.param Wtail = 3.6
.param Ltail = 15
.param Wload = 3.6
.param Lload = 15
.param Wp    = 3.6
.param Lp    = 15

* ---- bias and load ----
.param VIprBuff_val = 0.3
.param Vin_dc  = 1.2
.param Cload   = 200f

* OTA supply, through a 0 V source so its current can be printed
Vm   vdd vdda 0

* PMOS mirror load
xMl1 b_l b_l vdda vdda sky130_fd_pr__pfet_01v8 W={Wload} L={Lload} nrs=1 nrd=1 nf=1 AS={Wload*0.3} PS={2*(Wload+0.3)} AD={Wload*0.3} PD={2*(Wload+0.3)}
xMl2 b_r b_l vdda vdda sky130_fd_pr__pfet_01v8 W={Wload} L={Lload} nrs=1 nrd=1 nf=1 AS={Wload*0.3} PS={2*(Wload+0.3)} AD={Wload*0.3} PD={2*(Wload+0.3)}

* NMOS differential pair (right gate tied to the output b_r)
xMp1 b_l vin a GND sky130_fd_pr__nfet_01v8 W={Wp} L={Lp} nrs=1 nrd=1 nf=1 AS={Wp*0.3} PS={2*(Wp+0.3)} AD={Wp*0.3} PD={2*(Wp+0.3)}
xMp2 b_r b_r a GND sky130_fd_pr__nfet_01v8 W={Wp} L={Lp} nrs=1 nrd=1 nf=1 AS={Wp*0.3} PS={2*(Wp+0.3)} AD={Wp*0.3} PD={2*(Wp+0.3)}

* NMOS tail current source
xMt a vb GND GND sky130_fd_pr__nfet_01v8 W={Wtail} L={Ltail} nrs=1 nrd=1 nf=1 AS={Wtail*0.3} PS={2*(Wtail+0.3)} AD={Wtail*0.3} PD={2*(Wtail+0.3)}

Vb   vb  GND DC {VIprBuff_val}
* input: DC level plus a 1 V AC source (so the output magnitude is the gain directly)
Vin  vin GND DC {Vin_dc} AC 1
Cl   b_r GND {Cload}

.nodeset v(b_r)={Vin_dc} v(b_l)=1.0 v(a)=0.5

* ---- sweep: VIprBuff_val (V). Edit the list as needed. ----
.step VIprBuff_val LIST 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4

* the swept value rides on an otherwise unconnected AC source so it appears in the csv (Re(V(swn)) = VIprBuff)
* and the plot script can tell the runs apart
Vsw  swn GND DC 0 AC {VIprBuff_val}

* -3 dB corner of the output: Xyce writes one measure file per step, tb_ota_ac.sp.ma0 ... ma7 (FCUT = ... Hz).
* The low-frequency gain is about 0 dB, so -3 dB absolute is the corner.
.measure ac fcut WHEN vdb(b_r)=-3 FALL=1

* columns: 1 = frequency, 2 = VIprBuff (real part of v(swn)), 3 = imaginary part (0), 4 = |out/in| in dB, 5 = phase (deg), 6 = magnitude
.print ac file=tb_ota_ac.csv format=csv v(swn) vdb(b_r) vp(b_r) vm(b_r)

* 20 points per decade from 1 mHz to 10 MHz
.ac dec 20 1m 10Meg

.end
