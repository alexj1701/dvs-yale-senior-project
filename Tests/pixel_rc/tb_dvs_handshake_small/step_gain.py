#!/usr/bin/env python3
"""Peak (pre-reset) gain of the preamp for the tb_dvs_handshake_small run.

The preamp is a change amplifier: after an event rstMirrAmp pulses and recentres the mirror gate, which
cancels the amplified step. The gain therefore only exists between the light step and the reset, and is
measured at the moment rstMirrAmp starts to rise from 0 (the last sample before it crosses RST_THR).

For every light step (change of the V(tri) plateau):
    baseline = Vpr and VprAmp at the last sample of the previous plateau (settled, recentred)
    peak     = Vpr and VprAmp at the last sample before rstMirrAmp first rises above RST_THR after the step
    dVpr     = Vpr(peak)    - Vpr(baseline)
    dVprAmp  = VprAmp(peak) - VprAmp(baseline)
    gain     = dVprAmp / dVpr
A step with no reset before the next light step is skipped (and counted).

Usage (from this folder):
    python step_gain.py [csv_file] [--table]
"""
import csv
import sys
from statistics import mean

args = [a for a in sys.argv[1:] if not a.startswith("--")]
show_table = "--table" in sys.argv
path = args[0] if args else "tb_dvs_handshake_small.csv"

COLS = {"t": "TIME", "tri": "V(TRI)", "Vpr": "V(XPIXEL:PREAMP_0.VPR)", "VprAmp": "V(XPIXEL:PREAMP_0.OUT)",
        "rst": "V(XPIXEL:RESET_0.RSTMIRRAMP)"}
TRI_TOL = 1e-3    # |tri - plateau level| below this counts as "on the plateau" (edges are 1 us)
RST_THR = 0.1     # rstMirrAmp above this (V) counts as "started to rise" (it jitters by ~30 mV while low)

data = {k: [] for k in COLS}
with open(path, newline="") as f:
    rdr = csv.reader(f)
    header = [h.strip().upper() for h in next(rdr)]
    col = {h: i for i, h in enumerate(header)}
    idx = {k: col[c] for k, c in COLS.items()}
    for row in rdr:
        if row:
            for k, i in idx.items():
                data[k].append(float(row[i]))

# plateaus of V(tri): [level, first_index, last_index]
plateaus = []
cur_level = None
for i, tri in enumerate(data["tri"]):
    level = round(tri / 0.1) * 0.1
    if abs(tri - level) > TRI_TOL:
        continue                           # mid-edge sample
    if cur_level is None or abs(level - cur_level) > 1e-6:
        plateaus.append([level, i, i])
        cur_level = level
    plateaus[-1][2] = i

if len(plateaus) < 2:
    sys.exit("fewer than two light levels found in " + path)

steps, skipped = [], 0
for prev, cur in zip(plateaus, plateaus[1:]):
    i0, i_end = prev[2], cur[2]
    i_rise = next((i for i in range(i0 + 1, i_end + 1)
                   if data["rst"][i] >= RST_THR > data["rst"][i - 1]), None)
    if i_rise is None:
        skipped += 1
        continue
    ip = i_rise - 1                        # last sample before rstMirrAmp starts to rise
    d_pr = (data["Vpr"][ip] - data["Vpr"][i0]) * 1e3
    d_amp = (data["VprAmp"][ip] - data["VprAmp"][i0]) * 1e3
    steps.append({"up": cur[0] > prev[0], "from": prev[0], "to": cur[0],
                  "t_step": (data["t"][i0]) * 1e3, "t_rst": data["t"][ip] * 1e3,
                  "dVpr": d_pr, "dVprAmp": d_amp,
                  "gain": d_amp / d_pr if abs(d_pr) > 1e-9 else float("nan")})

if show_table:
    print(f"{'tri':>11} {'t_rst-t_step(us)':>17} {'dVpr(mV)':>10} {'dVprAmp(mV)':>12} {'gain':>8}")
    for s in steps:
        print(f"{s['from']:4.1f}->{s['to']:4.1f} {(s['t_rst'] - s['t_step']) * 1e3:17.2f} "
              f"{s['dVpr']:10.3f} {s['dVprAmp']:12.3f} {s['gain']:8.3f}")
    print()

print(f"{len(steps)} steps with a reset ({sum(s['up'] for s in steps)} up, {sum(not s['up'] for s in steps)} down), "
      f"{skipped} skipped (no rstMirrAmp rise before next step), from {path}")
print(f"gain = dVprAmp/dVpr at the sample before rstMirrAmp crosses {RST_THR} V")
print(f"{'':<12}{'avg gain':>10}{'avg dVpr(mV)':>14}{'avg dVprAmp(mV)':>17}")
for label, sel in (("up-steps", [s for s in steps if s["up"]]),
                   ("down-steps", [s for s in steps if not s["up"]]),
                   ("all steps", steps)):
    if sel:
        print(f"{label:<12}{mean(s['gain'] for s in sel):10.3f}{mean(s['dVpr'] for s in sel):14.3f}"
              f"{mean(s['dVprAmp'] for s in sel):17.3f}")
