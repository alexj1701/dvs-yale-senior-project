* AC analysis of the OTA buffer inside the RC-extracted pixel, with a VIprBuff (tail bias) sweep.
*
* The OTA buffer is the unity-gain follower between the preamp output (VprAmp = xpixel:preamp_0.out) and its output
* (VprBuff = xpixel:VprBuff), loaded by the real change-amplifier input. Its internal nodes cannot be driven from outside the
* pixel, so a small AC current is injected at the photodiode (Vpd) and the response of the OTA is taken as the ratio of the
* two internal nodes it sits between: H = V(VprBuff) / V(VprAmp). The OTA input is a gate, so it does not load VprAmp, and the
* ratio is independent of the gain of the stages before it. The -3 dB corner is computed in tb_ota_ac_temp.gp.
*
* The pixel is held in reset (reset = 1.8 V), as in the DC photoreceptor tests, so the preamp mirror and change amplifier have a
* defined DC operating point. The change amplifier is therefore in reset while it loads VprBuff.
*
* This is the temperature version of ../tb_ota_ac: the same circuit and biases, repeated at each temperature in the .step TEMP
* line. Xyce records the temperature and VIprBuff of every run in tb_ota_ac_temp.sp.res; tag_steps.awk adds them to the csv.
*
* Run from this folder (as the container user):
*   Xyce tb_ota_ac_temp.sp
*   gnuplot tb_ota_ac_temp.gp      (writes the f_cut graph, tb_ota_ac_temp.png, and prints f_cut per step)
* If you change either .step list below, change the temps / vals lists at the top of tb_ota_ac_temp.gp to match.

* options, supplies, models, pixel.spice
.inc ../../common.inc
* RC-extracted pixel; test_ack is a separate instance on its own supply (see xta0 below)
.inc ../../pixel_rc.spice
.inc ../test_ack_sep.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench on its own supply, so I(vpwr0) is the pixel alone
xta0 RR CRON CROFF RA CA vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 0.9
.param VIpr_val    = 0.9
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
.param rGND_val    = 0
vrgnd0      rgnd        GND DC {rGND_val}

* ---- DVS biases ----
* VIprBuff_val is the stepped OTA tail bias (see .step below)
.param VIprMirr_val = 0.35
.param VIprBuff_val = 0.4

viprmirr0   VIprMirr    GND DC {VIprMirr_val}
viprbuff0   VIprBuff    GND DC {VIprBuff_val}

* Bypass of the preamp: 0 = use the preamp, 1 = bypass it
.param byp_val = 0

vbyp0       byp         GND DC {byp_val}

* ---- binning ----
* DC convergence aid: 1.8 V turns the binning switches on, which ties Vpd_bin and Vpr_bin to Vpd and Vpr (see the DC tests).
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
* held at 1.8 V so rstMirrAmp is high and nRstChAmp is low (preamp mirror and change amplifier in reset) at the operating point
Vreset reset GND DC 1.8

* ---- off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down ----
.param Rpu = 100k
.param Cload = 50f
Rrr    vddta RR    {Rpu}
Rcron  vddta CRON  {Rpu}
Rcroff vddta CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: DC level, plus a 1 A AC current into Vpd as the small-signal stimulus ----
* (the AC magnitude is arbitrary: only the ratio of two nodes is used)
.param Idark = 1e-14
.param tri_val = 3
Bph  Vpd GND I={Idark*(exp(tri_val*2.302585) - 1)}
Iac  Vpd GND DC 0 AC 1p
* ---- sweep: VIprBuff_val (V). Edit the list as needed. ----
.step VIprBuff_val LIST 0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4

* ---- temperature (C): TEMP is stepped directly, as in Tests/tb_dvs/preamp/tb_leak_path ----
.step TEMP LIST 27 55 85

* An AC print cannot carry the step values (a DC source such as Btid in tb_leak_path has no AC value), so tag_steps.awk takes
* them from the .res file instead.
* columns: 1 = frequency, 2 = |VprBuff|, 3 = phase of VprBuff (deg), 4 = |VprAmp|, 5 = phase of VprAmp (deg)
.print ac file=tb_ota_ac_temp.csv format=csv vm(xpixel:VprBuff) vp(xpixel:VprBuff) vm(xpixel:preamp_0.out) vp(xpixel:preamp_0.out)

* 20 points per decade from 1 mHz to 10 MHz
.ac dec 20 1m 10Meg

.end
