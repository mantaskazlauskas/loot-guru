"""LootGuru logo generator.

A gold loot sack on the dark tile of the addon's palette, with a blue "guru"
eye on it (the sack that knows what to keep). Drawn from primitives with
Pillow, supersampled, so colours and proportions are edited here rather than in
a bitmap.

    python assets/make_logo.py

Writes assets/logo.png (400x400, CurseForge) and assets/logo-128.png, and the
in-game texture LootGuru/Media/logo.tga (128x128, power of two as WoW needs) via
png_to_tga.py.
"""

import math
import os
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 4                      # supersample
N = 400
C = N * S
HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.join(HERE, "..", "LootGuru", "Media")

BG_TOP = (24, 27, 36)
BG_BOTTOM = (10, 11, 15)
BORDER = (52, 56, 68)
ACCENT = (64, 179, 242)        # the window's accent blue (40b3f2)
ACCENT_LIGHT = (150, 215, 255)
GOLD = (236, 178, 58)
GOLD_LIGHT = (255, 221, 120)
GOLD_DARK = (150, 92, 24)
ROPE = (120, 70, 26)


def P(v):
    """Logo units (0..400) to supersampled pixels."""
    return int(round(v * S))


def vertical_gradient(size, top, bottom):
    g = Image.new("RGBA", (1, size))
    for y in range(size):
        t = y / (size - 1)
        g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,))
    return g.resize((size, size))


def tile():
    img = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    mask = Image.new("L", (C, C), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, C - 1, C - 1], radius=P(72), fill=255)
    img.paste(vertical_gradient(C, BG_TOP, BG_BOTTOM), (0, 0), mask)

    # soft blue glow behind the sack
    glow = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([P(70), P(80), P(330), P(340)], fill=ACCENT + (70,))
    glow = glow.filter(ImageFilter.GaussianBlur(P(40)))
    img = Image.alpha_composite(img, Image.composite(glow, Image.new("RGBA", (C, C)), mask))

    d = ImageDraw.Draw(img)
    d.rounded_rectangle([P(3), P(3), C - P(3), C - P(3)], radius=P(70), outline=BORDER, width=P(5))
    return img, mask


