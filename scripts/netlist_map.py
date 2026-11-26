"""Wiring sheet from the DEF that ACT generates (pixel.def, written by interact_create_layout).

    python3 scripts/netlist_map.py [pixel.def] [pixel.spice] [-o wiring_map.md]   (-o - prints to the terminal)

The DEF lists every leaf layout cell with a hierarchical instance name, e.g.
    pc0_apa0_acx6   ->  pixel_core pc0 / preamp pa0 / cell x6
and every net with the (instance pin) pairs on it. pixel.spice is only used to
turn the names in the path (pc0, pa0, ...) into block types (pixel_core,
preamp, ...). Pin names are cleaned up: in_50_6 -> in[0].

Output has two views:
  1. by block: every cell in the block, with the net on each pin
  2. by net:   every net, with all the cell pins on it (nets that leave a
               block are marked)
"""
import re
import sys
from collections import defaultdict
from pathlib import Path

import argparse
import io

ap = argparse.ArgumentParser(description="Wiring sheet from pixel.def")
ap.add_argument("def_file", nargs="?", default="pixel.def")
ap.add_argument("spice_file", nargs="?", default="pixel.spice")
ap.add_argument("-o", "--out", default="wiring_map.md",
                help="markdown file to write (default wiring_map.md; use - for stdout)")
args = ap.parse_args()
def_path = Path(args.def_file)
spice_path = Path(args.spice_file)

# collect everything the script prints, then write it to the output file at the end
_buf = io.StringIO()
_stdout = sys.stdout
sys.stdout = _buf


def clean_pin(p):
    # in_50_6 -> in[0]   (ACT mangles "[" and "]" in names)
    return re.sub(r"_5(\d+)_6", r"[\1]", p)


# ---- block types from pixel.spice -------------------------------------
sub_inst = defaultdict(dict)       # subckt -> {instance name (no x): subckt type}
inst_args = defaultdict(dict)      # subckt -> {instance name: [net on each pin of the instance]}
subckt_pins = {}                   # subckt -> [pin names]
if spice_path.exists():
    lines = []
    for raw in spice_path.read_text().splitlines():
        if raw.startswith("*") or not raw.strip():
            continue
        if raw.startswith("+") and lines:
            lines[-1] += " " + raw[1:].strip()
        else:
            lines.append(raw.strip())
    names, cur = set(), None
    for ln in lines:
        t = ln.split()
        if t[0].lower() == ".subckt":
            names.add(t[1])
            subckt_pins[t[1]] = t[2:]
    for ln in lines:
        t = ln.split()
        if t[0].lower() == ".subckt":
            cur = t[1]
        elif t[0].lower() == ".ends":
            cur = None
        elif cur and t[0].lower().startswith("x") and t[-1] in names:
            sub_inst[cur][t[0][1:]] = t[-1]
            inst_args[cur][t[0][1:]] = t[1:-1]    # nets on the instance line, in pin order


def split_path(inst):
    # first token is the plain instance name, later tokens carry an "a" prefix
    toks = inst.split("_")
    return [toks[0]] + [t[1:] if t.startswith("a") else t for t in toks[1:]]


def block_of(inst):
    toks = split_path(inst)
    cur, label = "pixel", []
    for t in toks[:-1]:
        typ = sub_inst.get(cur, {}).get(t)
        label.append(f"{typ or '?'} {t}")
        cur = typ
    return " / ".join(label) if label else "(top)", toks[-1]


def path_types(tokens):
    # subckt type of each instance along a path, starting from the top cell "pixel"
    types, cur = [], "pixel"
    for t in tokens:
        cur = sub_inst.get(cur, {}).get(t)
        types.append(cur)
        if cur is None:
            break
    return types


def flat_name(tokens, net):
    # net "Vpr" inside pc0 -> DEF name pc0_aVpr (first token plain, later ones prefixed "a")
    return "_".join([tokens[0]] + ["a" + t for t in tokens[1:]] + ["a" + net])


def resolve(tokens, types, depth, net):
    """DEF net name of `net`, a net used inside the instance tokens[:depth]."""
    if depth == 0 or net.lower() in ("vdd", "gnd"):
        return net
    typ = types[depth - 1]
    parent = "pixel" if depth == 1 else types[depth - 2]
    pins = subckt_pins.get(typ, [])
    if net in pins:      # a port of that instance: follow it out to the parent's net
        args = inst_args.get(parent, {}).get(tokens[depth - 1])
        if args is None or len(args) != len(pins):
            return None
        return resolve(tokens, types, depth - 1, args[pins.index(net)])
    return flat_name(tokens[:depth], net)


