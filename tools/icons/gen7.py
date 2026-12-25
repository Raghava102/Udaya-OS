#!/usr/bin/env python3
"""Udaya "Pro line" app icons: a rich jewel-tone squircle, one clean white line symbol,
one amber sunrise accent, and the Udaya mark (a thin sunrise arc of light along the
bottom). Looks: default, dark, clear, tinted-<colour>.

  gen7.py OUTDIR
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen2 import SQ, mix  # noqa: E402

AMBER = "#ffb547"


def gear_path(cx=64, cy=64, r1=24, r2=32, teeth=8):
    pts = []
    n = teeth * 4
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2 - math.pi / n * 1.5
        r = r2 if (i % 4) in (1, 2) else r1
        pts.append(f"{cx + r * math.cos(a):.1f} {cy + r * math.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"


# name, title, tile colour, symbol ({s} white line, {a} amber accent piece, {sa} amber line, {f} white fill)
ICONS = [
    ("org.udaya.files", "Files", "#2f7cf6", """
<path d="M28 44 a7 7 0 0 1 7 -7 h16 l7 7 h35 a7 7 0 0 1 7 7 v35 a7 7 0 0 1 -7 7 H35 a7 7 0 0 1 -7 -7 Z" {s}/>
<path d="M28 57 h72" {s}/>
<path d="M80 80 h10" {sa}/>"""),
    ("org.udaya.settings", "Settings", "#5b6478", f"""
<path d="{gear_path()}" {{s}}/>
<circle cx="64" cy="64" r="9" {{a}}/>"""),
    ("org.udaya.store", "App Store", "#7a3fe0", """
<path d="M34 48 h60 l-5 40 a7 7 0 0 1 -7 6 H46 a7 7 0 0 1 -7 -6 Z" {s}/>
<path d="M50 48 v-4 a14 14 0 0 1 28 0 v4" {s}/>
<path d="M64 60 v20 M56 72 l8 8 l8 -8" {sa}/>"""),
    ("foot", "Terminal", "#262a33", """
<rect x="24" y="32" width="80" height="64" rx="12" {s}/>
<path d="M40 54 l11 9 l-11 9" {s}/>
<path d="M60 75 h20" {sa}/>"""),
    ("org.udaya.text", "Text Editor", "#12998c", """
<path d="M38 28 h32 l18 18 v50 a6 6 0 0 1 -6 6 H38 a6 6 0 0 1 -6 -6 V34 a6 6 0 0 1 6 -6 Z" {s}/>
<path d="M70 28 v18 h18" {s}/>
<path d="M44 62 h30 M44 74 h22" {s}/>
<path d="M58 92 l26 -26" {sa}/>"""),
    ("org.udaya.reader", "Reader", "#d1344a", """
<path d="M64 42 C54 35 40 33 26 35 V88 C40 86 54 88 64 95 C74 88 88 86 102 88 V35 C88 33 74 35 64 42 Z" {s}/>
<path d="M64 42 V95" {s}/>
<path d="M82 34 v22 l5 -4 l5 4 v-22" {a}/>"""),
    ("org.udaya.photos", "Photos", "#d9457f", """
<rect x="26" y="32" width="76" height="64" rx="11" {s}/>
<path d="M28 86 l22 -22 l16 16 l10 -10 l24 24" {s}/>
<circle cx="80" cy="52" r="7" {a}/>"""),
    ("org.udaya.calculator", "Calculator", "#33363f", """
<rect x="30" y="24" width="68" height="80" rx="13" {s}/>
<path d="M42 40 h44" {s}/>
<g {f}><circle cx="46" cy="62" r="4"/><circle cx="64" cy="62" r="4"/><circle cx="46" cy="78" r="4"/><circle cx="64" cy="78" r="4"/><circle cx="46" cy="92" r="4"/><circle cx="64" cy="92" r="4"/></g>
<path d="M82 60 v34" {sa}/>"""),
    ("org.udaya.monitor", "System Monitor", "#0c7f9e", """
<rect x="24" y="30" width="80" height="54" rx="10" {s}/>
<path d="M52 100 h24 M64 84 v16" {s}/>
<path d="M34 58 h12 l6 -12 l10 24 l8 -16 l4 4 h20" {sa}/>"""),
    ("org.udaya.archive", "Archive", "#9a6a3a", """
<rect x="26" y="34" width="76" height="18" rx="5" {s}/>
<path d="M32 52 v38 a7 7 0 0 0 7 7 h50 a7 7 0 0 0 7 -7 v-38" {s}/>
<path d="M56 66 h16" {sa}/>"""),
    ("org.gnome.clocks", "Clocks", "#3a3f9e", """
