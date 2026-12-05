"""Build the KT Move node and KT Targeting node tile images in the base table's
style: the frame of its "Datasheet HUD module" tile with xSpaghettyx's operative
UI icon inside (Reposition for movement, Attack for targeting), so the nodes
match the buttons they serve.

    python -m tools.generate_node_icons   (writes output/_generic-tts-objects/*-node-icon.png)
"""

import io
import urllib.request
from pathlib import Path

from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "output" / "_generic-tts-objects"
FRAME_URL = "https://steamusercontent-a.akamaihd.net/ugc/16116371840479267578/0D860E96E746BC7647E8FC4C53B2B5CE889A3AB0/"
ICONS = {
    "move-node-icon.png": "https://steamusercontent-a.akamaihd.net/ugc/16924048628317169513/5A78504032E1BA5E570142E53B1168F432447284/",
    "targeting-node-icon.png": "https://steamusercontent-a.akamaihd.net/ugc/13622127832795148321/A5A0CAE8D79017D07CC67DA8C227D86ABF050BC3/",
}
ORANGE = (241, 93, 34)
PANEL = (227, 228, 229)
SIZE = 512
GLYPH = 0.62   # glyph size as a share of the tile


def fetch(url):
    with urllib.request.urlopen(url, timeout=30) as response:
        return Image.open(io.BytesIO(response.read())).convert("RGB")


def frame():
    """The module tile with its own glyph (triangle + cards) painted out: every
    orange area not connected to the outer frame becomes panel."""
    image = fetch(FRAME_URL)
    w, h = image.size
    px = image.load()
    orange = lambda c: c[0] > 180 and c[1] < 170 and c[0] - c[2] > 60
    frame_px, stack = set(), [(x, y) for x in range(w) for y in (0, h - 1)]
    stack += [(x, y) for y in range(h) for x in (0, w - 1)]
    while stack:
        x, y = stack.pop()
        if (x, y) in frame_px or not (0 <= x < w and 0 <= y < h) or not orange(px[x, y]):
            continue
        frame_px.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    glyph = Image.new("L", (w, h), 0)
    gp = glyph.load()
    for y in range(h):
        for x in range(w):
            c = px[x, y]
            if (x, y) not in frame_px and (orange(c) or (c[0] > 200 and c[1] < 215 and c[0] - c[2] > 25)):
                gp[x, y] = 255
    glyph = glyph.filter(ImageFilter.MaxFilter(5))   # take the anti-aliased rims too
    image.paste(Image.new("RGB", (w, h), PANEL), (0, 0), glyph)
    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def glyph_mask(icon):
    """The light glyph of an operative UI icon (light on orange) as a mask."""
    side = round(SIZE * GLYPH)
    icon = icon.resize((side, side), Image.Resampling.LANCZOS)
    return icon.convert("L").point(lambda v: 255 if v > 170 else 0)


def main():
    base = frame()
    for name, url in ICONS.items():
        image = base.copy()
        mask = glyph_mask(fetch(url))
        offset = ((SIZE - mask.width) // 2, (SIZE - mask.height) // 2)
        image.paste(Image.new("RGB", mask.size, ORANGE), offset, mask)
        image.save(OUT / name)
        print(f"Built {OUT / name}")


if __name__ == "__main__":
    main()