def block_ports(inst):
    """{DEF net: [block pin names]} for the block that contains this leaf instance."""
    tokens = split_path(inst)[:-1]
    types = path_types(tokens)
    if not tokens or None in types:
        return {}
    parent = "pixel" if len(tokens) == 1 else types[-2]
    pins = subckt_pins.get(types[-1], [])
    args = inst_args.get(parent, {}).get(tokens[-1])
    if args is None or len(args) != len(pins):
        return {}
    out = {}
    for pin, arg in zip(pins, args):
        net = resolve(tokens, types, len(tokens) - 1, arg)
        if net is not None:
            out.setdefault(net, []).append(pin)
    return out


# ---- parse the DEF ----------------------------------------------------
text = def_path.read_text()
comp = {}      # instance -> full cell name = the .mag file name (no extension)
m = re.search(r"^COMPONENTS.*?;\s*(.*?)^END COMPONENTS", text, re.S | re.M)
for name, cell in re.findall(r"^-\s+(\S+)\s+(\S+)", m.group(1), re.M):
    comp[name] = cell

nets = {}      # net -> [(inst or "PIN", pin)]
m = re.search(r"^NETS.*?;\s*(.*?)^END NETS", text, re.S | re.M)
for chunk in m.group(1).split(";"):
    chunk = chunk.strip()
    if not chunk.startswith("-"):
        continue
    nm = chunk[1:].split()[0]
    nets[nm] = re.findall(r"\(\s*(\S+)\s+(\S+)\s*\)", chunk)

pin_net = defaultdict(dict)    # inst -> {pin: net}
for nm, members in nets.items():
    for inst, pin in members:
        if inst != "PIN":
            pin_net[inst][pin] = nm

blocks = defaultdict(list)
for inst in comp:
    b, leaf = block_of(inst)
    blocks[b].append(inst)

print(f"# Wiring map from {def_path.name}\n")
print(f"{len(comp)} cells, {len(nets)} nets. Instance names are hierarchical: "
      "`pc0_apa0_acx6` = pixel_core `pc0` / preamp `pa0` / cell `x6`. "
      "The cell column is the full file name (`mag/generated/<cell>.mag`), e.g. "
      "`:getcell ../generated/<cell>`.\n")

# ---- view 1: by block -------------------------------------------------
POWER = {"vdd", "gnd"}
print("## By block\n")
for b in sorted(blocks):
    print(f"### {b}\n")
    print("| instance | cell | pin -> net |")
    print("|---|---|---|")
    for inst in sorted(blocks[b]):
        pins = ", ".join(f"`{clean_pin(p)}` -> `{n}`"
                         for p, n in sorted(pin_net.get(inst, {}).items()))
        print(f"| `{inst}` | `{comp[inst]}` | {pins} |")
    print()
    # port nets of this block: nets that also touch something outside the block
    mine = set(blocks[b])
    pin_of = block_ports(sorted(mine)[0])      # DEF net -> block pin name(s) from pixel.spice
    ports = []
    for nm, members in nets.items():
        here = [(i, p) for i, p in members if i in mine]
        if not here or nm.lower() in POWER:
            continue
        if any(i == "PIN" or i not in mine for i, _ in members):
            pins = ", ".join(f"{i.split('_')[-1][1:]}.{clean_pin(p)}" for i, p in here)
            lbl = " / ".join(f"`{p}`" for p in pin_of.get(nm, []))
            ports.append(f"{lbl} = `{nm}` ({pins})" if lbl else f"`{nm}` ({pins})")
    print("**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)\n")
    for s_ in ports or ["(none)"]:
        print(f"- {s_}")
    print()

# ---- view 2: by net ---------------------------------------------------
print("## By net\n")
print("`*` = the net connects more than one block (needs a wire between them).\n")
print("| net | connects |")
print("|---|---|")
for nm, members in nets.items():
    blks, parts = set(), []
    for inst, pin in members:
        if inst == "PIN":
            parts.append(f"**port {pin}**")
            continue
        b, leaf = block_of(inst)
        blks.add(b)
        parts.append(f"{b.split(' / ')[-1]}:{leaf}.{clean_pin(pin)}")
    star = "*" if len(blks) > 1 or any(i == "PIN" for i, _ in members) else ""
    print(f"| `{nm}`{star} | {'; '.join(parts)} |")

sys.stdout = _stdout
if args.out == "-":
    sys.stdout.write(_buf.getvalue())
else:
    Path(args.out).write_text(_buf.getvalue(), encoding="utf-8")
    print(f"wrote {args.out}")
