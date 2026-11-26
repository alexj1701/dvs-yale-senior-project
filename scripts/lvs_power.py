"""Make implicit Vdd/GND connections explicit for LVS of one subcircuit.

    python3 scripts/lvs_power.py <subckt> < pixel.spice > schematic.spice

pixel.spice (from prs2net) uses Vdd and GND inside subcircuits without listing them as ports, e.g.
pr__stack_33_76_72_4 uses GND but has only the port "top". Netgen then treats that GND as a net local to
the instance. The layout (and the ACT convention) has it connected to the parent's GND.

For every subcircuit below <subckt> (its children, grandchildren, ...) that uses Vdd/GND, directly or
through its own children, this adds Vdd/GND to its port list and passes the parent's Vdd/GND in at each
instance. <subckt> itself is not changed, so its pin list still matches the layout's.
"""
import sys

POWER = ["Vdd", "GND"]


def logical_lines(text):
    out = []
    for raw in text.splitlines():
        if raw.startswith("+") and out and not out[-1].startswith("*"):
            out[-1] += " " + raw[1:].strip()
        else:
            out.append(raw.rstrip())
    return out


def main():
    top = sys.argv[1]
    lines = logical_lines(sys.stdin.read())

    subs = {}          # name -> {"start": index of .subckt line, "end": index of .ends, "pins": [...]}
    cur = None
    for i, ln in enumerate(lines):
        t = ln.split()
        if not t or ln.startswith("*"):
            continue
        if t[0].lower() == ".subckt":
            cur = t[1]
            subs[cur] = {"start": i, "end": None, "pins": t[2:]}
        elif t[0].lower() == ".ends" and cur:
            subs[cur]["end"] = i
            cur = None
    if top not in subs:
        sys.stdout.write("\n".join(lines) + "\n")
        return

    def body(name):
        s = subs[name]
        return range(s["start"] + 1, s["end"])

    def instance_of(ln):
        """subckt name if this line instantiates one of the subcircuits, else None"""
        t = ln.split()
        if t and t[0][0] in "xX" and t[-1] in subs:
            return t[-1]
        return None

    children = {n: set() for n in subs}
    direct = {n: set() for n in subs}
    for n in subs:
        for i in body(n):
            ln = lines[i]
            if not ln.strip() or ln.startswith("*"):
                continue
            c = instance_of(ln)
            if c:
                children[n].add(c)
            for tok in ln.split()[1:]:
                if tok in POWER:
                    direct[n].add(tok)

    need = {}

    def need_of(n, seen=()):
        if n in need:
            return need[n]
        if n in seen:
            return set()
        r = set(direct[n])
        for c in children[n]:
            r |= need_of(c, seen + (n,))
        need[n] = r
        return r

    below = set()

    def walk(n):
        for c in children[n]:
            if c not in below:
                below.add(c)
                walk(c)

    walk(top)
    below.discard(top)

    added = {}         # subckt -> power pins added to its port list
    for n in below:
        extra = [p for p in POWER if p in need_of(n) and p not in subs[n]["pins"]]
        if extra:
            added[n] = extra
            lines[subs[n]["start"]] += " " + " ".join(extra)

    for n in [top] + sorted(below):
        for i in body(n):
            c = instance_of(lines[i]) if lines[i].strip() and not lines[i].startswith("*") else None
            if c in added:
                head, last = lines[i].rsplit(None, 1)
                lines[i] = head + " " + " ".join(added[c]) + " " + last

    sys.stdout.write("\n".join(lines) + "\n")


main()
