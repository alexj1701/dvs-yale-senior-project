* DVS preamplifier test on the full pixel with a small triangle ramp of the photocurrent: 5 -> 6 -> 5 decades above Idark
* (1 nA -> 10 nA -> 1 nA, 20 dB).
*
* Light level: V(tri) is in decades above Idark (I = Idark * 10^V(tri)).
* The photocurrent is held at 5 decades until 2 ms, ramps up to 6 decades at 101 ms, and back down to 5 decades at 200 ms
* (the same timing as tb_dvs_preamp).
* RA and CA come from the test_ack cell inside the pixel; reset is the forced start-up reset below,
* after which the reset cell drives rstMirrAmp and nRstChAmp from RA and CA.
*
* Run from this folder (as the container user):
*   Xyce tb_dvs_small.sp
*   gnuplot tb_dvs_small.gp      (writes tb_dvs_small.png)

* options, supplies, models, pixel.spice
.inc ../../../common.inc
* RC-extracted pixel; test_ack is a separate instance on its own supply (see xta0 below)
.inc ../../../pixel_rc.spice
.inc ../../../Characterization/test_ack_sep.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench on its own supply, so I(vpwr0) is the pixel alone
xta0 RR CRON CROFF RA CA vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 0.5
.param VIpr_val    = 0.65
.param VIdiff_val  = .40
.param VIon_val    = .42
.param VIoff_val   = .38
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

* ---- DVS biases (preamplifier) ----
.param VIprMirr_val = 0.3

viprmirr0   VIprMirr    GND DC {VIprMirr_val}

* OTA buffer bias
.param VIprBuff_val = 0.4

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
Rrr    vddta RR    {Rpu}
Rcron  vddta CRON  {Rpu}
Rcroff vddta CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: triangle in log intensity, 0 -> 7 -> 0 decades, held at Idark for the first 2 ms ----
.param Idark = 1e-14
Vtri tri 0 PWL 0 0  2m 0  101m 7 200m 0
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
xpd Vpd photodiode

* columns: 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset, 9 = RR, 10 = CRON, 11 = CROFF, 12 = RA, 13 = CA,
*          14 = VprAmp (preamp output), 15 = rstMirrAmp, 16 = nRstChAmp, 17 = VprBuff (OTA buffer output), 18 = Vmirr0 (preamp diode node), 19 = Vmirr1 (preamp held mirror gate), 20 = ra_i, 21 = ca_i (internal delay nodes in test_ack)
.print tran file=tb_dvs_small.csv format=csv v(tri) v(Vpd) v(xpixel:preamp_0.vpr) v(xpixel:comparators_0.vdiff) v(xpixel:on_handler_0.von) v(xpixel:off_handler_0.vnoff) v(reset) v(RR) v(CRON) v(CROFF) v(RA) v(CA) v(xpixel:preamp_0.out) v(xpixel:reset_0.rstmirramp) v(xpixel:reset_0.nrstchamp) v(xpixel:vprbuff) v(xpixel:preamp_0.vmirr0) v(xpixel:preamp_0.vmirr1) v(xta0:ra__i) v(xta0:ca__i)

* Max step 10 us to resolve the event pulses over the 200 ms ramp.
.tran 1u 110m 0 10u

.end
