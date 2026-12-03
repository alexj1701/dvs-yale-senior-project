#!/usr/bin/env python3
"""Which extracted parasitic causes the 61 mV reset step and the -1.4 mV/ms drift of Vdiff in the RC pixel?

Runs the tb_all_fast netlist (events disabled, start-up reset released at 1 ms) on pixel_rc.spice and on copies of it in which one
or more extracted coupling capacitors on the champ's floating node (champ_0.a) are set to zero, then reports the Vdiff step
(value at 0.9 ms minus value at 6 ms) and the drift (slope from 6 to 11 ms) for each.

Usage (as root in the container, where Xyce is):  XYCE=/path/to/Xyce python3 run_extract_diag.py
"""
import csv, os, re, subprocess
from concurrent.futures import ThreadPoolExecutor

XYCE = os.environ.get("XYCE", "Xyce")
SRC = open("../tb_all_fast.sp").read()
PIX = open("../../../pixel_rc.spice").read()

# extracted caps on champ_0.a worth testing (name -> description)
CAPS = {
    "C130": "nRstChAmp <-> a (0.76 fF)",
    "C9":   "rstMirrAmp <-> a (1.08 fF)",
    "C159": "RA <-> a (0.42 fF)",
    "C244": "Vdd <-> a (2.1 fF)",
    "C383": "GND <-> a (3.5 fF)",
    "C84":  "VprBuff <-> a (13.0 fF, parasitic on top of the 281 fF MIM)",
    "C222": "Vdiff <-> a (1.08 fF)",
}
variants = [("base (unmodified extraction)", [])]
for k, d in CAPS.items():
    variants.append(("%s zeroed: %s" % (k, d), [k]))
variants.append(("C130 + C9 zeroed", ["C130", "C9"]))


def zero(pix, names):
    for n in names:
        pix, c = re.subn(r"^(%s\s+\S+\s+\S+\s+)\S+" % n, r"\g<1>0", pix, flags=re.M)
        assert c == 1, n
    return pix


def make(i, names):
    with open("pixmod_%d.spice" % i, "w", newline="\n") as f:
        f.write(zero(PIX, names))
    t = SRC.replace(".inc ../../common.inc", ".inc ../../../common.inc").replace(".inc ../../pixel_rc.spice", ".inc pixmod_%d.spice" % i)
    t = re.sub(r"^\.print .*$", ".print tran file=diag_%d.csv format=csv v(xpixel:comparators_0.Vdiff) v(xpixel:champ_0.a) v(xpixel:VprBuff) v(xpixel:preamp_0.out)" % i, t, flags=re.M)
    t = re.sub(r"^\.tran .*$", ".tran 0.1u 11.5m 0 20u", t, flags=re.M)
    with open("diag_%d.sp" % i, "w", newline="\n") as f:
        f.write(t)


def run(i):
    subprocess.run([XYCE, "diag_%d.sp" % i], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def load(p):
    with open(p) as f:
        r = csv.reader(f)
        next(r)
        return [[float(v) for v in row] for row in r]


def at(rows, ms, c):
    k = min(range(len(rows)), key=lambda i: abs(rows[i][0] * 1e3 - ms))
    return rows[k][c]


def slope(rows, t0, t1, c):
    pts = [(r[0] * 1e3, r[c]) for r in rows if t0 <= r[0] * 1e3 <= t1]
    n = len(pts)
    mx = sum(p[0] for p in pts) / n
    my = sum(p[1] for p in pts) / n
    return sum((p[0] - mx) * (p[1] - my) for p in pts) / sum((p[0] - mx) ** 2 for p in pts)


for i, (name, names) in enumerate(variants):
    make(i, names)
with ThreadPoolExecutor(max_workers=16) as ex:
    list(ex.map(run, range(len(variants))))

print("%-62s %10s %12s %10s %12s" % ("variant", "step (mV)", "drift mV/ms", "a drift", "VprBuff drift"))
print("%-62s %10s %12s %10s %12s" % ("", "Vdiff", "Vdiff", "mV/ms", "mV/ms"))
for i, (name, names) in enumerate(variants):
    try:
        r = load("diag_%d.csv" % i)
    except Exception:
        print("%-62s run failed" % name)
        continue
    step = (at(r, 0.9, 1) - at(r, 6.0, 1)) * 1e3
    print("%-62s %10.1f %12.2f %10.3f %12.3f" % (name, step, slope(r, 6, 11, 1) * 1e3, slope(r, 6, 11, 2) * 1e3, slope(r, 6, 11, 3) * 1e3))

for i in range(len(variants)):
    for p in ("pixmod_%d.spice", "diag_%d.sp", "diag_%d.sp.res", "diag_%d.csv"):
        try:
            os.remove(p % i)
        except OSError:
            pass
