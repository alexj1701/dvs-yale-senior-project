#!/usr/bin/env python3
"""Prototype of a complementary reset switch for the change amplifier (champ), simulated on its own.

The champ netlist is copied from pixel.spice (subckt champ): a capacitive-feedback amplifier with a minimum-size pFET reset switch
between its floating input node a and its output Vdiff. Here the champ is driven with a fixed input (VprBuff level) and the slow
nRstChAmp release ramp seen in the pixel (about 1.6 ms from 0.15 V to 1.8 V), and three things are measured:
  reset level   Vdiff while the switch is on,
  step          reset level minus Vdiff well after release (the charge-injection / turn-off step, 69 mV in the full pixel),
  drift         slope of Vdiff in the hold afterwards (about -1.3 mV/ms in the full pixel).
Variants: the pFET alone (base), and the pFET plus a parallel nFET whose gate is the inverted nRstChAmp from an inverter with a
tunable trip point (nFET length Lin of the inverter).

Usage (as root in the container, where Xyce is):  XYCE=/path/to/Xyce python3 run_proto.py
"""
import csv, math, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

XYCE = os.environ.get("XYCE", "Xyce")
T_REL, T_END_RAMP = 1.0, 2.8       # ms: nRstChAmp starts rising, reaches 1.8 V
VIN = 1.05                          # V, champ input (VprBuff at idle in the full pixel)

HEAD = """* champ reset-switch prototype: {name}
.inc ../../../common.inc

.subckt champ_proto vpr vidiff nrst nrstb out
xM0_N GND vidiff out GND sky130_fd_pr__nfet_01v8 W=1.5 L=1.725 nrs=1 nrd=1 nf=1 AS=0.3375 PS=3.45 AD=0.45 PD=3.6
xM1_Npass a nrst out Vdd sky130_fd_pr__pfet_01v8 W=0.75 L=0.15 nrs=1 nrd=1 nf=1 AS=0.225 PS=2.1 AD=0.225 PD=2.1
{nfet}
C_per_node_0 out GND 5e-15
xM2_Npass Vdd a out Vdd sky130_fd_pr__pfet_01v8 W=0.525 L=4.05 nrs=1 nrd=1 nf=1 AS=0.1575 PS=1.65 AD=0.1575 PD=1.65
cx3_0 vpr a 2.9e-13
cx4_1 a out 1e-14
.ends

xch vin vidiff nrst nrstb out champ_proto
{inv}
vin    vin    GND DC {vin}
vidiff vidiff GND DC 0.4
* nRstChAmp: low (0.15 V) = reset, released with a slow ramp like the weak pFET pull-up in the pixel's reset cell
vnrst  nrst   GND PWL 0 0.15 {trel}m 0.15 {tend}m 1.8 40m 1.8

.print tran file={csv} format=csv v(out) v(xch:a){extra}
.tran 0.1u 26m 0 20u
.end
"""
NFET = ("xMn a nrstb out GND sky130_fd_pr__nfet_01v8 W={wn} L=0.15 nrs=1 nrd=1 nf=1 AS={as_} PS={ps} AD={as_} PD={ps}")
INV = ("xIp nrstb nrst Vdd Vdd sky130_fd_pr__pfet_01v8 W=1 L=0.15 nrs=1 nrd=1 nf=1 AS=0.3 PS=2.6 AD=0.3 PD=2.6\n"
       "xIn nrstb nrst GND GND sky130_fd_pr__nfet_01v8 W=0.42 L={lin} nrs=1 nrd=1 nf=1 AS=0.126 PS=1.44 AD=0.126 PD=1.44")

# inverter transfer curve (DC) to find the trip point of each inverter nFET length
INV_DC = """* inverter trip point, Lin = {lin}
.inc ../../../common.inc
xIp nrstb nrst Vdd Vdd sky130_fd_pr__pfet_01v8 W=1 L=0.15 nrs=1 nrd=1 nf=1 AS=0.3 PS=2.6 AD=0.3 PD=2.6
xIn nrstb nrst GND GND sky130_fd_pr__nfet_01v8 W=0.42 L={lin} nrs=1 nrd=1 nf=1 AS=0.126 PS=1.44 AD=0.126 PD=1.44
vin nrst GND DC 0
.dc vin 0 1.8 0.005
.print dc file=inv_{lin}.csv format=csv v(nrst) v(nrstb)
.end
"""


def run(path):
    subprocess.run([XYCE, path], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def load(p):
    with open(p) as f:
        r = csv.reader(f)
        next(r)
        return [[float(v) for v in row] for row in r]


def at(rows, ms, col=1):
    k = min(range(len(rows)), key=lambda i: abs(rows[i][0] * 1e3 - ms))
    return rows[k][col]


def slope(rows, t0, t1, col=1):
    pts = [(r[0] * 1e3, r[col]) for r in rows if t0 <= r[0] * 1e3 <= t1]
    n = len(pts)
    mx = sum(p[0] for p in pts) / n
    my = sum(p[1] for p in pts) / n
    return sum((p[0] - mx) * (p[1] - my) for p in pts) / sum((p[0] - mx) ** 2 for p in pts)   # V/ms


variants = [("base (pFET only)", None, None)]
for lin in (0.15, 1.0, 4.0):
    for wn in (0.42, 0.75, 1.5):
        variants.append(("Wn=%.2f, inverter Lin=%.2f" % (wn, lin), wn, lin))

jobs = []
for i, (name, wn, lin) in enumerate(variants):
    nfet = "" if wn is None else NFET.format(wn=wn, as_=round(wn * 0.3, 4), ps=round(2 * (wn + 0.3), 4))
    inv = "" if lin is None else INV.format(lin=lin)
    extra = "" if lin is None else " v(nrstb)"
    txt = HEAD.format(name=name, nfet=nfet, inv=inv, extra=extra, csv="proto_%d.csv" % i, vin=VIN, trel=T_REL, tend=T_END_RAMP)
    with open("proto_%d.sp" % i, "w", newline="\n") as f:
        f.write(txt)
    jobs.append("proto_%d.sp" % i)
for lin in (0.15, 1.0, 4.0):
    with open("inv_%s.sp" % lin, "w", newline="\n") as f:
        f.write(INV_DC.format(lin=lin))
    jobs.append("inv_%s.sp" % lin)

with ThreadPoolExecutor(max_workers=16) as ex:
    list(ex.map(run, jobs))

print("inverter trip points (output falls through 0.9 V):")
for lin in (0.15, 1.0, 4.0):
    rows = load("inv_%s.csv" % lin)
    trip = next((a[0] for a, b in zip(rows, rows[1:]) if a[1] > 0.9 >= b[1]), None)
    print("  Lin = %.2f um: trip %s" % (lin, "%.2f V" % trip if trip else "n/a"))
print("\nchamp reset step and hold drift (reset released from %.1f ms, ramp ends %.1f ms):" % (T_REL, T_END_RAMP))
print("%-28s %12s %12s %12s %14s" % ("variant", "reset level", "after 6 ms", "step (mV)", "drift (mV/ms)"))
for i, (name, wn, lin) in enumerate(variants):
    try:
        rows = load("proto_%d.csv" % i)
    except Exception:
        print("%-28s run failed" % name)
        continue
    rl = at(rows, 0.9)
    v6 = at(rows, 6.0)
    print("%-28s %10.3f V %10.3f V %12.1f %14.2f" % (name, rl, v6, (rl - v6) * 1e3, slope(rows, 6.0, 25.0) * 1e3))

for p in jobs:
    for ext in ("", ".res"):
        try:
            os.remove(p + ext)
        except OSError:
            pass
