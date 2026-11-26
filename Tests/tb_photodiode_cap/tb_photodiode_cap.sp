* Capacitance of the photodiode subcircuit versus reverse bias, to compare with the 50 fF cap<50> in cells/core/photoreceptor.act.
*
* The photodiode node (Vpd) sits at about 0.69 V in the dark and bright full-pixel tests (tb_dark / tb_bright CSVs), so look at the
* row near vbias = 0.7 V. The AC method is the same as Tests/caps/captester.sp: an AC 1 V source drives the node and the current
* divided by (2 pi f) is the capacitance. The printed number is negative because Xyce's II() is the current into the source's + terminal;
* take its magnitude. The result is in farads (4.3e-14 = 43 fF).
*
* Run from this folder (as the container user):
*   Xyce tb_photodiode_cap.sp
* then read tb_photodiode_cap.csv: columns are vbias and the capacitance at 1 kHz.
*
* Notes:
*   - common.inc supplies the models (the xyce lib) and includes photodiode.spice, so this measures the diode with its area (and pj, if you added it)
*     plus the parasitic capacitors in the wrapper. The wrapper's Vdd-GND caps are across ideal supplies and do not show up here.
*   - photodiode.spice must be the one-port wrapper (.subckt photodiode tap).

* options, supplies, models, pixel.spice, photodiode.spice
.inc ../../common.inc

.param vbias = 0.7
Vpdsrc Vpd 0 DC {vbias} AC 1
xpd Vpd photodiode

.step vbias 0 1.8 0.1
.ac dec 1 1k 1k
.print ac file=tb_photodiode_cap.csv format=csv {vbias} {II(Vpdsrc)/(2*3.14159*1e3)}

.end
