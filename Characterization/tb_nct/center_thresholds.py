#!/usr/bin/env python3
"""Computes the VIon / VIoff biases that put the comparator thresholds at chosen NCT values around the settled idle Vdiff.

Method (see Tests/pixel_rc/tb_comparators and tb_on_events): a comparator flips when Vdiff equals R(bias), the reset level that a VIdiff equal to that
bias would give (Tests/pixel_rc/tb_comparators/vidiff_vs_vdiff_dc/vidiff.csv). So a threshold at Vdiff = X needs bias = R^-1(X). The thresholds are
placed around the idle Vdiff just before the test step, at a distance of gain * (decades of contrast).

Inputs, from a run of run_nct.sh with the current biases (re-run it after any re-extraction):
  idle   Vdiff just before the test step, from nct_null_0.csv
  gain   V per decade of light, from the Vdiff jump of the smallest ON step (nct_on_0.005.csv), before the pixel can respond
  drift  Vdiff slope in the quiet null run, to estimate how long drift alone takes to reach the ON threshold
Run from this folder:  python3 center_thresholds.py [step_ms]
"""
import csv, math, sys

STEP_MS = float(sys.argv[1]) if len(sys.argv) > 1 else 20.0
RESET_VIDIFF = 0.4            # the VIdiff used by tb_nct.sp (sets the reset level)
TARGETS = [0.01, 0.015, 0.02, 0.03, 0.05]
MARGIN_MV = 5.0               # an OFF threshold must clear the reset level by at least this much, or the pixel locks in reset


def load(p):
    with open(p) as f:
        r = csv.reader(f)
        next(r)
        return [[float(v) for v in row] for row in r]


def at(rows, ms, c=2):
    k = min(range(len(rows)), key=lambda i: abs(rows[i][0] * 1e3 - ms))
    return rows[k][c]


def slope(rows, t0, t1, c=2):
    pts = [(r[0] * 1e3, r[c]) for r in rows if t0 <= r[0] * 1e3 <= t1]
    n = len(pts)
    mx = sum(p[0] for p in pts) / n
    my = sum(p[1] for p in pts) / n
    return sum((p[0] - mx) * (p[1] - my) for p in pts) / sum((p[0] - mx) ** 2 for p in pts)


null = load("nct_null_0.csv")
on = load("nct_on_0.005.csv")
idle = at(null, STEP_MS - 0.05)
jump = idle - at(on, STEP_MS + 0.4)       # 0.4 ms after the step: the front end has settled (OTA corner about 9 kHz), drift is still negligible
gain = jump / math.log10(1.005)
drift = slope(null, STEP_MS + 2, STEP_MS + 18) * 1e3          # mV/ms

rv = load("../../Tests/pixel_rc/tb_comparators/vidiff_vs_vdiff_dc/vidiff.csv")   # columns: VIdiff, Vdiff reset level
V = [r[0] for r in rv]
R = [r[1] for r in rv]


def interp(x, xs, ys):
    for a, b, ya, yb in zip(xs, xs[1:], ys, ys[1:]):
        if (a <= x <= b) or (b <= x <= a):
            return ya + (yb - ya) * (x - a) / (b - a) if b != a else ya
    return float("nan")


def rinv(x):                  # R is decreasing in V
    return interp(x, R, V)


reset_level = interp(RESET_VIDIFF, V, R)
print("idle Vdiff just before the step %.3f V, reset level %.3f V (gap %.1f mV)" % (idle, reset_level, (reset_level - idle) * 1e3))
print("gain %.2f V/decade, quiet-run drift %+.2f mV/ms\n" % (gain, drift))
print("target NCT   ON: dV    Vth_on   VIon    drift time to ON thr |   OFF: dV    Vth_off   VIoff    note")
for n in TARGETS:
    dv_on = gain * math.log10(1 + n)
    dv_off = gain * (-math.log10(1 - n))
    vth_on, vth_off = idle - dv_on, idle + dv_off
    t_drift = dv_on * 1e3 / abs(drift) if drift else float("inf")
    note = "" if (vth_off - reset_level) * 1e3 >= MARGIN_MV else "NOT FEASIBLE: threshold %.1f mV from the reset level (pixel would lock in reset)" % ((vth_off - reset_level) * 1e3)
    print("  %5.1f%%    %5.1f mV  %.3f   %.4f   %5.1f ms          |   %5.1f mV  %.3f    %.4f   %s" % (
        n * 100, dv_on * 1e3, vth_on, rinv(vth_on), t_drift, dv_off * 1e3, vth_off, rinv(vth_off), note))
