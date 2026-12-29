#!/usr/bin/env python3
"""Draws the picture behind the lock and login screen (own work, no foreign art)."""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
W, H = 2560, 1440
r = random.Random(11)
mix = lambda a, b, t: tuple(int(x + (y - x) * t) for x, y in zip(a, b))
im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
stops = [(0, (13, 12, 14)), (.45, (34, 17, 22)), (.72, (92, 26, 36)), (1, (60, 20, 28))]
for y in range(H):
    t = y / H
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        if a <= t <= b: d.line([(0, y), (W, y)], fill=mix(ca, cb, (t - a) / (b - a))); break
cx, cy, R = 1690, 610, 330
glow = Image.new("L", (W, H)); ImageDraw.Draw(glow).ellipse([cx - R * 1.35, cy - R * 1.35, cx + R * 1.35, cy + R * 1.35], fill=130)
im.paste((190, 40, 52), (0, 0), glow.filter(ImageFilter.GaussianBlur(130)))
big = Image.new("L", (R * 4, R * 4)); ImageDraw.Draw(big).ellipse([0, 0, R * 4 - 1, R * 4 - 1], fill=255)
sun = Image.new("RGB", (R * 2, R * 2)); sd = ImageDraw.Draw(sun)
for y in range(R * 2): sd.line([(0, y), (R * 2, y)], fill=mix((222, 48, 62), (142, 22, 38), y / (R * 2)))
im.paste(sun, (cx - R, cy - R), big.resize((R * 2, R * 2), Image.LANCZOS))
def ridge(base, height, rough, seed, colour):
    q = random.Random(seed); w = [(q.uniform(.6, 1.4) * k, q.uniform(0, 6.28), rough / k) for k in (1, 2, 3, 5, 8, 13, 21)]
    pts = [(x, base - height * (.5 + sum(a * math.sin(f * x / W * 6.28 + p) for f, p, a in w))) for x in range(0, W + 8, 8)]
    ImageDraw.Draw(im).polygon(pts + [(W, H), (0, H)], fill=colour); return pts
def mist(y, h, a):
    m = Image.new("L", (W, H)); ImageDraw.Draw(m).rectangle([-200, y - h, W + 200, y + h], fill=a)
    im.paste((150, 50, 60), (0, 0), m.filter(ImageFilter.GaussianBlur(60)))
# the mountain
px, py, base = 1010, 560, 1130
L = [(px - 40 - t ** 1.35 * 900, py + (base - py) * t) for t in [i / 40 for i in range(41)]]
Q = [(px + 40 + t ** 1.35 * 980, py + 5 + (base - py) * t) for t in [i / 40 for i in range(41)]]
d = ImageDraw.Draw(im); d.polygon(L[::-1] + [(px - 12, py + 12), (px + 14, py + 7)] + Q, fill=(44, 22, 28))
n = 13; zig = [(Q[n - 1][0] + (L[n - 1][0] - Q[n - 1][0]) * k / 14, L[n - 1][1] + (-52 if k % 2 else 14) * (1 < k < 13)) for k in range(15)]
d.polygon(L[:n][::-1] + [(px - 12, py + 12), (px + 14, py + 7)] + Q[:n] + zig, fill=(196, 172, 174))
mist(1010, 50, 120)
ridge(1130, 120, .32, 3, (36, 17, 22)); mist(1110, 24, 90)
near = ridge(1250, 90, .26, 8, (22, 13, 16)); d = ImageDraw.Draw(im)
for _ in range(150):
    x, y = r.choice(near); s = r.uniform(.6, 1.7); x += r.uniform(-9, 9)
    for k in range(5): w = (26 - 4.4 * k) * s; h = y + 12 - k * 15 * s; d.polygon([(x - w, h), (x + w, h), (x, h - 30 * s)], fill=(16, 11, 13))
ridge(1400, 50, .3, 21, (10, 9, 10))
LOBE = [(-90, 1.05), (-68, .42), (-42, .98), (-22, .38), (4, .8), (30, .3), (52, .42), (90, .2)]; LOBE += [(180 - a, q) for a, q in LOBE[-2:0:-1]]
for _ in range(46):
    x, y, s, a, f = r.uniform(0, W), r.uniform(40, 1300), r.uniform(9, 26), r.uniform(0, 6.28), r.uniform(.35, 1)
    c = r.choice([(196, 34, 48), (150, 26, 40), (211, 42, 65)]); pt = lambda g, q: (x + s * q * (math.cos(math.radians(g)) * f * math.cos(a) - math.sin(math.radians(g)) * math.sin(a)), y + s * q * (math.cos(math.radians(g)) * f * math.sin(a) + math.sin(math.radians(g)) * math.cos(a)))
    ImageDraw.Draw(im).polygon([pt(g, q) for g, q in LOBE], fill=c)
im.save(sys.argv[1], quality=90)
