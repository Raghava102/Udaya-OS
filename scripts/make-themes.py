#!/usr/bin/env python3
"""Builds every Udaya theme from one palette each:

  shell/themes/<id>.json                      udaya-shell (living sky keyframes, dock colours)
  iso/.../usr/share/udaya/terminal-colors/Udaya-<id>.colorscheme   terminal colours

Run after editing PALETTES:  python3 scripts/make-themes.py
Palettes are from MIT-licensed open-source themes (see docs/THEMES.md).
"""
import json
import sys
sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
PLACES = ("deccan", "backwaters", "himalaya", "coast", "diya", "metro", "gulabi", "dunes")
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHELL_THEMES = ROOT / "shell/themes"
CHROOT = ROOT / "iso/config/includes.chroot"
KDE_DIR = CHROOT / "usr/share/color-schemes"
KONSOLE_DIR = CHROOT / "usr/share/udaya/terminal-colors"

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
    # ---- more colour themes ----
    "jade": ("Jade", True, "#0f1a17", "#172621", "#d7efe6", "#6b8a80", "#e06c75", "#e5a46a", "#e8c77a", "#3fbf8f", "#5fd3c3", "#6aa9d6", "#b48ec7", "#3fbf8f"),
    "espresso": ("Espresso", True, "#1b1512", "#2a201b", "#e9dccf", "#8c7a6b", "#d9735b", "#d99a5b", "#e3c28a", "#a3b57a", "#8fb8b0", "#8aa1c1", "#b98aa0", "#d99a5b"),
    "synthwave": ("Synthwave", True, "#1a1033", "#261a47", "#f4e9ff", "#8a7ab0", "#ff3d7f", "#ff8a3d", "#ffd23d", "#3dffb0", "#3de0ff", "#4d7cff", "#ff3df0", "#ff3df0"),
    "void": ("Void", True, "#000000", "#0d0d0d", "#d9d9d9", "#555555", "#c45c5c", "#c88a4a", "#c8b46a", "#7fa77f", "#7fa7b4", "#7f8fbf", "#a17fb4", "#ffffff"),
    "aurora": ("Aurora", True, "#12142a", "#1c1f3d", "#e6e8ff", "#7a7fb0", "#ff7a9c", "#ffb08a", "#ffe3a3", "#8affc1", "#8ae6ff", "#8aa8ff", "#c9a8ff", "#8ae6ff"),
    "flexoki-light": ("Flexoki Light", False, "#fffcf0", "#f2f0e5", "#100f0f", "#6f6e69", "#af3029", "#bc5215", "#ad8301", "#66800b", "#24837b", "#205ea6", "#a02f6f", "#bc5215"),
    "snow": ("Snow", False, "#ffffff", "#f0f0f3", "#1d1d24", "#8a8a99", "#e5484d", "#f76b15", "#ffb224", "#30a46c", "#05a2c2", "#3e63dd", "#8e4ec6", "#3e63dd"),
    "monsoon": ("Monsoon", True, "#141c1f", "#1d2a2e", "#dbe8ea", "#6f8a90", "#d9707a", "#d9a06b", "#d8c98a", "#7fc29b", "#6fc3c9", "#6f9fd1", "#a08ac9", "#6fc3c9"),
    "holi": ("Holi", True, "#1b0f2a", "#2a1840", "#fff3fb", "#a58bbf", "#ff2e63", "#ff8c1a", "#ffd60a", "#2ee59d", "#12d6df", "#3d5afe", "#ff3dd5", "#ff3dd5"),
    "diya": ("Diya", True, "#140d08", "#22160d", "#fbe9d0", "#9a7d5c", "#e0533d", "#ff9a2e", "#ffc94a", "#9cc46b", "#7fc2b8", "#6f8fd1", "#c77fa8", "#ffb02e"),
    # ---- place themes (each has its own scene, see scenes.py) ----
    "deccan": ("Deccan", True, "#17110d", "#241a14", "#f6ead8", "#9c8670", "#d9573f", "#f08a3c", "#f5c86a", "#8fb36a", "#6fb8b0", "#6f8fc9", "#c77a9a", "#f08a3c"),
    "backwaters": ("Backwaters", True, "#0c1713", "#132520", "#e4f4e8", "#6f9583", "#e06a5a", "#e8a35a", "#f0d37a", "#4cc47a", "#45c4b8", "#4f9bd1", "#b98ac9", "#4cc47a"),
    "himalaya": ("Himalaya", True, "#0e1524", "#172238", "#eaf1ff", "#7d8fb0", "#e0573f", "#e8955a", "#f2d06b", "#5fbf8a", "#2fb4c8", "#3f7fe0", "#a98ad9", "#2fb4c8"),
    "coast": ("Coast", True, "#13151f", "#1e2130", "#fff1e3", "#9a8f8a", "#ff5e5b", "#ff9f43", "#ffd56b", "#3ed598", "#2ec4d6", "#3a86ff", "#ff6fb5", "#ff9f43"),
    "diya": ("Diya", True, "#150f0c", "#231914", "#fbe9d6", "#9b7f69", "#d94f3a", "#ff8c2e", "#ffc857", "#9bb56a", "#7fb3a8", "#6f86c4", "#c4708f", "#ff8c2e"),
    "metro": ("Metro", True, "#0d1320", "#162033", "#e8eefb", "#7d8aa6", "#ef5d6b", "#f59e5b", "#ffd479", "#5fc8a0", "#4cc3e0", "#4f86f0", "#b585e8", "#ffd479"),
    "gulabi": ("Gulabi", True, "#1c1016", "#2b1822", "#fff0f3", "#b08a9a", "#e0506b", "#f08a5d", "#f5c76a", "#8cbf7a", "#7fc4c4", "#8a8fd9", "#ff7aa8", "#ff7aa8"),
    "dunes": ("Dunes", True, "#1a120a", "#2a1d10", "#fcebd0", "#a68a63", "#d95b35", "#f0903a", "#f7c55a", "#a5b55a", "#86b8b0", "#7a93c4", "#c47a7a", "#f7c55a"),
    # ---- field themes ----
    "developer": ("Developer", True, "#0d1117", "#161b22", "#e6edf3", "#7d8590", "#ff7b72", "#ffa657", "#e3b341", "#7ee787", "#79c0ff", "#58a6ff", "#d2a8ff", "#58a6ff"),
    "cyber": ("Cyber", True, "#0a0f0a", "#121a12", "#b8f5b8", "#4f7a4f", "#ff5f5f", "#ffaf5f", "#d7ff5f", "#39ff14", "#5fffd7", "#5fafff", "#af87ff", "#39ff14"),
    "student": ("Student", True, "#1b2233", "#26304a", "#eef2ff", "#8b97b8", "#ff7a7a", "#ffb36b", "#ffd84d", "#7fd88f", "#7fd3f0", "#6b9bff", "#b49bff", "#ffd84d"),
    "designer": ("Designer", True, "#18141c", "#241e2a", "#f5eef7", "#9a8fa3", "#ff6b81", "#ff9f6b", "#ffd36b", "#6be0a8", "#6bd6ff", "#7b8cff", "#ff6bd6", "#ff6bd6"),
    "gamer": ("Gamer", True, "#0b0710", "#16101f", "#f2ecff", "#7d6fa0", "#ff2d55", "#ff8a00", "#ffe600", "#00ff9c", "#00e5ff", "#3d5afe", "#d400ff", "#00ff9c"),
    "medical": ("Medical", False, "#f4fbfb", "#e1f0f0", "#123336", "#6b8f92", "#d64550", "#e08a3c", "#d9b44a", "#2e9e6b", "#1aa3a3", "#2f78c4", "#8a5fbf", "#1aa3a3"),
    "commerce": ("Commerce", True, "#0e1628", "#17223a", "#e9eef8", "#7d8aa6", "#e5636b", "#e5a04f", "#e6c35c", "#5fc28a", "#5fb9d6", "#5f8fe6", "#a68ad6", "#e6c35c"),
    "music": ("Music", True, "#1a0f1f", "#28172f", "#fbeefe", "#a084aa", "#ff5c8a", "#ffa05c", "#ffd27a", "#7ae0b0", "#7ad4ff", "#8a8cff", "#e05cff", "#ff5c8a"),
}

