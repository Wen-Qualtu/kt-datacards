"""Draw the operative UI icons for the MOUNTED movement actions (Sprint, Turn,
Leap) in the style of xSpaghettyx's Reposition / Dash / Charge icons: a light
glyph on an orange square. The KT Move node hands their URLs to MOUNTED
operatives, so a redrawn icon only needs a new run of generate_tts.

    python -m tools.generate_action_icons   (writes config/defaults/action-icons/*.png)
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "config" / "defaults" / "action-icons"
ORANGE = (241, 93, 34)
LIGHT = (231, 231, 231)
SIZE = 512
SS = 4   # supersampling for smooth edges
W = SIZE * SS


def px(v):
    return v * W


def head(draw, tip, angle, length=0.22, width=0.30):
    """A filled arrowhead with its tip at `tip`, pointing along `angle` (radians)."""
    tx, ty = px(tip[0]), px(tip[1])
    bx, by = tx - math.cos(angle) * px(length), ty - math.sin(angle) * px(length)
    nx, ny = -math.sin(angle) * px(width) / 2, math.cos(angle) * px(width) / 2
    draw.polygon([(tx, ty), (bx + nx, by + ny), (bx - nx, by - ny)], fill=LIGHT)
    return bx, by


def shaft(draw, points, width=0.11):
    draw.line([(px(x), px(y)) for x, y in points], fill=LIGHT, width=round(px(width)), joint="curve")


def sprint(draw):
    angle = math.radians(-20)
    base = head(draw, (0.90, 0.36), angle)
    shaft(draw, [(0.30, 0.58), (base[0] / W + 0.01, base[1] / W)])
    for i, (x, y) in enumerate([(0.08, 0.50), (0.14, 0.66), (0.20, 0.82)]):
        length = 0.16 - i * 0.03
        shaft(draw, [(x, y), (x + math.cos(angle) * length, y + math.sin(angle) * length)], width=0.06)


def arc(cx, cy, r, start, end, steps=48):
    return [(cx + math.cos(math.radians(start + (end - start) * i / steps)) * r,
             cy + math.sin(math.radians(start + (end - start) * i / steps)) * r) for i in range(steps + 1)]


def turn(draw):
    points = arc(0.50, 0.54, 0.27, 160, 400)
    end = points[-1]
    angle = math.radians(400 + 90)
    base = head(draw, (end[0] + math.cos(angle) * 0.12, end[1] + math.sin(angle) * 0.12), angle)
    shaft(draw, points[:-1] + [(base[0] / W, base[1] / W)])


def leap(draw):
    points = [(0.10 + 0.70 * t, 0.80 - 2.2 * 0.70 * t * (1 - t)) for t in [i / 40 for i in range(41)]]
    x0, y0 = points[-2]
    x1, y1 = points[-1]
    angle = math.atan2(y1 - y0, x1 - x0)
    base = head(draw, (x1 + math.cos(angle) * 0.13, y1 + math.sin(angle) * 0.13), angle)
    shaft(draw, points + [(base[0] / W, base[1] / W)])
    shaft(draw, [(0.06, 0.90), (0.94, 0.90)], width=0.05)


ICONS = {"sprint.png": sprint, "turn.png": turn, "leap.png": leap}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, glyph in ICONS.items():
        image = Image.new("RGB", (W, W), ORANGE)
        glyph(ImageDraw.Draw(image))
        image.resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(OUT / name)
        print(f"Built {OUT / name}")


if __name__ == "__main__":
    main()
