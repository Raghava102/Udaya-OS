#!/usr/bin/env python3
"""Udaya "Dawn" app icons: a squircle lit by a sunrise glow in its top corner, a
duotone background, and a big layered glyph of see-through glass pieces.
Four looks: default, dark, clear, tinted.

  gen2.py OUTDIR      writes OUTDIR/<look>/<name>.svg (tinted for each tint colour)
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GL = json.load(open(os.path.join(HERE, "glyphs.json")))


def squircle(x=6, y=6, w=116, h=116, n=5.0, steps=72):
    cx, cy, a, b = x + w / 2, y + h / 2, w / 2, h / 2
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        pts.append(f"{cx + a * math.copysign(abs(c) ** (2 / n), c):.1f} {cy + b * math.copysign(abs(s) ** (2 / n), s):.1f}")
    return "M" + " L".join(pts) + " Z"


SQ = squircle()


def letter(ch, cx, base, height, fill):
    """A letter as a path, its middle at cx, sitting on base, `height` tall."""
    g = GL[ch]
    x0, y0, x1, y1 = g["bounds"]
    k = height / (y1 - y0)
    tx = cx - (x0 + x1) / 2 * k
    ty = base + y0 * k
    return f'<path d="{g["d"]}" transform="translate({tx:.2f} {ty:.2f}) scale({k:.5f} {-k:.5f})" fill="{fill}"/>'


def blades(n=6, r=17):
    out = []
    cols = ["{a}", "{b}", "{c}"]
    for i in range(n):
        a0 = 2 * math.pi * i / n
        a1 = a0 + 2 * math.pi / n
        p1 = (64 + r * math.cos(a0), 66 + r * math.sin(a0))
        p2 = (64 + r * math.cos(a1), 66 + r * math.sin(a1))
        m = (64 + 6 * math.cos(a0 + 0.9), 66 + 6 * math.sin(a0 + 0.9))
        out.append(f'<path d="M{p1[0]:.1f} {p1[1]:.1f} A{r} {r} 0 0 1 {p2[0]:.1f} {p2[1]:.1f} L{m[0]:.1f} {m[1]:.1f} Z" fill="{cols[i % 3]}"/>')
    return "\n".join(out)


I = {}


def icon(name, title, bg, pal, glyph, light=False):
    I[name] = dict(title=title, bg=bg, pal=pal, glyph=glyph, light=light)


# --- the set ------------------------------------------------------------------------
icon("org.udaya.files", "Files", ("#2fd3c0", "#2140b8"), dict(a="#9ff3e8", b="#5a7cff", c="#ffd166", k="#1d3a9e"), """
<g transform="rotate(-14 64 80)"><rect x="30" y="40" width="64" height="48" rx="9" fill="{b}" fill-opacity=".85"/></g>
<g transform="rotate(-5 64 80)"><rect x="30" y="42" width="66" height="48" rx="9" fill="{a}" fill-opacity=".9"/></g>
<path d="M26 54 a8 8 0 0 1 8 -8 h16 a6 6 0 0 1 5 2.4 l3.6 4.6 h35.4 a8 8 0 0 1 8 8 v29 a8 8 0 0 1 -8 8 H34 a8 8 0 0 1 -8 -8 Z" fill="{w}"/>
<circle cx="41" cy="46" r="5" fill="{c}"/>
""")

icon("org.udaya.settings", "Settings", ("#7a8aa3", "#1f2a3d"), dict(a="#ffffff", b="#ffffff", c="#ffb547", k="#1f2a3d"), """
<g stroke="{w}" stroke-opacity=".35" stroke-width="8" stroke-linecap="round"><path d="M42 32 V96 M64 32 V96 M86 32 V96"/></g>
<g stroke="{w}" stroke-width="8" stroke-linecap="round"><path d="M42 74 V96 M64 32 V52 M86 62 V96"/></g>
<circle cx="42" cy="62" r="11" fill="{w}"/><circle cx="64" cy="58" r="11" fill="{c}"/><circle cx="86" cy="48" r="11" fill="{w}"/>
""")

icon("org.udaya.store", "App Store", ("#ff7ab8", "#6a2be0"), dict(a="#ffd0ea", b="#c9a7ff", c="#ffd166", k="#5a1fc4"), """
<path d="M64 20 l5 11 l12 1.5 l-9 8 l2.6 12 l-10.6 -6 l-10.6 6 l2.6 -12 l-9 -8 l12 -1.5 Z" fill="{c}"/>
<circle cx="88" cy="30" r="3.5" fill="{w}"/><circle cx="38" cy="36" r="2.6" fill="{w}"/>
<path d="M30 62 l34 -8 l34 8 l-34 9 Z" fill="{a}" fill-opacity=".9"/>
<path d="M30 62 l34 9 v31 l-30 -8 a5 5 0 0 1 -4 -5 Z" fill="{w}"/>
<path d="M98 62 l-34 9 v31 l30 -8 a5 5 0 0 0 4 -5 Z" fill="{b}"/>
""")

icon("foot", "Terminal", ("#1c2a3e", "#05070d"), dict(a="#5dffb0", b="#ff6b8a", c="#2d3b55", k="#000"), """
<rect x="24" y="30" width="80" height="68" rx="14" fill="{c}" fill-opacity=".9"/>
<circle cx="36" cy="42" r="3.4" fill="{b}"/><circle cx="46" cy="42" r="3.4" fill="#ffd166"/><circle cx="56" cy="42" r="3.4" fill="{a}"/>
<path d="M38 60 l13 10 l-13 10" stroke="{a}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
<rect x="60" y="76" width="22" height="8" rx="3" fill="{w}"/>
""")

icon("org.udaya.text", "Text Editor", ("#ffe58a", "#ff9d1c"), dict(a="#fff7dd", b="#ffcf6b", c="#e0562b", k="#a34a00"), """
<g transform="rotate(-6 64 64)"><rect x="32" y="24" width="64" height="80" rx="10" fill="{a}" fill-opacity=".7"/></g>
<rect x="32" y="24" width="64" height="80" rx="10" fill="{w}"/>
{te}
<path d="M44 92 h40" stroke="{b}" stroke-width="5" stroke-linecap="round"/>
""")

icon("org.udaya.reader", "Reader", ("#ff8a9b", "#c0123c"), dict(a="#ffe1e6", b="#ffb3c0", c="#ffd166", k="#a0112f"), """
<path d="M64 40 C52 32 38 30 24 32 V92 C38 90 52 92 64 100 Z" fill="{w}"/>
<path d="M64 40 C76 32 90 30 104 32 V92 C90 90 76 92 64 100 Z" fill="{a}"/>
<path d="M34 48 c8 -1 16 0 22 3 M34 60 c8 -1 16 0 22 3 M34 72 c8 -1 16 0 22 3" stroke="{k}" stroke-opacity=".45" stroke-width="3.5" stroke-linecap="round" fill="none"/>
<path d="M86 28 v24 l6 -5 l6 5 v-24" fill="{c}"/>
""")

icon("org.udaya.photos", "Photos", ("#ffbe7a", "#d6266f"), dict(a="#7cc4ff", b="#3ccf7a", c="#ffd166", k="#9e1a50"), """
<g transform="rotate(10 70 66)"><rect x="40" y="26" width="56" height="66" rx="6" fill="{w}" fill-opacity=".65"/></g>
<g transform="rotate(-7 60 66)">
<rect x="30" y="30" width="60" height="70" rx="6" fill="{w}"/>
<rect x="36" y="36" width="48" height="44" rx="3" fill="{a}"/>
<circle cx="60" cy="66" r="9" fill="{c}"/>
<path d="M36 72 l14 -8 l12 6 l10 -6 l12 8 v8 h-48 Z" fill="{b}"/>
</g>
""")

icon("org.udaya.calculator", "Calculator", ("#2b3446", "#070a12"), dict(a="#ff9f1c", b="#2ec4b6", c="#ff5d8f", k="#ffffff"), """
<rect x="26" y="26" width="36" height="36" rx="11" fill="{a}"/>
<rect x="66" y="26" width="36" height="36" rx="11" fill="{b}"/>
<rect x="26" y="66" width="36" height="36" rx="11" fill="{c}"/>
<rect x="66" y="66" width="36" height="36" rx="11" fill="{w}"/>
<g stroke="#ffffff" stroke-width="5" stroke-linecap="round"><path d="M44 36 v16 M36 44 h16 M76 44 h16 M38 78 l12 12 M50 78 l-12 12"/></g>
<g stroke="#1b2130" stroke-width="5" stroke-linecap="round"><path d="M76 80 h16 M76 88 h16"/></g>
""")

icon("org.udaya.monitor", "System Monitor", ("#3fe0a0", "#0b5e46"), dict(a="#ffffff", b="#ffffff", c="#ffd166", k="#0b5e46"), """
<path d="M34 88 A36 36 0 1 1 94 88" stroke="{w}" stroke-opacity=".3" stroke-width="10" stroke-linecap="round" fill="none"/>
<path d="M34 88 A36 36 0 0 1 86 34" stroke="{w}" stroke-width="10" stroke-linecap="round" fill="none"/>
<path d="M42 70 h10 l6 -12 l8 22 l6 -14 h14" stroke="{c}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
""")

icon("org.udaya.archive", "Archive", ("#e0b07a", "#7a461a"), dict(a="#fff1dc", b="#c88b4a", c="#ffd166", k="#6b3c13"), """
<rect x="26" y="40" width="76" height="56" rx="14" fill="{w}"/>
<path d="M26 60 h76" stroke="{b}" stroke-width="3"/>
<path d="M30 60 h68" stroke="{k}" stroke-opacity=".55" stroke-width="5" stroke-dasharray="3 3"/>
<rect x="72" y="54" width="12" height="20" rx="5" fill="{c}"/>
<rect x="76" y="66" width="4" height="5" rx="2" fill="{k}"/>
""")

icon("org.gnome.clocks", "Clocks", ("#29408f", "#0b1022"), dict(a="#ffffff", b="#ff8a3d", c="#ffd166", k="#1a2242"), """
<clipPath id="cf"><circle cx="64" cy="64" r="38"/></clipPath>
<circle cx="64" cy="64" r="38" fill="{w}"/>
<g clip-path="url(#cf)"><rect x="20" y="72" width="88" height="40" fill="{b}" fill-opacity=".9"/><circle cx="64" cy="76" r="14" fill="{c}"/></g>
<path d="M64 64 V38" stroke="{k}" stroke-width="6" stroke-linecap="round"/>
<path d="M64 64 L84 56" stroke="{k}" stroke-width="5" stroke-linecap="round"/>
<circle cx="64" cy="64" r="5" fill="{k}"/>
""")

icon("org.gnome.Cheese", "Camera", ("#5b6b85", "#111827"), dict(a="#7cc4ff", b="#ff7ab8", c="#ffd166", k="#0b1020"), """
<path d="M24 50 a10 10 0 0 1 10 -10 h12 l6 -8 h24 l6 8 h12 a10 10 0 0 1 10 10 v34 a10 10 0 0 1 -10 10 H34 a10 10 0 0 1 -10 -10 Z" fill="{w}" fill-opacity=".92"/>
<circle cx="64" cy="66" r="22" fill="{k}"/>
<g transform="translate(0 0)">{blades}</g>
<circle cx="64" cy="66" r="6" fill="{k}"/>
<circle cx="90" cy="50" r="4" fill="{c}"/>
""")

icon("vlc", "Media Player", ("#b18cff", "#3b2bc4"), dict(a="#ffffff", b="#ffffff", c="#ffd166", k="#3b2bc4"), """
<circle cx="58" cy="64" r="40" stroke="{w}" stroke-opacity=".22" stroke-width="5" fill="none"/>
<circle cx="58" cy="64" r="29" stroke="{w}" stroke-opacity=".4" stroke-width="5" fill="none"/>
<path d="M50 46 L80 64 L50 82 Z" fill="{w}" stroke="{w}" stroke-width="8" stroke-linejoin="round"/>
<circle cx="92" cy="36" r="6" fill="{c}"/>
""")

icon("libreoffice-writer", "Writer", ("#6fb1ff", "#1a46c9"), dict(a="#dbe9ff", b="#9cc6ff", c="#ffd166", k="#1a46c9"), """
<rect x="30" y="26" width="52" height="72" rx="9" fill="{a}" fill-opacity=".9"/>
<path d="M40 44 h30 M40 56 h30 M40 68 h18" stroke="{k}" stroke-opacity=".5" stroke-width="4.5" stroke-linecap="round"/>
<path d="M100 22 C78 30 66 52 62 80 L68 82 C76 60 88 44 100 22 Z" fill="{w}"/>
<path d="M62 80 l-4 14 l10 -12 Z" fill="{c}"/>
<path d="M90 34 l-8 3 M84 46 l-8 2" stroke="{b}" stroke-width="2.5" stroke-linecap="round"/>
""")

icon("libreoffice-calc", "Calc Sheets", ("#5ee38e", "#127a3c"), dict(a="#d9f8e4", b="#ffd166", c="#ff7a59", k="#0e6a33"), """
<rect x="26" y="30" width="76" height="68" rx="12" fill="{w}"/>
<path d="M26 50 h76 M26 66 h76 M26 82 h76 M51 30 v68 M77 30 v68" stroke="{k}" stroke-opacity=".18" stroke-width="2.5"/>
<path d="M34 88 L52 72 L66 78 L94 46" stroke="{c}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
<circle cx="94" cy="46" r="6" fill="{b}"/>
""")

icon("libreoffice-impress", "Impress", ("#ffb36b", "#c33d0d"), dict(a="#ffe6d2", b="#2ec4b6", c="#ffd166", k="#8f2c08"), """
<path d="M52 92 l-10 14 M76 92 l10 14" stroke="{w}" stroke-opacity=".85" stroke-width="5" stroke-linecap="round"/>
<rect x="24" y="28" width="80" height="62" rx="10" fill="{w}"/>
<circle cx="52" cy="59" r="17" fill="{a}"/>
<path d="M52 59 V42 A17 17 0 0 1 68 64 Z" fill="{c}"/>
<path d="M52 59 L68 64 A17 17 0 0 1 44 74 Z" fill="{b}"/>
<path d="M78 50 h16 M78 60 h16 M78 70 h10" stroke="{k}" stroke-opacity=".5" stroke-width="4" stroke-linecap="round"/>
""")

icon("pavucontrol-qt", "Sound", ("#ff7ec0", "#b0125c"), dict(a="#ffffff", b="#ffffff", c="#ffd166", k="#b0125c"), """
<g stroke-linecap="round" stroke-width="10">
<path d="M34 58 V70" stroke="{w}" stroke-opacity=".7"/>
<path d="M49 44 V84" stroke="{w}"/>
<path d="M64 32 V96" stroke="{c}"/>
<path d="M79 46 V82" stroke="{w}"/>
<path d="M94 56 V72" stroke="{w}" stroke-opacity=".7"/>
</g>""")

icon("blueman", "Bluetooth", ("#4cc6ff", "#1840c8"), dict(a="#ffffff", b="#ffffff", c="#ffd166", k="#1840c8"), """
<path d="M28 52 a24 24 0 0 0 0 24 M100 52 a24 24 0 0 1 0 24" stroke="{w}" stroke-opacity=".45" stroke-width="6" stroke-linecap="round" fill="none"/>
<path d="M50 48 L78 76 L64 90 V38 L78 52 L50 80" stroke="{w}" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
<circle cx="92" cy="34" r="5" fill="{c}"/>
""")

icon("nm-connection-editor", "Network", ("#3fe3f5", "#0a6a86"), dict(a="#ffffff", b="#ffffff", c="#ffd166", k="#0a6a86"), """
<g stroke="{w}" stroke-opacity=".6" stroke-width="5" stroke-linecap="round"><path d="M64 70 L36 40 M64 70 L94 44 M64 70 L64 100 M36 40 L94 44"/></g>
<circle cx="36" cy="40" r="10" fill="{w}"/>
<circle cx="94" cy="44" r="10" fill="{w}"/>
<circle cx="64" cy="100" r="8" fill="{w}"/>
<circle cx="64" cy="70" r="15" fill="{c}"/>
<path d="M57 70 a7 7 0 0 1 14 0" stroke="{k}" stroke-width="3.5" stroke-linecap="round" fill="none"/>
<circle cx="64" cy="73" r="2.6" fill="{k}"/>
""")

icon("system-config-printer", "Printers", ("#d3dbe6", "#6b7a90"), dict(a="#ffffff", b="#2a3447", c="#ff8a3d", k="#2a3447"), """
<rect x="26" y="56" width="76" height="34" rx="12" fill="{b}"/>
<rect x="38" y="80" width="52" height="22" rx="4" fill="{w}"/>
<path d="M46 88 h28 M46 95 h18" stroke="{k}" stroke-opacity=".35" stroke-width="3" stroke-linecap="round"/>
<path d="M44 50 L96 28 L80 58 L70 46 Z" fill="{c}"/>
<path d="M70 46 L96 28 L64 54 Z" fill="{w}" fill-opacity=".85"/>
<circle cx="90" cy="68" r="4" fill="#5dffb0"/>
""", light=True)

icon("timeshift", "Backups", ("#c890ff", "#5a22c9"), dict(a="#ffffff", b="#e5d4ff", c="#ffd166", k="#5a22c9"), """
<path d="M30 64 a34 34 0 1 1 10 24" stroke="{w}" stroke-opacity=".5" stroke-width="6" stroke-linecap="round" fill="none"/>
<path d="M26 54 l4 12 l12 -4" stroke="{w}" stroke-opacity=".5" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
<path d="M48 40 h32 M48 88 h32" stroke="{w}" stroke-width="6" stroke-linecap="round"/>
<path d="M52 42 c0 12 24 12 24 22 c0 10 -24 10 -24 22 M76 42 c0 12 -24 12 -24 22 c0 10 24 10 24 22" stroke="{w}" stroke-width="4" fill="none"/>
<path d="M57 46 h14 c-2 6 -7 8 -7 8 c0 0 -5 -2 -7 -8 Z M54 86 c2 -8 10 -10 10 -10 c0 0 8 2 10 10 Z" fill="{c}"/>
""")

icon("fcitx", "Keyboard & Languages", ("#eef2f8", "#9aa7bd"), dict(a="#ffffff", b="#5b5ce6", c="#ff8a3d", k="#22283a"), """
<path d="M24 34 a10 10 0 0 1 10 -10 h34 a10 10 0 0 1 10 10 v22 a10 10 0 0 1 -10 10 h-22 l-12 10 v-10 a10 10 0 0 1 -10 -10 Z" fill="{b}"/>
{la}
<path d="M50 62 a10 10 0 0 1 10 -10 h34 a10 10 0 0 1 10 10 v24 a10 10 0 0 1 -10 10 v10 l-12 -10 h-22 a10 10 0 0 1 -10 -10 Z" fill="{w}"/>
{lte}
""", light=True)

icon("udaya-logo", "Welcome", ("#ffd65c", "#f0531f"), dict(a="#ff9a3d", b="#c83a12", c="#ffffff", k="#c83a12"), """
<clipPath id="hz"><rect x="0" y="0" width="128" height="82"/></clipPath>
<g stroke="{w}" stroke-width="6" stroke-linecap="round"><path d="M64 26 v10 M34 38 l7 7 M94 38 l-7 7 M22 66 h10 M96 66 h10"/></g>
<circle cx="64" cy="82" r="26" fill="{w}" clip-path="url(#hz)"/>
<path d="M14 92 C34 76 50 80 64 88 C80 78 98 76 114 90 V114 H14 Z" fill="{a}"/>
<path d="M14 102 C40 90 70 94 114 100 V114 H14 Z" fill="{b}"/>
""")


def mix(h, t, k):
    h, t = h.lstrip("#"), t.lstrip("#")
    a = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    b = [int(t[i:i + 2], 16) for i in (0, 2, 4)]
    return "#" + "".join(f"{round(x + (y - x) * k):02x}" for x, y in zip(a, b))


def palette(ic, look, tint):
    p = dict(w="#ffffff", **ic["pal"])
    bg = ic["bg"]
    op = {}
    glow = "#ffe2a8"
    if look == "dark":
        p["w"] = mix(bg[0], "#ffffff", 0.2) if not ic["light"] else "#dfe3ea"
        bg = ("#33343c", "#0e0f13")
        glow = mix(ic["bg"][0], "#ffffff", 0.3)
    elif look == "clear":
        p = dict(w="#ffffff", a="#ffffff", b="#ffffff", c="#ffffff", k="#1d2230")
        op = dict(w=".95", a=".72", b=".55", c=".85", k=".45")
        bg = None
        glow = "#ffffff"
    elif look == "tinted":
        p = dict(w=mix(tint, "#ffffff", 0.75), a=mix(tint, "#ffffff", 0.45), b=mix(tint, "#ffffff", 0.15),
                 c=mix(tint, "#ffffff", 0.9), k=mix(tint, "#000000", 0.7))
        bg = (mix(tint, "#000000", 0.55), mix(tint, "#000000", 0.88))
        glow = mix(tint, "#ffffff", 0.5)
    return p, op, bg, glow


def svg(name, look="default", tint="#0a84ff"):
    ic = I[name]
    p, op, bg, glow = palette(ic, look, tint)
    g = ic["glyph"]
    g = g.replace("{te}", letter("అ", 64, 76, 34, "{k}"))
    g = g.replace("{la}", letter("A", 51, 54, 20, "#ffffff"))
    g = g.replace("{lte}", letter("అ", 77, 86, 22, "{k}"))
    g = g.replace("{blades}", blades())
    if op:
        col = re.sub(r'\s(fill|stroke)-opacity="[^"]*"', '', g)
        for k in "wabck":
            col = col.replace('fill="{%s}"' % k, f'fill="{p[k]}" fill-opacity="{op[k]}"')
            col = col.replace('stroke="{%s}"' % k, f'stroke="{p[k]}" stroke-opacity="{op[k]}"')
        col = re.sub(r'fill="#(?:ffffff|ffd166|1b2130|5dffb0)"(?! fill-opacity)', 'fill="#ffffff" fill-opacity=".9"', col)
        col = re.sub(r'stroke="#(?:ffffff|1b2130)"', 'stroke="#1d2230" stroke-opacity=".5"', col) if name == "org.udaya.calculator" else col
    else:
        col = g
        for k, v in p.items():
            col = col.replace("{%s}" % k, v)
        if look in ("dark", "tinted"):
            pass
    sheen = re.sub(r'(fill|stroke)="(\{[wabck]\}|#[0-9a-fA-F]+)"', r'\1="url(#sh)"', g)
    sheen = re.sub(r'\s(fill|stroke)-opacity="[^"]*"', '', sheen)
    sheen = re.sub(r'<clipPath.*?</clipPath>', '', sheen, flags=re.S)
    if bg:
        plate = f'<path d="{SQ}" fill="url(#bg)"/>'
        bgdef = (f'<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{bg[0]}"/>'
                 f'<stop offset="1" stop-color="{bg[1]}"/></linearGradient>')
    else:
        plate = f'<path d="{SQ}" fill="#20232b" fill-opacity=".38"/><path d="{SQ}" fill="url(#bg)"/>'
        bgdef = ('<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".36"/>'
                 '<stop offset="1" stop-color="#fff" stop-opacity=".07"/></linearGradient>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>{bgdef}
<radialGradient id="dawn" cx="0.12" cy="0.06" r="0.75"><stop offset="0" stop-color="{glow}" stop-opacity=".62"/><stop offset=".45" stop-color="{glow}" stop-opacity=".12"/><stop offset="1" stop-color="{glow}" stop-opacity="0"/></radialGradient>
<linearGradient id="sh" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".4"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2=".4" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".8"/><stop offset=".45" stop-color="#fff" stop-opacity=".06"/><stop offset="1" stop-color="#fff" stop-opacity=".3"/></linearGradient>
<filter id="ds" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="2.6" stdDeviation="2.8" flood-color="#000" flood-opacity=".3"/></filter>
<clipPath id="cl"><path d="{SQ}"/></clipPath>
</defs>
<path d="{SQ}" fill="#000" fill-opacity=".22" transform="translate(0 2.5)"/>
{plate}
<rect x="0" y="0" width="128" height="128" fill="url(#dawn)" clip-path="url(#cl)"/>
<g clip-path="url(#cl)"><g filter="url(#ds)">{col}</g><g opacity=".85">{sheen}</g></g>
<path d="{SQ}" fill="none" stroke="url(#rim)" stroke-width="1.4"/>
</svg>
'''


TINTS = {"blue": "#0a84ff", "purple": "#8e5cff", "pink": "#ff375f", "orange": "#ff9f0a", "green": "#30d158", "graphite": "#8e8e93"}


def main():
    out = sys.argv[1]
    for look in ("default", "dark", "clear"):
        os.makedirs(os.path.join(out, look), exist_ok=True)
        for n in I:
            open(os.path.join(out, look, n + ".svg"), "w").write(svg(n, look))
    for tn, tc in TINTS.items():
        d = os.path.join(out, "tinted-" + tn)
        os.makedirs(d, exist_ok=True)
        for n in I:
            open(os.path.join(d, n + ".svg"), "w").write(svg(n, "tinted", tc))
    json.dump({n: I[n]["title"] for n in I}, open(os.path.join(out, "names.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
