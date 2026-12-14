#!/usr/bin/env python3
"""Builds every Udaya theme from one palette each:

  shell/themes/<id>.json                      udaya-shell (living sky keyframes, dock colours)
  iso/.../usr/share/color-schemes/Udaya<Name>.colors   KDE window colours
  iso/.../usr/share/konsole/Udaya-<id>.colorscheme     terminal colours

Run after editing PALETTES:  python3 scripts/make-themes.py
Palettes are from MIT-licensed open-source themes (see docs/THEMES.md).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHELL_THEMES = ROOT / "shell/themes"
CHROOT = ROOT / "iso/config/includes.chroot"
KDE_DIR = CHROOT / "usr/share/color-schemes"
KONSOLE_DIR = CHROOT / "usr/share/konsole"

# bg, surface, text, muted, red, orange, yellow, green, cyan, blue, magenta, accent
PALETTES = {
    "udaya": ("Udaya", True, "#1c1730", "#2a2342", "#ece6f7", "#a49cbb", "#ff5e62", "#ff8a4c", "#ffb347", "#5fd39a", "#7fd1e0", "#6b8cff", "#c58ad6", "#ff8a4c"),
    "tokyo-night": ("Tokyo Night", True, "#1a1b26", "#24283b", "#c0caf5", "#565f89", "#f7768e", "#ff9e64", "#e0af68", "#9ece6a", "#7dcfff", "#7aa2f7", "#bb9af7", "#7aa2f7"),
    "catppuccin-mocha": ("Catppuccin Mocha", True, "#1e1e2e", "#313244", "#cdd6f4", "#6c7086", "#f38ba8", "#fab387", "#f9e2af", "#a6e3a1", "#89dceb", "#89b4fa", "#cba6f7", "#cba6f7"),
    "catppuccin-latte": ("Catppuccin Latte", False, "#eff1f5", "#ccd0da", "#4c4f69", "#9ca0b0", "#d20f39", "#fe640b", "#df8e1d", "#40a02b", "#04a5e5", "#1e66f5", "#8839ef", "#1e66f5"),
    "gruvbox": ("Gruvbox", True, "#282828", "#3c3836", "#ebdbb2", "#928374", "#fb4934", "#fe8019", "#fabd2f", "#b8bb26", "#8ec07c", "#83a598", "#d3869b", "#fe8019"),
    "nord": ("Nord", True, "#2e3440", "#3b4252", "#eceff4", "#4c566a", "#bf616a", "#d08770", "#ebcb8b", "#a3be8c", "#88c0d0", "#81a1c1", "#b48ead", "#88c0d0"),
    "everforest": ("Everforest", True, "#2d353b", "#343f44", "#d3c6aa", "#859289", "#e67e80", "#e69875", "#dbbc7f", "#a7c080", "#83c092", "#7fbbb3", "#d699b6", "#a7c080"),
    "rose-pine": ("Rosé Pine", True, "#191724", "#1f1d2e", "#e0def4", "#6e6a86", "#eb6f92", "#ebbcba", "#f6c177", "#31748f", "#9ccfd8", "#31748f", "#c4a7e7", "#ebbcba"),
    "kanagawa": ("Kanagawa", True, "#1f1f28", "#2a2a37", "#dcd7ba", "#727169", "#e46876", "#ffa066", "#e6c384", "#98bb6c", "#7fb4ca", "#7e9cd8", "#957fb8", "#7e9cd8"),
    "charcoal": ("Charcoal", True, "#121212", "#1e1e1e", "#e6e6e6", "#6b6b6b", "#d35f5f", "#f59e0b", "#e8c46a", "#8fbf7f", "#7fb8c7", "#8a9bd8", "#b48ead", "#f59e0b"),
}

# Mood per theme: (dawn: top, mid, horizon), (day: top, horizon), (sunset: top, mid, horizon), hill tint.
# Names refer to palette slots. This is what gives each theme its own sky.
MOODS = {
    "tokyo-night": (("blue", "magenta", "cyan"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "catppuccin-mocha": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "magenta"),
    "catppuccin-latte": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "magenta"),
    "gruvbox": (("muted", "orange", "yellow"), ("blue", "cyan"), ("red", "orange", "yellow"), "orange"),
    "nord": (("blue", "cyan", "magenta"), ("blue", "cyan"), ("magenta", "orange", "yellow"), "blue"),
    "everforest": (("cyan", "green", "yellow"), ("blue", "cyan"), ("orange", "red", "yellow"), "green"),
    "rose-pine": (("blue", "magenta", "red"), ("cyan", "blue"), ("magenta", "red", "orange"), "magenta"),
    "kanagawa": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "charcoal": (("muted", "muted", "orange"), ("blue", "muted"), ("muted", "orange", "yellow"), "muted"),
}
SLOTS = ["bg", "surface", "text", "muted", "red", "orange", "yellow", "green", "cyan", "blue", "magenta", "accent"]

# The default Udaya sky is hand-tuned (same as the design canvas)
UDAYA_KEYS = [
    [0, ["#04030c", "#0b0920", "#120e2c", "#16123a", "#241b4f"], ["#1f1840", "#151030", "#0c0920"], "#9fb4ff", 1.0, "#2a2350"],
    [5.4, ["#07061a", "#151036", "#2a1f55", "#3d2a66", "#4d3370"], ["#2a1f4a", "#1c1538", "#120d26"], "#c9a0ff", 0.9, "#3a2c5e"],
    [6.5, ["#120d26", "#2b1f55", "#6b3a7a", "#d9667a", "#ffc48a"], ["#4a2c63", "#2e1d47", "#1a1430"], "#ffcf80", 0.15, "#c9809a"],
    [8.5, ["#3a5fb8", "#6a8fd8", "#b8a8d8", "#ffc9a0", "#ffe6c4"], ["#5f6fb0", "#3f4f8f", "#2b3770"], "#fff0c8", 0.0, "#f4e8f0"],
    [12.5, ["#2f63c9", "#4b82dc", "#7aa8ea", "#a9cbf3", "#dcecfa"], ["#6d8fd1", "#4a68ab", "#2f4680"], "#fff6d8", 0.0, "#ffffff"],
    [16.3, ["#3d5fb0", "#6e86c8", "#c19ab8", "#f2b08a", "#ffd9a8"], ["#6a6aa8", "#4a4a88", "#2f2f66"], "#ffe0a8", 0.0, "#fbe8e0"],
    [17.7, ["#24184d", "#7a3a78", "#e0566a", "#ff9a52", "#ffd59a"], ["#5b2e5e", "#3a1f49", "#1f1433"], "#ff9a52", 0.1, "#e88a8a"],
    [18.8, ["#0d0a26", "#2a1a4f", "#5a2d6a", "#a2486a", "#d0706a"], ["#2c1c48", "#1e1436", "#120c24"], "#d07a8a", 0.6, "#5a3a6a"],
    [20.2, ["#04030c", "#0b0920", "#120e2c", "#16123a", "#241b4f"], ["#1f1840", "#151030", "#0c0920"], "#9fb4ff", 1.0, "#2a2350"],
    [24, ["#04030c", "#0b0920", "#120e2c", "#16123a", "#241b4f"], ["#1f1840", "#151030", "#0c0920"], "#9fb4ff", 1.0, "#2a2350"],
]


def rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def hexc(c):
    return "#" + "".join(f"{max(0, min(255, round(v))):02x}" for v in c)


def mix(a, b, t):
    A, B = rgb(a), rgb(b)
    return hexc([x + (y - x) * t for x, y in zip(A, B)])


def dark(c, t):
    return mix(c, "#000000", t)


def light(c, t):
    return mix(c, "#ffffff", t)


def sky_keys(tid, p):
    """Living-sky keyframes from a palette: night, dawn, day, sunset, dusk."""
    _, is_dark, bg, surf, text, muted, red, orange, yellow, green, cyan, blue, mag, acc = p
    night_base = bg if is_dark else mix(text, "#000000", 0.35)
    pal = dict(zip(SLOTS, p[2:]))
    (dA, dB, dC), (yA, yB), (sA, sB, sC), hill = MOODS[tid]
    dA, dB, dC, yA, yB, sA, sB, sC, ht = (pal[k] for k in (dA, dB, dC, yA, yB, sA, sB, sC, hill))
    night = [dark(night_base, 0.55), dark(night_base, 0.3), mix(night_base, yA, 0.08), mix(night_base, sA, 0.12), mix(night_base, sA, 0.22)]
    predawn = [dark(night_base, 0.45), mix(night_base, dA, 0.12), mix(night_base, dB, 0.22), mix(night_base, dB, 0.36), mix(night_base, dC, 0.34)]
    dawn = [mix(night_base, dA, 0.3), mix(night_base, dB, 0.5), mix(dB, dC, 0.5), light(dC, 0.1), light(mix(dC, yellow, 0.5), 0.35)]
    morning = [dark(yA, 0.25), yA, light(mix(yA, dB, 0.25), 0.25), light(mix(dC, yB, 0.5), 0.4), light(yB, 0.6)]
    day = [dark(yA, 0.12), yA, light(yA, 0.25), light(yB, 0.4), light(yB, 0.72)]
    afternoon = [dark(yA, 0.1), light(yA, 0.1), light(mix(yA, sA, 0.5), 0.25), light(sB, 0.35), light(sC, 0.5)]
    sunset = [mix(night_base, sA, 0.45), mix(sA, sB, 0.5), sB, sC, light(sC, 0.35)]
    dusk = [dark(night_base, 0.35), mix(night_base, sA, 0.3), mix(night_base, sA, 0.48), mix(sB, sA, 0.5), mix(sC, sB, 0.5)]

    def hills(row, base=night_base):
        tint = mix(row[2], ht, 0.35)
        return [mix(tint, base, 0.45), mix(tint, base, 0.68), dark(mix(row[1], base, 0.85), 0.25)]

    def cloud(row):
        return light(row[3], 0.25)

    rows = [
        (0, night, light(blue, 0.4), 1.0), (5.4, predawn, light(dB, 0.3), 0.9), (6.5, dawn, light(yellow, 0.4), 0.15),
        (8.5, morning, light(yellow, 0.7), 0.0), (12.5, day, light(yellow, 0.8), 0.0), (16.3, afternoon, light(yellow, 0.6), 0.0),
        (17.7, sunset, orange, 0.1), (18.8, dusk, light(red, 0.3), 0.6), (20.2, night, light(blue, 0.4), 1.0), (24, night, light(blue, 0.4), 1.0),
    ]
    return [[h, row, hills(row), glow, stars, cloud(row)] for h, row, glow, stars in rows]


def shell_theme(tid, p):
    name, is_dark, bg, surf, text, muted, red, orange, yellow, green, cyan, blue, mag, acc = p
    return {
        "id": tid, "name": name, "dark": is_dark,
        "accent": acc, "bg": bg, "surface": surf, "text": text, "muted": muted,
        "dock": {"pill": surf, "pillAlpha": 0.8, "border": acc, "text": text, "launcherTile": bg if is_dark else text},
        "sun": light(yellow, 0.75), "sunLow": light(orange, 0.55),
        "keys": UDAYA_KEYS if tid == "udaya" else sky_keys(tid, p),
        "icons": "Papirus-Dark" if is_dark else "Papirus-Light",
        "kdeScheme": "Udaya" + "".join(w.capitalize() for w in tid.replace("udaya", "dark").split("-")),
    }


def kde_colors(tid, p, scheme):
    name, is_dark, bg, surf, text, muted, red, orange, yellow, green, cyan, blue, mag, acc = p
    c = lambda h: ",".join(str(v) for v in rgb(h))
    view = dark(bg, 0.12) if is_dark else light(bg, 0.5)
    sel_fg = bg if is_dark else "#ffffff"

    def group(n, back, alt, fg=text, sel=False):
        return (f"[Colors:{n}]\nBackgroundAlternate={c(alt)}\nBackgroundNormal={c(back)}\nDecorationFocus={c(acc)}\nDecorationHover={c(acc)}\n"
                f"ForegroundActive={c(fg if sel else acc)}\nForegroundInactive={c(fg if sel else muted)}\nForegroundLink={c(fg if sel else blue)}\n"
                f"ForegroundNegative={c(red)}\nForegroundNeutral={c(yellow)}\nForegroundNormal={c(fg)}\nForegroundPositive={c(green)}\n"
                f"ForegroundVisited={c(fg if sel else mag)}\n\n")

    alt = mix(bg, surf, 0.5)
    s = "[ColorEffects:Disabled]\nColor=56,56,56\nColorAmount=0\nColorEffect=0\nContrastAmount=0.65\nContrastEffect=1\nIntensityAmount=0.1\nIntensityEffect=2\n\n"
    s += "[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=112,111,110\nColorAmount=0.025\nColorEffect=2\nContrastAmount=0.1\nContrastEffect=2\nEnable=false\nIntensityAmount=0\nIntensityEffect=0\n\n"
    s += group("Button", surf, mix(surf, text, 0.06))
    s += group("Complementary", dark(bg, 0.25) if is_dark else "#2a2440", surf, "#eeeeee" if not is_dark else text)
    s += group("Header", bg, alt)
    s += group("Header][Inactive", bg, alt)
    s += group("Selection", acc, acc, sel_fg, sel=True)
    s += group("Tooltip", surf, bg)
    s += group("View", view, alt)
    s += group("Window", bg, alt)
    s += (f"[General]\nColorScheme={scheme}\nName=Udaya {name}\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n\n"
          f"[WM]\nactiveBackground={c(bg)}\nactiveBlend={c(text)}\nactiveForeground={c(text)}\n"
          f"inactiveBackground={c(alt)}\ninactiveBlend={c(muted)}\ninactiveForeground={c(muted)}\n")
    return s


def konsole(tid, p):
    name, is_dark, bg, surf, text, muted, red, orange, yellow, green, cyan, blue, mag, acc = p
    c = lambda h: ",".join(str(v) for v in rgb(h))
    cols = [("Background", bg), ("BackgroundIntense", surf), ("Foreground", text), ("ForegroundIntense", light(text, 0.2) if is_dark else dark(text, 0.2)),
            ("Color0", surf if is_dark else muted), ("Color0Intense", muted), ("Color1", red), ("Color1Intense", light(red, 0.15)),
            ("Color2", green), ("Color2Intense", light(green, 0.15)), ("Color3", yellow), ("Color3Intense", light(yellow, 0.15)),
            ("Color4", blue), ("Color4Intense", light(blue, 0.15)), ("Color5", mag), ("Color5Intense", light(mag, 0.15)),
            ("Color6", cyan), ("Color6Intense", light(cyan, 0.15)), ("Color7", text), ("Color7Intense", light(text, 0.3))]
    s = "".join(f"[{k}]\nColor={c(v)}\n\n" for k, v in cols)
    return s + f"[General]\nDescription=Udaya {name}\nOpacity=1\nWallpaper=\n"


if __name__ == "__main__":
    for d in (SHELL_THEMES, KDE_DIR, KONSOLE_DIR):
        d.mkdir(parents=True, exist_ok=True)
    index = []
    for tid, p in PALETTES.items():
        t = shell_theme(tid, p)
        (SHELL_THEMES / f"{tid}.json").write_text(json.dumps(t, indent=1))
        (KDE_DIR / f"{t['kdeScheme']}.colors").write_text(kde_colors(tid, p, t["kdeScheme"]))
        (KONSOLE_DIR / f"Udaya-{tid}.colorscheme").write_text(konsole(tid, p))
        index.append({"id": tid, "name": t["name"], "dark": t["dark"], "accent": t["accent"], "bg": t["bg"]})
    (SHELL_THEMES / "index.json").write_text(json.dumps(index, indent=1))
    print("themes:", ", ".join(PALETTES))
