#!/usr/bin/env python3
"""Summarizes mc_results.csv from run_mc.py: fraction of pixels responding at each contrast and the 50% NCT.

A pixel that is stuck or busy before the step counts as NOT responding. "step" = response within 1 ms of the step;
"window" = any correct-polarity event in the window (the SciDVS rule, but with this run's window).
Usage:  python3 analyze_mc.py [mc_results.csv]
"""
import csv, sys

rows = list(csv.DictReader(open(sys.argv[1] if len(sys.argv) > 1 else "mc_results.csv")))


def fifty(points):
    """Contrast at which the fraction crosses 50%, interpolated between the tested contrasts."""
    for (c0, f0), (c1, f1) in zip(points, points[1:]):
        if f0 < 0.5 <= f1:
            return "%.2f%% (interpolated between %.2f%% and %.2f%%)" % (100 * (c0 + (0.5 - f0) * (c1 - c0) / (f1 - f0)), 100 * c0, 100 * c1)
    if points and points[0][1] >= 0.5:
        return "below %.2f%% (smallest tested)" % (100 * points[0][0])
    return "not reached by the tested contrasts"


for pol in ("on", "off"):
    cs = sorted({float(r["C"]) for r in rows if r["pol"] == pol})
    if not cs:
        continue
    print("%s steps\n   C (%%)  pixels   step   window   stuck   busy" % pol.upper())
    step, window = [], []
    for c in cs:
        s = [r["state"] for r in rows if r["pol"] == pol and float(r["C"]) == c]
        n = len(s)
        fs = s.count("step") / n
        fw = (s.count("step") + s.count("late")) / n
        step.append((c, fs))
        window.append((c, fw))
        print("  %6.2f  %6d  %4.0f%%  %6.0f%%  %6d  %5d" % (c * 100, n, fs * 100, fw * 100, s.count("stuck"), s.count("busy")))
    print("  50%% NCT, step-driven: %s" % fifty(step))
    print("  50%% NCT, any in window: %s\n" % fifty(window))

null = [r for r in rows if r["pol"] == "null"]
if null:
    win = float(null[0]["window_ms"])
    n = len(null)
    stuck = sum(r["state"] == "stuck" for r in null)
    live = [r for r in null if r["state"] != "stuck"]
    firing = [r for r in live if int(r["events"]) > 0]
    print("null run (C = 0, %.0f ms), %d pixels: %d stuck, %d of the other %d produce events with no light change" % (win, n, stuck, len(firing), len(live)))
    if live:
        print("  mean background rate of non-stuck pixels: %.1f events/s" % (sum(int(r["events"]) for r in live) / len(live) / (win / 1000)))
idle = [float(r["idle_vdiff"]) for r in (null or rows) if r["state"] != "stuck"]
if len(idle) > 1:
    m = sum(idle) / len(idle)
    print("  idle Vdiff of non-stuck pixels: mean %.3f V, std %.1f mV" % (m, 1000 * (sum((v - m) ** 2 for v in idle) / (len(idle) - 1)) ** 0.5))
