"""Udaya's own app icons: colour glass (style "A", picked to match the glass launcher).
A deep, full colour tile with a glass sheen and a bright rim, and one clean white
symbol on it (folder, bag, page, photo, book, box, calculator, chart, gear), like
macOS / iOS system icons. Symbols are single filled shapes; details are holes (even-odd).
Only gradients, shapes and opacity: Qt's SVG renderer (Tiny 1.2) has no filters or masks.
Used by make-app-icons.py: svg(app_id) -> the whole SVG. icon(app, "B"/"C") gives the
dark-glass and light-glass variants that were also shown.
"""
import math


def rr(x, y, w, h, r):
    return (f"M{x+r} {y} H{x+w-r} A{r} {r} 0 0 1 {x+w} {y+r} V{y+h-r} A{r} {r} 0 0 1 {x+w-r} {y+h} "
            f"H{x+r} A{r} {r} 0 0 1 {x} {y+h-r} V{y+r} A{r} {r} 0 0 1 {x+r} {y} Z ")
def circ(cx, cy, r):
    return f"M{cx-r} {cy} A{r} {r} 0 1 0 {cx+r} {cy} A{r} {r} 0 1 0 {cx-r} {cy} Z "
def gear(cx, cy, ri, ro, n):
    pts = []
    for k in range(n*4):
        a = k/(n*4)*2*math.pi - math.pi/(n*4)*1.5
        r = ro if k % 4 in (1, 2) else ri
        pts.append(f"{cx+r*math.cos(a):.2f} {cy+r*math.sin(a):.2f}")
    return "M" + " L".join(pts) + " Z "

# one filled symbol per app (holes by even-odd); "stroke" = extra stroked parts
SYM = {
 "files": ("M30 40 a6 6 0 0 1 6 -6 h17 a6 6 0 0 1 4.6 2.2 l4.2 5 H92 a6 6 0 0 1 6 6 V88 a6 6 0 0 1 -6 6 H36 a6 6 0 0 1 -6 -6 Z "
           "M30 51 H98 V55 H30 Z", ""),
 "store": (rr(32, 46, 64, 50, 13) + "M60 55 h8 v17 h9 l-13 14 l-13 -14 h9 Z", "M48 50 v-8 a16 16 0 0 1 32 0 v8"),
 "text": ("M43 26 h29 l19 19 v49 a7 7 0 0 1 -7 7 H43 a7 7 0 0 1 -7 -7 V33 a7 7 0 0 1 7 -7 Z "
          "M71 30 V42 a5 5 0 0 0 5 5 H87 Z " + rr(45, 58, 32, 5, 2.5) + rr(45, 68, 32, 5, 2.5) + rr(45, 78, 20, 5, 2.5), ""),
 "photos": (rr(26, 34, 76, 60, 11) + circ(82, 52, 6.5) + "M35 85 L54 62 L66 76 L74 68 L93 85 Z", ""),
 "reader": ("M62 40 C53 33 42 31 28 33 V89 C42 87 53 88 62 94 Z M66 40 C75 33 86 31 100 33 V89 C86 87 75 88 66 94 Z", ""),
 "archive": (rr(26, 33, 76, 17, 5) + "M31 54 H97 V87 a7 7 0 0 1 -7 7 H38 a7 7 0 0 1 -7 -7 Z " + rr(53, 62, 22, 7, 3.5), ""),
 "calculator": (rr(36, 24, 56, 80, 13) + rr(44, 32, 40, 15, 4.5)
                + "".join(rr(44 + c*14, 55 + r*14, 12, 11, 3.5) for r in range(3) for c in range(3)), ""),
 "monitor": (rr(30, 66, 15, 28, 5) + rr(56.5, 50, 15, 44, 5) + rr(83, 34, 15, 60, 5), ""),
 "settings": (gear(64, 64, 26, 36, 8) + circ(64, 64, 11), ""),
}
HUE = {"files": ("#5a9bff", "#2353d4"), "store": ("#43b7ff", "#1662e0"), "text": ("#3fd492", "#14865a"),
       "photos": ("#ffad4d", "#ec4f3c"), "reader": ("#ff7894", "#c92a52"), "archive": ("#e0ad66", "#94642a"),
       "calculator": ("#9aa2b6", "#3a4052"), "monitor": ("#3ad8c6", "#0b8a85"), "settings": ("#a8b2c8", "#4f5874")}

def mix(a, b, t):
    a, b = a.lstrip("#"), b.lstrip("#")
    return "#" + "".join(f"{round(int(a[i:i+2],16)+(int(b[i:i+2],16)-int(a[i:i+2],16))*t):02x}" for i in (0,2,4))

def icon(app, style):
    d, stroke = SYM[app]
    c1, c2 = HUE[app]
    if style == "A":      # deep colour glass, white symbol
        tile = (c1, c2, 1, 1); sym = ("#ffffff", "#e9eefb"); rim = 0.55; glow = None
    elif style == "B":    # dark glass, coloured symbol with glow
        tile = ("#353846", "#15161c", 1, 1); sym = (mix(c1, "#ffffff", .25), c1); rim = 0.4; glow = c1
    else:                 # light frosted glass, coloured symbol
        tile = ("#ffffff", "#e4e8f1", 1, 1); sym = (c1, c2); rim = 0.9; glow = None
    st = (f'<path d="{stroke}" fill="none" stroke="url(#s)" stroke-width="7" stroke-linecap="round"/>' if stroke else "")
    sh = (f'<path d="{stroke}" fill="none" stroke="#000" stroke-opacity="0.22" stroke-width="7" stroke-linecap="round" transform="translate(0 2.5)"/>' if stroke else "")
    gl = (f'<path d="{d}" fill="none" stroke="{glow}" stroke-opacity="0.28" stroke-width="7" stroke-linejoin="round"/>' if glow else "")
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs>
<linearGradient id="t" x1="0" y1="0" x2="0.35" y2="1"><stop offset="0" stop-color="{tile[0]}"/><stop offset="1" stop-color="{tile[1]}"/></linearGradient>
<linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.32"/><stop offset="0.5" stop-color="#fff" stop-opacity="0.04"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="{rim}"/><stop offset="0.5" stop-color="#fff" stop-opacity="0.12"/><stop offset="1" stop-color="#fff" stop-opacity="{rim*0.5}"/></linearGradient>
<linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{sym[0]}"/><stop offset="1" stop-color="{sym[1]}"/></linearGradient>
</defs>
<rect x="6" y="9" width="116" height="116" rx="30" fill="#000" opacity="0.16"/>
<rect x="6" y="6" width="116" height="116" rx="30" fill="url(#t)"/>
<rect x="6" y="6" width="116" height="64" rx="30" fill="url(#gl)"/>
<path d="{d}" fill="#000" fill-opacity="{0.2 if style != 'C' else 0.08}" fill-rule="evenodd" transform="translate(0 2.5)"/>{sh}
{gl}<path d="{d}" fill="url(#s)" fill-rule="evenodd"/>{st}
<rect x="6.75" y="6.75" width="114.5" height="114.5" rx="29.25" fill="none" stroke="url(#rim)" stroke-width="1.5"/>
</svg>'''

ART = SYM


def svg(aid):
    return icon(aid, "A")
