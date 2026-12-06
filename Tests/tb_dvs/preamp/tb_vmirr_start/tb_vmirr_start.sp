* Short start-up run of the full pixel at the bright level to find out why Vmirr1 reads 144 V in the first rows of tb_recenter_bright.csv
* and why that transient fails near 69 us. It prints the preamp mirror nodes and the reset switch xM7's terminal currents for the first 100 us only.
* Copy of tb_recenter_bright.sp with the same biases; only the .print and .tran lines differ, and the .nodeset is left out so the raw DC solution is seen.
* If Vmirr0 is about 0.8 V, rstMirrAmp is about 1.8 V and Vmirr1 is still huge, compare with tb_preamp_dc.csv, where the preamp alone is fine.
*
* Run from this folder:  Xyce tb_vmirr_start.sp   (then look at tb_vmirr_start.csv)

* options, supplies, models, pixel.spice
.inc ../../../../common.inc

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 0.9
.param VIpr_val    = 0.74
.param VIdiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.275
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
.param VIprMirr_val = 0.32
.param VIprBuff_val = 0.4

viprmirr0   VIprMirr    GND DC {VIprMirr_val}
viprbuff0   VIprBuff    GND DC {VIprBuff_val}

* Bypass of the preamp: 0 = use the preamp, Vdd = bypass it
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
Rrr    Vdd RR    {Rpu}
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: bright (5.8 decades), one event at 20 ms ----
.param Idark = 1e-14
Vtri tri 0 PWL 0 5.8  20m 5.8  20.2m 5.83  100m 5.83
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
xpd Vpd photodiode

* columns: 1 = time, 2 = Vmirr0, 3 = Vmirr1, 4 = rstMirrAmp, 5 = Vpr, 6 = VprAmp, 7 = id(xM7), 8 = is(xM7), 9 = ib(xM7), 10 = ig(xM4, Mmirr gate)
.print tran file=tb_vmirr_start.csv format=csv v(xpixel:xpc0:xpa0:vmirr0) v(xpixel:xpc0:xpa0:vmirr1) v(xpixel:rstmirramp) v(xpixel:xpc0:vpr) v(xpixel:xpc0:vpramp) id(xpixel:xpc0:xpa0:xM7_Npass:msky130_fd_pr__nfet_01v8) is(xpixel:xpc0:xpa0:xM7_Npass:msky130_fd_pr__nfet_01v8) ib(xpixel:xpc0:xpa0:xM7_Npass:msky130_fd_pr__nfet_01v8) ig(xpixel:xpc0:xpa0:xM4_Npass:msky130_fd_pr__pfet_01v8)

* First 100 us only, fine steps
.tran 10n 100u 0 100n

.end
