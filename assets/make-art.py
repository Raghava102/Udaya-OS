#!/usr/bin/env python3
"""Draws the Udaya OS artwork: logo (64/128/256/512), wallpaper, installer
welcome image and boot background. Run: python3 assets/make-art.py"""
import math
from pathlib import Path

import cairocffi as cairo

OUT = Path(__file__).resolve().parent
NIGHT = (0x1a / 255, 0x14 / 255, 0x30 / 255)
SUN_TOP = (1.0, 0.82, 0.42)      # #ffd16b
SUN_BOTTOM = (1.0, 0.42, 0.38)   # #ff6b61


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def logo(ctx, cx, cy, r, badge=True):
    """Sun rising over a horizon, inside a round badge."""
    if badge:
        g = cairo.LinearGradient(cx, cy - r, cx, cy + r)
        g.add_color_stop_rgb(0, *hexrgb("#2b1f55"))
        g.add_color_stop_rgb(1, *NIGHT)
        ctx.arc(cx, cy, r, 0, 2 * math.pi)
        ctx.set_source(g)
        ctx.fill()

    horizon = cy + r * 0.18
    sr = r * 0.48
    # rays
    ctx.save()
    ctx.rectangle(cx - r, cy - r, 2 * r, horizon - (cy - r))
    ctx.clip()
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_width(r * 0.075)
    ctx.set_source_rgba(*SUN_TOP, 0.9)
    for i in range(5):
        a = math.pi + math.pi * (i + 1) / 6
        ctx.move_to(cx + math.cos(a) * sr * 1.28, horizon + math.sin(a) * sr * 1.28)
        ctx.line_to(cx + math.cos(a) * sr * 1.58, horizon + math.sin(a) * sr * 1.58)
        ctx.stroke()
    # half sun
    g = cairo.LinearGradient(cx, horizon - sr, cx, horizon)
    g.add_color_stop_rgb(0, *SUN_TOP)
    g.add_color_stop_rgb(1, *SUN_BOTTOM)
    ctx.arc(cx, horizon, sr, math.pi, 2 * math.pi)
    ctx.close_path()
    ctx.set_source(g)
    ctx.fill()
    ctx.restore()

    # horizon lines, shorter as they go down (light on water)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for i, (w, a) in enumerate([(0.62, 1.0), (0.42, 0.75), (0.22, 0.5)]):
        y = horizon + r * (0.0 + i * 0.16)
        ctx.set_line_width(r * 0.075)
        ctx.set_source_rgba(*SUN_BOTTOM, a) if i else ctx.set_source_rgb(*SUN_BOTTOM)
        ctx.move_to(cx - r * w, y)
        ctx.line_to(cx + r * w, y)
        ctx.stroke()


def save_logo(size):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(s)
    logo(ctx, size / 2, size / 2, size / 2 * 0.96)
    s.write_to_png(str(OUT / f"logo-{size}.png"))


def sky(ctx, w, h, sun_x, sun_y):
    g = cairo.LinearGradient(0, 0, 0, h)
    for stop, col in [(0, "#120d26"), (0.35, "#2b1f55"), (0.6, "#6b3a7a"),
                      (0.78, "#d9667a"), (0.9, "#ffab6b"), (1, "#ffd9a0")]:
        g.add_color_stop_rgb(stop, *hexrgb(col))
    ctx.rectangle(0, 0, w, h)
    ctx.set_source(g)
    ctx.fill()
    # sun glow
    glow = cairo.RadialGradient(sun_x, sun_y, 0, sun_x, sun_y, h * 0.75)
    glow.add_color_stop_rgba(0, 1, 0.86, 0.55, 0.85)
    glow.add_color_stop_rgba(0.12, 1, 0.7, 0.45, 0.45)
    glow.add_color_stop_rgba(1, 1, 0.5, 0.4, 0)
    ctx.rectangle(0, 0, w, h)
    ctx.set_source(glow)
    ctx.fill()
    # sun disc
    disc = cairo.RadialGradient(sun_x, sun_y, 0, sun_x, sun_y, h * 0.07)
    disc.add_color_stop_rgba(0, 1, 0.97, 0.88, 1)
    disc.add_color_stop_rgba(0.85, 1, 0.88, 0.6, 1)
    disc.add_color_stop_rgba(1, 1, 0.8, 0.5, 0)
    ctx.arc(sun_x, sun_y, h * 0.07, 0, 2 * math.pi)
    ctx.set_source(disc)
    ctx.fill()


def hills(ctx, w, h):
    layers = [(0.72, 0.05, 2.1, "#4a2c63", 1.0),
              (0.80, 0.045, 3.3, "#2e1d47", 1.0),
              (0.89, 0.035, 1.6, "#1a1430", 1.0)]
    for i, (base, amp, freq, col, a) in enumerate(layers):
        ctx.move_to(0, h)
        steps = 200
        for k in range(steps + 1):
            x = w * k / steps
            t = k / steps
            y = h * (base - amp * (math.sin(t * math.pi * freq + i * 1.7) * 0.6
                                   + math.sin(t * math.pi * freq * 2.3 + i) * 0.4))
            ctx.line_to(x, y)
        ctx.line_to(w, h)
        ctx.close_path()
        ctx.set_source_rgba(*hexrgb(col), a)
        ctx.fill()


def wallpaper(w, h, name, with_logo=False, title=None):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    ctx = cairo.Context(s)
    sky(ctx, w, h, w * 0.62, h * 0.74)
    hills(ctx, w, h)
    if with_logo:
        r = h * 0.11
        logo(ctx, w / 2, h * 0.36, r)
    if title:
        ctx.select_font_face("Inter", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
        ctx.set_font_size(h * 0.075)
        ext = ctx.text_extents(title)
        ctx.move_to(w / 2 - ext[2] / 2 - ext[0], h * 0.6)
        ctx.set_source_rgb(1, 0.96, 0.92)
        ctx.show_text(title)
        ctx.select_font_face("Inter", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
        ctx.set_font_size(h * 0.03)
        sub = "A new dawn for your computer"
        ext = ctx.text_extents(sub)
        ctx.move_to(w / 2 - ext[2] / 2 - ext[0], h * 0.66)
        ctx.set_source_rgba(1, 0.92, 0.85, 0.85)
        ctx.show_text(sub)
    s.write_to_png(str(OUT / name))


if __name__ == "__main__":
    for size in (64, 128, 256, 512):
        save_logo(size)
    wallpaper(1920, 1080, "wallpaper-1920x1080.png")
    wallpaper(3840, 2160, "wallpaper-3840x2160.png")
    wallpaper(800, 440, "welcome.png", with_logo=True, title="Udaya OS")
    wallpaper(640, 480, "boot-background.png", with_logo=True, title="Udaya OS")
    print("artwork written to", OUT)
