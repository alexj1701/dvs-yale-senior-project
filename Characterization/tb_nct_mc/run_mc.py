#!/usr/bin/env python3
"""Monte Carlo version of ../tb_nct: what fraction of mismatched pixels responds to each contrast step (SciDVS: NCT = 50%).

The netlist is ../tb_nct/tb_nct.sp (same biases and light protocol), switched to the tt_mm corner with Xyce sampling.
(tt_mm alone does nothing in Xyce: .SAMPLING with useExpr=true is what draws the mismatch.)

Parallelism: Xyce runs the samples of one netlist one after another, so the pixels are split into batches. Batch b uses
seed SEED+b and BATCH samples, and EVERY contrast of that batch uses the same seed and sample count, so sample k of batch b
is the same physical pixel in every run. All (batch, contrast) jobs run in parallel. Changing --batch or --seed changes the pixels.

Per run, each pixel is classified:
  stuck     held in reset just before the step (nRstChAmp low), it cannot respond
  busy      had a reset event in the 3 ms before the step (free-firing, or not recovered from the pulse)
  step      correct-polarity event within 1 ms of the step
  late      correct-polarity event later than that but inside the window (drift-aided)
  none      no correct-polarity event
The null run (C = 0, longer window) counts events with no light change.

Waveforms are kept in /tmp and deleted after scoring; only mc_results.csv (one row per pixel per run) is written here.

Run from this folder, in the container:  XYCE=/path/to/Xyce python3 run_mc.py [--pixels 100] [--batch 5] [--jobs 24]
Then:  python3 analyze_mc.py
"""
import argparse, csv, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor, as_completed

ap = argparse.ArgumentParser()
ap.add_argument("--pixels", type=int, default=100)
ap.add_argument("--batch", type=int, default=5)
ap.add_argument("--jobs", type=int, default=os.cpu_count())
ap.add_argument("--seed", type=int, default=1)
ap.add_argument("--on", default="0.005 0.01 0.015 0.02 0.025 0.03 0.04", help="ON contrasts (fractions)")
ap.add_argument("--off", default="0.005 0.01 0.015 0.02 0.025 0.03 0.04", help="OFF contrasts (fractions)")
ap.add_argument("--win", type=float, default=20.0, help="response window after the step, ms")
ap.add_argument("--null-win", type=float, default=200.0, help="window of the C = 0 run, ms (0 = skip it)")
ap.add_argument("--vioff", type=float, help="override VIoff_val of tb_nct.sp (V)")
ap.add_argument("--vion", type=float, help="override VIon_val of tb_nct.sp (V)")
ap.add_argument("--out", default="mc_results.csv")
ap.add_argument("--force", action="store_true", help="overwrite the --out file if it already exists")
ap.add_argument("--timeout", type=float, default=7200, help="kill a Xyce job that runs longer than this, seconds")
args = ap.parse_args()

XYCE = os.environ.get("XYCE", "Xyce")
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
WORK = "/tmp/nct_mc_%d" % os.getpid()
STEP_MS = 20.0
OUT = os.path.join(HERE, args.out)
if os.path.exists(OUT) and not args.force:
    sys.exit("%s already exists: pass --out for a new file, or --force to overwrite it" % OUT)
os.makedirs(WORK)


def read(p):
    with open(p) as f:
        return f.read().replace("\r\n", "\n")


def write(p, text):
    with open(p, "w", newline="\n") as f:
        f.write(text)


# common.inc with the mismatch corner and absolute paths
common, n = re.subn(r"^(\.lib\s+\S+sky130\.lib\.spice)\s+tt\s*$", r"\1 tt_mm", read(ROOT + "/common.inc"), flags=re.M)
assert n == 1, "could not switch common.inc to tt_mm"
common = re.sub(r"^\.inc\s+(?!/)(\S+)", lambda m: ".inc %s/%s" % (ROOT, m.group(1)), common, flags=re.M)
write(WORK + "/common_mm.inc", common)
template = read(HERE + "/../tb_nct/tb_nct.sp")
for name, val in (("VIon_val", args.vion), ("VIoff_val", args.vioff)):
    if val is not None:
        template, n = re.subn(r"^.param %s .*$" % name, ".param %s = %g" % (name, val), template, flags=re.M)
        assert n == 1, name
# everything the substitutions below rely on must still be in tb_nct.sp (on non-comment lines)
code_lines = [l for l in template.split("\n") if not l.startswith("*")]
for needle in (".inc ../../common.inc", ".inc ../../pixel_rc.spice", "file=nct_run.csv", "SLEVEL", "TSTEPA", "TSTEPB", "TSTOP"):
    assert any(needle in l for l in code_lines), "tb_nct.sp no longer contains %r; update run_mc.py" % needle


def netlist(tag, pol, c, nsamp):
    import math
    lvl = math.log10(1 + c) if pol == "on" else (math.log10(1 - c) if pol == "off" else 0.0)
    win = args.null_win if pol == "null" else args.win
    t = template.replace(".inc ../../common.inc", ".inc %s/common_mm.inc" % WORK)
    t = t.replace(".inc ../../pixel_rc.spice", ".inc %s/pixel_rc.spice" % ROOT)
    t = t.replace("file=nct_run.csv", "file=%s/%s.csv" % (WORK, tag))
    # replace placeholders on netlist lines only, not in comments
    out = []
    for line in t.split("\n"):
        if not line.startswith("*"):
            line = line.replace("SLEVEL", "%.6f" % lvl).replace("TSTEPA", "%.4fm" % STEP_MS)
            line = line.replace("TSTEPB", "%.4fm" % (STEP_MS + 0.001)).replace("TSTOP", "%.4fm" % (STEP_MS + win + 1))
        if line.strip().lower() != ".end":
            out.append(line)
    out += [".SAMPLING", "+ useExpr=true", ".options SAMPLES numsamples=%d" % nsamp, ".end", ""]
    path = "%s/%s.sp" % (WORK, tag)
    write(path, "\n".join(out))
    return path, win


