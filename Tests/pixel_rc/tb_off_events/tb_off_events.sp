* OFF events vs the offset between VIoff and VIdiff, full RC-extracted pixel, light ramping down.
*
* RC-extracted pixel (pixel_rc.spice). The comparator bias is stepped as an offset from VIdiff: VIoff = VIdiff - dOff. The DC tests show that with
* Vdiff at its reset level the OFF comparator balances at VIoff = VIdiff, so the offset sets how far Vdiff has to move (how much contrast is
* needed) before an OFF event fires. VIdiff is fixed at VIdiff_val.
*
* The offsets in the sweep are not symmetric around VIdiff: they centre the comparator thresholds on the SETTLED idle Vdiff (0.907 V) instead
* of the reset level (0.976 V), which is 69 mV higher because of the step after the reset switch turns off. They were computed from the reset-level
* curve R(V) (tb_comparators/vidiff_vs_vdiff_dc: a comparator flips when Vdiff = R(bias)) and the measured idle gain of 4.1 V per decade,
* so that the first event fires at the target NCT listed next to the .step line.
*
* The light is held at tri = 3 (10 pA) for 10 ms, then ramps down at 0.01 decade/ms (slow compared with the ~2 ms the pixel needs
* to recentre after an event). Each run stops at 22 ms, which is enough for the first two events at every offset in the sweep.
* OFF events are counted as falling edges of nRstChAmp (each handshake reset).
*
* RA and CA come from test_ack inside the testbench. The start-up reset is the pixel's forceReset input, high from t = 0 to 1 ms.
*
* Run from this folder (as the container user):
*   Xyce tb_off_events.sp
*   gnuplot tb_off_events.gp      (writes off_events.png)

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
* comparator bias offsets from VIdiff (V): VIon = VIdiff + dOn, VIoff = VIdiff - dOff. dOff is stepped below; the other is fixed.
.param dOn  = 0.1
.param dOff = 0.1
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.2
.param VIoffh_val  = 0.8

vcasc0      Vcasc       GND DC {Vcasc_val}
vgfb0       Vg_fb       GND DC {Vg_fb_val}
vipr0       VIpr        GND DC {VIpr_val}
vidiff0     VIdiff      GND DC {VIdiff_val}
vion0       VIon        GND DC {VIdiff_val + dOn}
vioff0      VIoff       GND DC {VIdiff_val - dOff}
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

* ---- forced start-up reset ----
* held high from t = 0 (so the DC operating point sees it) to 1 ms, then low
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

* ---- photocurrent: hold at tri = 3 for 10 ms, then ramp down at 0.01 decade/ms (only the first 12 ms of the ramp are simulated) ----
.param Idark = 1e-14
Vtri tri 0 PWL  0 3  10m 3  60m 2.5
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode: already in pixel_rc.spice (D0)

* ---- sweep: offset of the OFF comparator bias from VIdiff (V) ----
* target first-event NCT for each value (%): 5 7 10 15. Targets below about 4% are not possible: the OFF threshold would sit below
* the reset level (0.976 V) and the pixel locks in reset with the OFF request asserted.
.step dOff LIST 0.0149 0.0404 0.0809 0.1618

* columns: 1 = time, 2 = tri, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = nRstChAmp, 7 = RR, 8 = VIon, 9 = VIoff, 10 = VIdiff
.print tran file=off_events.csv format=csv v(tri) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(xpixel:reset_0.nRstChAmp) v(RR) v(VIon) v(VIoff) v(VIdiff)

.tran 0.1u 22m 0 20u

.end
