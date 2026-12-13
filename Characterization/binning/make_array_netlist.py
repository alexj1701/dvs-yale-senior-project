#!/usr/bin/env python3
"""Make a Xyce-ready 2x2 array subckt from the Magic extraction of pixel_array_2x2.

Inputs  (from scripts/pex.sh pixel_array_2x2):
    ../../mag/pex/pixel_array_2x2.spice       hierarchical: used only to learn which pixel_wired pins share a net
    ../../mag/pex/pixel_array_2x2_flat.spice  flat netlist with parasitic caps: this becomes the subckt body
Output:
    pixel_array_2x2_pex.spice                 .subckt pixel_array_2x2 <ports> ... .ends

The extracted array has no ports of its own and its net names contain [ | ] / # ( ), which Xyce cannot read.
So this script
  * gives the shared nets clean port names (see PORT NAMING below),
  * sanitizes every other net name:  pixel_wired_0[1|0]/pixel_0/preamp_0/out  ->  pixel_wired_0_1_0.pixel_0.preamp_0.out
    (instance index is [row|col]: [0|0] is the pixel at the layout origin, [1|0] the one above it, [0|1] to its right),
  * ties VSUBS to GND and the pixels' Vdd net to the global vdd,
  * adds nrs=1 nrd=1 to the fets (Magic does not write them; scripts/pex.sh does the same for the RC netlist),
  * adds pj=76 to the photodiode (Magic writes only its area).

PORT NAMING
    one port per signal (the layout only joins them per row or column; the test drives them from one source):
        Vcasc Vg_fb VIpr VIdiff VIon VIoff Vref VIoffh VIprMirr VIprBuff byp rGND enableBinning CRes TX Csel
    per row / per column (genuinely separate lines):  RR_r<row> RA_r<row> apsOut_r<row>   CA_c<col> CRON_c<col> CROFF_c<col>
    per pixel:  Vpd_p<row><col>      reset: reset_p<row><col> when one pixel owns the net, reset_r<row> when a row shares it
    Vpd_bin and Vpr_bin stay inside the subckt (the neighbour-to-neighbour binning nets).
Note the pixel_wired pin labelled CRON (the first one) is the pixel's VIon input; pixel_0/CRON is the real CRON.
"""
import collections, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
PEX = os.path.join(HERE, "..", "..", "mag", "pex")
HIER = os.path.join(PEX, "pixel_array_2x2.spice")
FLAT = os.path.join(PEX, "pixel_array_2x2_flat.spice")
OUT = os.path.join(HERE, "pixel_array_2x2_pex.spice")

GLOBAL = ["Vcasc", "Vg__fb", "VIpr", "VIdiff", "VIon", "VIoff", "Vref", "VIoffh", "VIprMirr", "VIprBuff", "byp",
          "rGND", "enableBinning", "CRes", "TX", "Csel"]
PORT_NAME = {"Vg__fb": "Vg_fb"}
ROW = ["RR", "RA", "apsOut"]
COL = ["CA", "CRON", "CROFF"]
INTERNAL = {"Vpd__bin": "Vpd_bin", "Vpr__bin": "Vpr_bin"}


def sanitize(tok):
    tok = re.sub(r"\[(\d+)\|(\d+)\]", r"_\1_\2", tok)
    tok = tok.replace("/", ".").replace("#", "_").replace("(", "_").replace(")", "_")
    return tok.replace("[", "_").replace("]", "_").replace("|", "_")


def joined(path):
    out = []
    for l in open(path).read().splitlines():
        if l.startswith("+") and out:
            out[-1] += " " + l[1:]
        else:
            out.append(l)
    return out


# ---- which pixel_wired pins share a net (from the hierarchical netlist) ----
hier = joined(HIER)
pins = next(l.split()[2:] for l in hier if l.startswith(".subckt pixel_wired "))
insts, top = {}, False
for l in hier:
    if l.startswith(".subckt pixel_array_2x2"):
        top = True
    elif top and l.startswith("Xpixel_wired_0["):
        f = l.split()
        m = re.match(r"Xpixel_wired_0\[(\d+)\|(\d+)\]", f[0])
        insts[(int(m.group(1)), int(m.group(2)))] = f[1:-1]
