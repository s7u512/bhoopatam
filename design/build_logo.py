#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0
"""Build the Bhoopatam logo from code.

A yellow map pin on a red tile, with a sickle cut out of it. The tile, the colours, and the
sickle's shape come from the WaveMaterial logo, which is our own work.

Writes, in design/logo/:
    logo.vectorcraft   editable VectorCraft document, with named layers
    logo.svg           the logo
    logo-512.png       the logo at 512 px
    logo-stamp.svg     one colour, one path: solid tile, pin cut out, sickle solid

and the copies the package uses: man/figures/logo.svg and inst/logo-stamp.svg.

Usage: python3 design/build_logo.py    (needs vectorcraft-cli)
"""

import json
import math
import re
import shutil
import subprocess
from pathlib import Path

OUT = Path(__file__).resolve().parent / "logo"
RED, YELLOW = "#C81400", "#FFE600"
TILE = "M56.32 0 L199.68 0 C230.785 0 256 25.215 256 56.32 L256 199.68 C256 230.785 230.785 256 199.68 256 L56.32 256 C25.215 256 0 230.785 0 199.68 L0 56.32 C0 25.215 25.215 0 56.32 0 Z"
BLADE = "M78.547 169.23 L49.457 192.195 L35.672 175.441 L77.189 142.196 C97.392 163.674 130.245 176.807 158.542 163.645 C198.851 144.897 204.059 89.67 184.095 54.542 C233.519 87.533 232.458 163.168 180.435 192.195 C145.72 211.565 102.966 198.957 78.547 169.23 Z"


def sickle(k, cx, cy):
    """The sickle, scaled by k, with its middle at (cx, cy)."""
    n = iter(range(10**6))
    def move(m):
        i = next(n)
        return f"{(float(m[0]) - (134.5 if i % 2 == 0 else 130)) * k + (cx if i % 2 == 0 else cy):.3f}"
    return re.sub(r"\d+\.?\d*", move, BLADE)


def arc(cx, cy, r, a0, a1):
    """Cubic segments along a circle, from angle a0 to a1 (radians), without the starting move."""
    n = max(1, math.ceil(abs(a1 - a0) / (math.pi / 2))); s = (a1 - a0) / n; h = 4 / 3 * math.tan(s / 4); out = []
    for i in range(n):
        a, b = a0 + i * s, a0 + (i + 1) * s
        out.append("C%.3f %.3f %.3f %.3f %.3f %.3f" % (cx + r * (math.cos(a) - h * math.sin(a)), cy + r * (math.sin(a) + h * math.cos(a)),
                   cx + r * (math.cos(b) + h * math.sin(b)), cy + r * (math.sin(b) - h * math.cos(b)), cx + r * math.cos(b), cy + r * math.sin(b)))
    return " ".join(out)


def pin(cx, cy, r, tip):
    """A map pin: a round head whose sides run straight to the tip."""
    t = math.acos(r / (tip - cy)); a0, a1 = math.pi / 2 + t, math.pi / 2 - t + 2 * math.pi
    return f"M{cx:.3f} {tip:.3f} L{cx + r * math.cos(a0):.3f} {cy + r * math.sin(a0):.3f} {arc(cx, cy, r, a0, a1)} Z"


PIN = pin(128, 102, 74, 230)
SICKLE = sickle(0.54, 126, 104)


def build_logo():
    steps = [{"command": "file.new", "params": {"name": "Bhoopatam logo", "width": 256, "height": 256,
                                                "units": "Pixels", "backgroundContents": "transparent"}}]
    for name, d, fill in [("Tile", TILE, RED), ("Pin", PIN, YELLOW), ("Sickle", SICKLE, RED)]:
        n = len(steps)  # index of the path.create step, referenced as "$n.id"
        steps += [
            {"command": "path.create", "params": {"d": d}},
            {"command": "paint.setFill", "params": {"id": f"${n}.id", "color": fill}},
            {"command": "paint.setStroke", "params": {"id": f"${n}.id", "none": True}},
            {"command": "object.setProps", "params": {"id": f"${n}.id", "name": name}},
        ]
    cmd = ["vectorcraft-cli", "run", "--commands", "-", "--width", "512"]
    for name in ("logo.vectorcraft", "logo.svg", "logo-512.png"):
        cmd += ["--export", str(OUT / name)]
    res = subprocess.run(cmd, input=json.dumps(steps), capture_output=True, text=True)
    if res.returncode:
        raise SystemExit(f"vectorcraft-cli failed:\n{res.stdout}\n{res.stderr}")


def build_stamp():
    (OUT / "logo-stamp.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
        f'<path fill-rule="evenodd" d="{TILE} {PIN} {SICKLE}"/></svg>\n'
    )


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    build_logo()
    build_stamp()
    repo = OUT.parents[1]
    shutil.copy(OUT / "logo.svg", repo / "man" / "figures" / "logo.svg")
    shutil.copy(OUT / "logo-stamp.svg", repo / "inst" / "logo-stamp.svg")
    print("built", ", ".join(sorted(p.name for p in OUT.iterdir())))
