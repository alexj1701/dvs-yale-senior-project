* DC sweep of VIdiff over a narrow window: Vdiff (the champ's reset level) is moved up and down around its
* set-point value by a few contrast steps, to see how VON, VnOFF and nRstChAmp respond, full pixel attached.
* The champ is held in reset (reset fixed at 1.8 V), so Vdiff is the reset level set by VIdiff.
* Plot against Vdiff: 1 contrast step of 0.05 decade is about 72 mV of Vdiff at the idle level (measured in
* the fast-step transient test, champ gain about -22), so the window below spans roughly +/-4 steps.
*
* Run from this folder:
*   Xyce tb_vidiff_vs_von_vnoff_dc.sp
*   gnuplot window_plot.gp      (writes window_plot.png)

* options, supplies, models, pixel.spice
.inc ../../../common.inc

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel
* ---- bias voltages: edit the .param values here ----
.param Vcasc_val  = .8
.param Vg_fb_val  = 1.15
.param VIpr_val   = .74
.param VIdiff_val = .40
.param VIon_val   = .48
.param VIoff_val  = .32
* Vref: gate bias of the weak pFET in the reset cell's pull-up (1.4 V = weakly inverted)
.param Vref_val   = 1.4

vcasc0      Vcasc       GND DC {Vcasc_val}
vgfb0       Vg_fb       GND DC {Vg_fb_val}
vipr0       VIpr        GND DC {VIpr_val}
vidiff0     VIdiff      GND DC {VIdiff_val}
vion0       VIon        GND DC {VIon_val}
vioff0      VIoff       GND DC {VIoff_val}
vref0       Vref        GND DC {Vref_val}

* reset held high: champ in reset (nRstChAmp low)
Vreset      reset       GND DC 1.8

* ---- remaining pixel inputs (the pixel has the handshake testbench test_ack inside it) ----
.param VIoffh_val  = 0.8
vioffh0     VIoffh      GND DC {VIoffh_val}

* rGND: ground return of the reset cell's pull-down switches
.param rGND_val    = 0
vrgnd0      rgnd        GND DC {rGND_val}

* DVS biases
.param VIprMirr_val = 0.35
.param VIprBuff_val = 0.4
viprmirr0   VIprMirr    GND DC {VIprMirr_val}
viprbuff0   VIprBuff    GND DC {VIprBuff_val}

* Bypass of the preamp: 0 = use the preamp, 1 = bypass it
.param byp_val = 0
vbyp0       byp         GND DC {byp_val}

* DC convergence aids: binning, TX and CSel at 1.8 V so no node floats (no effect on the comparators). CRes stays 0.
.param enableBinning_val = 1.8
.param CRes_val = 0
.param TX_val   = 1.8
.param CSel_val = 1.8
vnenbin0    enableBinning GND DC {enableBinning_val}
vcres0      CRes        GND DC {CRes_val}
vtx0        TX          GND DC {TX_val}
vcsel0      CSel        GND DC {CSel_val}

* off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down
.param Rpu = 100k
.param Cload = 50f
Rrr    Vdd RR    {Rpu}
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* dark current on the photodiode node, so Vpd has a DC path
.param Idark = 1e-14
Iph  Vpd GND DC {Idark}

* sweep VIdiff
.dc vidiff0 0.2 0.56 0.001
* columns: 1 = VIdiff, 2 = Vdiff, 3 = nRstChAmp, 4 = VON, 5 = VnOFF
.print dc file=window.csv format=csv v(VIdiff) v(xpixel:xpc0:vdiff) v(xpixel:nrstchamp) v(xpixel:von) v(xpixel:vnoff)

.end
