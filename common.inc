* Shared include for every test harness: simulator options, supplies, models, pixel netlist.
* Use from a harness in Tests/<name>/ with:   .inc ../../common.inc
* (Relative paths here are resolved from this file's folder, so pixel.spice is found
*  wherever the harness lives.)

* I modified the pdk diode model from level = 3.0 to 2.0
* located at: /home/user/share/pdk/sky130A/libs.tech/ngspice/parasitics/sky130_fd_pr__model__parasitic__diode_ps2dn.model.spice

.options device gmin=1e-15

.global vdd
.global gnd

vpwr0 vdd 0 dc 1.8v
vpwr1 gnd 0 dc 0.0v

.lib /home/user/share/pdk/sky130A/libs.tech/xyce/sky130.lib.spice tt

.inc pixel.spice
.inc photodiode.spice