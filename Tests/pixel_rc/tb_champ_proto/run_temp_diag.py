#!/usr/bin/env python3
"""Temperature dependence of the Vdiff drift in the RC pixel (tb_all_fast netlist, events disabled), to tell the leakage type apart.

Junction leakage roughly doubles every 8 to 10 C; gate tunnelling hardly changes; subthreshold leakage rises with temperature too but
differently. Reports the drift of Vdiff and of the champ's floating node a (6 to 11 ms) at several temperatures.

Usage (as root in the container, where Xyce is):  XYCE=/path/to/Xyce python3 run_temp_diag.py
"""
import csv, os, re, subprocess
from concurrent.futures import ThreadPoolExecutor

XYCE = os.environ.get("XYCE", "Xyce")
SRC = open("../tb_all_fast.sp").read()
TEMPS = [27, 40, 55, 70, 85]


def make(i, temp):
    t = SRC.replace(".inc ../../common.inc", ".inc ../../../common.inc").replace(".inc ../../pixel_rc.spice", ".inc ../../../pixel_rc.spice\n.options device temp=%d" % temp)
    t = re.sub(r"^\.print .*$", ".print tran file=tdiag_%d.csv format=csv v(xpixel:comparators_0.Vdiff) v(xpixel:champ_0.a)" % i, t, flags=re.M)
    t = re.sub(r"^\.tran .*$", ".tran 0.1u 11.5m 0 20u", t, flags=re.M)
    with open("tdiag_%d.sp" % i, "w", newline="\n") as f:
        f.write(t)


def run(i):
    subprocess.run([XYCE, "tdiag_%d.sp" % i], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def load(p):
    with open(p) as f:
        r = csv.reader(f)
        next(r)
        return [[float(v) for v in row] for row in r]


def slope(rows, t0, t1, c):
    pts = [(r[0] * 1e3, r[c]) for r in rows if t0 <= r[0] * 1e3 <= t1]
    n = len(pts)
    mx = sum(p[0] for p in pts) / n
    my = sum(p[1] for p in pts) / n
    return sum((p[0] - mx) * (p[1] - my) for p in pts) / sum((p[0] - mx) ** 2 for p in pts)


for i, t in enumerate(TEMPS):
    make(i, t)
with ThreadPoolExecutor(max_workers=8) as ex:
    list(ex.map(run, range(len(TEMPS))))

print("%6s %16s %14s %22s" % ("T (C)", "Vdiff drift", "a drift", "ratio to 27 C (Vdiff)"))
base = None
for i, t in enumerate(TEMPS):
    try:
        r = load("tdiag_%d.csv" % i)
    except Exception:
        print("%6d run failed" % t)
        continue
    vd = slope(r, 6, 11, 1) * 1e3
    da = slope(r, 6, 11, 2) * 1e3
    base = base if base else vd
    print("%6d %11.3f mV/ms %9.4f mV/ms %20.2f x" % (t, vd, da, vd / base))
for i in range(len(TEMPS)):
    for p in ("tdiag_%d.sp", "tdiag_%d.sp.res", "tdiag_%d.csv"):
        try:
            os.remove(p % i)
        except OSError:
            pass
