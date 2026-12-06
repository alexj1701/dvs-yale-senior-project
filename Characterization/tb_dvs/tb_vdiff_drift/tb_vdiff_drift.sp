* Vdiff drift test: how the change amplifier output Vdiff drifts while the light is held constant, at several temperatures.
* Same circuit and biases as tb_drift (VIprMirr = 0.3 V, light held at 3 decades above Idark = 10 pA), but with no light ramp, so any movement of
* Vdiff after the start-up reset is drift. Recorded: Vdiff, VON, VnOFF (to see when the comparators trip), VprAmp, Vmirr1 (the hold node that causes it)
* and X (champ node a).
*
* RR is tied to Vdd so the handlers can never request an event: nothing resets the pixel again after the start-up reset (0 to 1 ms), and Vdiff drifts
* freely. To see the real behaviour with events, replace the Vrr line below with the pull-up resistor (Rrr    Vdd RR    {Rpu}) as in tb_drift.
* The .step repeats the run at three temperatures. Delete the .step line (and keep the Btid and Rtid lines) to run only the default temperature.
*
* Run from this folder (as the container user):
*   Xyce tb_vdiff_drift.sp
*   gnuplot tb_vdiff_drift.gp      (writes tb_vdiff_drift.png and prints the fitted drift rates)
* If you change the .step list below, change the vals list at the top of tb_vdiff_drift.gp to match.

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
.param Vg_fb_val   = 1
.param VIpr_val    = 0.74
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
*0.15
.param rGND_val    = 0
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
* RR is tied hard to Vdd so no event can ever be requested (see the header).
Vrr    RR  vddta   DC 0
Rcron  vddta CRON  {Rpu}
Rcroff vddta CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: V(tri) in decades above Idark (I = Idark * 10^V(tri)); held at 3 decades = 10 pA for the whole run ----
.param Idark = 1e-14
Vtri tri 0 DC 3
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
xpd Vpd photodiode

* ---- temperature ----
* TEMP is stepped directly. The B source carries the current temperature into the CSV as TEMP/1000 volts (27 C = 0.027 V),
* because .print cannot print the step variable. Rtid keeps the node connected.
.step TEMP LIST 27 55 85
Btid tid GND V={TEMP/1000}
Rtid tid GND 1k

* columns: 1 = time, 2 = temperature/1000, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = VprAmp, 7 = Vmirr1, 8 = X (champ node a)
.print tran file=tb_vdiff_drift.csv format=csv v(tid) v(xpixel:comparators_0.vdiff) v(xpixel:on_handler_0.von) v(xpixel:off_handler_0.vnoff) v(xpixel:preamp_0.out) v(xpixel:preamp_0.vmirr1) v(xpixel:champ_0.a)

.tran 1u 100m 0 20u

.end
