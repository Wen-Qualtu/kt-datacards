"""Draw the orange tile icons of the KT Move node and KT Targeting node.

    python -m tools.generate_node_icons   (writes output/_generic-tts-objects/*-node-icon.png)
"""

from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "output" / "_generic-tts-objects"
SIZE = 512
SCALE = 3
ORANGE = "#e84e0c"
LIGHT = "#eeeae4"
DARK = "#bd3b0a"


def new_tile():
    image = Image.new("RGB", (SIZE * SCALE, SIZE * SCALE), ORANGE)
    draw = ImageDraw.Draw(image)

    def line(points, fill=LIGHT, width=8):
        draw.line([(x * SCALE, y * SCALE) for x, y in points],
                  fill=fill, width=width * SCALE, joint="curve")

    def polygon(points, fill=LIGHT):
        draw.polygon([(x * SCALE, y * SCALE) for x, y in points], fill=fill)

    def ellipse(box, fill=None, outline=LIGHT, width=8):
        draw.ellipse(tuple(v * SCALE for v in box), fill=fill, outline=outline,
                     width=width * SCALE)

    line([(23, 23), (489, 23), (489, 489), (23, 489), (23, 23)], width=10)
    line([(49, 88), (49, 49), (88, 49)], width=7)
    line([(424, 49), (463, 49), (463, 88)], width=7)
    line([(49, 424), (49, 463), (88, 463)], width=7)
    line([(424, 463), (463, 463), (463, 424)], width=7)
    return image, line, polygon, ellipse


def save(image, name):
    image.resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(OUT / name)
    print(f"Built {OUT / name}")


def main():
    image, line, polygon, ellipse = new_tile()
    ellipse((90, 300, 204, 414), fill=None, width=15)
    ellipse((120, 330, 174, 384), fill=LIGHT, outline=LIGHT, width=4)
    line([(164, 322), (220, 273), (278, 273), (327, 224)], width=24)
    polygon([(293, 213), (391, 157), (375, 268)], fill=LIGHT)
    line([(86, 165), (86, 201)], fill=DARK, width=7)
    line([(102, 151), (102, 187)], fill=DARK, width=7)
    save(image, "move-node-icon.png")

    image, line, polygon, ellipse = new_tile()
    ellipse((116, 116, 396, 396), fill=None, width=20)
    ellipse((181, 181, 331, 331), fill=None, width=12)
    ellipse((234, 234, 278, 278), fill=LIGHT, outline=LIGHT, width=4)
    line([(256, 70), (256, 158)], width=18)
    line([(256, 354), (256, 442)], width=18)
    line([(70, 256), (158, 256)], width=18)
    line([(354, 256), (442, 256)], width=18)
    save(image, "targeting-node-icon.png")


if __name__ == "__main__":
    main()
