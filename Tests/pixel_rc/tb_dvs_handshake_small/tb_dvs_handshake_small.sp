* pixel_rc: copy of Tests/tb_dvs/tb_dvs_handshake_small run on the RC-extracted layout (pixel_rc.spice, made by
* RC=1 scripts/pex.sh pixel). Differences: test_ack is instantiated here (the layout does not contain it), the
* photodiode subckt is not added (pixel_rc.spice already has the photodiode diode on Vpd), and internal nodes are
* probed by their extracted net names (e.g. preamp_0.Vpr). Re-extract after layout changes.
*
* DVS version of tb_pixel_handshake_small: small-step test of the full DVS pixel (preamp, OTA buffer, binning
* and APS inputs included) with the AER handshake (RA, CA) after each step.
* Light steps up 0.2 decade at a time from tri = 0 to 6 (steps at 10, 20, ... 300 ms), then to 6.2 (310 ms) and 6.3 (320 ms),
* back to 6.2 (330 ms) and down 0.2 decade at a time to 0 (steps at 340, 350, ... 640 ms), with 1 us edges and a 10 ms hold at each level. V(tri) is in decades above Idark.
*
* RA and CA are produced inside the pixel by test_ack from the pixel's own requests (RR, CRON, CROFF). The start-up
* reset is the pixel's active-high forceReset input (reset), held high from t = 0 to 1 ms.
*
* Run from this folder (as the container user):
*   Xyce tb_dvs_handshake_small.sp
*   gnuplot tb_dvs_handshake_small.gp      (writes tb_dvs_handshake_small.png)

* options, supplies, models, pixel.spice
.inc ../../../common.inc
.inc ../../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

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
.param rGND_val    = 0.15
vrgnd0      rgnd        GND DC {rGND_val}

* ---- DVS biases ----
.param VIprMirr_val = 0.35
.param VIprBuff_val = 0.4

viprmirr0   VIprMirr    GND DC {VIprMirr_val}
viprbuff0   VIprBuff    GND DC {VIprBuff_val}

* Bypass of the preamp: 0 = use the preamp, 1 = bypass it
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

* ---- photocurrent: 0.2 decade steps, 0 -> 6, then 6.2 and 6.3, and back down to 0, 1 us edges, 10 ms hold per step ----
.param Iph0 = 10f
Vtri tri 0 PWL  0 0  10m 0  10.001m 0.2  20m 0.2  20.001m 0.4  30m 0.4  30.001m 0.6  40m 0.6  40.001m 0.8  50m 0.8  50.001m 1  60m 1  60.001m 1.2  70m 1.2  70.001m 1.4  80m 1.4  80.001m 1.6  90m 1.6  90.001m 1.8  100m 1.8  100.001m 2  110m 2  110.001m 2.2  120m 2.2  120.001m 2.4  130m 2.4  130.001m 2.6  140m 2.6  140.001m 2.8  150m 2.8  150.001m 3  160m 3  160.001m 3.2  170m 3.2  170.001m 3.4  180m 3.4  180.001m 3.6  190m 3.6  190.001m 3.8  200m 3.8  200.001m 4  210m 4  210.001m 4.2  220m 4.2  220.001m 4.4  230m 4.4  230.001m 4.6  240m 4.6  240.001m 4.8  250m 4.8  250.001m 5  260m 5  260.001m 5.2  270m 5.2  270.001m 5.4  280m 5.4  280.001m 5.6  290m 5.6  290.001m 5.8  300m 5.8  300.001m 6  310m 6  310.001m 6.2  320m 6.2  320.001m 6.3  330m 6.3  330.001m 6.2  340m 6.2  340.001m 6  350m 6  350.001m 5.8  360m 5.8  360.001m 5.6  370m 5.6  370.001m 5.4  380m 5.4  380.001m 5.2  390m 5.2  390.001m 5  400m 5  400.001m 4.8  410m 4.8  410.001m 4.6  420m 4.6  420.001m 4.4  430m 4.4  430.001m 4.2  440m 4.2  440.001m 4  450m 4  450.001m 3.8  460m 3.8  460.001m 3.6  470m 3.6  470.001m 3.4  480m 3.4  480.001m 3.2  490m 3.2  490.001m 3  500m 3  500.001m 2.8  510m 2.8  510.001m 2.6  520m 2.6  520.001m 2.4  530m 2.4  530.001m 2.2  540m 2.2  540.001m 2  550m 2  550.001m 1.8  560m 1.8  560.001m 1.6  570m 1.6  570.001m 1.4  580m 1.4  580.001m 1.2  590m 1.2  590.001m 1  600m 1  600.001m 0.8  610m 0.8  610.001m 0.6  620m 0.6  620.001m 0.4  630m 0.4  630.001m 0.2  640m 0.2  640.001m 0  650m 0
Bph  Vpd GND I={Iph0*exp(V(tri)*2.302585)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
* xpd Vpd photodiode   (already in pixel_rc.spice as D0)

* columns: 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset, 9 = RR, 10 = CRON, 11 = CROFF, 12 = RA, 13 = CA,
*          14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp
.print tran file=tb_dvs_handshake_small.csv format=csv v(tri) v(Vpd) v(xpixel:preamp_0.Vpr) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(reset) v(RR) v(CRON) v(CROFF) v(RA) v(CA) v(xpixel:preamp_0.out) v(xpixel:VprBuff) v(xpixel:reset_0.rstMirrAmp) v(xpixel:reset_0.nRstChAmp) v(xpixel:preamp_0.Vmirr1)

.measure tran Qpix INTEG I(vpwr0) FROM=2m TO=50m
.measure tran Iavg PARAM {-Qpix/48m}
.measure tran Pavg PARAM {1.8*Iavg}

* Max step 1 us so the 1 us edges and the event pulses are resolved.
.tran 0.1u 660m 0 20u

.end
