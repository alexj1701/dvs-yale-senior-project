* Binning test, step 1: 2x2 pixel array (extracted layout, parasitic caps), outputs of the FIRST pixel only.
* Same stimulus as tb_dvs_handshake_small: light steps up 0.2 decade at a time from tri = 0 to 6 (steps at 10, 20, ... 300 ms),
* then back down to 0 (steps at 310, ... 610 ms), 1 us edges, 10 ms hold. V(tri) is in decades above Idark.
*
* ALL FOUR photodiodes get the same photocurrent (Bph00..Bph11 below).
* Only pixel 00 (the pixel at the layout origin, instance pixel_wired_0[0|0]) is allowed to fire:
* its reset is pulsed at start-up as usual, the other three have forceReset held high (rstOthers_val) so they never request.
* Handshake: one test_ack_sep serves pixel 00 (RR_r0, CRON_c0, CROFF_c0 -> RA_r0, CA_c0). The lines of row 1 / column 1 just float high.
* Set enableBinning_val = 1 to bin the four photoreceptors, 0 to leave them independent (the array should then match the single pixel).
*
* Netlist: run  python make_array_netlist.py  after re-extracting (scripts/pex.sh pixel_array_2x2) to (re)write pixel_array_2x2_pex.spice.
* Run from this folder (as the container user):
*   Xyce tb_binning_first_pixel.sp
*   gnuplot tb_binning_first_pixel.gp      (writes tb_binning_first_pixel.png)

.inc ../../common.inc
* extracted array (the layout holds the photodiodes, so there is no separate photodiode instance here)
.inc pixel_array_2x2_pex.spice
.inc ../test_ack_sep.spice

* port order is the (sorted) port list of the subckt in pixel_array_2x2_pex.spice
xarr CA_c0 CA_c1 CROFF_c0 CROFF_c1 CRON_c0 CRON_c1 CRes Csel RA_r0 RA_r1 RR_r0 RR_r1 TX VIoff VIoffh VIon VIprBuff VIprMirr Vcasc Vg_fb Vidiff Vipr Vpd_p00 Vpd_p01 Vpd_p10 Vpd_p11 Vref apsOut_r0 apsOut_r1 byp enableBinning rGND reset_p00 reset_p01 reset_r1 pixel_array_2x2
* handshake testbench on its own supply
xta0 RR_r0 CRON_c0 CROFF_c0 RA_r0 CA_c0 vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param Vipr_val    = 0.74
.param Vidiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
.param Vref_val    = 1.2
.param VIoffh_val  = 0.8
.param rGND_val    = 0.15
.param VIprMirr_val = 0.35
.param VIprBuff_val = 0.4
.param byp_val = 0
.param enableBinning_val = 0
* reset level of pixels 01, 10 and 11: 1.8 = forced into reset (no events), 0 = running like pixel 00
.param rstOthers_val = 1.8
.param CRes_val = 0
.param TX_val   = 0
.param CSel_val = 0

vcasc0      Vcasc       GND DC {Vcasc_val}
vgfb0       Vg_fb       GND DC {Vg_fb_val}
vipr0       Vipr        GND DC {Vipr_val}
vidiff0     Vidiff      GND DC {Vidiff_val}
vion0       VIon        GND DC {VIon_val}
vioff0      VIoff       GND DC {VIoff_val}
vref0       Vref        GND DC {Vref_val}
vioffh0     VIoffh      GND DC {VIoffh_val}
vrgnd0      rGND        GND DC {rGND_val}
viprmirr0   VIprMirr    GND DC {VIprMirr_val}
viprbuff0   VIprBuff    GND DC {VIprBuff_val}
vbyp0       byp         GND DC {byp_val}
vnenbin0    enableBinning GND DC {enableBinning_val}
vcres0      CRes        GND DC {CRes_val}
vtx0        TX          GND DC {TX_val}
vcsel0      Csel        GND DC {CSel_val}

* ---- start-up reset of pixel 00 (active-high forceReset, held from t = 0 so the DC point sees it, released at 1 ms) ----
Vreset00 reset_p00 GND PWL 0 1.8  1m 1.8  1.00001m 0
* ---- pixels 01, 10 and 11 held in reset the whole run (reset_r1 is shared by pixels 10 and 11) ----
Vreset01 reset_p01 GND DC {rstOthers_val}
Vreset1  reset_r1  GND DC {rstOthers_val}

