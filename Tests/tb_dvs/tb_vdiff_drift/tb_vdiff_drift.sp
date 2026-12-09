* Vdiff drift test: how the change amplifier output Vdiff drifts while the light is held constant, at several temperatures.
* Same circuit, biases and photocurrent as Characterization/tb_nct (RC-extracted pixel, 14 pA), but with no light pulse or step, so any movement of
* Vdiff after the start-up reset is drift. This is the drift behind the background events of the tb_nct null run (C = 0): the events come from Vdiff
* drifting up until VON trips. Recorded: Vdiff, VON, VnOFF (to see when the comparators trip), VprAmp, Vmirr1 (the hold node that is suspected to cause it)
* and X (champ node a).
*
* RR is tied to Vdd so the handlers can never request an event: nothing resets the pixel again after the start-up reset (0 to 1 ms), and Vdiff drifts
* freely past the comparator thresholds. To see the real behaviour with events, replace the Vrr line below with the pull-up resistor (Rrr    Vdd RR    {Rpu}) as in tb_nct.
* The .step repeats the run at three temperatures. Delete the .step line (and keep the Btid and Rtid lines) to run only the default temperature.
*
* Run from this folder (as the container user):
*   Xyce tb_vdiff_drift.sp
*   gnuplot tb_vdiff_drift.gp      (writes tb_vdiff_drift.png and prints the fitted drift rates)
*   python3 drift_rate.py          (prints the drift, the ON trip voltage and the event rate they imply)
* If you change the .step list below, change the vals list at the top of tb_vdiff_drift.gp to match.
* The biases below are copied from tb_nct.sp: if you change them there, change them here too.

* options, supplies, models, pixel.spice
.inc ../../../common.inc
.inc ../../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: same as Characterization/tb_nct ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param VIpr_val    = 0.9
.param VIdiff_val  = .40
.param VIon_val    = 0.4243
.param VIoff_val   = 0.385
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
* RR is tied hard to Vdd so no event can ever be requested (see the header).
Vrr    RR  Vdd   DC 0
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: constant 14 pA (the tb_nct baseline) for the whole run ----
* The real photodiode is already in pixel_rc.spice (D0), so this source is the whole photocurrent.
.param Iph0 = 14p
Bph  Vpd GND I={Iph0}

* ---- temperature ----
* TEMP is stepped directly. The B source carries the current temperature into the CSV as TEMP/1000 volts (27 C = 0.027 V),
* because .print cannot print the step variable. Rtid keeps the node connected.
.step TEMP LIST 27
Btid tid GND V={TEMP/1000}
Rtid tid GND 1k

* columns: 1 = time, 2 = temperature/1000, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = VprAmp, 7 = Vmirr1, 8 = X (champ node a)
.print tran file=tb_vdiff_drift.csv format=csv v(tid) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(xpixel:preamp_0.out) v(xpixel:preamp_0.vmirr1) v(xpixel:champ_0.a)

.tran 1u 100m 0 20u

.end