# ---- Omarchy's own themes, same colours (Omarchy is MIT, (c) David Heinemeier Hansson) ----
_OMARCHY = json.load(open(Path(__file__).resolve().parent / "omarchy-palettes.json"))
_NAMES = {"rose-pine": "Rosé Pine", "retro-82": "Retro 82", "osaka-jade": "Osaka Jade", "jade-horse": "Jade Horse"}
_PLACES_AND_FIELDS = {k: v for k, v in PALETTES.items() if k in (
    "deccan", "backwaters", "himalaya", "coast", "diya", "metro", "gulabi", "dunes",
    "developer", "cyber", "student", "designer", "gamer", "medical", "commerce", "music")}
_udaya = PALETTES["udaya"]
PALETTES = {"udaya": _udaya}
for _tid in sorted(_OMARCHY, key=lambda k: (k != "tokyo-night", k)):
    _c = _OMARCHY[_tid]
    PALETTES[_tid] = (_NAMES.get(_tid, _tid.replace("-", " ").title()), _c.get("mode", "dark") == "dark",
                      _c["background"], _c.get("lighter_background", _c["background"]), _c["foreground"],
                      _c.get("dark_foreground", _c.get("muted")), _c["red"], _c.get("orange", _c["yellow"]), _c["yellow"],
                      _c["green"], _c["cyan"], _c["blue"], _c["magenta"], _c["accent"])
