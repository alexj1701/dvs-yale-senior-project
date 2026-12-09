* Average power of the full DVS pixel (RC-extracted) in three cases, run one after another by .step data=cases:
*   run 1  idle:        20 pA, no light change
*   run 2  low light:    1 fA (plus the diode leakage), steep ramp up 3 decades (10 to 30 ms) and back down (30 to 50 ms)
*   run 3  bright:      20 pA, the same ramp
* The ramps are there to produce as many events as possible. Edit the light levels and ramp heights in the .data table below.
* Each run is 50 ms. Power is averaged from 5 ms to 50 ms, after the start-up reset has settled.
* RA and CA are produced by test_ack from the pixel's own requests (RR, CRON, CROFF).
* NOTE: test_ack and the RR/CRON/CROFF pull-ups are on the pixel's Vdd here, so their current is included in I(vpwr0).
*
* Run from this folder (as the container user):
*   Xyce power.sp          (average power of each run is also in power.sp.mt0, .mt1, .mt2)
*   gnuplot power.gp       (writes power.png and prints the average power and event count of each run)

* options, supplies, models, pixel.spice
.inc ../../common.inc
.inc ../../pixel_rc.spice
* test_ack copy with its Vdd as a port (made by make_test_ack_sep.sh), so its supply is separate from the pixel's
.inc ../test_ack_sep.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)

*xta0 RR CRON CROFF RA CA vddta test_ack_sep
xta0 RR CRON CROFF RA CA test_ack


* separate supply for the handshake testbench (test_ack and the RR/CRON/CROFF pull-ups); I(vpwr0) is then the pixel alone
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param VIpr_val    = 0.9
.param VIdiff_val  = .40
.param VIon_val    = 0.4749
.param VIoff_val   = 0.3431
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.2
.param VIoffh_val  = 0.8

vcasc0      Vcasc       GND DC {Vcasc_val}
vgfb0       Vg_fb       GND DC {Vg_fb_val}
vipr0       VIpr        GND DC {VIpr_val}
vidiff0     VIdiff      GND DC {VIdiff_val}
vion0       VIon        GND DC {VIon_val}
vioff0      VIoff       GND DC {VIoff_val}
vref0       Vref        GND DC {Vref_val}
vioffh0     VIoffh      GND DC {VIoffh_val}

* rGND: ground return of the reset cell's pull-down switches
.param rGND_val    = .15
vrgnd0      rgnd        GND DC {rGND_val}

* ---- DVS biases ----
.param VIprMirr_val = 0.35
.param VIprBuff_val = 0.4

viprmirr0   VIprMirr    GND DC {VIprMirr_val}
viprbuff0   VIprBuff    GND DC {VIprBuff_val}

* Bypass of the preamp: 0 = use the preamp, Vdd = bypass it
.param byp_val = 0

vbyp0       byp         GND DC {byp_val}

* ---- binning ----
.param enableBinning_val = 0

vnenbin0    enableBinning GND DC {enableBinning_val}

* ---- APS global shutter ----
.param CRes_val = 0
.param TX_val   = 0
.param CSel_val = 0

vcres0      CRes        GND DC {CRes_val}
vtx0        TX          GND DC {TX_val}
vcsel0      CSel        GND DC {CSel_val}

* ---- forced start-up reset on reset ----
* reset is the pixel's active-high forceReset input: it pulls the internal nRstChAmp low and drives rstMirrAmp high.
* It is held high from t = 0 (so the DC operating point sees it) to 1 ms, then low. PWL values are literals.
Vreset reset GND PWL 0 1.8  1m 1.8  1.00001m 0

* ---- off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down ----
.param Rpu = 100k
.param Cload = 50f
Rrr    Vdd RR    {Rpu}
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: Iph0, ramped up by dstep decades and back down ----
* V(tri) is only the ramp shape (0 until 10 ms, 1 at 30 ms, 0 at 50 ms), so the PWL stays literal; dstep sets the height in decades.
* Bph is the light-generated current only. The photodiode's own leakage (about 84 fA, Tests/photodiode_leakage) comes from
* D0 in pixel_rc.spice, so do not add it here.
.param Iph0 = 100f
.param dstep = 0
Vtri tri 0 PWL 0 0  10m 0  30m 1  50m 0
Bph  Vpd GND I={Iph0*exp(dstep*V(tri)*2.302585)}

* ---- the three cases (one run per row, in this order). power.gp expects the same order. ----
.data cases
+ Iph0   dstep
+ 20p    0
+ 1f     3
+ 20p    3
.enddata
.step data=cases

* supply charge from 5 ms to 50 ms, then average current and power over that 45 ms
.measure tran Qpix INTEG I(vpwr0) FROM=5m TO=50m
.measure tran Iavg PARAM {-Qpix/45m}
.measure tran Pavg PARAM {1.8*Iavg}

* columns: 1 = time, 2 = photocurrent, 3 = Vdd, 4 = I(vpwr0), 5 = -I(vpwr0), 6 = CA (used to count events)
.print tran file=power.csv format=csv I(Bph) v(vdd) I(vpwr0) {-I(vpwr0)} v(CA)
.tran 0.1u 50m 0 20u

.end
