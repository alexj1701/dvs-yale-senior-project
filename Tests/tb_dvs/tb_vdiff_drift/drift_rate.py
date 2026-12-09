#!/usr/bin/env python3
"""Vdiff drift rate and the background event rate it implies, from tb_vdiff_drift.csv (tb_vdiff_drift.sp).

For each temperature (column 2 holds temperature/1000):
  Vstart   Vdiff just after the start-up reset has settled (mean over TSTART to TSTART + 0.1 ms)
  Vtrip    Vdiff at the first sample where VON goes above 0.9 V, i.e. the ON threshold seen at the Vdiff node
  drift    least-squares slope of Vdiff from TSTART to the trip time, in mV/ms
  linear   the time to trip predicted from that slope, (Vtrip - Vstart) / drift, next to the simulated one
  events/s if a reset returned Vdiff to Vstart after every event: 1000 * drift / (Vtrip - Vstart)
The same is done for VnOFF going below 0.9 V (a downward drift).

Usage:  python3 drift_rate.py [TSTART_ms]        (default 3 ms; the start-up reset ends at 1 ms)
"""
import csv, sys

TSTART = float(sys.argv[1]) if len(sys.argv) > 1 else 3.0
FILE = "tb_vdiff_drift.csv"

runs = {}
with open(FILE) as f:
    r = csv.reader(f)
    next(r)
    for row in r:
        try:
            v = [float(x) for x in row]
        except ValueError:
            continue
        runs.setdefault(round(v[1] * 1e3), []).append(v)


def slope(xs, ys):
    n = len(xs)
    mx, my = sum(xs) / n, sum(ys) / n
    sxx = sum((x - mx) ** 2 for x in xs)
    return sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / sxx if sxx else 0.0


print("drift of Vdiff at constant light, from %.1f ms (start-up reset ends at 1 ms)\n" % TSTART)
print("%6s %-4s %10s %10s %12s %14s %14s %9s" % ("T (C)", "dir", "Vstart mV", "Vtrip mV", "drift mV/ms", "trip ms (sim)", "trip ms (lin)", "events/s"))
for temp, rows in sorted(runs.items()):
    t = [x[0] * 1e3 for x in rows]
    vd = [x[2] * 1e3 for x in rows]
    start = [y for tt, y in zip(t, vd) if TSTART <= tt <= TSTART + 0.1]
    if not start:
        print("%6d  no samples near %.1f ms" % (temp, TSTART))
        continue
    vs = sum(start) / len(start)
    for name, col, hit in (("ON", 3, lambda x: x > 0.9), ("OFF", 4, lambda x: x < 0.9)):
        idx = next((i for i, x in enumerate(rows) if t[i] > TSTART and hit(x[col])), None)
        if idx is None:
            end = max(range(len(t)), key=lambda i: abs(vd[i] - vs))
            seg = [i for i in range(len(t)) if t[i] >= TSTART]
            d = slope([t[i] for i in seg], [vd[i] for i in seg])
            print("%6d %-4s %10.1f %10s %12.4f %14s %14s %9s   (no trip in %.0f ms; Vdiff moved %.1f mV)"
                  % (temp, name, vs, "-", d, "-", "-", "-", t[-1], vd[-1] - vs))
            continue
        seg = [i for i in range(len(t)) if TSTART <= t[i] <= t[idx]]
        d = slope([t[i] for i in seg], [vd[i] for i in seg])
        vt = vd[idx]
        lin = (vt - vs) / d if d else float("inf")
        rate = 1000 * d / (vt - vs) if vt != vs else 0.0
        print("%6d %-4s %10.1f %10.1f %12.4f %14.2f %14.2f %9.1f" % (temp, name, vs, vt, d, t[idx] - TSTART, lin, rate))
