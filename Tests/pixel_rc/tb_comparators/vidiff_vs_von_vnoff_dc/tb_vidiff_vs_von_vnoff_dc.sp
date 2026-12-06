* DC sweep of VIdiff over a narrow window: Vdiff (the champ's reset level) is moved up and down around its
* set-point value, to see how VON, VnOFF and nRstChAmp respond, full RC-extracted pixel attached.
*
* RC-extracted pixel (pixel_rc.spice, made by RC=1 scripts/pex.sh pixel); the comparator outputs and the champ nodes are probed by
* their extracted net names. Bias values are the ones used by the other pixel_rc tests.
* The champ is held in reset (reset fixed at 1.8 V), so Vdiff is the reset level set by VIdiff.
* Plot against Vdiff: window_plot.gp marks contrast steps with the Vdiff change per step measured earlier in the
* fast-step transient test (d05, d10, d20); re-measure those for the RC pixel and update them in the gp.
*
* The DC convergence aids are the same as in the photoreceptor DC tests: binning, TX and CSel at 1.8 V so no node floats, and
* the start-up/event circuit is not needed (reset held at 1.8 V).
*
* Run from this folder (as the container user):
*   Xyce tb_vidiff_vs_von_vnoff_dc.sp
*   gnuplot window_plot.gp      (writes window_plot.png)

* options, supplies, models, pixel.spice
.inc ../../../../common.inc
.inc ../../../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param VIpr_val    = 0.9
.param VIdiff_val  = .4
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
* DC convergence aid: 1.8 V turns the binning switches on, tying Vpd_bin and Vpr_bin to Vpd and Vpr (no effect on the comparators).
.param enableBinning_val = 1.8

vnenbin0    enableBinning GND DC {enableBinning_val}

* ---- APS global shutter ----
* DC convergence aid: TX and CSel at 1.8 V connect the APS internal nodes to Vpd. CRes stays 0.
.param CRes_val = 0
.param TX_val   = 1.8
.param CSel_val = 1.8

vcres0      CRes        GND DC {CRes_val}
vtx0        TX          GND DC {TX_val}
vcsel0      CSel        GND DC {CSel_val}

* ---- reset ----
* held at 1.8 V: rstMirrAmp high and nRstChAmp low (champ and preamp mirror in reset) at every point of the sweep
Vreset reset GND DC 1.8

* ---- off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down ----
.param Rpu = 100k
.param Cload = 50f
Rrr    Vdd RR    {Rpu}
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* dark current on the photodiode node, so Vpd has a DC path (the photodiode diode itself is in pixel_rc.spice)
.param Idark = 1e-14
Iph Vpd GND DC {Idark}

* sweep vidiff0
.dc vidiff0 0.2 0.56 0.001
* columns: 1 = VIdiff, 2 = Vdiff, 3 = nRstChAmp, 4 = VON, 5 = VnOFF
.print dc file=window.csv format=csv v(VIdiff) v(xpixel:comparators_0.Vdiff) v(xpixel:reset_0.nRstChAmp) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF)

.end
