* Photodiode reverse leakage at Vpd = 0.69345 V
.options device gmin=1e-18 temp=27

.global gnd
vgnd gnd 0 dc 0

.lib /home/user/share/pdk/sky130A/libs.tech/xyce/sky130.lib.spice tt
.inc ../../photodiode.spice

xpd Vpd photodiode
Vpdsrc Vpd 0 dc 0.69345

.dc Vpdsrc 0.69345 0.69345 1
.print dc format=csv file=leak.csv v(Vpd) {-I(Vpdsrc)}
.end