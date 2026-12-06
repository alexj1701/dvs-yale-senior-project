* ota_buff upper limit tester: the OTA buffer alone, DC sweep of its input from 1.2 to 1.8 V
* Run from this folder (as the container user):
*   Xyce upper_limit.sp      (writes upper_limit.csv)

* options, supplies, models
.inc ../../../common.inc

* ---- OTA buffer: the five ota_buff transistors copied from ../../../pixel_rc.spice ----
* Changes from the extracted netlist: input net preamp_0.out is named Vpr, and the Vdd.tN / GND.tN
* taps are tied to the ideal Vdd / GND. Parasitic capacitors are left out (they do not affect DC).
* Re-copy these lines if the layout is re-extracted.
X18 ota_buff_0.b__1 Vpr ota_buff_0.aa GND sky130_fd_pr__nfet_01v8 ad=0.318 pd=2.93 as=0.318 ps=2.93 w=1.2 l=8.025 nrs=1 nrd=1
X26 ota_buff_0.b__1 ota_buff_0.b__1 Vdd Vdd sky130_fd_pr__pfet_01v8 ad=0.795 pd=6.53 as=0.795 ps=6.53 w=3 l=4.05 nrs=1 nrd=1
X31 ota_buff_0.aa VprBuff VprBuff GND sky130_fd_pr__nfet_01v8 ad=0.318 pd=2.93 as=0.318 ps=2.93 w=1.2 l=8.025 nrs=1 nrd=1
X34 Vdd ota_buff_0.b__1 VprBuff Vdd sky130_fd_pr__pfet_01v8 ad=0.795 pd=6.53 as=0.795 ps=6.53 w=3 l=4.05 nrs=1 nrd=1
X46 ota_buff_0.aa VIprBuff GND GND sky130_fd_pr__nfet_01v8 ad=0.318 pd=2.93 as=0.318 ps=2.93 w=1.2 l=5.025 nrs=1 nrd=1

* ---- tail bias ----
.param VIprBuff_val = 0.4
viprbuff0   VIprBuff    GND DC {VIprBuff_val}

* ---- input ----
Vin Vpr GND DC 1.2

.dc Vin 1.2 1.8 0.005

* ota_buff_0.aa   = common source node: between the input transistor (X18) and the tail transistor (X46)
* ota_buff_0.b__1 = drain of the input transistor, at the pFET current mirror
.print dc file=upper_limit.csv format=csv v(Vpr) v(VprBuff) v(ota_buff_0.aa) v(ota_buff_0.b__1)

.end
