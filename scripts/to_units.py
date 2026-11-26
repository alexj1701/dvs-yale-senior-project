import argparse
import math

UNIT = 0.075          # micrometers per ACT unit (lambda for sky130l)
MIN_W = 6             # minimum width in units (0.45 um)
MIN_L = 2             # minimum length in units (0.15 um)


def to_units(um, minimum, scale):
    return max(minimum, math.ceil(round(um * scale / UNIT, 6)))

def main():
    p = argparse.ArgumentParser(description="Convert sciDVS W/L (um) to sky130l ACT units.")
    p.add_argument("w", type=float, help="original width in um")
    p.add_argument("l", type=float, help="original length in um")
    p.add_argument("s", type=float, help="scale factor")
    args = p.parse_args()

    w = to_units(args.w, MIN_W, args.s)
    l = to_units(args.l, MIN_L, args.s)
    print(f"<{w},{l}>  ->  W={w * UNIT:.3f} um, L={l * UNIT:.3f} um")


if __name__ == "__main__":
    main()