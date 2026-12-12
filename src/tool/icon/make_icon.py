import math
from PIL import Image, ImageDraw, ImageFilter

GREEN_TOP = (26, 95, 58)      # deep emerald
GREEN_BOT = (13, 61, 38)      # darker emerald
CREAM = (248, 244, 232)
CREAM_SH = (223, 216, 198)
GOLD = (231, 193, 76)
GOLD_D = (193, 155, 44)
SPINE = (70, 55, 20)


def vgrad(size, top, bot):
    img = Image.new("RGB", (1, size))
    for y in range(size):
        t = y / (size - 1)
        img.putpixel((0, y), tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
    return img.resize((size, size))


def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return m


def draw_book(base, S):
    """Draw an open mushaf centered on base (RGBA), sized to canvas S."""
    d = ImageDraw.Draw(base)
    cx = S / 2
    # Book vertical placement
    top = S * 0.42
    bot = S * 0.72
    midy = (top + bot) / 2
    half = S * 0.33           # half width of the open book
    lift = S * 0.05           # how much the outer edges lift (open-book curve)

    # Page shadow under book
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ds = ImageDraw.Draw(sh)
    ds.ellipse([cx - half, bot - S*0.02, cx + half, bot + S*0.06],
               fill=(0, 0, 0, 90))
    sh = sh.filter(ImageFilter.GaussianBlur(S*0.015))
    base.alpha_composite(sh)

    def page(sign):
        # sign -1 = left page, +1 = right page
        x_out = cx + sign * half
        x_in = cx
        pts = [
            (x_in, top),                      # inner top (spine)
            (x_out, top + lift),              # outer top
            (x_out, bot + lift),              # outer bottom
            (x_in, bot),                      # inner bottom (spine)
        ]
        d.polygon(pts, fill=CREAM)
        # page stack edge
        edge = [
            (x_out, top + lift), (x_out + sign * S*0.018, top + lift + S*0.016),
            (x_out + sign * S*0.018, bot + lift + S*0.016), (x_out, bot + lift),
        ]
        d.polygon(edge, fill=CREAM_SH)
        # text lines
        for i in range(5):
            ly = top + lift*0.4 + (i + 1) * (bot - top) / 6.5
            inset = S*0.03
            d.line([(x_in + sign*inset, ly - sign*(0)), (x_out - sign*inset, ly + sign*lift*0.7)],
                   fill=CREAM_SH, width=max(2, int(S*0.006)))

    page(-1)
    page(1)
    # center spine
    d.line([(cx, top - S*0.005), (cx, bot + S*0.005)], fill=SPINE, width=max(2, int(S*0.008)))


def draw_crest(base, S):
    """Gold crescent + star above the book."""
    d = ImageDraw.Draw(base)
    cx = S / 2
    cy = S * 0.26
    r = S * 0.085
    # crescent: big gold disc minus offset disc
    crest = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dc = ImageDraw.Draw(crest)
    dc.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GOLD)
    off = r * 0.55
    dc.ellipse([cx - r + off*1.2, cy - r, cx + r + off*1.2, cy + r], fill=(0, 0, 0, 0))
    base.alpha_composite(crest)
    # small 5-point star
    sx, sy, sr = cx + r*1.4, cy - r*0.2, r * 0.5
    pts = []
    for i in range(10):
        ang = -math.pi/2 + i * math.pi/5
        rr = sr if i % 2 == 0 else sr*0.42
        pts.append((sx + rr*math.cos(ang), sy + rr*math.sin(ang)))
    d.polygon(pts, fill=GOLD)


def make_full(S, radius_frac=0.22):
    bg = vgrad(S, GREEN_TOP, GREEN_BOT).convert("RGBA")
    # subtle inner border ring
    d = ImageDraw.Draw(bg)
    pad = S*0.07
    d.rounded_rectangle([pad, pad, S-pad, S-pad], radius=S*0.16,
                        outline=(231, 193, 76, 90), width=max(2, int(S*0.006)))
    draw_crest(bg, S)
    draw_book(bg, S)
    mask = rounded_mask(S, int(S*radius_frac))
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)
    return out


def make_foreground(S):
    """Transparent foreground for adaptive icon (book+crest only, in 66% safe zone)."""
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # draw on a temp full-size then scale into safe zone
    inner = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_crest(inner, S)
    draw_book(inner, S)
    scale = 0.82
    ns = int(S*scale)
    inner = inner.resize((ns, ns))
    fg.alpha_composite(inner, (int((S-ns)/2), int((S-ns)/2)))
    return fg


import sys
out = sys.argv[1]
master = make_full(1024)
master.save(f"{out}/icon-master.png")
make_foreground(1024).save(f"{out}/icon-foreground.png")
# round preview
m = rounded_mask(1024, 512)
r = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
r.paste(make_full(1024, radius_frac=0.5), (0, 0))
print("icons written to", out)