* ---- off-pixel pull-ups: the handlers only pull RR, CRON and CROFF down ----
.param Rpu = 100k
.param Cload = 50f
Rrr0    vddta RR_r0    {Rpu}
Rrr1    vddta RR_r1    {Rpu}
Rcron0  vddta CRON_c0  {Rpu}
Rcron1  vddta CRON_c1  {Rpu}
Rcroff0 vddta CROFF_c0 {Rpu}
Rcroff1 vddta CROFF_c1 {Rpu}
Crr0    RR_r0    GND {Cload}
Crr1    RR_r1    GND {Cload}
Ccron0  CRON_c0  GND {Cload}
Ccron1  CRON_c1  GND {Cload}
Ccroff0 CROFF_c0 GND {Cload}
Ccroff1 CROFF_c1 GND {Cload}

* ---- photocurrent: the same staircase into all four photodiodes ----
.param Idark = 1e-14
Vtri tri 0 PWL  0 0  10m 0  10.001m 0.2  20m 0.2  20.001m 0.4  30m 0.4  30.001m 0.6  40m 0.6  40.001m 0.8  50m 0.8  50.001m 1  60m 1 60.001m 1.2  70m 1.2  70.001m 1.4  80m 1.4  80.001m 1.6  90m 1.6  90.001m 1.8  100m 1.8  100.001m 2  110m 2  110.001m 2.2  120m 2.2 120.001m 2.4  130m 2.4  130.001m 2.6  140m 2.6  140.001m 2.8  150m 2.8  150.001m 3  160m 3  160.001m 3.2  170m 3.2  170.001m 3.4 180m 3.4  180.001m 3.6  190m 3.6  190.001m 3.8  200m 3.8  200.001m 4  210m 4  210.001m 4.2  220m 4.2  220.001m 4.4  230m 4.4 230.001m 4.6  240m 4.6  240.001m 4.8  250m 4.8  250.001m 5  260m 5  260.001m 5.2  270m 5.2  270.001m 5.4  280m 5.4  280.001m 5.6 290m 5.6  290.001m 5.8  300m 5.8  300.001m 6  310m 6  310.001m 5.8  320m 5.8  320.001m 5.6  330m 5.6  330.001m 5.4  340m 5.4 340.001m 5.2  350m 5.2  350.001m 5  360m 5  360.001m 4.8  370m 4.8  370.001m 4.6  380m 4.6  380.001m 4.4  390m 4.4  390.001m 4.2 400m 4.2  400.001m 4  410m 4  410.001m 3.8  420m 3.8  420.001m 3.6  430m 3.6  430.001m 3.4  440m 3.4  440.001m 3.2  450m 3.2 450.001m 3  460m 3  460.001m 2.8  470m 2.8  470.001m 2.6  480m 2.6  480.001m 2.4  490m 2.4  490.001m 2.2  500m 2.2  500.001m 2  510m 2 510.001m 1.8  520m 1.8  520.001m 1.6  530m 1.6  530.001m 1.4  540m 1.4  540.001m 1.2  550m 1.2  550.001m 1  560m 1  560.001m 0.8 570m 0.8  570.001m 0.6  580m 0.6  580.001m 0.4  590m 0.4  590.001m 0.2  600m 0.2  600.001m 0  610m 0
Bph00 Vpd_p00 GND I={Idark*(exp(V(tri)*2.302585) - 1)}
Bph01 Vpd_p01 GND I={Idark*(exp(V(tri)*2.302585) - 1)}
Bph10 Vpd_p10 GND I={Idark*(exp(V(tri)*2.302585) - 1)}
Bph11 Vpd_p11 GND I={Idark*(exp(V(tri)*2.302585) - 1)}

* columns (same as tb_dvs_handshake_small): 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset, 9 = RR, 10 = CRON,
*          11 = CROFF, 12 = RA, 13 = CA, 14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp, 18 = Vmirr1   (all of pixel 00)
.print tran file=tb_binning_first_pixel.csv format=csv v(tri) v(Vpd_p00) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.in_50_6) v(xarr:pixel_wired_0_0_0.pixel_0.champ_0.out) v(xarr:pixel_wired_0_0_0.pixel_0.on_handler_0.von) v(xarr:pixel_wired_0_0_0.pixel_0.off_handler_0.vnoff) v(reset_p00) v(RR_r0) v(CRON_c0) v(CROFF_c0) v(RA_r0) v(CA_c0) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.out) v(xarr:pixel_wired_0_0_0.pixel_0.vprbuff) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.in_52_6) v(xarr:pixel_wired_0_0_0.pixel_0.champ_0.in_52_6) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.vmirr1)

.tran 0.1u 620m 0 20u

.end
