"""Shared bits of Udaya's own apps (Settings, Welcome): words in the user's
language and a style sheet made from the current theme, light or dark."""
import json
import re
import os
from pathlib import Path

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
UDAYA = CONFIG / "udaya"
THEMES = Path("/usr/share/udaya-shell/themes")
_HERE = Path(__file__).resolve()
_REPO = _HERE.parents[7] if len(_HERE.parents) > 7 else None   # running from the repo


def _first(*paths):
    for p in paths:
        if p and p.exists():
            return p
    return None


# ---------------------------------------------------------------- words
def load_strings():
    f = _first(Path("/usr/share/udaya/i18n.json"), _REPO / "i18n/strings.json" if _REPO else None)
    if f:
        return json.loads(f.read_text())
    return {"langs": [{"id": "en", "native": "English", "hello": "Hello"}], "strings": {}}


I18N = load_strings()
LANGS = [(l["id"], l["native"], l["hello"]) for l in I18N["langs"]]
CODES = [c for c, _, _ in LANGS]
LANG_ENV = {c: ("en_IN:en" if c == "en" else f"{c}:en_IN:en") for c in CODES}


_LANG = [None, 0.0]       # (code, when it was read): asked hundreds of times while a window opens


def language():
    import time
    now = time.monotonic()
    if _LANG[0] and now - _LANG[1] < 2:
        return _LANG[0]
    try:
        first = (UDAYA / "language").read_text().strip().split(":")[0].split("_")[0]
        code = first if first in CODES else "en"
    except OSError:
        code = "en"
    _LANG[0], _LANG[1] = code, now
    return code


def tr(key, code=None):
    row = I18N["strings"].get(key, {})
    return row.get(code or language()) or row.get("en") or key


# ---------------------------------------------------------------- theme
DEFAULT = {"id": "udaya", "name": "Udaya", "dark": True, "accent": "#ff8a4c", "bg": "#1c1730",
           "surface": "#2a2342", "text": "#ece6f7", "muted": "#8f86a8"}


def theme_dir():
    return _first(THEMES, _REPO / "shell/themes" if _REPO else None) or THEMES


def current_theme_id():
    try:
        return (UDAYA / "theme").read_text().strip() or "udaya"
    except OSError:
        return "udaya"


def load_theme(tid=None):
    """A theme. Without an id: the one in use, in the light or dark look picked with the Dark
    switch (Control Center, Settings), which keeps the theme's accent and wallpaper."""
    try:
        t = {**DEFAULT, **json.loads((theme_dir() / f"{tid or current_theme_id()}.json").read_text())}
    except (OSError, ValueError):
        t = dict(DEFAULT)
    return t if tid else with_mode(t)


def mode():
    """"light", "dark", or "" for the theme's own look (~/.config/udaya/mode)."""
    m = _flag("mode")
    return m if m in ("light", "dark") else ""


def with_mode(t, m=None):
    """The same theme in the other look: backgrounds and text change, the accent, sun and
    wallpaper stay. Kept in step with shell/mode.js (the desktop's copy)."""
    m = mode() if m is None else m
    dark = bool(t.get("dark", True))
    if not m or (m == "dark") == dark:
        return t
    acc = t.get("accent", "#ff8a4c")
    if m == "light":
        bg, surface = mix("#fbf9f6", acc, 0.05), mix("#ffffff", acc, 0.08)
        text, muted = mix("#1d1a24", acc, 0.12), mix("#6d6779", acc, 0.18)
        # a pale accent (yellow, mint) is hard to read on white: a little deeper
        if luminance(acc) > 0.72:
            acc = mix(acc, "#000000", 0.25)
    else:
        bg, surface = mix("#15131b", acc, 0.06), mix("#211e29", acc, 0.08)
        text, muted = mix("#eeeaf3", acc, 0.06), mix("#8e879c", acc, 0.12)
    dock = dict(t.get("dock") or {})
    dock.update(pill=surface, text=text, launcherTile=bg, border=acc)
    return {**t, "dark": m == "dark", "accent": acc, "bg": bg, "surface": surface, "text": text,
            "muted": muted, "dock": dock, "flipped": True}