<circle cx="64" cy="64" r="36" {s}/>
<path d="M64 64 V42 M64 64 L80 72" {s}/>
<path d="M64 33 v4 M95 64 h-4 M64 95 v-4 M33 64 h4" {s}/>
<circle cx="64" cy="64" r="4.5" {a}/>"""),
    ("org.gnome.Cheese", "Camera", "#4a5060", """
<path d="M26 50 a8 8 0 0 1 8 -8 h10 l6 -9 h28 l6 9 h10 a8 8 0 0 1 8 8 v36 a8 8 0 0 1 -8 8 H34 a8 8 0 0 1 -8 -8 Z" {s}/>
<circle cx="64" cy="68" r="15" {s}/>
<circle cx="90" cy="54" r="4" {a}/>"""),
    ("vlc", "Media Player", "#e5483a", """
<circle cx="64" cy="64" r="36" {s}/>
<path d="M56 48 L82 64 L56 80 Z" {s}/>
<circle cx="96" cy="34" r="0" {a}/>"""),
    ("libreoffice-writer", "Writer", "#2251c9", """
<path d="M36 26 h40 a6 6 0 0 1 6 6 v18 M82 84 v12 a6 6 0 0 1 -6 6 H36 a6 6 0 0 1 -6 -6 V32 a6 6 0 0 1 6 -6" {s}/>
<path d="M42 44 h26 M42 58 h20 M42 72 h14" {s}/>
<path d="M66 88 l30 -30 l8 8 l-30 30 h-8 Z" {sa}/>"""),
    ("libreoffice-calc", "Calc Sheets", "#1d9a50", """
<rect x="26" y="28" width="76" height="72" rx="10" {s}/>
<path d="M26 48 h76 M52 28 v72" {s}/>
<path d="M62 88 l10 -12 l8 6 l14 -18" {sa}/>"""),
    ("libreoffice-impress", "Impress", "#c2451f", """
<rect x="22" y="30" width="84" height="56" rx="9" {s}/>
<path d="M50 100 l8 -14 M78 100 l-8 -14" {s}/>
<path d="M52 58 m-14 0 a14 14 0 1 0 14 -14 V58 Z" {s}/>
<path d="M56 54 V40 a14 14 0 0 1 14 14 Z" {a}/>
<path d="M80 48 h14 M80 60 h14 M80 72 h8" {s}/>"""),
    ("pavucontrol-qt", "Sound", "#c0398f", """
<path d="M30 52 h12 l20 -16 v56 l-20 -16 h-12 a4 4 0 0 1 -4 -4 v-16 a4 4 0 0 1 4 -4 Z" {s}/>
<path d="M76 52 a16 16 0 0 1 0 24" {sa}/>
<path d="M86 40 a32 32 0 0 1 0 48" {s}/>"""),
    ("blueman", "Bluetooth", "#2f6fdf", """
<path d="M46 46 L80 78 L64 94 V34 L80 50 L46 82" {s}/>
<circle cx="94" cy="64" r="4.5" {a}/><circle cx="34" cy="64" r="4.5" {a}/>"""),
    ("nm-connection-editor", "Network", "#0aa3c2", """
<path d="M28 54 a52 52 0 0 1 72 0 M40 67 a34 34 0 0 1 48 0" {s}/>
<path d="M52 80 a17 17 0 0 1 24 0" {sa}/>
<circle cx="64" cy="94" r="5" {f}/>"""),
    ("system-config-printer", "Printers", "#6b7280", """
<path d="M42 48 v-18 h44 v18" {s}/>
<rect x="24" y="48" width="80" height="34" rx="9" {s}/>
<path d="M42 72 h44 v26 h-44 Z" {s}/>
<circle cx="90" cy="60" r="4" {a}/>"""),
    ("timeshift", "Backups", "#b1325f", """
<path d="M32 64 a32 32 0 1 0 9 -22" {s}/>
<path d="M30 32 v14 h14" {s}/>
<path d="M64 46 v18 l12 8" {sa}/>"""),
    ("fcitx", "Keyboard & Languages", "#4b5563", """
<rect x="20" y="38" width="88" height="54" rx="10" {s}/>
<g {f}><circle cx="36" cy="54" r="3.5"/><circle cx="50" cy="54" r="3.5"/><circle cx="64" cy="54" r="3.5"/><circle cx="78" cy="54" r="3.5"/><circle cx="92" cy="54" r="3.5"/>
<circle cx="36" cy="66" r="3.5"/><circle cx="92" cy="66" r="3.5"/></g>
<path d="M48 78 h32" {sa}/>"""),
    ("org.udaya.help", "Help", "#1f9d6b", """
