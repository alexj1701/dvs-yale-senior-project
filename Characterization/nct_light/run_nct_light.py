#!/usr/bin/env python3
"""Dynamic range of the whole pixel: the NCT step test of ../tb_nct repeated at many baseline photocurrents.

For each light level the netlist is ../tb_nct/tb_nct.sp (same biases, 60% reset pulse, then a step of contrast C) with Iph0
changed. The front end is slower in the dark, so below 20 pA the pulse width, recovery wait and response limit are
stretched by s = 20 pA / Iph0, capped at --max-stretch. A C = 0 run is made at every level.

A response is step-driven if the correct-polarity event comes within 1 ms * s of the step. A run whose pixel is held in reset
(stuck) or had an event in the 3 ms * s before the step (busy) does not count.

NCT at a level = smallest tested contrast that responds. DR is quoted as the unbroken range of light levels around 20 pA
where both ON and OFF NCT are no worse than --factor times their 20 pA values; DR in dB = 20 log10(Imax / Imin).

Run from this folder, in the container:   XYCE=/path/to/Xyce python3 run_nct_light.py
Writes nct_light.csv (every run) and nct_light_nct.csv (NCT per level).
"""
import argparse, csv, math, os, re, subprocess
from concurrent.futures import ThreadPoolExecutor, as_completed

ap = argparse.ArgumentParser()
ap.add_argument("--levels", default="1e-13 3e-13 1e-12 3e-12 1e-11 2e-11 1e-10 1e-9 1e-8 3e-8 5e-8")
ap.add_argument("--contrasts", default="0.01 0.015 0.02 0.025 0.03 0.04 0.06 0.1 0.2")
ap.add_argument("--max-stretch", type=float, default=20.0)
ap.add_argument("--factor", type=float, default=2.0)
ap.add_argument("--jobs", type=int, default=os.cpu_count())
args = ap.parse_args()

XYCE = os.environ.get("XYCE", "Xyce")
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
WORK = "/tmp/nct_light_%d" % os.getpid()
os.makedirs(WORK)
with open(HERE + "/../tb_nct/tb_nct.sp") as f:
    TEMPLATE = f.read().replace("\r\n", "\n")


def sub(pattern, repl, text):
    text, n = re.subn(pattern, lambda m: repl, text, flags=re.M)
    assert n == 1, pattern
    return text


def run(job):
    iph, pol, c = job
    s = min(args.max_stretch, max(1.0, 20e-12 / iph))
    step = 10 + 10 * s                    # ms: 10 ms baseline, then pulse (5 s) and recovery (5 s)
    end_pulse = 10 + 5 * s
    stop = step + 20 * s + 1
    lvl = math.log10(1 + c) if pol == "on" else (math.log10(1 - c) if pol == "off" else 0.0)
    tag = "%g_%s_%g" % (iph, pol, c)
    wave = "%s/%s.csv" % (WORK, tag)
    t = TEMPLATE.replace(".inc ../../common.inc", ".inc %s/common.inc" % ROOT)
    t = t.replace(".inc ../../pixel_rc.spice", ".inc %s/pixel_rc.spice" % ROOT).replace("file=nct_run.csv", "file=%s" % wave)
    t = sub(r"^\.param Iph0 = .*$", ".param Iph0 = %g" % iph, t)
    t = sub(r"^Vtri .*$", "Vtri tri 0 PWL 0 0  10m 0  10.001m 0.2041  %.4fm 0.2041  %.4fm 0  %.4fm 0  %.4fm %.6f  %.4fm %.6f"
            % (end_pulse, end_pulse + 0.001, step, step + 0.001, lvl, stop, lvl), t)
    t = sub(r"^\.tran .*$", ".tran 0.1u %.4fm 0 20u" % stop, t)
    path = "%s/%s.sp" % (WORK, tag)
    with open(path, "w", newline="\n") as f:
        f.write(t)
    with open("%s/%s.log" % (WORK, tag), "w") as log:
        code = subprocess.call([XYCE, path], stdout=log, stderr=subprocess.STDOUT)
    if code != 0 or not os.path.exists(wave):
        return job, "failed", -1.0, s
    rows = []
    with open(wave) as f:
        r = csv.reader(f)
        next(r)
        for row in r:
            try:
                rows.append([float(v) for v in row])
            except ValueError:
                pass
    os.remove(wave)
    state, lat = score(rows, pol, step + 0.001, s)
    return job, state, lat, s