def all_themes():
    try:
        return json.loads((theme_dir() / "index.json").read_text())
    except (OSError, ValueError):
        return [DEFAULT]


def _rgb(h):
    h = h.lstrip("#")[:6]
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    """a blended toward b by t (0..1), as #rrggbb."""
    ra, rb = _rgb(a), _rgb(b)
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(ra, rb))


def luminance(h):
    r, g, b = _rgb(h)
    return (0.299 * r + 0.587 * g + 0.114 * b) / 255


_PAL = {"at": 0.0, "key": None, "val": None}


def palette(theme=None):
    """The colours of the current theme. Read from disk at most every half second: widgets
    ask for it on every paint, and reading three files per paint made apps lag (and flicker
    while switching themes)."""
    if theme is not None:
        return _palette(theme)
    import time as _t
    now = _t.monotonic()
    if _PAL["val"] is not None and now - _PAL["at"] < 0.5:
        return dict(_PAL["val"])
    try:
        tid = current_theme_id()
        st = (theme_dir() / f"{tid}.json").stat().st_mtime
    except OSError:
        tid, st = "", 0
    key = (tid, st, _flag("contrast"), mode())
    if key != _PAL["key"] or _PAL["val"] is None:
        _PAL["val"] = _palette(None)
        _PAL["key"] = key
    _PAL["at"] = now
    return dict(_PAL["val"])


def _palette(theme=None):
    t = theme or load_theme()
    dark = bool(t.get("dark", True))
    bg, text, acc = t["bg"], t["text"], t["accent"]
    surface = t.get("surface") or mix(bg, text, 0.08)
    return {
        "dark": dark, "bg": bg, "text": text, "accent": acc,
        "side": mix(bg, "#000000" if dark else text, 0.18 if dark else 0.05),
        "card": mix(bg, text, 0.06 if dark else 0.035),
        "cardOn": mix(bg, acc, 0.14),
        "line": mix(bg, text, 0.14),
        "button": mix(bg, text, 0.1),
        "hover": mix(bg, text, 0.16),
        "sub": mix(text, bg, 0.25),
        "note": mix(text, bg, 0.38),
        "faint": mix(text, bg, 0.55),
        "onAccent": "#16121f" if luminance(acc) > 0.6 else "#ffffff",
        "accentHover": mix(acc, "#ffffff" if dark else "#000000", 0.15),
        "surface": surface,
    } if not high_contrast() else {
        # Settings > Accessibility > Stronger contrast: plain black and white, clear lines
        "dark": dark, "bg": "#000000" if dark else "#ffffff", "text": "#ffffff" if dark else "#000000", "accent": acc,
        "side": "#000000" if dark else "#ffffff", "card": "#121212" if dark else "#f4f4f4", "cardOn": mix(bg, acc, 0.3),
        "line": "#bdbdbd" if dark else "#3a3a3a", "button": "#1e1e1e" if dark else "#e8e8e8",
        "hover": "#333333" if dark else "#d6d6d6", "sub": "#f0f0f0" if dark else "#111111",
        "note": "#dcdcdc" if dark else "#222222", "faint": "#a0a0a0" if dark else "#555555",
        "onAccent": "#16121f" if luminance(acc) > 0.6 else "#ffffff",
        "accentHover": mix(acc, "#ffffff" if dark else "#000000", 0.15), "surface": "#121212" if dark else "#f4f4f4",
    }


def _flag(name, default=""):
    try:
        return (UDAYA / name).read_text().strip()
    except OSError:
        return default


def high_contrast():
    return _flag("contrast") == "1"


def text_scale():
    """Settings > Accessibility > Text size (1.0, 1.15 or 1.3)."""
    try:
        return min(1.6, max(0.8, float(_flag("textscale", "1.0") or 1.0)))
    except ValueError:
        return 1.0


def scale_fonts(css):
    k = text_scale()
    if k == 1.0:
        return css
    return re.sub(r"font-size:\s*(\d+)px", lambda m: f"font-size: {round(int(m.group(1)) * k)}px", css)


