#!/usr/bin/env python3
"""Writes the Udaya KDE colour schemes (UdayaDark, UdayaLight).
Run: python3 assets/make-colors.py"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "iso/config/includes.chroot/usr/share/color-schemes"

ACCENT = "#ff8a4c"   # sunrise orange

SCHEMES = {
    "UdayaDark": {
        "fg": "#ece6f7", "fg_inactive": "#a49cbb",
        "window": "#1c1730", "window_alt": "#231d3a",
        "view": "#171327", "view_alt": "#1e1932",
        "button": "#2a2342", "button_alt": "#322a4d",
        "header": "#1a1430", "header_alt": "#211a3a",
        "tooltip": "#241d3b", "complementary": "#120d26",
        "selection": ACCENT, "selection_fg": "#1a1430",
        "link": "#ffb347", "visited": "#e58fb0",
        "negative": "#ff5e62", "neutral": "#ffb347", "positive": "#5fd39a",
        "hover": "#ffb347",
    },
    "UdayaLight": {
        "fg": "#2a2140", "fg_inactive": "#7a7090",
        "window": "#f6f1ec", "window_alt": "#efe8e1",
        "view": "#fffbf7", "view_alt": "#f7f1eb",
        "button": "#efe7df", "button_alt": "#e6ddd4",
        "header": "#efe7df", "header_alt": "#e8dfd6",
        "tooltip": "#fffbf7", "complementary": "#1a1430",
        "selection": "#f06a2f", "selection_fg": "#ffffff",
        "link": "#d9531c", "visited": "#a6487a",
        "negative": "#d63a3f", "neutral": "#c77d10", "positive": "#1f9a60",
        "hover": "#f06a2f",
    },
}


def rgb(h):
    h = h.lstrip("#")
    return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))


def group(name, bg, bg_alt, c, fg=None):
    fg = fg or c["fg"]
    return f"""[Colors:{name}]
BackgroundAlternate={rgb(bg_alt)}
BackgroundNormal={rgb(bg)}
DecorationFocus={rgb(c['selection'])}
DecorationHover={rgb(c['hover'])}
ForegroundActive={rgb(c['selection'] if name != 'Selection' else fg)}
ForegroundInactive={rgb(c['fg_inactive'] if name != 'Selection' else fg)}
ForegroundLink={rgb(c['link'] if name != 'Selection' else fg)}
ForegroundNegative={rgb(c['negative'])}
ForegroundNeutral={rgb(c['neutral'])}
ForegroundNormal={rgb(fg)}
ForegroundPositive={rgb(c['positive'])}
ForegroundVisited={rgb(c['visited'] if name != 'Selection' else fg)}

"""


def scheme(name, c):
    dark = "Dark" in name
    comp_fg = "#ece6f7"
    text = f"""[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

"""
    text += group("Button", c["button"], c["button_alt"], c)
    text += group("Complementary", c["complementary"], c["window_alt"] if dark else "#231d3a", c, comp_fg)
    text += group("Header", c["header"], c["header_alt"], c)
    text += group("Header][Inactive", c["header"], c["header_alt"], c)
    text += group("Selection", c["selection"], c["selection"], c, c["selection_fg"])
    text += group("Tooltip", c["tooltip"], c["window_alt"], c)
    text += group("View", c["view"], c["view_alt"], c)
    text += group("Window", c["window"], c["window_alt"], c)
    text += f"""[General]
ColorScheme={name}
Name=Udaya {'Dark' if dark else 'Light'}
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground={rgb(c['header'])}
activeBlend={rgb(c['fg'])}
activeForeground={rgb(c['fg'])}
inactiveBackground={rgb(c['header_alt'])}
inactiveBlend={rgb(c['fg_inactive'])}
inactiveForeground={rgb(c['fg_inactive'])}
"""
    return text


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, colours in SCHEMES.items():
        (OUT / f"{name}.colors").write_text(scheme(name, colours))
    print("colour schemes written to", OUT)
