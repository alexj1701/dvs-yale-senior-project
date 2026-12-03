* Drift test: same circuit, bias and light ramp as tb_viprmirr_sweep, but with VIprMirr held at 0.3 V (no .step).
* Light is held at 3 decades above Idark (10 pA), then ramped up 0.03 decade from 10 to 12 ms, and held to 100 ms.
* Recorded: VprBuff, VprAmp, Vmirr1 (preamp mirror gate) and X (the node "a" between the two change-amplifier caps, cx3_0 and cx4_1).
*
* reset is forced high from t = 0 to 1 ms (start-up reset), then released to the reset cell and the pixel settles at the initial
* light level. RA and CA come from the test_ack cell inside the pixel.
*
* Run from this folder (as the container user):
*   Xyce tb_drift.sp
*   gnuplot tb_drift.gp      (writes tb_drift.png)

* options, supplies, models, pixel.spice
.inc ../../../common.inc
* RC-extracted pixel; test_ack is a separate instance on its own supply (see xta0 below)
.inc ../../../pixel_rc.spice
.inc ../../../Characterization/test_ack_sep.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb Vipr Vidiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench on its own supply, so I(vpwr0) is the pixel alone
xta0 RR CRON CROFF RA CA vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param Vipr_val    = 0.74
.param Vidiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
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
Rrr    vddta RR    {Rpu}
Rcron  vddta CRON  {Rpu}
Rcroff vddta CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: V(tri) in decades above Idark (I = Idark * 10^V(tri)); 3 decades = 10 pA ----
* Starts at 3 decades and ramps linearly up to 3.0074 from 10 ms (halfway through the 20 ms run) to 12 ms. PWL values are literals:
* edit the time,decade pairs below to change the ramp.
.param Idark = 1e-14
Vtri tri 0 PWL 0 3  10m 3  12m 3.03  20m 3.03 100m 3.03
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
xpd Vpd photodiode

* columns: 1 = time, 2 = VprBuff, 3 = VprAmp, 4 = Vmirr1, 5 = X (node a in champ, between cx3_0 and cx4_1)
.print tran file=tb_drift.csv format=csv v(xpixel:vprbuff) v(xpixel:preamp_0.out) v(xpixel:preamp_0.vmirr1) v(xpixel:champ_0.a)

.tran 1u 100m 0 20u

.end
