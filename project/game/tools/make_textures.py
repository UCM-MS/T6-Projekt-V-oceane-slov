"""Generate seamless colored-pencil textures for the seabed.

Strokes are accumulated as optical density (like layers of real colored
pencil), modulated by a paper-tooth map, then composited over a tinted paper.
Everything wraps, so the tiles are seamless.
Needs: numpy, scipy, opencv-python, pillow.
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

# Usage: python3 tools/make_textures.py sprites/terrain
OUT = sys.argv[1]
S = 960  # tile size in pixels (shown at half size in game -> crisp on 2x screens)
PAD = 220
os.makedirs(OUT, exist_ok=True)


def periodic_noise(shape, sigma, rng, aniso=None):
    n = rng.standard_normal(shape)
    if aniso is not None:
        n = gaussian_filter(n, sigma=aniso, mode="wrap")
    else:
        n = gaussian_filter(n, sigma=sigma, mode="wrap")
    n -= n.min()
    n /= n.max() + 1e-9
    return n


def paper_tooth(rng, size=S):
    fine = periodic_noise((size, size), 0.8, rng)
    fiber = periodic_noise((size, size), None, rng, aniso=(0.7, 5.0))
    mid = periodic_noise((size, size), 6.0, rng)
    t = 0.55 * fine + 0.25 * fiber + 0.20 * mid
    t = (t - t.mean()) / (t.std() + 1e-9)
    return t


def absorb(color):
    c = np.clip(np.array(color, dtype=np.float32), 0.02, 1.0)
    return -np.log(c)


class Canvas:
    def __init__(self, rng):
        self.rng = rng
        self.density = np.zeros((S + 2 * PAD, S + 2 * PAD, 3), np.float32)

    def stroke(self, pts, width, color, strength):
        """pts: Nx2 float array in tile coords (may exceed tile; wrapped later)."""
        pts = np.asarray(pts, np.float32) + PAD
        x0, y0 = np.floor(pts.min(0) - width - 3).astype(int)
        x1, y1 = np.ceil(pts.max(0) + width + 3).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, self.density.shape[1]), min(y1, self.density.shape[0])
        if x1 <= x0 or y1 <= y0:
            return
        mask = np.zeros((y1 - y0, x1 - x0), np.float32)
        n = len(pts)
        # Pressure: soft start, wobbling middle, lifted end.
        phase = self.rng.uniform(0, 6.28)
        for i in range(n - 1):
            t = i / max(n - 2, 1)
            p = min(1.0, t * 5.0) * min(1.0, (1.0 - t) * 3.0 + 0.15)
            p *= 0.8 + 0.2 * math.sin(phase + t * 9.0)
            a = (pts[i] - (x0, y0)) * 4
            b = (pts[i + 1] - (x0, y0)) * 4
            w = max(1, int(round(width * (0.7 + 0.3 * p))))
            cv2.line(mask, tuple(a.astype(int)), tuple(b.astype(int)), float(p), w,
                     lineType=cv2.LINE_AA, shift=2)
        self.density[y0:y1, x0:x1] += mask[..., None] * (absorb(color) * strength)

    def fold(self):
        d = self.density
        out = d[PAD:PAD + S, PAD:PAD + S].copy()
        # Add the padding back onto the opposite side so strokes wrap.
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                ys = slice(PAD + dy * S, PAD + dy * S + S)
                xs = slice(PAD + dx * S, PAD + dx * S + S)
                # Only the parts that exist in the padded canvas.
                src = np.zeros_like(out)
                yy0, yy1 = PAD + dy * S, PAD + dy * S + S
                xx0, xx1 = PAD + dx * S, PAD + dx * S + S
                cy0, cy1 = max(yy0, 0), min(yy1, d.shape[0])
                cx0, cx1 = max(xx0, 0), min(xx1, d.shape[1])
                if cy1 <= cy0 or cx1 <= cx0:
                    continue
                src[cy0 - yy0:cy1 - yy0, cx0 - xx0:cx1 - xx0] = d[cy0:cy1, cx0:cx1]
                out += src
        return out


def curve(rng, start, angle, length, bend, step=4.0):
    n = max(3, int(length / step))
    d = np.array([math.cos(angle), math.sin(angle)])
    nrm = np.array([-d[1], d[0]])
    t = np.linspace(0, 1, n)
    off = bend * length * (t * (1 - t)) * 4
    jitter = gaussian_filter(rng.standard_normal(n), 2.0) * 0.8
    return start + np.outer(t * length, d) + np.outer(off + jitter, nrm)


def hatch_patch(cv, rng, center, angle, count, spacing, length, width, color, strength):
    d = np.array([math.cos(angle), math.sin(angle)])
    nrm = np.array([-d[1], d[0]])
    bend = rng.uniform(-0.06, 0.06)
    for k in range(count):
        off = (k - count / 2) * spacing + rng.normal(0, spacing * 0.25)
        L = length * rng.uniform(0.6, 1.15)
        start = center + nrm * off - d * L / 2 + d * rng.normal(0, length * 0.12)
        cv.stroke(curve(rng, start, angle + rng.normal(0, 0.05), L, bend + rng.normal(0, 0.02)),
                  width * rng.uniform(0.8, 1.2), color, strength * rng.uniform(0.7, 1.1))


def zigzag_patch(cv, rng, center, angle, rows, spacing, length, width, color, strength):
    """Back-and-forth coloring: one continuous stroke that zigzags across a patch."""
    d = np.array([math.cos(angle), math.sin(angle)])
    nrm = np.array([-d[1], d[0]])
    pts = []
    start = center - nrm * rows * spacing / 2
    for k in range(rows):
        L = length * rng.uniform(0.75, 1.1)
        side = 1 if k % 2 == 0 else -1
        base = start + nrm * (k * spacing + rng.normal(0, spacing * 0.3)) + d * rng.normal(0, length * 0.08)
        a = base - d * side * L / 2
        b = base + d * side * L / 2
        seg = np.linspace(a, b, max(4, int(L / 6)))
        seg += np.outer(gaussian_filter(rng.standard_normal(len(seg)), 2) * 0.9, nrm)
        pts.extend(seg.tolist())
    cv.stroke(np.array(pts), width, color, strength)


def scribble_circle(cv, rng, center, r, width, color, strength):
    n = int(18 + r)
    turns = rng.uniform(1.05, 1.35)
    a0 = rng.uniform(0, 6.28)
    t = np.linspace(0, turns * 2 * math.pi, n)
    rr = r * (1 + gaussian_filter(rng.standard_normal(n), 2) * 0.12)
    sq = rng.uniform(0.6, 0.9)
    pts = np.stack([center[0] + rr * np.cos(t + a0), center[1] + rr * sq * np.sin(t + a0)], 1)
    cv.stroke(pts, width, color, strength)


def compose(base, density, tooth, tooth_amount=0.55, paper_light=0.10):
    # Pencil sticks to the tops of the paper grain: modulate density by tooth.
    tooth_mask = np.clip(0.62 + 0.38 * tooth, 0.0, 1.6)
    d = density * (1 - tooth_amount + tooth_amount * tooth_mask[..., None])
    base = np.array(base, np.float32)
    paper = base[None, None, :] * (1 + paper_light * np.clip(tooth, -2.5, 2.5)[..., None] * 0.35)
    rgb = paper * np.exp(-d)
    return np.clip(rgb, 0, 1)


def save(name, rgb, alpha=None):
    img = (np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)
    if alpha is not None:
        a = (np.clip(alpha, 0, 1) * 255 + 0.5).astype(np.uint8)
        img = np.dstack([img, a])
        Image.fromarray(img, "RGBA").save(os.path.join(OUT, name), optimize=True)
    else:
        Image.fromarray(img, "RGB").save(os.path.join(OUT, name), optimize=True)
    print("wrote", name)


def material(name, seed, base, palette, patches, angle_main, angle_spread,
             length=(120, 260), width=(3.0, 4.4), strength=(0.22, 0.45), extras=None,
             cross=0.0, tooth_amount=0.55):
    rng = np.random.default_rng(seed)
    cv = Canvas(rng)
    tooth = paper_tooth(rng)
    # Colored in by hand: long zigzag strokes, mostly in one direction.
    for _ in range(patches):
        c = np.array([rng.uniform(0, S), rng.uniform(0, S)])
        ang = angle_main + rng.normal(0, angle_spread)
        if rng.random() < cross:
            ang += math.pi / 2 + rng.normal(0, 0.15)
        col = palette[rng.integers(len(palette))]
        zigzag_patch(cv, rng, c, ang, int(rng.integers(6, 16)), rng.uniform(4.5, 8.0),
                     rng.uniform(*length), rng.uniform(*width), col, rng.uniform(*strength))
    # A few looser hatching accents on top.
    for _ in range(patches // 4):
        c = np.array([rng.uniform(0, S), rng.uniform(0, S)])
        ang = angle_main + rng.normal(0, angle_spread * 1.5)
        col = palette[rng.integers(len(palette))]
        hatch_patch(cv, rng, c, ang, int(rng.integers(3, 7)), rng.uniform(6.0, 10.0),
                    rng.uniform(*length) * 0.7, rng.uniform(*width) * 0.9, col,
                    rng.uniform(*strength) * 0.8)
    if extras:
        extras(cv, rng)
    rgb = compose(base, cv.fold(), tooth, tooth_amount=tooth_amount)
    save(name, rgb)
    return rgb


GRAPHITE = (0.42, 0.42, 0.45)


def sand_extras(cv, rng):
    for _ in range(70):
        c = rng.uniform(0, S, 2)
        r = rng.uniform(4, 13)
        col = [(0.55, 0.42, 0.30), (0.72, 0.55, 0.38), GRAPHITE, (0.80, 0.50, 0.40)][rng.integers(4)]
        scribble_circle(cv, rng, c, r, rng.uniform(2.2, 3.2), col, rng.uniform(0.35, 0.65))
    for _ in range(260):  # dots of grit
        c = rng.uniform(0, S, 2)
        cv.stroke([c, c + rng.normal(0, 1.5, 2)], rng.uniform(2.5, 4.0),
                  (0.55, 0.40, 0.28), rng.uniform(0.3, 0.7))


def rock_extras(cv, rng):
    for _ in range(26):  # cracks
        p = rng.uniform(0, S, 2)
        ang = rng.uniform(0, 6.28)
        pts = [p.copy()]
        for _ in range(int(rng.integers(3, 7))):
            ang += rng.normal(0, 0.6)
            p = p + np.array([math.cos(ang), math.sin(ang)]) * rng.uniform(14, 34)
            pts.append(p.copy())
        cv.stroke(np.array(pts), rng.uniform(2.2, 3.0), GRAPHITE, rng.uniform(0.35, 0.6))
    for _ in range(30):
        scribble_circle(cv, rng, rng.uniform(0, S, 2), rng.uniform(6, 16), 2.6,
                        (0.45, 0.45, 0.62), rng.uniform(0.3, 0.5))


def earth_extras(cv, rng):
    for _ in range(40):
        scribble_circle(cv, rng, rng.uniform(0, S, 2), rng.uniform(5, 14), 2.6,
                        [(0.45, 0.28, 0.22), GRAPHITE, (0.80, 0.62, 0.45)][rng.integers(3)],
                        rng.uniform(0.3, 0.6))


material("sand.png", 11,
         base=(0.97, 0.84, 0.55),
         palette=[(0.93, 0.70, 0.30), (0.95, 0.62, 0.32), (0.80, 0.60, 0.36), (0.96, 0.80, 0.42),
                  (0.90, 0.66, 0.55)],
         patches=150, angle_main=-0.5, angle_spread=0.16, extras=sand_extras)

material("earth.png", 23,
         base=(0.86, 0.58, 0.42),
         palette=[(0.78, 0.45, 0.30), (0.70, 0.38, 0.28), (0.62, 0.42, 0.35), (0.85, 0.52, 0.36),
                  (0.66, 0.46, 0.56)],
         patches=160, angle_main=-0.6, angle_spread=0.16, extras=earth_extras, cross=0.15)

material("deep_earth.png", 37,
         base=(0.62, 0.44, 0.50),
         palette=[(0.55, 0.40, 0.55), (0.50, 0.36, 0.40), (0.62, 0.42, 0.40), (0.45, 0.42, 0.62)],
         patches=180, angle_main=-0.55, angle_spread=0.16, cross=0.2, strength=(0.3, 0.55))

material("rock.png", 41,
         base=(0.66, 0.72, 0.90),
         palette=[(0.55, 0.62, 0.80), (0.62, 0.55, 0.78), (0.52, 0.70, 0.74), (0.66, 0.66, 0.74)],
         patches=150, angle_main=0.75, angle_spread=0.16, extras=rock_extras, cross=0.2)

material("cave.png", 53,
         base=(0.30, 0.31, 0.50),
         palette=[(0.40, 0.40, 0.62), (0.45, 0.36, 0.60), (0.36, 0.46, 0.60)],
         patches=200, angle_main=-0.7, angle_spread=0.16, cross=0.3, strength=(0.35, 0.6))

# Neutral, tintable pencil fill for plants and corals (multiplied by the node color).
material("pencil.png", 67,
         base=(1.0, 1.0, 1.0),
         palette=[(0.72, 0.72, 0.72), (0.80, 0.80, 0.80), (0.66, 0.66, 0.66)],
         patches=150, angle_main=-0.6, angle_spread=0.16, strength=(0.25, 0.5), cross=0.15)


def line_texture(name, seed, rgb_color, width_profile=0.22, streak=0.25, alpha_gain=1.0):
    """Horizontal stroke that tiles along X (Line2D tile mode)."""
    rng = np.random.default_rng(seed)
    W, H = 320, 20
    v = np.linspace(-1, 1, H)[:, None]
    # Ragged edges: the stroke half-width wanders along its length.
    edge = 1.0 + gaussian_filter(rng.standard_normal(W), 4, mode="wrap") * 0.9
    edge2 = gaussian_filter(rng.standard_normal(W), 2, mode="wrap") * 0.35
    half = (width_profile * (edge + edge2))[None, :] + 0.62
    core = np.clip(1.25 - 1.25 * (np.abs(v) / half) ** 3.0, 0, 1)
    grain = np.zeros((H, W))
    g = rng.standard_normal((H, W))
    grain = gaussian_filter(g, sigma=(0.4, 2.0), mode="wrap")
    grain = (grain - grain.mean()) / grain.std()
    fine = gaussian_filter(rng.standard_normal((H, W)), 0.7, mode="wrap")
    fine = (fine - fine.mean()) / fine.std()
    tooth = np.clip(0.88 + 0.2 * grain + 0.16 * fine, 0, 1)
    pressure = 0.82 + 0.18 * gaussian_filter(rng.standard_normal(W), 14, mode="wrap") / 0.07
    pressure = np.clip(pressure, 0.55, 1.0)[None, :]
    alpha = np.clip(core * tooth * pressure * alpha_gain, 0, 1)
    rgb = np.ones((H, W, 3)) * np.array(rgb_color)[None, None, :]
    if streak:
        s = gaussian_filter(rng.standard_normal((H, W)), sigma=(0.5, 8), mode="wrap")
        s = (s - s.mean()) / s.std()
        rgb = rgb * (1 - streak * np.clip(s, 0, 2)[..., None] * 0.5)
    save(name, rgb, alpha)


line_texture("pencil_line.png", 71, (0.2, 0.2, 0.23), width_profile=0.22, streak=0.15, alpha_gain=1.7)
line_texture("color_line.png", 83, (1.0, 1.0, 1.0), width_profile=0.26, streak=0.35, alpha_gain=1.6)
