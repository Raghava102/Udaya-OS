#!/usr/bin/env python3
"""Colour-grade a photo or painting into an Udaya theme, Omarchy-style.

The picture's brightness is mapped through the theme's own colours
(dark background -> surface -> muted -> accent -> text), then blended with
the original so detail and some natural colour survive. A soft vignette
and a little grain finish it.

  grade-wallpaper.py <theme.json> <in.jpg> <out.jpg> [--strength 0.8] [--size 2560x1440]
"""
import argparse
import json

import numpy as np
from PIL import Image, ImageFilter


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def ramp(theme):
    dark = theme.get("dark", True)
    stops = [theme["bg"], theme["surface"], theme["muted"], theme["accent"], theme["text"]]
    if not dark:   # light themes: bright paper, dark ink
        stops = [theme["text"], theme["muted"], theme["accent"], theme["surface"], theme["bg"]]
    cols = [hexrgb(c) for c in stops]
    # tone the accent down so highlights glow instead of looking painted
    k = 3 if dark else 2
    cols[k] = cols[k] * 0.55 + cols[k - 1] * 0.25 + cols[k + 1] * 0.20
    pos = [0.0, 0.22, 0.5, 0.75, 1.0]
    lut = np.zeros((256, 3), np.float32)
    for i in range(256):
        t = i / 255
        for k in range(len(pos) - 1):
            if pos[k] <= t <= pos[k + 1]:
                u = (t - pos[k]) / (pos[k + 1] - pos[k])
                u = u * u * (3 - 2 * u)
                lut[i] = cols[k] * (1 - u) + cols[k + 1] * u
                break
    return lut


def fit(im, w, h):
    r = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def mix(a, b, t):
    return a * (1 - t) + b * t


def grade_light(theme, im, size=(2560, 1440)):
    """Light themes: keep the picture as it is, with its own colours and
    contrast. The deepest shadows lift a little toward the theme's paper colour
    and the whole picture takes a faint tint of the theme; mapping it through
    a light ramp (the old way) left it foggy, grey and washed out."""
    im = fit(im.convert("RGB"), *size)
    a = np.asarray(im, np.float32)
    lum = a @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    lo, hi = np.percentile(lum, 1), np.percentile(lum, 99.5)
    t = np.clip((lum - lo) / max(hi - lo, 1), 0, 1)
    bg, acc, ink = hexrgb(theme["bg"]), hexrgb(theme["accent"]), hexrgb(theme["text"])
    # lift: dark parts move most of the way to the paper colour, bright parts stay
    w = (0.2 - 0.2 * t)[..., None]
    lifted = a + (mix(bg, np.array([255, 255, 255], np.float32), 0.3) - a) * w
    # a light ramp for a gentle tint: soft ink -> pale accent -> paper
    stops = [mix(ink, bg, 0.55), mix(acc, bg, 0.45), mix(acc, bg, 0.8), bg]
    pos = [0.0, 0.35, 0.7, 1.0]
    lut = np.zeros((256, 3), np.float32)
    for i in range(256):
        u = i / 255
        for k in range(3):
            if pos[k] <= u <= pos[k + 1]:
                v = (u - pos[k]) / (pos[k + 1] - pos[k]); v = v * v * (3 - 2 * v)
                lut[i] = mix(stops[k], stops[k + 1], v); break
    out = lifted * 0.9 + lut[(t * 255).astype(np.uint8)] * 0.1
    # keep colour alive after lifting
    m = out.mean(axis=2, keepdims=True)
    out = m + (out - m) * 1.08
    rng = np.random.default_rng(7)
    out += rng.normal(0, 1.6, out.shape[:2])[..., None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def grade(theme, im, strength=0.8, size=(2560, 1440)):
    if not theme.get("dark", True):
        return grade_light(theme, im, size)
    im = fit(im.convert("RGB"), *size)
    a = np.asarray(im, np.float32)
    lum = a @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    # stretch contrast a little so the ramp uses its full range
    lo, hi = np.percentile(lum, 1), np.percentile(lum, 99.5)
    lum = np.clip((lum - lo) / max(hi - lo, 1) * 255, 0, 255)
    mapped = ramp(theme)[lum.astype(np.uint8)]
    out = mapped * strength + a * (1 - strength)
    # vignette
    h, w = lum.shape
    yy, xx = np.mgrid[0:h, 0:w]
    d = ((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2
    out *= (1 - 0.28 * np.clip(d - 0.25, 0, 1))[..., None]
    # film grain
    rng = np.random.default_rng(7)
    out += rng.normal(0, 3.2, out.shape[:2])[..., None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.2, 40, 2))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("theme"); ap.add_argument("src"); ap.add_argument("dst")
    ap.add_argument("--strength", type=float, default=0.8)
    ap.add_argument("--size", default="2560x1440")
    o = ap.parse_args()
    w, h = map(int, o.size.split("x"))
    grade(json.load(open(o.theme)), Image.open(o.src), o.strength, (w, h)).save(o.dst, quality=88, optimize=True)
