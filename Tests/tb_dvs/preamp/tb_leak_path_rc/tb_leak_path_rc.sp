* Leakage path finder for the preamp mirror hold node Vmirr1, run on the full RC-extracted pixel (pixel_rc.spice).
* pixel_rc version of ../tb_leak_path.
*
* The light is held dark (0 decades above Idark = 10 fA) for the whole run, so no events are triggered. After the start-up reset
* (0 to 1 ms) and the release of the reset cell (finished by about 12 ms) Vmirr1 floats on the hold capacitor and slowly droops.
* This test prints the terminal currents of every device connected to Vmirr1 so the droop can be split by path:
*   X38  reset switch (NMOS, xM7 in pixel.spice): id, is, ib, ig. In the extracted netlist the drain is on Vmirr1, so id is the
*        current leaving Vmirr1 through the switch, and ib gives its junction leakage. The body is tied to Vmirr0.
*   X6   Mmirr (PMOS, xM4), its gate is on Vmirr1: ig
*   X29  hold varactor (cap_var_lvt, xM8): a subcircuit, so it has no terminal current of its own. Its leakage is the remainder.
* The extracted netlist has no p-well to deep n-well diode (Dpw2dn_M7 in pixel.spice).
* Device names and drain/source order come from the extraction: check them again if the layout is re-extracted.
* The plot script splits the leakage, averages it over time windows, and compares it with the droop (Chold * dVmirr1/dt).
*
* Terminal currents in a transient run have a noise floor of about 10 fA. The leakage is about 1 fA, so only the time averages are meaningful.
* gmin from common.inc is included in these currents, so for pure model leakage set it small.
* The .step list sets the temperatures to run (add 55 and 85 to the list for more).
*
* Run from this folder (as the container user):
*   Xyce tb_leak_path_rc.sp
*   gnuplot tb_leak_path_rc.gp      (writes tb_leak_path_rc.png and prints a table of the average leakage by path)
* If you change the .step list below, change the vals list at the top of tb_leak_path_rc.gp to match.
* The bias and parameters are copied from ../tb_leak_path.

* options, supplies, models, pixel.spice
.inc ../../../../common.inc
* RC-extracted pixel
.inc ../../../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 0.9
.param VIpr_val    = 0.74
.param VIdiff_val  = .40
.param VIon_val    = .5
.param VIoff_val   = .3
* Vref: gate bias of the weak pFET pull-up in the reset cell
.param Vref_val    = 1.27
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
* RR is tied hard to Vdd so the handlers can never request an event: no RA/CA means no spurious resets of the hold node.
* (At 85 C the droop is fast enough to fire an event about every 1 ms, and the reset currents swamp the leakage being measured.)
Vrr    RR  Vdd   DC 0
Rcron  Vdd CRON  {Rpu}
Rcroff Vdd CROFF {Rpu}
Crr    RR    GND {Cload}
Ccron  CRON  GND {Cload}
Ccroff CROFF GND {Cload}

* ---- photocurrent: dark (0 decades) for the whole run ----
.param Idark = 1e-14
Vtri tri 0 DC 0
Bph  Vpd GND I={Idark*(exp(V(tri)*2.302585) - 1)}
* the photodiode diode is already in pixel_rc.spice (D0), in parallel with the source above

* ---- temperature ----
* TEMP is stepped directly (.options device temp does not accept an expression). The B source below carries the current
* temperature into the CSV as a voltage of TEMP/1000 (27 C = 0.027 V), because .print cannot print the step variable. Rtid keeps the node connected.
.step TEMP LIST 27
*55 85
Btid tid GND V={TEMP/1000}
Rtid tid GND 1k

* columns: 1 = time, 2 = temperature/1000, 3 = Vmirr1, 4 = Vmirr0, 5 = is(X38), 6 = id(X38), 7 = ib(X38), 8 = ig(X38), 9 = ig(X6, Mmirr gate)
* Column 6 is the switch terminal on Vmirr1 and column 5 the one on Vmirr0, as in ../tb_leak_path.
.print tran file=tb_leak_path_rc.csv format=csv v(tid) v(xpixel:preamp_0.Vmirr1) v(xpixel:preamp_0.Vmirr0) is(xpixel:X38:msky130_fd_pr__nfet_01v8) id(xpixel:X38:msky130_fd_pr__nfet_01v8) ib(xpixel:X38:msky130_fd_pr__nfet_01v8) ig(xpixel:X38:msky130_fd_pr__nfet_01v8) ig(xpixel:X6:msky130_fd_pr__pfet_01v8)

* Max step 20 us, as in the recenter tests.
.tran 0.1u 100m 0 20u

.end