PALETTES.update(_PLACES_AND_FIELDS)

# ---- nine more, Udaya's own (December 2026): nature and things from home ----
# bg, surface, text, muted, red, orange, yellow, green, cyan, blue, magenta, accent
NEW_THEMES = {
    "peacock": ("Peacock", True, "#071a1f", "#0e2a31", "#dff6f3", "#6f9a9c", "#ef6f7a", "#f2a15e", "#e8c96a", "#3fd1a0", "#29c5d6", "#2f7be8", "#8f6be8", "#14b3c9"),
    "marigold": ("Marigold", True, "#1e0d0d", "#2d1515", "#fbe7d2", "#a3806e", "#e0473e", "#ff8f1f", "#ffc22e", "#8fbf5a", "#6fbfb6", "#6f8ed6", "#d06a9a", "#ffa51f"),
    "monsoon": ("Monsoon", True, "#111a1f", "#1a262d", "#dbe7ec", "#6f858f", "#d9737d", "#d9a06b", "#d6c88a", "#7fc49d", "#63c1cc", "#5aa9e6", "#a68ad0", "#5aa9e6"),
    "lotus": ("Lotus", False, "#fbf3f6", "#f1e3ea", "#3a2233", "#9b8090", "#d43f5e", "#e07a3f", "#c99a1e", "#3f9a6a", "#2a95a8", "#4a6fd1", "#b04aa0", "#d4589a"),
    "sandalwood": ("Sandalwood", False, "#f8f0e3", "#eee2cf", "#3b2a1c", "#9a8468", "#c0453a", "#c8742a", "#b58a1a", "#5f8a3a", "#3a8a86", "#3f6aa8", "#9a4f7a", "#b8742a"),
    "neelam": ("Neelam", True, "#0b1030", "#141a45", "#e6ebff", "#7c85b8", "#ff6b8b", "#ffa36b", "#ffd86b", "#6be0a8", "#6bd3ff", "#4d7cff", "#b48bff", "#5b8cff"),
    "chai": ("Chai", True, "#1c1511", "#2a201a", "#f2e4d4", "#a08a76", "#d96b5a", "#e0954f", "#e6c27a", "#a6b77a", "#8ab8ad", "#8aa3c4", "#c08aa0", "#d9a067"),
    "nebula": ("Nebula", True, "#0f0a1f", "#1b1233", "#f1e9ff", "#8c7cb0", "#ff5c8d", "#ff9a5c", "#ffd36b", "#5cf2b5", "#5cd9ff", "#6f7dff", "#e45cff", "#b46bff"),
    "glacier": ("Glacier", False, "#f2f7fb", "#e2ecf3", "#14242e", "#7d93a3", "#d64b5a", "#e0843f", "#c9a227", "#2e9a72", "#1a9cc0", "#2f6fd6", "#8a5fc9", "#1a9cc0"),
}
PALETTES.update(NEW_THEMES)
OMARCHY_THEMES = set(_OMARCHY)

