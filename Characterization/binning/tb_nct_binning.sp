* Binning test, step 2: small-step response (NCT) of the FIRST pixel of the 2x2 array, binning enabled.
* Light is held at tri0 decades above Idark while the pixel settles (reset on pixel 00 releases at 1 ms), then moves in small steps:
*   20 ms +d, 30 ms +d, 40 ms +d, 50 ms -d, 60 ms -d, 70 ms -d, run ends at 80 ms   (1 us edges, 10 ms hold)
* with d = 0.05 decade (about 12 % contrast) and tri0 = 3 decades. To change them, edit the PWL line below (PWL values must be literals).
* ALL FOUR photodiodes get the same photocurrent. Pixels 01, 10 and 11 are held in reset (rstOthers_val) so only pixel 00 fires.
* Run:  Xyce tb_nct_binning.sp ; gnuplot tb_nct_binning.gp   (columns are the same as tb_binning_first_pixel)
* For the unbinned reference:  Xyce -param enableBinning_val=0 ...  (and copy the csv name first, it is fixed in .print)

.inc ../../common.inc
* extracted array (the layout holds the photodiodes, so there is no separate photodiode instance here)
.inc pixel_array_2x2_pex.spice
.inc ../test_ack_sep.spice

* port order is the (sorted) port list of the subckt in pixel_array_2x2_pex.spice
xarr CA_c0 CA_c1 CROFF_c0 CROFF_c1 CRON_c0 CRON_c1 CRes Csel RA_r0 RA_r1 RR_r0 RR_r1 TX VIoff VIoffh VIon VIprBuff VIprMirr Vcasc Vg_fb VIdiff VIpr Vpd_p00 Vpd_p01 Vpd_p10 Vpd_p11 Vref apsOut_r0 apsOut_r1 byp enableBinning rGND reset_p00 reset_p01 reset_r1 pixel_array_2x2
* handshake testbench on its own supply
xta0 RR_r0 CRON_c0 CROFF_c0 RA_r0 CA_c0 vddta test_ack_sep
vta0 vddta 0 dc 1.8v

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param VIpr_val    = 0.74
.param VIdiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
.param Vref_val    = 1.2
.param VIoffh_val  = 0.8
.param rGND_val    = 0.15
.param VIprMirr_val = 0.35
.param VIprBuff_val = 0.4
.param byp_val = 0
.param enableBinning_val = 1
* reset level of pixels 01, 10 and 11: 1.8 = forced into reset (no events), 0 = running like pixel 00
.param rstOthers_val = 1.8
.param CRes_val = 0
.param TX_val   = 0
.param CSel_val = 0

vcasc0      Vcasc       GND DC {Vcasc_val}
vgfb0       Vg_fb       GND DC {Vg_fb_val}
vipr0       VIpr        GND DC {VIpr_val}
vidiff0     VIdiff      GND DC {VIdiff_val}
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
Vtri tri 0 PWL  0 3.0  20m 3.0  20.001m 3.05  30m 3.05  30.001m 3.1  40m 3.1  40.001m 3.15  50m 3.15  50.001m 3.1  60m 3.1  60.001m 3.05  70m 3.05  70.001m 3  80m 3
Bph00 Vpd_p00 GND I={Idark*(exp(V(tri)*2.302585) - 1)}
Bph01 Vpd_p01 GND I={Idark*(exp(V(tri)*2.302585) - 1)}
Bph10 Vpd_p10 GND I={Idark*(exp(V(tri)*2.302585) - 1)}
Bph11 Vpd_p11 GND I={Idark*(exp(V(tri)*2.302585) - 1)}

* columns (same as tb_dvs_handshake_small): 1 = time, 2 = tri, 3 = Vpd, 4 = Vpr, 5 = Vdiff, 6 = VON, 7 = VnOFF, 8 = reset, 9 = RR, 10 = CRON,
*          11 = CROFF, 12 = RA, 13 = CA, 14 = VprAmp, 15 = VprBuff, 16 = rstMirrAmp, 17 = nRstChAmp, 18 = Vmirr1   (all of pixel 00)
.print tran file=tb_nct_binning.csv format=csv v(tri) v(Vpd_p00) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.in_50_6) v(xarr:pixel_wired_0_0_0.pixel_0.champ_0.out) v(xarr:pixel_wired_0_0_0.pixel_0.on_handler_0.von) v(xarr:pixel_wired_0_0_0.pixel_0.off_handler_0.vnoff) v(reset_p00) v(RR_r0) v(CRON_c0) v(CROFF_c0) v(RA_r0) v(CA_c0) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.out) v(xarr:pixel_wired_0_0_0.pixel_0.vprbuff) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.in_52_6) v(xarr:pixel_wired_0_0_0.pixel_0.champ_0.in_52_6) v(xarr:pixel_wired_0_0_0.pixel_0.preamp_0.vmirr1)

.tran 0.1u 80m 0 20u

.end
