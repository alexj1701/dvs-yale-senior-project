* pixel_rc: copy of Tests/bias run on the RC-extracted layout (pixel_rc.spice, made by RC=1 scripts/pex.sh pixel).
* Differences from Tests/bias: test_ack is instantiated here (the layout does not contain it), the photodiode
* subckt is not added (the extracted netlist already has the photodiode diode on Vpd), and internal nodes are
* probed by their extracted net names (e.g. preamp_0.Vpr). Re-extract after layout changes.
*
* Fast-step test of the full DVS pixel: sharp photocurrent steps (1 us edges) to look for ringing,
* overshoot and settling time in Vpr / Vpd, and to see how Vdiff and the comparators respond.
*
* Same structure and bias values as tb_dvs_handshake_small (full DVS pixel, start-up reset on the forceReset input, off-pixel
* pull-ups, real photodiode in parallel with the photocurrent source). Events are disabled here (RR is tied to Vdd), so Vdiff is
* never reset after the start-up pulse and its raw response to each step can be seen.
*
* Run from this folder:
*   Xyce tb_all_fast.sp
*   gnuplot tb_all_fast.gp      (writes tb_all_fast.png)

* options, supplies, models, pixel.spice
.inc ../../common.inc
.inc ../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param VIpr_val    = 0.9
.param VIdiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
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
* RR is tied hard to Vdd so no event can ever be requested: only the start-up reset happens (this test ran with EventEn = 0 before the
* handshake existed). To enable events, replace the Vrr line with the pull-up resistor:  Rrr    Vdd RR    {Rpu}
*Vrr    RR  Vdd   DC 0
Rrr    Vdd RR    {Rpu}
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: fast steps in log intensity ----
* V(tri) is in decades above Idark (about 0 at no light): I = Idark * (10^V(tri) - 1), so tri = 3 is 10 pA, 4 is 100 pA, 6 is 10 nA.
* Every edge takes 1 us; each level is held for 10 ms. Sequence (tri):
*   3 (settle) -> 4 -> 3 -> 5 -> 3 -> 6 -> 3   i.e. +1, -1, +2, -2, +3, -3 decades
.param Idark = 1e-14
Vtri tri 0 PWL 0 3  12m 3  12.001m 4  22m 4  22.001m 3  32m 3  32.001m 5  42m 5  42.001m 3  52m 3  52.001m 6  62m 6  62.001m 3  72m 3
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
* xpd Vpd photodiode   (already in pixel_rc.spice as D0)

* columns: 1 = time, 2 = tri, 3 = i(Bph), 4 = Vpd, 5 = Vpr, 6 = Vdiff, 7 = VON, 8 = VnOFF, 9 = nRstChAmp, 10 = reset,
*          11 = RR, 12 = RA, 13 = CA, 14 = rstMirrAmp, 15 = VprAmp, 16 = Vmirr1
.print tran file=tb_all_fast.csv format=csv v(tri) i(Bph) v(Vpd) v(xpixel:preamp_0.Vpr) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(xpixel:reset_0.nRstChAmp) v(reset) v(RR) v(RA) v(CA) v(xpixel:reset_0.rstMirrAmp) v(xpixel:preamp_0.out) v(xpixel:preamp_0.Vmirr1)

* Max step 1 us so the 1 us edges and any ringing are resolved.
.tran 0.1u 72m 0 20u

.end