# Field themes: the look plus the apps that field needs (dock, launcher "For you")
# app: (desktop id, name, tile colour)
FIELDS = {
    "developer": ("💻", "JetBrains Mono", "developer", [("foot", "Terminal", "#3a3155"), ("com.visualstudio.code", "VS Code", "#2f7fd0"), ("firefox-esr", "Firefox", "#e0573f"), ("org.udaya.text", "Kate", "#4a68ab"), ("org.udaya.files", "Files", "#6b5bd6"), ("systemsettings", "Settings", "#7a7090")]),
    "cyber": ("🛡️", "JetBrains Mono", "cyber", [("foot", "Terminal", "#1f3a1f"), ("org.wireshark.Wireshark", "Wireshark", "#1f6fb2"), ("org.udaya.monitor", "System Monitor", "#2c7a5a"), ("firefox-esr", "Firefox", "#e0573f"), ("org.udaya.text", "Kate", "#4a68ab"), ("org.udaya.files", "Files", "#6b5bd6")]),
    "student": ("📚", "", "student", [("org.udaya.reader", "Okular", "#b8463c"), ("libreoffice-writer", "Writer", "#2f7fd0"), ("org.geogebra.GeoGebra", "GeoGebra", "#6b5bd6"), ("net.ankiweb.Anki", "Anki", "#3a6fb2"), ("firefox-esr", "Firefox", "#e0573f"), ("org.udaya.calculator", "Calculator", "#4a3f6b")]),
    "designer": ("🎨", "", "creator", [("org.gimp.GIMP", "Krita", "#c2457a"), ("org.gimp.GIMP", "GIMP", "#6b5b4b"), ("org.inkscape.Inkscape", "Inkscape", "#2b2b2b"), ("org.udaya.photos", "Gwenview", "#5fa8d3"), ("firefox-esr", "Firefox", "#e0573f"), ("org.udaya.files", "Files", "#6b5bd6")]),
    "gamer": ("🎮", "", "gaming", [("com.valvesoftware.Steam", "Steam", "#24476b"), ("net.lutris.Lutris", "Lutris", "#f08a24"), ("com.heroicgameslauncher.hgl", "Heroic", "#3d3d5c"), ("com.discordapp.Discord", "Discord", "#5865f2"), ("com.obsproject.Studio", "OBS Studio", "#302e31"), ("firefox-esr", "Firefox", "#e0573f")]),
    "medical": ("🩺", "", "office", [("org.udaya.reader", "Okular", "#b8463c"), ("libreoffice-writer", "Writer", "#2f7fd0"), ("firefox-esr", "Firefox", "#e0573f"), ("org.mozilla.Thunderbird", "Thunderbird", "#3367d6"), ("org.udaya.calculator", "Calculator", "#4a3f6b"), ("org.udaya.files", "Files", "#6b5bd6")]),
    "commerce": ("📈", "", "commerce", [("libreoffice-calc", "Calc", "#1f9a60"), ("libreoffice-writer", "Writer", "#2f7fd0"), ("org.gnucash.GnuCash", "GnuCash", "#4a8c3a"), ("org.mozilla.Thunderbird", "Thunderbird", "#3367d6"), ("org.udaya.calculator", "Calculator", "#4a3f6b"), ("firefox-esr", "Firefox", "#e0573f")]),
    "music": ("🎵", "", "music", [("org.audacityteam.Audacity", "Audacity", "#2f4f9f"), ("io.lmms.LMMS", "LMMS", "#2a8f6a"), ("vlc", "VLC", "#f08a24"), ("vlc", "Music", "#d94f7a"), ("firefox-esr", "Firefox", "#e0573f"), ("org.udaya.files", "Files", "#6b5bd6")]),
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
    "jade": (("cyan", "green", "yellow"), ("cyan", "green"), ("green", "orange", "yellow"), "green"),
    "espresso": (("muted", "orange", "yellow"), ("blue", "cyan"), ("red", "orange", "yellow"), "orange"),
    "synthwave": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "yellow"), "magenta"),
    "void": (("muted", "muted", "orange"), ("blue", "muted"), ("muted", "red", "orange"), "muted"),
    "aurora": (("blue", "green", "cyan"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "flexoki-light": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "orange"),
    "snow": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "monsoon": (("muted", "cyan", "yellow"), ("muted", "cyan"), ("muted", "orange", "yellow"), "green"),
    "holi": (("magenta", "orange", "yellow"), ("blue", "cyan"), ("magenta", "red", "yellow"), "magenta"),
    "diya": (("muted", "orange", "yellow"), ("blue", "cyan"), ("red", "orange", "yellow"), "orange"),
    "deccan": (("muted", "orange", "yellow"), ("blue", "cyan"), ("red", "orange", "yellow"), "orange"),
    "backwaters": (("cyan", "green", "yellow"), ("cyan", "green"), ("magenta", "orange", "yellow"), "green"),
    "himalaya": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "coast": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "yellow"), "magenta"),
    "diya": (("muted", "orange", "yellow"), ("blue", "cyan"), ("red", "orange", "yellow"), "orange"),
    "metro": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "gulabi": (("magenta", "orange", "yellow"), ("blue", "cyan"), ("magenta", "red", "orange"), "magenta"),
    "dunes": (("muted", "orange", "yellow"), ("blue", "cyan"), ("red", "orange", "yellow"), "orange"),
    "developer": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"),
    "cyber": (("muted", "green", "cyan"), ("muted", "green"), ("muted", "green", "yellow"), "green"),
    "student": (("blue", "magenta", "yellow"), ("blue", "cyan"), ("magenta", "orange", "yellow"), "blue"),
    "designer": (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "yellow"), "magenta"),
    "gamer": (("blue", "magenta", "red"), ("blue", "cyan"), ("magenta", "red", "orange"), "magenta"),
    "medical": (("blue", "cyan", "yellow"), ("blue", "cyan"), ("magenta", "orange", "yellow"), "cyan"),
    "commerce": (("blue", "magenta", "yellow"), ("blue", "cyan"), ("magenta", "orange", "yellow"), "blue"),
    "music": (("blue", "magenta", "red"), ("blue", "cyan"), ("magenta", "red", "orange"), "magenta"),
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
    (dA, dB, dC), (yA, yB), (sA, sB, sC), hill = MOODS.get(tid, (("blue", "magenta", "orange"), ("blue", "cyan"), ("magenta", "red", "orange"), "blue"))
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
        "group": "field" if tid in FIELDS else ("place" if tid in PLACES else ("omarchy" if tid in OMARCHY_THEMES else "udaya")),
        "wallpapers": "/usr/share/udaya/wallpapers/" + tid,
        "field": None if tid not in FIELDS else {
            "emoji": FIELDS[tid][0], "terminalFont": FIELDS[tid][1], "pack": FIELDS[tid][2],
            "apps": [{"id": a, "name": n, "color": c} for a, n, c in FIELDS[tid][3]],
        },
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
    for d in (SHELL_THEMES, KONSOLE_DIR):
        d.mkdir(parents=True, exist_ok=True)
    index = []
    for tid, p in PALETTES.items():
        t = shell_theme(tid, p)
        (SHELL_THEMES / f"{tid}.json").write_text(json.dumps(t, indent=1))
        (KONSOLE_DIR / f"Udaya-{tid}.colorscheme").write_text(konsole(tid, p))
        index.append({"id": tid, "name": t["name"], "dark": t["dark"], "accent": t["accent"], "bg": t["bg"], "group": t["group"],
                      "emoji": t["field"]["emoji"] if t["field"] else ""})
    (SHELL_THEMES / "index.json").write_text(json.dumps(index, indent=1))
    print("themes:", ", ".join(PALETTES))
