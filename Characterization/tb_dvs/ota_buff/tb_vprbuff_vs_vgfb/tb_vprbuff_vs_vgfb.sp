* DC sweep of Vg_fb with the light held constant: preamp output (VprAmp) and OTA buffer output (VprBuff), full pixel attached.
*
* Run from this folder:
*   Xyce tb_vprbuff_vs_vgfb.sp
*   gnuplot tb_vprbuff_vs_vgfb.gp      (writes tb_vprbuff_vs_vgfb.png)

* options, supplies, models, pixel.spice
.inc ../../../../common.inc
* RC-extracted pixel; test_ack is a separate instance on its own supply (see xta0 below)
.inc ../../../../pixel_rc.spice
.inc ../../../../Characterization/test_ack_sep.spice

* DC convergence aid to try if the DC solve still fails (larger gmin ties every node to ground more strongly):
*.options device gmin=1e-12

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb Vipr Vidiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench on its own supply, so I(vpwr0) is the pixel alone
xta0 RR CRON CROFF RA CA vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1.15
.param Vipr_val    = .74
.param Vidiff_val  = .40
.param VIon_val    = .42
.param VIoff_val   = .38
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
.param rGND_val    = 0
vrgnd0      rgnd        GND DC {rGND_val}

* ---- DVS biases ----
.param VIprMirr_val = 0.3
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


* ---- reset ----
* reset is the pixel's active-high forceReset input. In this DC test it is held at 1.8 V, so the internal rstMirrAmp is held high and
* nRstChAmp is held low (preamp mirror and change amplifier in reset) at every point. The behavioral start-up/event/delay
* circuit the transient tests use is not needed here (it was disabled with EventEn = 0 and only adds nodes and B sources).
Vreset reset GND DC 1.8

* ---- off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down (RA and CA come from test_ack inside the pixel) ----
.param Rpu = 100k
.param Cload = 50f
Rrr    vddta RR    {Rpu}
Rcron  vddta CRON  {Rpu}
Rcroff vddta CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: constant, V(tri) in decades above Idark (I = Idark * 10^V(tri)); 3 decades = 10 pA ----
.param Idark = 1e-14
.param Ldec  = 3
Vtri tri 0 DC {Ldec}
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
xpd Vpd photodiode

* Vg_fb sweep: the DC value of the vgfb0 source is swept. Edit the start, stop and step as needed.
.dc vgfb0 0.3 1.5 0.01
* columns: 1 = Vg_fb, 2 = Vpd, 3 = Vpr, 4 = VprAmp (preamp output), 5 = VprBuff (OTA buffer output)
.print dc file=tb_vprbuff_vs_vgfb.csv format=csv v(Vg_fb) v(Vpd) v(xpixel:preamp_0.vpr) v(xpixel:preamp_0.out) v(xpixel:vprbuff)

.end
