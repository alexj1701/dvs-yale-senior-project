"""Make one relabeled copy of each generated cell per DEF instance.

    python3 scripts/relabel_from_def.py [pixel.def]      (run from the project folder)

The generated cells name their pins in[0], in[1], ... in the order ACT found them,
so the same pin means different signals in different cells, and one cell type can be
used by several instances with different nets. pixel.def knows the real net on every
pin of every instance, so for each instance this writes

    mag/instances/<instance>.mag     e.g. pc0_apr0_acx1.mag

which is mag/generated/<cell>.mag with each signal label (in(0), out, ...) replaced by
its net name from the DEF (Vpd, Vcasc, pc0_aVpr, ...). The GND/Vdd labels are left alone.
The file name is the instance name used in wiring_map.md. Cells that are not in
mag/generated (e.g. the hand-drawn pr__stack) are skipped.
"""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
def_path = Path(sys.argv[1]) if len(sys.argv) > 1 else root / "pixel.def"
gen_dir = root / "mag" / "generated"
out_dir = root / "mag" / "instances"

text = def_path.read_text()
comp = {}
m = re.search(r"^COMPONENTS.*?;\s*(.*?)^END COMPONENTS", text, re.S | re.M)
for name, cell in re.findall(r"^-\s+(\S+)\s+(\S+)", m.group(1), re.M):
    comp[name] = cell

pin_net = {name: {} for name in comp}      # instance -> {DEF pin: net}
m = re.search(r"^NETS.*?;\s*(.*?)^END NETS", text, re.S | re.M)
for chunk in m.group(1).split(";"):
    chunk = chunk.strip()
    if not chunk.startswith("-"):
        continue
    net = chunk[1:].split()[0]
    for inst, pin in re.findall(r"\(\s*(\S+)\s+(\S+)\s*\)", chunk):
        if inst != "PIN" and inst in pin_net:
            pin_net[inst][pin] = net


def def_pin(label):
    # label in the .mag: in(0)  ->  DEF pin: in_50_6   (ACT writes "[" as _5 and "]" as _6)
    return re.sub(r"\((\d+)\)", r"_5\1_6", label)


out_dir.mkdir(parents=True, exist_ok=True)
written, skipped, unmapped = 0, [], []
for inst, cell in sorted(comp.items()):
    src = gen_dir / f"{cell}.mag"
    if not src.exists():
        skipped.append(f"{inst} ({cell})")
        continue
    nets = pin_net[inst]
    lines = []
    for ln in src.read_text().splitlines():
        t = ln.split()
        if len(t) == 8 and t[0] == "rlabel":
            net = nets.get(def_pin(t[7]))
            if net is not None:
                t[7] = net
                ln = " ".join(t)
            elif t[7] not in ("GND", "Vdd"):
                unmapped.append(f"{inst}: {t[7]}")
        lines.append(ln)
    (out_dir / f"{inst}.mag").write_text("\n".join(lines) + "\n")
    written += 1

print(f"wrote {written} relabeled cells to {out_dir.relative_to(root)}")
if skipped:
    print("skipped (no .mag in mag/generated): " + ", ".join(skipped))
if unmapped:
    print("labels with no net in the DEF (left unchanged):")
    for u in unmapped:
        print("  " + u)
