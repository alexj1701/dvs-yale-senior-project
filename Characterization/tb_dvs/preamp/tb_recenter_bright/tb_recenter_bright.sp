* Recentering test of the full DVS pixel at a bright (5.8 decades) light level: shows the current into the preamp mirror capacitor (xM8 on Vmirr1, measured as the drain current of the reset switch xM7_Npass)
* and how long VprAmp and Vdiff take to recenter after one event. The light is held at 5.8 decades above Idark, then given one
* small step (+0.03 decade over 0.2 ms, one ON event) at 20 ms and held. V(tri) is in decades above Idark.
* Edit the PWL below to change the level, the time or the size of the event step.
*
* RA and CA come from the test_ack cell inside the pixel. reset is forced high from t = 0 to 1 ms (start-up reset).
* The bias and parameters are copied from tb_dark.sp.
*
* Run from this folder (as the container user):
*   Xyce tb_recenter_bright.sp
*   gnuplot tb_recenter_bright.gp      (writes tb_recenter_bright.png)
* Zoom on the event:
*   gnuplot -e "t0=18; t1=40; out='tb_recenter_bright_zoom.png'" tb_recenter_bright.gp

* options, supplies, models, pixel.spice
.inc ../../../../common.inc
* RC-extracted pixel; test_ack is a separate instance on its own supply (see xta0 below)
.inc ../../../../pixel_rc.spice
.inc ../../../../Characterization/test_ack_sep.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb Vipr Vidiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench on its own supply, so I(vpwr0) is the pixel alone
xta0 RR CRON CROFF RA CA vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 0.9
.param Vipr_val    = 0.74
.param Vidiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.275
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
Rrr    vddta RR    {Rpu}
Rcron  vddta CRON  {Rpu}
Rcroff vddta CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: bright (5.8 decades), one event at 20 ms ----
.param Idark = 1e-14

Vtri tri 0 PWL 0 5.8  20m 5.8  20.2m 5.83  100m 5.83

xpd Vpd photodiode
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}

* columns: 1 = time, 2 = tri, 3 = VprAmp, 4 = Vdiff, 5 = ImirrCap (current into the mirror capacitor = drain current of xM7_Npass, positive when charging Vmirr1), 6 = Vmirr1, 7 = rstMirrAmp, 8 = nRstChAmp,
*          9 = VON, 10 = VnOFF, 11 = RA, 12 = CA, 13 = Vpr
.print tran file=tb_recenter_bright.csv format=csv v(tri) v(xpixel:preamp_0.out) v(xpixel:comparators_0.vdiff) v(xpixel:preamp_0.vmirr1) v(xpixel:reset_0.rstmirramp) v(xpixel:reset_0.nrstchamp) v(xpixel:on_handler_0.von) v(xpixel:off_handler_0.vnoff) v(RA) v(CA) v(xpixel:preamp_0.vpr)

* DC start-up guess for the preamp mirror nodes. With the reset switch xM7 body tied to Vmirr0 (pixel.spice), Vmirr1 has no strong DC path
* to ground, and the operating point can land on an unphysical solution (Vmirr1 of about 144 V, which is 144 fA through gmin = 1e-15 S)
* where the switch is off even though its gate is at 1.8 V. These starting values steer it to the physical one (switch on, Vmirr1 = Vmirr0).
*.nodeset v(xpixel:preamp_0.Vmirr0)=0.8 v(xpixel:preamp_0.Vmirr1)=0.8

* Max step 20 us so the events and the recentering are resolved without making the 100 ms run too large.
.tran 0.1u 100m 0 20u

.end
