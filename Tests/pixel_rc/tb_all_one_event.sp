* pixel_rc: copy of Tests/bias run on the RC-extracted layout (pixel_rc.spice, made by RC=1 scripts/pex.sh pixel).
* Differences from Tests/bias: test_ack is instantiated here (the layout does not contain it), the photodiode
* subckt is not added (the extracted netlist already has the photodiode diode on Vpd), and internal nodes are
* probed by their extracted net names (e.g. preamp_0.Vpr). Re-extract after layout changes.
*
* One ON event and one OFF event: the full DVS pixel is given a single light step up and then an equal step down,
* with the AER handshake enabled so each event resets the change amplifier through the reset cell.
*
* Same structure and bias values as tb_dvs_handshake_small (full DVS pixel, start-up reset on the forceReset input, off-pixel
* pull-ups, real photodiode in parallel with the photocurrent source). RA and CA come from test_ack inside the pixel.
*
* Light level: V(tri) is in decades above Idark (about 0 at no light; I = Idark * (10^V(tri) - 1)); tri = 3 is 10 pA.
*   0 - 6 ms    : settle at tri = 3 (the start-up pulse resets the champ at the beginning)
*   6 ms        : step UP   by 0.07 decade (about +17.4%) in 1 us   -> expected ON event
*   6 - 20 ms   : hold; the event resets the champ at the new level
*   20 ms       : step DOWN by 0.07 decade (about -14.8%) in 1 us   -> expected OFF event
*   20 - 34 ms  : hold; the event resets the champ again
* The comparator thresholds measured in the DC test were about 0.05 decade from idle on each side with the older biases, so 0.07 decade
* was a little past them; with the current biases check that both events fire. To change the step size, edit the two tri levels (3.07) in the PWL below.
*
* Run from this folder:
*   Xyce tb_all_one_event.sp
*   gnuplot tb_all_one_event.gp      (writes tb_all_one_event.png)
*   python plot_sweep.py             (when a .step line is active)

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
.param VIpr_val    = 0.74
.param VIdiff_val  = .40
.param VIon_val    = .42
.param VIoff_val   = .38
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.12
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

*.step Vref_val   LIST 0.9 1.0 1.1 1.2 1.3
*.step VIprMirr_val LIST 0.30 0.32 0.35 0.38 0.40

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

* ---- photocurrent: one step up, one step down, 1 us edges ----
.param Idark = 1e-14
Vtri tri 0 PWL 0 3  6m 3  6.001m 3.07  20m 3.07  20.001m 3  34m 3
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
* xpd Vpd photodiode   (already in pixel_rc.spice as D0)

* columns: 1 = time, then in .print order; columns 11 to 19 are the bias voltages (plot_sweep.py uses them to label .step runs)
*   1 = time, 2 = tri, 3 = i(Bph), 4 = Vpd, 5 = Vpr, 6 = Vdiff, 7 = VON, 8 = VnOFF, 9 = nRstChAmp, 10 = reset,
*   11 = Vcasc, 12 = Vg_fb, 13 = VIpr, 14 = VIdiff, 15 = VIon, 16 = VIoff, 17 = Vref, 18 = VIprMirr, 19 = VIprBuff,
*   20 = RR, 21 = RA, 22 = CA, 23 = rstMirrAmp, 24 = VprAmp, 25 = Vmirr1, 26 = CRON, 27 = CROFF
.print tran file=tb_all_one_event.csv format=csv v(tri) i(Bph) v(Vpd) v(xpixel:preamp_0.Vpr) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(xpixel:reset_0.nRstChAmp) v(reset) v(Vcasc) v(Vg_fb) v(VIpr) v(VIdiff) v(VIon) v(VIoff) v(Vref) v(VIprMirr) v(VIprBuff) v(RR) v(RA) v(CA) v(xpixel:reset_0.rstMirrAmp) v(xpixel:preamp_0.out) v(xpixel:preamp_0.Vmirr1) v(CRON) v(CROFF)

* Max step 1 us so the 1 us edges and the event pulses are resolved.
.tran 0.1u 10m 0 10u

.end
