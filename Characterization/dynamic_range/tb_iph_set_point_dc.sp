* Dynamic range, static (DC) part: photocurrent sweep of the RC-extracted pixel, from below the dark current to microamps,
* at the NCT test's bias point. The photoreceptor (Vpr) is logarithmic only over part of this
* range; dr.py finds where it still has a usable volts-per-decade slope. The pixel is held in reset, so VprAmp and VprBuff show
* the preamp's re-centred level at each light level, not its gain: this test does not cover the preamp or event generation.
*
* Run from this folder (as the container user):
*   Xyce tb_iph_set_point_dc.sp      (writes iph.csv)
*   python3 dr.py                    (prints the dynamic range, writes dr_slopes.csv)
*   gnuplot iph_plot.gp              (writes iph_plot.png)

.inc ../../common.inc
.inc ../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb Vipr Vidiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: same as Characterization/tb_nct ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param Vipr_val    = 0.9
.param Vidiff_val  = .4
.param VIon_val    = 0.4308
.param VIoff_val   = 0.3976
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
* DC convergence aid: 1.8 V turns the binning switches on, which ties Vpd_bin and Vpr_bin to Vpd and Vpr. With 0 V they are
* floating nodes (only off switches attached), which can make the DC operating point singular. Binning has no effect on
* Vpr or Vpd in DC, so this does not change the photoreceptor result.
.param enableBinning_val = 1.8

vnenbin0    enableBinning GND DC {enableBinning_val}

* ---- APS global shutter ----
* DC convergence aid: TX and CSel at 1.8 V connect the APS internal nodes and apsOut to Vpd and to each other, so they are
* not floating. CRes stays 0 so the reset switch does not pull Vpd up to Vdd.
.param CRes_val = 0
.param TX_val   = 1.8
.param CSel_val = 1.8

vcres0      CRes        GND DC {CRes_val}
vtx0        TX          GND DC {TX_val}
vcsel0      CSel        GND DC {CSel_val}

* ---- reset held on for the DC solution (the preamp is in its re-centring state) ----
Vreset reset GND DC 1.8

* ---- off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down (RA and CA come from test_ack inside the pixel) ----
.param Rpu = 100k
.param Cload = 50f
Rrr    Vdd RR    {Rpu}
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent ----
* V(lgi) = log10 of the photocurrent in amps, so I = 10^V(lgi). No "- 1": the source is the whole photocurrent. The dark
* current comes from the photodiode model already in pixel_rc.spice (D0), in parallel with this source, and sets the low end.
Vlgi lgi 0 DC -11
Bph  Vpd GND I={exp(V(lgi)*2.302585)}

* 0.1 fA to 1 uA, 10 points per decade
.dc Vlgi -16 -6 0.1

* columns: 1 = log10(Iph), 2 = Vpr (photoreceptor), 3 = VprAmp (preamp), 4 = VprBuff (buffer), 5 = Vpd
.print dc file=iph.csv format=csv v(lgi) v(xpixel:preamp_0.Vpr) v(xpixel:preamp_0.out) v(xpixel:VprBuff) v(Vpd)

.end