def sack_shape(draw, fill, inset=0):
    i = inset
    # body: a wide rounded bag
    draw.ellipse([P(88 + i), P(150 + i), P(312 - i), P(352 - i)], fill=fill)
    # shoulders narrowing to the neck
    draw.polygon([(P(132 + i), P(190)), (P(268 - i), P(190)), (P(232 - i), P(132 + i)), (P(168 + i), P(132 + i))], fill=fill)
    # the gathered top, flaring above the tie
    draw.polygon([(P(160 + i), P(122)), (P(240 - i), P(122)), (P(276 - i), P(64 + i)), (P(124 + i), P(64 + i))], fill=fill)
    draw.ellipse([P(118 + i), P(52 + i), P(282 - i), P(84 - i // 2)], fill=fill)


def sack(img):
    layer = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # drop shadow
    shadow = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    sack_shape(ImageDraw.Draw(shadow), (0, 0, 0, 150))
    shadow = shadow.filter(ImageFilter.GaussianBlur(P(10))).transform(
        (C, C), Image.AFFINE, (1, 0, 0, 0, 1, -P(10)))
    img = Image.alpha_composite(img, shadow)

    sack_shape(d, GOLD_DARK)          # outline colour
    sack_shape(d, GOLD, inset=6)      # body

    # light from the top left: a highlight lobe, then a darker belly on the right
    hi = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    ImageDraw.Draw(hi).ellipse([P(110), P(170), P(230), P(300)], fill=GOLD_LIGHT + (150,))
    hi = hi.filter(ImageFilter.GaussianBlur(P(22)))
    sh = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([P(200), P(220), P(330), P(370)], fill=GOLD_DARK + (140,))
    sh = sh.filter(ImageFilter.GaussianBlur(P(24)))
    body_mask = Image.new("L", (C, C), 0)
    sack_shape(ImageDraw.Draw(body_mask), 255, inset=6)
    for fx in (hi, sh):
        layer = Image.alpha_composite(layer, Image.composite(fx, Image.new("RGBA", (C, C)), body_mask))

    d = ImageDraw.Draw(layer)
    # folds in the gathered top
    for x0, x1 in ((170, 160), (200, 200), (230, 240)):
        d.line([(P(x0), P(120)), (P(x1), P(72))], fill=GOLD_DARK + (200,), width=P(5))
    # the rope tie with a dangling end
    d.rounded_rectangle([P(150), P(118), P(250), P(140)], radius=P(10), fill=ROPE)
    d.line([(P(152), P(124)), (P(248), P(124))], fill=GOLD_LIGHT + (90,), width=P(3))
    d.line([(P(236), P(138)), (P(258), P(176))], fill=ROPE, width=P(9))
    d.ellipse([P(250), P(170), P(266), P(186)], fill=ROPE)

    return Image.alpha_composite(img, layer)


def eye(img):
    """The guru's eye on the sack: almond, blue iris, a glint, three rays."""
    layer = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = 200, 258
    w, h = 76, 40

    # almond: two arcs as a polygon
    pts_top = [(cx + w * math.cos(a), cy - h * math.sin(a)) for a in [math.pi * i / 40 for i in range(41)]]
    pts_bot = [(cx + w * math.cos(a), cy + h * math.sin(a)) for a in [math.pi * i / 40 for i in range(40, -1, -1)]]
    almond = [(P(x), P(y)) for x, y in pts_top + pts_bot]
    outline = [(P(cx + (x - cx) * 1.12), P(cy + (y - cy) * 1.25)) for x, y in pts_top + pts_bot]
    d.polygon(outline, fill=(22, 25, 34, 255))
    d.polygon(almond, fill=(238, 244, 250, 255))

    # iris + pupil, clipped to the almond
    iris = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    di = ImageDraw.Draw(iris)
    di.ellipse([P(cx - 34), P(cy - 34), P(cx + 34), P(cy + 34)], fill=ACCENT + (255,))
    di.ellipse([P(cx - 34), P(cy - 34), P(cx + 34), P(cy + 34)], outline=(28, 96, 140, 255), width=P(4))
    di.ellipse([P(cx - 15), P(cy - 15), P(cx + 15), P(cy + 15)], fill=(10, 14, 22, 255))
    di.ellipse([P(cx - 22), P(cy - 26), P(cx - 6), P(cy - 10)], fill=(255, 255, 255, 235))
    almond_mask = Image.new("L", (C, C), 0)
    ImageDraw.Draw(almond_mask).polygon(almond, fill=255)
    layer = Image.alpha_composite(layer, Image.composite(iris, Image.new("RGBA", (C, C)), almond_mask))

    # rays above the eye
    d = ImageDraw.Draw(layer)
    for ang in (-60, -90, -120):
        a = math.radians(ang)
        x0, y0 = cx + 62 * math.cos(a), cy - 8 + 62 * math.sin(a)
        x1, y1 = cx + 84 * math.cos(a), cy - 8 + 84 * math.sin(a)
        d.line([(P(x0), P(y0)), (P(x1), P(y1))], fill=(22, 25, 34, 255), width=P(9))
    return Image.alpha_composite(img, layer)


def sparkles(img):
    """Blue four-point glints: the 'magic' of knowing what to keep."""
    layer = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    def star(cx, cy, r, color):
        k = r * 0.22
        d.polygon([(P(cx), P(cy - r)), (P(cx + k), P(cy - k)), (P(cx + r), P(cy)), (P(cx + k), P(cy + k)),
                   (P(cx), P(cy + r)), (P(cx - k), P(cy + k)), (P(cx - r), P(cy)), (P(cx - k), P(cy - k))], fill=color)

    glow = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for cx, cy, r in ((318, 96, 30), (82, 138, 18), (330, 300, 14)):
        gd.ellipse([P(cx - r), P(cy - r), P(cx + r), P(cy + r)], fill=ACCENT + (120,))
    glow = glow.filter(ImageFilter.GaussianBlur(P(10)))
    layer = Image.alpha_composite(layer, glow)
    d = ImageDraw.Draw(layer)
    star(318, 96, 34, ACCENT_LIGHT + (255,))
    star(82, 138, 20, ACCENT_LIGHT + (235,))
    star(330, 300, 15, ACCENT_LIGHT + (220,))
    return Image.alpha_composite(img, layer)


def main():
    img, mask = tile()
    img = sack(img)
    img = eye(img)
    img = sparkles(img)
    # keep everything inside the rounded tile
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", (C, C), 0), mask))

    big = img.resize((N, N), Image.LANCZOS)
    big.save(os.path.join(HERE, "logo.png"))
    small = img.resize((128, 128), Image.LANCZOS)
    small_path = os.path.join(HERE, "logo-128.png")
    small.save(small_path)
    os.makedirs(MEDIA, exist_ok=True)
    subprocess.run([sys.executable, os.path.join(HERE, "png_to_tga.py"), small_path,
                    os.path.join(MEDIA, "logo.tga")], check=True)
    print("wrote logo.png, logo-128.png and LootGuru/Media/logo.tga")


if __name__ == "__main__":
    main()
