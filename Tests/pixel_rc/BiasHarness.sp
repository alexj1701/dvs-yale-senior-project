* pixel_rc: copy of Tests/bias run on the RC-extracted layout (pixel_rc.spice, made by RC=1 scripts/pex.sh pixel).
* Differences from Tests/bias: test_ack is instantiated here (the layout does not contain it), the photodiode
* subckt is not added (the extracted netlist already has the photodiode diode on Vpd), and internal nodes are
* probed by their extracted net names (e.g. preamp_0.Vpr). Re-extract after layout changes.
*
* Bias harness: full DVS pixel attached, edit the bias values below.
*
* Same structure and bias values as tb_dvs_handshake_small (full DVS pixel, start-up reset on the forceReset input, off-pixel
* pull-ups, real photodiode in parallel with the photocurrent source). RA and CA come from test_ack inside the pixel, so events reset the
* change amplifier on their own through the reset cell.
*
* Run from this folder:
*   Xyce BiasHarness.sp
*   gnuplot bias_plot.gp      (writes bias_plot.png)
* Sweep: python plot_sweep.py   (one folder of PNGs per swept bias, in sweep_plots/)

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

* ---- sweep: use ONE .step line, comment out the rest ----
* Each step is a full transient run. To sweep a different bias, comment out the active
* line and uncomment the one you want. Edit the list of values as needed.
*.step VIpr_val LIST 0.3 0.5 0.7 0.9 1.1 1.3

*.step Vcasc_val  LIST 0.3 0.5 0.7 0.9 1.1 1.3

*.step Vg_fb_val LIST 1.0 1.1 1.2

*.step VIdiff_val LIST 0.1 0.3 0.5 0.7 0.9 1.1

*.step VIon_val   LIST 0.1 0.2 0.3 0.4 0.5 0.6

*.step VIoff_val  LIST 0.1 0.2 0.3 0.4 0.5 0.6
*.step Vref_val   LIST 1.2 1.3 1.4 1.5 1.6

*.step VIprMirr_val LIST 0.30 0.32 0.35 0.38 0.40
*.step VIprBuff_val LIST 0.3 0.4 0.5

* To sweep two biases at once, leave two .step lines active (they nest: every combination runs).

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

* ---- photocurrent: triangle in log intensity, pulled from Vpd to ground ----
* V(tri) is in decades: I = Idark * (10^V(tri) - 1), about 0 at tri = 0 (the photodiode's own leakage is the dark current). Held at 0 until 2 ms
* so the start-up reset finishes first, then a triangle 0 -> 6 -> 0 V ending at 200 ms,
* so the photocurrent sweeps 0 -> Idark*1e6 -> 0 (change the 6 to change the decades).
.param Idark = 1e-14
Vtri tri 0 PWL 0 0 2m 0 101m 6 200m 0

* Dc or Stepped versions of photocurrent
.param Ldec = 0
*Vtri tri 0 DC {Ldec}
*10 fA, 1 pA, 100 pA, 10 nA
*.step Ldec LIST 0 2 4 6

Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
* xpd Vpd photodiode   (already in pixel_rc.spice as D0)

* Column order matters: bias_plot.gp reads these by column number.
* cols 3-10: biases and Vpd; cols 11-14: pixel signals; col 15: photocurrent; col 16: nRstChAmp; col 17: rstMirrAmp
.print tran file=bias.plot format=gnuplot v(Vcasc) v(Vg_fb) v(VIpr) v(VIdiff) v(VIon) v(VIoff) v(reset) v(Vpd) v(xpixel:preamp_0.Vpr) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) i(Bph) v(xpixel:reset_0.nRstChAmp) v(xpixel:reset_0.rstMirrAmp)

* CSV copy for analysis, with the handshake signals (RR, RA, CA);
* the bias columns at the end identify which .step each row belongs to.
.print tran file=bias.csv format=csv v(Vpd) i(Bph) v(xpixel:preamp_0.Vpr) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(xpixel:reset_0.nRstChAmp) v(reset) v(RR) v(RA) v(CA) v(Vcasc) v(Vg_fb) v(VIpr) v(VIdiff) v(VIon) v(VIoff)

.tran 1u 200m 0 20u

.end
