#!/usr/bin/env python3
"""Static dynamic range of the photoreceptor (Vpr) from iph.csv (tb_iph_set_point_dc.sp).

Only Vpr is scored. The DC sweep holds the pixel in reset, where the preamp mirror is re-sampled at every light level, so
VprAmp and VprBuff show the re-centred operating level there, NOT the preamp's gain.

For Vpr the slope in mV per decade of photocurrent is compared with a reference slope: the median over 1 pA to 100 pA
(around the 20 pA of the NCT test). The usable range is the unbroken stretch around 20 pA where the slope stays at least
FRAC of the reference. Contrast threshold goes roughly as 1/slope, so FRAC = 0.5 means "NCT no worse than about double".
DR in dB uses the image-sensor convention 20 log10(Imax / Imin).

Usage:  python3 dr.py [FRAC]        (default 0.5)
"""
import csv, math, sys

FRAC = float(sys.argv[1]) if len(sys.argv) > 1 else 0.5
CENTER = math.log10(20e-12)

with open("iph.csv") as f:
    r = csv.reader(f)
    next(r)
    d = []
    for row in r:
        try:
            d.append([float(v) for v in row])
        except ValueError:
            pass

x = [(a[0] + b[0]) / 2 for a, b in zip(d, d[1:])]
names = ["Vpr", "VprAmp", "VprBuff"]
slopes = [[1000 * (b[c] - a[c]) / (b[0] - a[0]) for a, b in zip(d, d[1:])] for c in (1, 2, 3)]

with open("dr_slopes.csv", "w") as f:
    f.write("log10_iph,Vpr_mV_per_dec,VprAmp_mV_per_dec,VprBuff_mV_per_dec\n")
    for i in range(len(x)):
        f.write("%.3f,%.3f,%.3f,%.3f\n" % (x[i], slopes[0][i], slopes[1][i], slopes[2][i]))

print("sweep covers %.1e to %.1e A; usable = slope at least %.0f%% of the 1-100 pA median\n" % (10 ** d[0][0], 10 ** d[-1][0], FRAC * 100))
for name, s in zip(names[:1], slopes[:1]):
    mid = sorted(v for xi, v in zip(x, s) if -12 <= xi <= -10)
    ref = mid[len(mid) // 2]
    ok = [ref != 0 and v / ref >= FRAC for v in s]
    i0 = min(range(len(x)), key=lambda i: abs(x[i] - CENTER))
    if not ok[i0]:
        print("%-8s no usable slope at 20 pA (reference %.1f mV/decade)" % (name, ref))
        continue
    lo = hi = i0
    while lo > 0 and ok[lo - 1]:
        lo -= 1
    while hi < len(x) - 1 and ok[hi + 1]:
        hi += 1
    a, b = d[lo][0], d[hi + 1][0]
    notes = []
    if lo == 0:
        notes.append("low end = start of sweep")
    if hi == len(x) - 1:
        notes.append("high end = end of sweep")
    print("%-8s %6.1f mV/decade at mid range;  %.2g A to %.2g A  =  %.1f decades = %.0f dB   %s"
          % (name, ref, 10 ** a, 10 ** b, b - a, 20 * (b - a), "(%s)" % ", ".join(notes) if notes else ""))

for name, c in (("VprAmp", 2), ("VprBuff", 3)):
    v = [r[c] for r in d if -13 <= r[0] <= -7.2]
    print("%-8s re-centred level moves %.0f mV between 0.1 pA and 63 nA (reset state, not a gain)" % (name, 1000 * (max(v) - min(v))))
