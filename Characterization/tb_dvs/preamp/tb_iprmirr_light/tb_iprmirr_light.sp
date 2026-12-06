* Full pixel with a slow photocurrent ramp from 0 to 6 decades above Idark (10 fA -> 10 nA) and back down to 0 decades.
* Only two things are recorded: the light level (tri, in decades) and IprMirr (drain current of xM6_Npass in the preamp).
* The photocurrent is held at Idark until 2 ms, ramps linearly (in decades) to 6 decades at 302 ms, is held for 2 ms,
* then ramps back to 0 decades at 604 ms.
*
* reset is forced high from t = 0 to 1 ms (start-up reset), then released. RA and CA come from the test_ack cell inside the pixel.
*
* Run from this folder (as the container user):
*   Xyce tb_iprmirr_light.sp
*   gnuplot tb_iprmirr_light.gp      (writes tb_iprmirr_light.png)

* options, supplies, models, pixel.spice
.inc ../../../../common.inc
* RC-extracted pixel; test_ack is a separate instance on its own supply (see xta0 below)
.inc ../../../../pixel_rc.spice
.inc ../../../../Characterization/test_ack_sep.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench on its own supply, so I(vpwr0) is the pixel alone
xta0 RR CRON CROFF RA CA vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 0.4
.param VIpr_val    = .74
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
.param rGND_val    = 0
vrgnd0      rgnd        GND DC {rGND_val}

* ---- DVS biases (preamplifier) ----
.param VIprMirr_val = 0.4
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

* ---- photocurrent: V(tri) in decades above Idark (I = Idark * 10^V(tri)), 0 -> 6 -> 0 decades ----
.param Idark = 1e-14
Vtri tri 0 PWL 0 0  2m 0  302m 6  304m 6  604m 0
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* real photodiode (diode junction + extracted parasitics) in parallel with the behavioural photocurrent source above
xpd Vpd photodiode

* columns: 1 = time, 2 = tri (decades above Idark), 3 = IprMirr (drain current of xM6_Npass in the preamp)
.print tran file=tb_iprmirr_light.csv format=csv v(tri)

* Max step 100 us keeps the output small over the slow 604 ms run.
.tran 1u 604m 0 2m

.end
