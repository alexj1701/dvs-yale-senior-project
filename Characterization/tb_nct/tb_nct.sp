* NCT by the SciDVS step protocol, full RC-extracted pixel: a 60% reset pulse, a recovery wait, then a test step of contrast C.
* The pixel responds if it produces an event of the correct polarity within the response window after the test step. NCT is the
* smallest C that gets a response; a run with C = 0 (the null run) must stay quiet, otherwise drift is producing events by itself.
*
* This netlist is ONE run. run_nct.sh rewrites the SLEVEL / TSTEPA / TSTEPB / TSTOP / file= placeholders below for each contrast and polarity and
* runs them in parallel; analyze_nct.py scores the runs; tb_nct.gp plots them.
*
* Light protocol (decades of change relative to the baseline photocurrent Iph0; V(tri) = 0 is the baseline):
*     0 - 10 ms     baseline
*    10 - 15 ms     reset pulse: +60% (log10(1.6) = 0.2041 decade), which fires ON events and resets the pixel
*    15 - 20 ms     back to baseline (OFF events and resets), then a recovery wait (about 2 ms) so the pixel is settled
*    20 ms ->       test step (the time STEP_MS in run_nct.sh; 20 ms by default): +C (ON test, level log10(1+C)) or -C (OFF test, level log10(1-C)), held to the end of the window
* The start-up forceReset (0 to 1 ms) only initialises the simulation; the protocol itself resets with the light pulse, because
* forceReset does not reach every pixel in the array.
*
* Photocurrent: Iph0 = 20 pA, an estimate for 40 lx on-chip (SciDVS paper's NCT illuminance). Photodiode area is 361 um^2 (photodiode.spice);
* with a visible-light irradiance of 3 to 5 mW/m^2 per lux and a responsivity of 0.25 to 0.4 A/W, 40 lx gives 11 to 29 pA; 20 pA is the middle.
* Change Iph0 below if you have a better figure.
*
* Binning is off: with no noise sources in the simulation there is no shot noise to suppress, so the result is already the noise-free NCT.
*
* Run from this folder (as the container user):
*   sh run_nct.sh                 (about 1 to 2 minutes; runs every contrast in parallel)
*   python3 analyze_nct.py        (scores the runs, prints the NCT for ON and OFF, writes nct_summary.csv)
*   gnuplot tb_nct.gp             (writes tb_nct.png)

* options, supplies, models, pixel.spice
.inc ../../common.inc
.inc ../../pixel_rc.spice

* pin order follows the pixel subckt in pixel.act (reset is the active-high forceReset input)
xpixel Vpd Vcasc Vg_fb VIpr VIdiff reset VIon VIoff Vref VIoffh RA CA rgnd CRes TX CSel enableBinning VIprMirr VIprBuff byp RR CRON CROFF apsOut Vpd_bin Vpr_bin pixel_rc
* handshake testbench (part of the schematic pixel, not of the layout)
xta0 RR CRON CROFF RA CA test_ack

* ---- bias voltages: edit the .param values here ----
.param Vcasc_val   = .8
.param Vg_fb_val   = 1
.param VIpr_val    = 0.9
.param VIdiff_val  = .40
* comparator biases, centred on the settled idle Vdiff of the current extraction (idle 0.960 V just before the step, gain 4.5 V/decade;
* recompute them with center_thresholds.py after any re-extraction). VIon 0.4308 gives an ON threshold of about 1.5% and VIoff 0.3976 an
* OFF threshold of about 1.0%; the measured step NCT is 1.6% (ON) and 1.4% (OFF), the OFF side limited by the 16 mV reset step.
.param VIon_val    = 0.4250
.param VIoff_val   = 0.3875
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
.param enableBinning_val = 0

vnenbin0    enableBinning GND DC {enableBinning_val}

* ---- APS global shutter ----
.param CRes_val = 0
.param TX_val   = 0
.param CSel_val = 0

vcres0      CRes        GND DC {CRes_val}
vtx0        TX          GND DC {TX_val}
vcsel0      CSel        GND DC {CSel_val}

* ---- start-up reset (initialises the simulation only) ----
* held high from t = 0 (so the DC operating point sees it) to 1 ms, then low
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

* ---- photocurrent: baseline Iph0, light protocol on V(tri) in decades of change ----
* 40 lux on-cip illuminance in SciDVS translates to an estimated 14pA for this pixel
* 0.7 lx = 253 fA
.param Iph0 = 253f
* 60% reset pulse at 10-15 ms, test step at 30 ms to SLEVEL decades (run_nct.sh fills SLEVEL and TSTOP)
Vtri tri 0 PWL  0 0  10m 0  10.001m 0.2041  15m 0.2041  15.001m 0  TSTEPA 0  TSTEPB SLEVEL  TSTOP SLEVEL
Bph  Vpd GND I={Iph0*exp(V(tri)*2.302585)}
* real photodiode: already in pixel_rc.spice (D0)

* columns: 1 = time, 2 = tri, 3 = Vdiff, 4 = VON, 5 = VnOFF, 6 = nRstChAmp
.print tran file=nct_run.csv format=csv v(tri) v(xpixel:comparators_0.Vdiff) v(xpixel:on_handler_0.VON) v(xpixel:off_handler_0.VnOFF) v(xpixel:reset_0.nRstChAmp)

.tran 0.1u TSTOP 0 20u

.end