assert len(insts) == 4, "expected a 2x2 array"

nets = collections.defaultdict(list)          # net -> [(row, col, pin)]
for (r, c), v in insts.items():
    for p, n in zip(pins, v):
        nets[n].append((r, c, p))


def pin_label(p):
    """pixel_wired pin -> signal name; the unprefixed CRON pin is really VIon."""
    if p == "CRON":
        return "VIon"
    return p[len("pixel_0/"):] if p.startswith("pixel_0/") else p


rename, ports = {}, set()
for n, users in nets.items():
    labels = {pin_label(p) for _, _, p in users}
    rows = sorted({r for r, _, _ in users})
    cols = sorted({c for _, c, _ in users})
    users_rc = sorted({(r, c) for r, c, _ in users})
    if n == "VSUBS":
        rename[n] = "GND"
    elif labels == {"Vdd"}:
        rename[n] = "vdd"
    elif labels & set(GLOBAL):
        assert len(labels & set(GLOBAL)) == 1, (n, labels)
        sig = next(iter(labels & set(GLOBAL)))
        rename[n] = PORT_NAME.get(sig, sig); ports.add(rename[n])
    elif labels & set(ROW):
        sig = next(iter(labels & set(ROW))); assert len(rows) == 1, (n, users)
        rename[n] = f"{sig}_r{rows[0]}"; ports.add(rename[n])
    elif labels & set(COL):
        sig = next(iter(labels & set(COL))); assert len(cols) == 1, (n, users)
        rename[n] = f"{sig}_c{cols[0]}"; ports.add(rename[n])
    elif "reset" in labels:
        owners = sorted({(r, c) for r, c, p in users if pin_label(p) == "reset"})
        if len(owners) == 1:
            rename[n] = f"reset_p{owners[0][0]}{owners[0][1]}"
        else:
            assert len({r for r, _ in owners}) == 1, ("reset net spans rows", n, owners)
            rename[n] = f"reset_r{owners[0][0]}"
        ports.add(rename[n])
    elif labels & set(INTERNAL):
        rename[n] = INTERNAL[next(iter(labels & set(INTERNAL)))]
    # anything else (Vmirr0 test points, wells, unlabeled metal) is only sanitized

for (r, c) in insts:
    n = f"pixel_wired_0[{r}|{c}]/pixel_0/Vpd"
    rename[n] = f"Vpd_p{r}{c}"; ports.add(rename[n])

# ---- rewrite the flat netlist ----
body, seen = [], set()
for l in open(FLAT).read().splitlines():
    if not l.strip() or l.startswith(("*", ".")):
        continue
    f = l.split()
    new = []
    for i, t in enumerate(f):
        if i == 0 or "=" in t:
            new.append(t)
        else:
            t2 = rename.get(t, sanitize(t)); seen.add(t2); new.append(t2)
    s = " ".join(new)
    if re.search(r"sky130_fd_pr__[np]fet", s) and not re.search(r"\bnr[sd]=", s):
        s += " nrs=1 nrd=1"
    if s[:1] in "Dd" and "ps2dn" in s.lower() and re.search(r"\barea=361(\.0*)?(\s|$)", s) and not re.search(r"\bpj=", s):
        s += " pj=76"   # Magic writes only area= for the photodiode; its 19 um square has a 76 um perimeter (sidewall leakage)
    body.append(s)

missing = sorted(p for p in ports if p not in seen)
order = sorted(ports)
with open(OUT, "w", newline="\n") as o:
    o.write("* Generated by make_array_netlist.py from mag/pex/pixel_array_2x2_flat.spice - do not edit by hand.\n")
    o.write(".subckt pixel_array_2x2 " + " ".join(order) + "\n")
    o.write("\n".join(body) + "\n.ends\n")
print(f"wrote {os.path.relpath(OUT, HERE)}: {len(body)} lines, {len(order)} ports")
print("ports:", " ".join(order))
if missing:
    print("WARNING: ports that never appear in the flat netlist (floating):", " ".join(missing))