# columns: 0 time, 1 tri, 2 Vdiff, 3 VON, 4 VnOFF, 5 nRstChAmp
def score(rows, pol, step, s):
    t = [r[0] * 1e3 for r in rows]
    if t[-1] < step + 20 * s - 0.01:
        return "failed", -1.0
    ev, last = [], -9.0
    for i in range(len(rows) - 1):
        if rows[i][5] > 0.9 >= rows[i + 1][5] and t[i + 1] - last > 0.3:
            j = i + 1
            k = j
            while k > 0 and t[k - 1] >= t[j] - 0.5:
                k -= 1
            von = max(r[3] for r in rows[k:j + 1])
            voff = min(r[4] for r in rows[k:j + 1])
            ev.append((t[j], "on" if von > 0.9 else ("off" if voff < 0.9 else "?")))
            last = t[j]
    before = max(i for i in range(len(t)) if t[i] < step)
    good = [x for x, p in ev if step <= x <= step + 20 * s and (p == pol or pol == "null")]
    lat = good[0] - step if good else -1.0
    if rows[before][5] < 0.9:
        return "stuck", lat
    if any(step - 3 * s <= x < step for x, p in ev):
        return "busy", lat
    if not good:
        return "none", lat
    return ("step" if lat < 1.0 * s else "late"), lat


levels = [float(v) for v in args.levels.split()]
contrasts = [float(v) for v in args.contrasts.split()]
jobs = [(i, "null", 0.0) for i in levels] + [(i, p, c) for i in levels for p in ("on", "off") for c in contrasts]
jobs.sort(key=lambda j: j[0])            # the dim (long) runs first
results = {}
print("%d runs, %d in parallel; logs in %s" % (len(jobs), args.jobs, WORK), flush=True)
with open(HERE + "/nct_light.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow("iph_A pol C state latency_ms stretch".split())
    with ThreadPoolExecutor(max_workers=args.jobs) as ex:
        futs = [ex.submit(run, j) for j in jobs]
        for n, fut in enumerate(as_completed(futs), 1):
            job, state, lat, s = fut.result()
            results[job] = state
            w.writerow(["%g" % job[0], job[1], "%g" % job[2], state, "%.3f" % lat, "%g" % s])
            f.flush()
            print("[%d/%d] Iph %-6g %-4s C %-5g %s" % (n, len(jobs), job[0], job[1], job[2], state), flush=True)

nct = {}
for i in levels:
    for p in ("on", "off"):
        yes = [c for c in contrasts if results.get((i, p, c)) == "step"]
        nct[i, p] = min(yes) if yes else None

with open(HERE + "/nct_light_nct.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow("iph_A nct_on_pct nct_off_pct null_state".split())
    print("\n  Iph (A)    NCT ON    NCT OFF   C = 0 run      (n/a = no tested contrast gave a step-driven response)")
    for i in levels:
        v = ["%g" % (100 * nct[i, p]) if nct[i, p] else "" for p in ("on", "off")]
        w.writerow(["%g" % i] + v + [results[i, "null", 0.0]])
        print("  %-8g   %-8s  %-8s  %s" % (i, v[0] + "%" if v[0] else "n/a", v[1] + "%" if v[1] else "n/a", results[i, "null", 0.0]))

ref = min(levels, key=lambda i: abs(math.log10(i / 20e-12)))
if nct[ref, "on"] and nct[ref, "off"]:
    def ok(i):
        return all(nct[i, p] and nct[i, p] <= args.factor * nct[ref, p] + 1e-9 for p in ("on", "off"))
    ls = sorted(levels)
    lo = hi = ls.index(ref)
    while lo > 0 and ok(ls[lo - 1]):
        lo -= 1
    while hi < len(ls) - 1 and ok(ls[hi + 1]):
        hi += 1
    print("\nDR (NCT within %g x its value at %g A): %g to %g A = %.0f dB%s"
          % (args.factor, ref, ls[lo], ls[hi], 20 * math.log10(ls[hi] / ls[lo]),
             "  (reaches the %s tested level: a lower bound)" % ("lowest" if lo == 0 else "highest") if lo == 0 or hi == len(ls) - 1 else ""))
else:
    print("\nno ON or OFF response at the reference level; DR not computed")