<circle cx="64" cy="64" r="34" {s}/>
<circle cx="64" cy="64" r="14" {s}/>
<path d="M54 54 L41 41 M74 54 L87 41 M54 74 L41 87 M74 74 L87 87" {sa}/>"""),
    ("udaya-logo", "Welcome", "#e0602c", """
<path d="M22 88 h84" {s}/>
<path d="M42 88 a22 22 0 0 1 44 0 Z" {a}/>
<path d="M64 42 v10 M38 54 l7 7 M90 54 l-7 7 M28 76 h8 M100 76 h-8" {s}/>
<path d="M40 100 h48" {s}/>"""),
]

TINTS = {"blue": "#0a84ff", "purple": "#8e5cff", "pink": "#ff375f", "orange": "#ff9f0a", "green": "#30d158", "graphite": "#8e8e93"}


def tile(look, col, glyph, tint="#0a84ff"):
    line, acc, fill_ = "#ffffff", AMBER, "#ffffff"
    arc = "#ffffff"
    if look == "default":
        bg0, bg1 = mix(col, "#ffffff", .14), mix(col, "#000000", .42)
        if col == "#e0602c":
            acc = "#ffe2a0"
    elif look == "dark":
        bg0, bg1 = "#30333c", "#0d0e12"
        line = fill_ = mix(col, "#ffffff", .45) if col not in ("#262a33", "#33363f", "#4a5060", "#4b5563", "#6b7280", "#5b6478") else "#e6e8ee"
        arc = line
    elif look == "clear":
        bg0 = bg1 = None
        line = fill_ = "#ffffff"
        acc = "#ffffff"
    else:  # tinted
        bg0, bg1 = mix(tint, "#000000", .5), mix(tint, "#000000", .86)
        line = fill_ = mix(tint, "#ffffff", .62)
        acc = mix(tint, "#ffffff", .2)
        arc = line
    s = f'stroke="{line}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    sa = f'stroke="{acc}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    a = f'fill="{acc}"'
    f = f'fill="{fill_}"'
    if look == "clear":
        a = 'fill="#ffffff" fill-opacity=".75"'
        sa = 'stroke="#ffffff" stroke-opacity=".75" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    g = glyph.replace("{sa}", sa).replace("{s}", s).replace("{a}", a).replace("{f}", f)
    if bg0:
        plate = f'<path d="{SQ}" fill="url(#bg)"/>'
        bgdef = f'<linearGradient id="bg" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="{bg0}"/><stop offset="1" stop-color="{bg1}"/></linearGradient>'
    else:
        plate = f'<path d="{SQ}" fill="#1c2030" fill-opacity=".34"/><path d="{SQ}" fill="url(#bg)"/>'
        bgdef = ('<linearGradient id="bg" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".32"/>'
                 '<stop offset="1" stop-color="#fff" stop-opacity=".08"/></linearGradient>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
{bgdef}
<linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".2"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2=".4" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".6"/><stop offset=".5" stop-color="#fff" stop-opacity=".05"/><stop offset="1" stop-color="#fff" stop-opacity=".22"/></linearGradient>
<radialGradient id="sun" cx=".5" cy="1.15" r=".7"><stop offset=".72" stop-color="{arc}" stop-opacity="0"/><stop offset=".78" stop-color="{arc}" stop-opacity=".22"/><stop offset=".84" stop-color="{arc}" stop-opacity="0"/></radialGradient>
<clipPath id="cl"><path d="{SQ}"/></clipPath>
</defs>
<path d="{SQ}" fill="#000" fill-opacity=".2" transform="translate(0 2.5)"/>
{plate}
<rect width="128" height="128" fill="url(#sun)" clip-path="url(#cl)"/>
<rect width="128" height="60" fill="url(#gl)" clip-path="url(#cl)"/>
<g clip-path="url(#cl)">{g}</g>
<path d="{SQ}" fill="none" stroke="url(#rim)" stroke-width="1.3"/>
</svg>
'''


def main():
    out = sys.argv[1]
    for look in ("default", "dark", "clear"):
        os.makedirs(os.path.join(out, look), exist_ok=True)
        for n, t, c, g in ICONS:
            open(os.path.join(out, look, n + ".svg"), "w").write(tile(look, c, g))
    for tn, tc in TINTS.items():
        d = os.path.join(out, "tinted-" + tn)
        os.makedirs(d, exist_ok=True)
        for n, t, c, g in ICONS:
            open(os.path.join(d, n + ".svg"), "w").write(tile("tinted", c, g, tc))
    json.dump({n: t for n, t, c, g in ICONS}, open(os.path.join(out, "names.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
