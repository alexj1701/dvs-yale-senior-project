* pixel_rc: copy of Tests/tb_dvs/tb_dvs_handshake_small run on the RC-extracted layout (pixel_rc.spice, made by
* RC=1 scripts/pex.sh pixel). Differences: test_ack is instantiated here (the layout does not contain it), the
* photodiode subckt is not added (pixel_rc.spice already has the photodiode diode on Vpd), and internal nodes are
* probed by their extracted net names (e.g. preamp_0.Vpr). Re-extract after layout changes.
*
* DVS version of tb_pixel_handshake_small: small-step test of the full DVS pixel (preamp, OTA buffer, binning
* and APS inputs included) with the AER handshake (RA, CA) after each step.
* Light steps up 0.2 decade at a time from tri = 0 to 6 (steps at 10, 20, ... 300 ms), then back down 0.2 decade at a time
* to 0 (steps at 310, 320, ... 610 ms), with 1 us edges and a 10 ms hold at each level. V(tri) is in decades above Idark.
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
xpixel Vpd Vcasc Vg_fb Vipr Vidiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param Vipr_val    = 0.9
.param Vidiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.2
.param VIoffh_val  = 0.8

vcasc0      Vcasc       GND DC {Vcasc_val}
vgfb0       Vg_fb       GND DC {Vg_fb_val}
vipr0       Vipr        GND DC {Vipr_val}
vidiff0     Vidiff      GND DC {Vidiff_val}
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

* ---- photocurrent: 0.2 decade steps, 0 -> 6 and back down to 0, 1 us edges, 10 ms hold per step ----
.param Idark = 1e-14
Vtri tri 0 PWL  0 3  10m 3 50m 3.2 100m 3
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
* xpd Vpd photodiode   (already in pixel_rc.spice as D0)

* columns: 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset, 9 = RR, 10 = CRON, 11 = CROFF, 12 = RA, 13 = CA,
*          14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp
.print tran file=tb_dvs_mini.csv format=csv v(tri) v(Vpd) v(xpixel:preamp_0.Vpr) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(reset) v(RR) v(CRON) v(CROFF) v(RA) v(CA) v(xpixel:preamp_0.out) v(xpixel:VprBuff) v(xpixel:reset_0.rstMirrAmp) v(xpixel:reset_0.nRstChAmp) v(xpixel:preamp_0.Vmirr1)

* Max step 1 us so the 1 us edges and the event pulses are resolved.
.tran 0.1u 100m 0 20u

.end