def qss(p=None):
    return scale_fonts(_qss(p) + popup_qss(p))


def popup_qss(p=None):
    """Drop-down lists and menus: a solid panel, like a Mac's. (The glass look makes list
    views see-through, and a combo box's list is a list view: it showed the page through it.)"""
    p = p or palette()
    solid = mix(p["bg"], p["text"], 0.09 if p["dark"] else 0.02)
    return f"""
QComboBox QAbstractItemView, QComboBox QListView {{ background: {solid}; color: {p['text']};
    border: 1px solid {p['line']}; border-radius: 12px; padding: 6px; outline: 0;
    selection-background-color: {mix(solid, p['accent'], 0.35)}; selection-color: {p['text']}; }}
QComboBox QAbstractItemView::item, QComboBox QListView::item {{ min-height: 30px; padding: 4px 10px;
    border-radius: 8px; background: transparent; color: {p['text']}; }}
QComboBox QAbstractItemView::item:hover, QComboBox QListView::item:hover {{ background: {mix(solid, p['text'], 0.1)}; }}
QComboBox QAbstractItemView::item:selected, QComboBox QListView::item:selected {{ background: {mix(solid, p['accent'], 0.35)}; }}
QComboBox QFrame {{ background: {solid}; border: none; }}
QMenu {{ background: {solid}; }}
"""


