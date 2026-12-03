#!/usr/bin/env python3
"""Scores the runs from run_nct.sh with the SciDVS response criterion and estimates the NCT for ON and OFF.

A run responds if the pixel produces an event of the correct polarity after the test step (t >= the step time) within WIN_MS.
An event is a falling edge of nRstChAmp through 0.9 V (a handshake reset); its polarity is ON if VON was above 0.9 V and OFF
if VnOFF was below 0.9 V in the 0.5 ms before the edge. Edges within 0.3 ms of a previous event are the same reset.

Two NCT values are reported for each polarity, because drift can finish a step that is too small to fire the pixel by itself:
  window NCT   the smallest contrast with ANY correct-polarity event inside the window (the paper's criterion). It gets lower as the
               window gets longer, because drift alone eventually fires the comparator (see the null run).
  step NCT     the smallest contrast whose event comes within INSTANT_MS of the step. This is the contrast the step itself supplies,
               without help from drift, and is the value to compare with the comparator thresholds.
The null run (C = 0) shows when drift alone fires an event; if it is quiet in the window, the window NCT is still drift-assisted
whenever it is lower than the step NCT.

Usage:  python3 analyze_nct.py [window_ms] [step_ms]   (defaults 20 and 20; use the same values as WIN_MS and STEP_MS in run_nct.sh)
"""
import csv, glob, os, sys

WIN_MS = float(sys.argv[1]) if len(sys.argv) > 1 else 20.0
STEP_MS = (float(sys.argv[2]) if len(sys.argv) > 2 else 20.0) + 0.001
INSTANT_MS = 1.0          # an event this soon after the step is driven by the step itself
SETTLE_MS = 3.0           # events this soon before the step mean the pixel had not finished recovering


def load(path):
    with open(path) as f:
        r = csv.reader(f)
        next(r)
        return [[float(v) for v in row] for row in r]


def events(rows):
    """Reset events (time ms, polarity) in the whole run."""
    t = [r[0] * 1e3 for r in rows]
    ev, last = [], -9.0
    for i in range(len(rows) - 1):
        if rows[i][5] > 0.9 >= rows[i + 1][5] and t[i + 1] - last > 0.3:
            j = i + 1
            lo = [k for k in range(j + 1) if t[k] >= t[j] - 0.5]
            von = max(rows[k][3] for k in lo)
            voff = min(rows[k][4] for k in lo)
            pol = "on" if von > 0.9 else ("off" if voff < 0.9 else "?")
            ev.append((t[j], pol))
            last = t[j]
    return ev


def bracket(rs, key):
    """NCT as the smallest TESTED contrast that responded, with the largest non-responding one below it."""
    yes = [r["cf"] for r in rs if r[key]]
    no = [r["cf"] for r in rs if not r[key]]
    if not yes:
        return "above %.2f%% (none of the tested contrasts responded)" % (max(r["cf"] for r in rs) * 100)
    lo_yes = min(yes)
    below = [c for c in no if c < lo_yes]
    if not below:
        return "below %.2f%% (the smallest contrast tested already responds)" % (lo_yes * 100)
    hi_no = max(below)
    return "%.2f%% (smallest tested that responds; %.2f%% does not)" % (lo_yes * 100, hi_no * 100)


runs = []
for path in sorted(glob.glob("nct_*_*.csv")):
    base = os.path.basename(path)[4:-4]          # on_0.02 / off_0.05 / null_0
    pol, c = base.split("_", 1)
    rows = load(path)
    ev = events(rows)
    # the null run has its own, longer window (NULL_WIN_MS in run_nct.sh): take it from the length of the data
    win = rows[-1][0] * 1e3 - STEP_MS if base.startswith("null") else WIN_MS
    after = [(t, p) for t, p in ev if STEP_MS <= t <= STEP_MS + win]
    before = [(t, p) for t, p in ev if STEP_MS - SETTLE_MS <= t < STEP_MS]
    good = [(t, p) for t, p in after if p == pol]
    resp = bool(good) if pol in ("on", "off") else bool(after)
    lat = (good[0][0] - STEP_MS) if good else (after[0][0] - STEP_MS if after else None)
    runs.append(dict(pol=pol, c=c, cf=float(c), resp=resp, lat=lat, first=after[0][1] if after else "-",
                     n=len(after), unsettled=len(before), win=win,
                     inst=bool(good and good[0][0] - STEP_MS < INSTANT_MS)))

with open("nct_summary.csv", "w") as f:
    f.write("pol,C,responded,latency_ms,first_event_polarity,events_in_window,events_before_step\n")
    for r in sorted(runs, key=lambda r: (r["pol"], r["cf"])):
        f.write("%s,%s,%d,%s,%s,%d,%d\n" % (r["pol"], r["c"], int(r["resp"]),
                "%.3f" % r["lat"] if r["lat"] is not None else "-1", r["first"], r["n"], r["unsettled"]))

print("step at %.1f ms, response window %.0f ms (an event within %.1f ms of the step counts as step-driven)\n" % (STEP_MS - 0.001, WIN_MS, INSTANT_MS))
for pol in ("on", "off"):
    rs = sorted([r for r in runs if r["pol"] == pol], key=lambda r: r["cf"])
    print("%s steps:" % pol.upper())
    print("   C (%)   response    latency (ms)   events in window   events just before step")
    for r in rs:
        kind = "no" if not r["resp"] else ("step" if r["inst"] else "drift-aided")
        print("  %6.2f   %-11s %-14s %-18d %d" % (r["cf"] * 100, kind, "%.2f" % r["lat"] if r["resp"] else "-", r["n"], r["unsettled"]))
    print("  window NCT %s: %s" % (pol.upper(), bracket(rs, "resp")))
    print("  step NCT   %s: %s\n" % (pol.upper(), bracket(rs, "inst")))

for r in runs:
    if r["pol"] == "null":
        print("null run (C = 0, %.0f ms after the step): %s" % (r["win"], "%d event(s), the first %.2f ms after the step (drift alone)" % (r["n"], r["lat"]) if r["n"] else "quiet"))