def samples(path):
    """Yields the waveform of each sample (the csv holds them one after another; time restarts)."""
    rows, last = [], -1.0
    with open(path) as f:
        r = csv.reader(f)
        next(r)
        for row in r:
            try:
                v = [float(x) for x in row]
            except ValueError:
                continue
            if not v:
                continue
            if v[0] < last:
                yield rows
                rows = []
            rows.append(v)
            last = v[0]
    if rows:
        yield rows


# columns: 0 time, 1 tri, 2 Vdiff, 3 VON, 4 VnOFF, 5 nRstChAmp  (same event rule as ../tb_nct/analyze_nct.py)
def score(rows, pol, win):
    t = [r[0] * 1e3 for r in rows]
    step = STEP_MS + 0.001
    ev, last = [], -9.0
    for i in range(len(rows) - 1):
        if rows[i][5] > 0.9 >= rows[i + 1][5] and t[i + 1] - last > 0.3:
            j = i + 1
            k0 = j
            while k0 > 0 and t[k0 - 1] >= t[j] - 0.5:
                k0 -= 1
            von = max(r[3] for r in rows[k0:j + 1])
            voff = min(r[4] for r in rows[k0:j + 1])
            ev.append((t[j], "on" if von > 0.9 else ("off" if voff < 0.9 else "?")))
            last = t[j]
    before = max(i for i in range(len(t)) if t[i] < step)
    after = [(x, p) for x, p in ev if step <= x <= step + win]
    good = [x for x, p in after if p == pol or pol == "null"]
    lat = good[0] - step if good else -1.0
    if rows[before][5] < 0.9:
        state = "stuck"
    elif any(step - 3.0 <= x < step for x, p in ev):
        state = "busy"
    elif not good:
        state = "none"
    else:
        state = "step" if lat < 1.0 else "late"
    complete = t[-1] >= step + win - 0.01
    return state, lat, rows[before][2], len(after), sum(p == "on" for x, p in after), complete


def run(job):
    batch, pol, c, nsamp = job
    tag = "b%d_%s_%g" % (batch, pol, c)
    path, win = netlist(tag, pol, c, nsamp)
    start = time.time()
    with open("%s/%s.log" % (WORK, tag), "w") as log:
        try:
            code = subprocess.call([XYCE, "-randseed", str(args.seed + batch), path], stdout=log, stderr=subprocess.STDOUT,
                                   timeout=args.timeout)
        except subprocess.TimeoutExpired:      # subprocess kills the child before raising
            code = -1
            log.write("\nrun_mc.py: killed after %.0f s\n" % args.timeout)
    out = []
    wave = "%s/%s.csv" % (WORK, tag)
    if os.path.exists(wave):
        for k, rows in enumerate(samples(wave)):
            state, lat, idle, nev, non, complete = score(rows, pol, win)
            if complete:
                out.append([batch * args.batch + k, pol, "%g" % c, state, "%.3f" % lat, "%.4f" % idle, nev, non, "%g" % win])
        os.remove(wave)
    return job, tag, code, out, time.time() - start


batches = []
left, b = args.pixels, 0
while left > 0:
    batches.append((b, min(args.batch, left)))
    left -= args.batch
    b += 1
runs = [("on", float(c)) for c in args.on.split()] + [("off", float(c)) for c in args.off.split()]
if args.null_win > 0:
    runs.insert(0, ("null", 0.0))          # the long ones first
jobs = [(b, pol, c, n) for pol, c in runs for b, n in batches]

print("%d pixels, %d contrasts, %d jobs, %d in parallel; logs in %s" % (args.pixels, len(runs), len(jobs), args.jobs, WORK), flush=True)
t0 = time.time()
failed = 0
with open(OUT, "w", newline="") as f:
    w = csv.writer(f)
    w.writerow("pixel pol C state latency_ms idle_vdiff events on_events window_ms".split())
    with ThreadPoolExecutor(max_workers=args.jobs) as ex:
        futures = [ex.submit(run, j) for j in jobs]
        for done, fut in enumerate(as_completed(futures), 1):
            job, tag, code, out, secs = fut.result()
            if code != 0 or len(out) != job[3]:
                # nothing from a failed job goes into the csv, so every pixel has the same set of contrasts
                failed += 1
                print("PROBLEM %s: exit %d, %d of %d pixels scored, none written (see %s/%s.log)" % (tag, code, len(out), job[3], WORK, tag), flush=True)
            else:
                w.writerows(out)
                f.flush()
                os.remove("%s/%s.log" % (WORK, tag))
                os.remove("%s/%s.sp" % (WORK, tag))
            print("[%d/%d] %-18s %5.0f s   (elapsed %.1f min)" % (done, len(jobs), tag, secs, (time.time() - t0) / 60), flush=True)
print("finished in %.1f min, %d problem job(s); results in %s" % ((time.time() - t0) / 60, failed, args.out))