def _qss(p=None):
    p = p or palette()
    return f"""
QWidget {{ background: {p['bg']}; color: {p['text']}; font-family: "Inter", "Noto Sans Telugu", "Noto Sans Devanagari", "Noto Sans Tamil", "Noto Sans Kannada", "Noto Sans Malayalam", "Noto Sans Bengali", sans-serif; font-size: 15px; }}
#sidebar {{ background: {p['side']}; }}
#stepLabel {{ color: {p['note']}; font-size: 15px; padding: 8px 14px; border-radius: 10px; background: transparent; }}
#stepLabel[current="true"] {{ color: {p['onAccent']}; background: {p['accent']}; font-weight: 600; }}
#stepLabel[doneStep="true"] {{ color: {p['text']}; }}
QPushButton#nav {{ text-align: left; padding: 5px 10px; border-radius: 9px; background: transparent; border: none; color: {p['text']}; font-size: 14px; }}
QPushButton#account {{ text-align: left; background: {p['card']}; border: 1px solid {p['line']}; border-radius: 12px; padding: 0; }}
QPushButton#account:hover {{ background: {p['hover']}; }}
QPushButton#nav:hover {{ background: {p['hover']}; color: {p['text']}; }}
QPushButton#nav:checked {{ background: rgba(255,181,71,0.18); color: {p['text']}; font-weight: 600; }}
#title {{ font-size: 30px; font-weight: 700; background: transparent; }}
#h2 {{ font-size: 18px; font-weight: 600; background: transparent; }}
#sub {{ color: {p['sub']}; font-size: 15px; background: transparent; }}
#note {{ color: {p['note']}; font-size: 13px; background: transparent; }}
QPushButton {{ background: {p['button']}; border: 1px solid {p['line']}; border-radius: 10px; padding: 9px 20px; color: {p['text']}; }}
QPushButton:hover {{ background: {p['hover']}; }}
QPushButton:disabled {{ color: {p['faint']}; }}
QPushButton#primary {{ background: {p['accent']}; color: {p['onAccent']}; border: none; font-weight: 600; }}
QPushButton#primary:hover {{ background: {p['accentHover']}; }}
QPushButton#switch {{ padding: 7px 16px; border-radius: 16px; background: {p['hover']}; color: {p['sub']}; font-weight: 600; border: none; }}
QPushButton#switch:checked {{ background: {p['accent']}; color: {p['onAccent']}; }}
QPushButton#choice {{ text-align: left; padding: 16px 18px; border-radius: 14px; background: {p['card']}; }}
QPushButton#choice:checked {{ border: 2px solid {p['accent']}; background: {p['cardOn']}; }}
QFrame#card {{ background: {p['card']}; border: 1px solid {p['line']}; border-radius: 12px; }}
QFrame#card[checked="true"] {{ border: 2px solid {p['accent']}; background: {p['cardOn']}; }}
QFrame#card QLabel, QFrame#card QCheckBox {{ background: transparent; }}
QFrame#group {{ background: {p['card']}; border: 1px solid {p['line']}; border-radius: 12px; }}
QFrame#groupRow {{ background: transparent; border: none; border-radius: 0; }}
QFrame#groupRow[first="false"] {{ border-top: 1px solid {p['line']}; }}
QFrame#group QLabel, QFrame#group QCheckBox {{ background: transparent; }}
QLabel#cardTitle {{ font-size: 15px; font-weight: 500; }}
QLabel#cardSub {{ color: {p['note']}; font-size: 13px; }}
QLabel#pill {{ background: {mix(p['bg'], '#5fd39a', 0.2)}; color: {'#5fd39a' if p['dark'] else '#1d7a4c'}; border-radius: 9px; padding: 3px 12px; font-size: 13px; font-weight: 600; }}
QCheckBox {{ background: transparent; color: {p['sub']}; spacing: 10px; }}
QCheckBox::indicator {{ width: 18px; height: 18px; border-radius: 5px; border: 1px solid {p['line']}; background: {p['card']}; }}
QCheckBox::indicator:checked {{ background: {p['accent']}; border: 1px solid {p['accent']}; }}
QProgressBar {{ background: {p['button']}; border: none; border-radius: 4px; height: 8px; }}
QProgressBar::chunk {{ background: {p['accent']}; border-radius: 4px; }}
QListWidget {{ background: {p['card']}; border: 1px solid {p['line']}; border-radius: 12px; padding: 6px; }}
QListWidget::item {{ padding: 10px; border-radius: 8px; }}
QListWidget::item:selected {{ background: {p['cardOn']}; color: {p['text']}; }}
QListWidget::item:hover {{ background: {p['hover']}; }}
QLineEdit, QComboBox {{ background: {p['card']}; border: 1px solid {p['line']}; border-radius: 10px; padding: 8px 12px; }}
QLineEdit:focus, QComboBox:focus {{ border: 1px solid {p['accent']}; }}
QComboBox QAbstractItemView {{ background: {p['card']}; selection-background-color: {p['cardOn']}; }}
QSlider::groove:horizontal {{ height: 6px; border-radius: 3px; background: {p['button']}; }}
QSlider::sub-page:horizontal {{ border-radius: 3px; background: {p['accent']}; }}
QSlider::handle:horizontal {{ width: 18px; height: 18px; margin: -7px 0; border-radius: 9px; background: {p['accent']}; }}
QScrollArea {{ border: none; }}
QScrollBar:vertical {{ background: transparent; width: 10px; }}
QScrollBar::handle:vertical {{ background: {p['line']}; border-radius: 5px; min-height: 30px; }}
QScrollBar::add-line, QScrollBar::sub-line {{ height: 0; }}
QToolTip {{ background: {p['card']}; color: {p['text']}; border: 1px solid {p['line']}; }}
"""


def watch_theme(app, on_change=None):
    """Restyle the app when the theme file changes (udaya-theme set ...)."""
    from PyQt6 import QtCore
    UDAYA.mkdir(parents=True, exist_ok=True)
    f = UDAYA / "theme"
    if not f.exists():
        f.write_text("udaya\n")
    w = QtCore.QFileSystemWatcher([str(f), str(UDAYA)], app)
    if (UDAYA / "mode").exists():
        w.addPath(str(UDAYA / "mode"))

    def changed(*_):
        app.setStyleSheet(qss())
        for g in (f, UDAYA / "mode"):
            if str(g) not in w.files() and g.exists():
                w.addPath(str(g))
        if on_change:
            on_change()
    w.fileChanged.connect(changed)
    w.directoryChanged.connect(changed)
    app._udaya_theme_watch = w
    return w
