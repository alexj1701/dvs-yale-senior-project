from pathlib import Path
import subprocess
import re

root = Path("init_rect")
out_dir = Path("tcl")
out_dir.mkdir(exist_ok=True)

def to_internal_units(tcl_text):
    # Only touch "box" lines. Magic reads a bare number as lambda (10 nm here),
    # but the .rect files are in 5 nm internal units, so tag each number with "i".
    out = []
    for line in tcl_text.splitlines():
        if line.startswith("box "):
            line = re.sub(r"(-?\d+)", r"\1i", line)
        out.append(line)
    return "\n".join(out) + "\n"

#  mag.pl foo.rect > foo.tcl
for p in root.rglob("*.rect"):
    result = subprocess.run(["mag.pl", str(p)], capture_output=True, text=True)
    if result.returncode != 0:
        print(f"mag.pl failed on {p.name}:\n{result.stderr}")
        continue
    (out_dir / (p.stem + ".tcl")).write_text(to_internal_units(result.stdout))