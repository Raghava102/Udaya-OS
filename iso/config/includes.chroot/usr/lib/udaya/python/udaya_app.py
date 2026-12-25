"""The Udaya app kit: one look and feel for all of Udaya's own apps
(Files, Store, Text, Photos, Reader, Archive, Calculator).

Like Deepin's DTK: every app has the same frame
  - a sidebar with the app's icon and name on top, then its places or sections
  - a header bar: back/forward, a title or path, search, the app's buttons, a ☰ menu
  - the ☰ menu always ends with "Keyboard shortcuts", "About" and "Quit"
  - toasts at the bottom, the current Udaya theme (light or dark), words in the user's language
and it fits any screen size.
"""
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import udaya_ui as U  # noqa: E402

from PyQt6 import QtCore, QtGui, QtWidgets  # noqa: E402
from PyQt6.QtCore import Qt  # noqa: E402

tr = U.tr


# ------------------------------------------------------------------ words
def t(key, en):
    """A word in the user's language, falling back to English when the key is new."""
    v = U.tr(key)
    return en if v == key else v


# ------------------------------------------------------------------ line icons
_ICONS = None


def _icon_paths():
    global _ICONS
    if _ICONS is None:
        _ICONS = {}
        for f in (Path("/usr/share/udaya-shell/icons.js"),
                  (U._REPO / "shell/icons.js") if U._REPO else None):
            if f and f.exists():
                _ICONS = dict(re.findall(r'^\s*(\w+):\s*"([^"]+)"', f.read_text(), re.M))
                break
        _ICONS.update(EXTRA_ICONS)
    return _ICONS


# icons the apps need beyond the shell's set (24x24 line paths)
EXTRA_ICONS = {
    "clock": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2",
    "camera": "M3 8h3l2-3h8l2 3h3v11H3zM12 17a4 4 0 1 0 0-8 4 4 0 0 0 0 8z",
    "shield": "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z",
    "back": "M15 18l-6-6 6-6",
    "forward": "M9 18l6-6-6-6",
    "up": "M12 19V5M5 12l7-7 7 7",
    "menu": "M4 7h16M4 12h16M4 17h16",
    "grid2": "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z",
    "list": "M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01",
    "home": "M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z",
    "desktop": "M3 4h18v12H3zM8 20h8M12 16v4",
    "doc": "M6 3h8l4 4v14H6zM14 3v4h4M9 12h6M9 16h6",
    "download": "M12 4v11M7 10l5 5 5-5M5 20h14",
    "music": "M9 18V6l11-2v12M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0zM20 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0z",
    "video": "M3 6h13v12H3zM16 10l5-3v10l-5-3",
    "trash2": "M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13",
    "drive": "M3 13h18v6H3zM5 13l3-8h8l3 8M7 16h.01",
    "usb": "M9 3h6v6H9zM7 9h10v8a5 5 0 0 1-10 0z",
    "copy2": "M8 8h12v12H8zM4 16V4h12",
    "cut": "M6 6a2.5 2.5 0 1 0 0 .01M6 18a2.5 2.5 0 1 0 0 .01M8 7l12 10M8 17L20 7",
    "paste": "M8 4h8v3H8zM6 5H4v16h16V5h-2",
    "rename": "M4 20h4L19 9l-4-4L4 16zM14 6l4 4",
    "newfolder": "M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM12 10v6M9 13h6",
    "info": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 11v6M12 7.5h.01",
    "terminal": "M4 5h16v14H4zM7 9l3 3-3 3M12 15h5",
    "eye": "M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z",
    "keyboard": "M3 6h18v12H3zM7 10h.01M11 10h.01M15 10h.01M7 14h10",
    "quit": "M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10",
    "store": "M5 8h14l-1 12H6zM9 8V6a3 3 0 0 1 6 0v2",
    "refresh": "M20 11A8 8 0 1 0 18 17M20 5v6h-6",
    "check": "M5 12l5 5 9-10",
    "star": "M12 3l2.8 5.8 6.2.9-4.5 4.4 1 6.2L12 17.4 6.5 20.3l1-6.2L3 9.7l6.2-.9z",
    "zoomin": "M10 4a6 6 0 1 0 0 12 6 6 0 0 0 0-12zM20 20l-5.6-5.6M10 7v6M7 10h6",
    "zoomout": "M10 4a6 6 0 1 0 0 12 6 6 0 0 0 0-12zM20 20l-5.6-5.6M7 10h6",
    "rotate": "M4 12a8 8 0 1 0 3-6.2M4 4v5h5",
    "fit": "M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5",
    "save": "M5 4h11l3 3v13H5zM8 4v5h7V4M8 20v-6h8v6",
    "open": "M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v1H7l-4 9z",
    "newdoc": "M6 3h8l4 4v14H6zM14 3v4h4M12 11v6M9 14h6",
    "undo": "M9 14L4 9l5-5M4 9h11a5 5 0 0 1 0 10h-3",
    "redo": "M15 14l5-5-5-5M20 9H9a5 5 0 0 0 0 10h3",
    "find": "M10 4a6 6 0 1 0 0 12 6 6 0 0 0 0-12zM20 20l-5.6-5.6",
    "archive": "M3 4h18v4H3zM5 8v12h14V8M10 12h4",
    "extract": "M3 4h18v4H3zM5 8v12h14V8M12 11v6M9 14l3 3 3-3",
    "calc": "M6 3h12v18H6zM9 7h6M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01",
    "photo": "M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4M15 9h.01",
    "book": "M3 5.5c3-1.6 6-1.6 9 0v14c-3-1.6-6-1.6-9 0zM21 5.5c-3-1.6-6-1.6-9 0v14c3-1.6 6-1.6 9 0z",
    "prev": "M15 18l-6-6 6-6",
    "next": "M9 18l6-6-6-6",
    "sort": "M7 4v16M4 17l3 3 3-3M14 6h6M14 12h4M14 18h2",
    "chip": "M8 8h8v8H8zM5 5h14v14H5zM9 2v3M15 2v3M9 19v3M15 19v3M2 9h3M2 15h3M19 9h3M19 15h3",
    "globe": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3a14 14 0 0 1 0 18M12 3a14 14 0 0 0 0 18",
    "game": "M6 9h12a4 4 0 0 1 0 8c-2 0-3-2-6-2s-4 2-6 2a4 4 0 0 1 0-8zM8 12v2M7 13h2M16 12h.01M18 14h.01",
    "display2": "M3 4h18v12H3zM8 20h8M12 16v4",
    "storage": "M4 6c0-1.7 3.6-3 8-3s8 1.3 8 3-3.6 3-8 3-8-1.3-8-3zM4 6v12c0 1.7 3.6 3 8 3s8-1.3 8-3V6M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3",
    "dock": "M9 5h11a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM3 7v4M3 13v4",
    "lockscreen": "M6 2h12v20H6zM10 18h4M12 8a2 2 0 0 0-2 2v1h4v-1a2 2 0 0 0-2-2zM9.5 11h5v3.5h-5z",
    "saver": "M3 5h18v12H3zM8 21h8M7 13l3-3 2 2 4-4",
    "lang": "M4 5h9M8.5 3v2M6 5c0 4 3 7 6 8M11 5c-1 4-4 7-7 8M13 21l4-9 4 9M14.5 18h5",
    "a11y": "M12 3.5a1.5 1.5 0 1 0 0 .01M5 8l7 1.5L19 8M12 9.5V14M9 21l3-7 3 7",
    "users": "M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21c0-4 3-6 7-6s7 2 7 6M17 3.5a4 4 0 0 1 0 7.5M19 15c2 .8 3 2.6 3 6",
    "apps": "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z",
    "privacy": "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6zM9.5 12.5l2 2 3.5-4",
    "shield": "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z",
    "winapp": "M3 5.5l7.5-1v7H3zM12 4.3l9-1.3v8.5h-9zM3 13h7.5v7l-7.5-1zM12 13h9v8l-9-1.3z",
    "android": "M6 10h12v7a1.5 1.5 0 0 1-1.5 1.5h-9A1.5 1.5 0 0 1 6 17zM6 9a6 6 0 0 1 12 0zM8 3.5l1.5 2.5M16 3.5L14.5 6M3.5 11v5M20.5 11v5M9.5 18.5V21M14.5 18.5V21",
    "laptop": "M5 5h14v10H5zM2 18h20M9 18l.5-1h5l.5 1",
    "hidden": "M3 3l18 18M10.6 6.1A10 10 0 0 1 12 6c6 0 10 6 10 6a17 17 0 0 1-3 3.6M6.6 6.6A17 17 0 0 0 2 12s4 6 10 6a10 10 0 0 0 4.4-1",
}

_icon_cache = {}


def icon(name, color=None, size=24):
    """One of Udaya's line icons, drawn in the theme's text colour (or `color`)."""
    color = color or U.palette()["text"]
    key = (name, color, size)
    if key in _icon_cache:
        return _icon_cache[key]
    d = _icon_paths().get(name)
    ic = QtGui.QIcon()
    if d:
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" '
               f'stroke="{color}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="{d}"/></svg>')
        for px in sorted({size, size * 2, 48, 96}):        # sharp at every size it is shown at
            pm = QtGui.QPixmap()
            pm.loadFromData(svg.replace(f'width="{size}" height="{size}"', f'width="{px}" height="{px}"').encode(), "SVG")
            ic.addPixmap(pm)
    _icon_cache[key] = ic
    return ic


def tile_icon(name, bg, size=24):
    """A Pro line tile: a small rounded square in `bg` with the white line icon on it
    (the sidebars of Files and Settings use these, like the app icons)."""
    key = ("tile", name, bg, size)
    if key in _icon_cache:
        return _icon_cache[key]
    d = _icon_paths().get(name, "")
    ic = QtGui.QIcon()
    for px in (size, size * 2, 48):
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 24 24">'
               f'<defs><linearGradient id="g" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="{bg}"/>'
               f'<stop offset="1" stop-color="{bg}" stop-opacity=".72"/></linearGradient></defs>'
               f'<rect width="24" height="24" rx="6.5" fill="url(#g)"/>'
               f'<g transform="translate(5 5) scale(.583)" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" '
               f'stroke-linejoin="round"><path d="{d}"/></g></svg>')
        pm = QtGui.QPixmap()
        pm.loadFromData(svg.encode(), "SVG")
        ic.addPixmap(pm)
    _icon_cache[key] = ic
    return ic


class IconProvider(QtWidgets.QFileIconProvider):
    """File and folder icons from the icon theme (Papirus), else Udaya's own."""

    def __init__(self):
        super().__init__()
        self.db = QtCore.QMimeDatabase()

    def icon(self, what):
        if isinstance(what, QtCore.QFileInfo):
            if what.isDir():
                special = {"Desktop": "user-desktop", "Documents": "folder-documents", "Downloads": "folder-download",
                           "Pictures": "folder-pictures", "Music": "folder-music", "Videos": "folder-videos"}
                return theme_icon([special.get(what.fileName(), ""), "folder"], "folder")
            m = self.db.mimeTypeForFile(what)
            return theme_icon([m.iconName(), m.genericIconName(), "text-x-generic"], "doc")
        return super().icon(what)


def theme_icon(names, fallback="doc"):
    """An icon from the icon theme (Papirus) by name, else one of ours."""
    for n in ([names] if isinstance(names, str) else names):
        if n and QtGui.QIcon.hasThemeIcon(n):
            return QtGui.QIcon.fromTheme(n)
    return icon(fallback)


# ------------------------------------------------------------------ style
def app_qss(p=None):
    p = p or U.palette()
    sel = U.mix(p["bg"], p["accent"], 0.22)
    return U.qss(p) + U.scale_fonts(f"""
#appSide {{ background: {p['side']}; border: none; }}
#appName {{ font-size: 16px; font-weight: 700; background: transparent; }}
#sideHead {{ color: {p['note']}; font-size: 12px; font-weight: 600; background: transparent; padding: 14px 14px 4px 14px; }}
#header {{ background: {p['bg']}; border-bottom: 1px solid {p['line']}; }}
#header QLabel#headTitle {{ font-size: 16px; font-weight: 600; background: transparent; }}
QToolButton#tool {{ background: transparent; border: none; border-radius: 9px; padding: 6px; }}
QToolButton#tool:hover {{ background: {p['hover']}; }}
QToolButton#tool:checked {{ background: {p['cardOn']}; }}
QToolButton#tool:disabled {{ background: transparent; }}
QToolButton#tool::menu-indicator {{ image: none; }}
QLineEdit#search {{ border-radius: 17px; padding: 6px 14px; background: {p['card']}; }}
QListWidget#nav {{ background: transparent; border: none; padding: 4px 8px; outline: 0; }}
QListWidget#nav::item {{ padding: 8px 10px; border-radius: 9px; margin: 1px 0; color: {p['sub']}; }}
QListWidget#nav::item:hover {{ background: {p['hover']}; color: {p['text']}; }}
QListWidget#nav::item:selected {{ background: rgba(255,181,71,0.18); color: {p['text']}; font-weight: 600; }}
QListView, QTreeView, QTableView {{ background: {p['bg']}; border: none; outline: 0; selection-background-color: {sel}; selection-color: {p['text']}; }}
QListView::item, QTreeView::item {{ border-radius: 8px; padding: 4px; }}
QListView::item:hover, QTreeView::item:hover {{ background: {p['hover']}; }}
QListView::item:selected, QTreeView::item:selected {{ background: {sel}; color: {p['text']}; }}
QHeaderView::section {{ background: {p['bg']}; color: {p['note']}; border: none; border-bottom: 1px solid {p['line']}; padding: 6px 8px; font-size: 13px; }}
QMenu {{ background: {p['card']}; border: 1px solid {p['line']}; border-radius: 12px; padding: 6px; }}
QMenu::item {{ padding: 8px 28px 8px 12px; border-radius: 8px; background: transparent; }}
QMenu::item:selected {{ background: {U.mix(p['bg'], p['accent'], 0.25)}; }}
QMenu::item:disabled {{ color: {p['faint']}; }}
QMenu::separator {{ height: 1px; background: {p['line']}; margin: 5px 8px; }}
QMenu::icon {{ padding-left: 8px; }}
#toast {{ background: {U.mix(p['bg'], p['text'], 0.85)}; color: {p['bg']}; border-radius: 18px; padding: 9px 20px; font-size: 14px; }}
#pathBtn {{ background: transparent; border: none; border-radius: 8px; padding: 5px 9px; color: {p['sub']}; font-size: 14px; }}
#pathBtn:hover {{ background: {p['hover']}; color: {p['text']}; }}
#pathBtn[last="true"] {{ color: {p['text']}; font-weight: 600; }}
#statusBar {{ color: {p['note']}; font-size: 12px; background: {p['bg']}; border-top: 1px solid {p['line']}; padding: 4px 14px; }}
QPlainTextEdit, QTextEdit {{ background: {p['bg']}; border: none; selection-background-color: {sel}; selection-color: {p['text']}; }}
QTabBar::tab {{ background: transparent; padding: 7px 14px; border-radius: 9px; margin: 4px 2px; color: {p['sub']}; }}
QTabBar::tab:selected {{ background: {p['card']}; color: {p['text']}; }}
QTabBar::tab:hover {{ background: {p['hover']}; }}
QTabWidget::pane {{ border: none; }}
QDialog {{ background: {p['bg']}; }}
#empty {{ color: {p['note']}; font-size: 15px; background: transparent; }}
#bigEmpty {{ font-size: 20px; font-weight: 600; background: transparent; }}
""")


def rgba(hex_color, a):
    c = QtGui.QColor(hex_color)
    return f"rgba({c.red()}, {c.green()}, {c.blue()}, {a})"


def glass_qss(p=None):
    """The glass look ("Glass redesign"): the window is see-through and Hyprland
    blurs what is behind it; the sidebar floats inside it as its own pane;
    everything sits on the glass instead of on solid colour."""
    p = p or U.palette()
    dark = p["dark"]
    pane = "rgba(255, 255, 255, 0.07)" if dark else "rgba(255, 255, 255, 0.55)"
    well = "rgba(255, 255, 255, 0.08)" if dark else "rgba(255, 255, 255, 0.6)"
    well_hi = "rgba(255, 255, 255, 0.14)" if dark else "rgba(255, 255, 255, 0.85)"
    edge = "rgba(255, 255, 255, 0.12)" if dark else "rgba(0, 0, 0, 0.07)"
    sel = rgba(p["accent"], 0.28 if dark else 0.22)
    return U.scale_fonts(f"""
#glassRoot {{ background: {rgba(p['bg'], 0.74 if dark else 0.80)}; }}
#glassMain, #header, #statusBar, QStackedWidget, QScrollArea, #clear, QLabel {{ background: transparent; }}
#header {{ border: none; }}
#statusBar {{ border: none; padding: 6px 18px 10px 18px; }}
#appSide {{ background: transparent; }}
#sidePane {{ background: {pane}; border: 1px solid {edge}; border-radius: 18px; }}
QListWidget#nav {{ background: transparent; padding: 2px 8px; }}
QListWidget#nav::item {{ padding: 7px 10px; border-radius: 10px; }}
QListWidget#nav::item:selected {{ background: {well_hi}; color: {p['text']}; font-weight: 600; }}
QListView, QTreeView {{ background: transparent; selection-background-color: {sel}; }}
QListView::item {{ border-radius: 14px; padding: 6px; }}
QListView::item:hover, QTreeView::item:hover {{ background: {well}; }}
QListView::item:selected, QTreeView::item:selected {{ background: {sel}; }}
QHeaderView::section {{ background: transparent; border-bottom: 1px solid {edge}; }}
QScrollBar:vertical {{ background: transparent; width: 10px; margin: 4px 2px; }}
QScrollBar::handle:vertical {{ background: {well_hi}; border-radius: 3px; min-height: 30px; }}
QScrollBar::add-line, QScrollBar::sub-line, QScrollBar::add-page, QScrollBar::sub-page {{ background: transparent; height: 0; }}
QLineEdit#search {{ border-radius: 18px; padding: 7px 14px; background: {well}; border: 1px solid {edge}; }}
QLineEdit#search:focus {{ border: 1px solid {rgba(p['accent'], 0.7)}; }}
#pill {{ background: {well}; border: 1px solid {edge}; border-radius: 18px; }}
#pill QToolButton#tool {{ border-radius: 14px; padding: 5px 7px; }}
#pill QToolButton#tool:checked {{ background: {well_hi}; }}
QToolButton#tool:checked {{ background: {well_hi}; }}
QToolButton#tool:hover {{ background: {well}; }}
#card {{ background: {well}; border: 1px solid {edge}; border-radius: 18px; }}
#glassCard {{ background: {well}; border: 1px solid {edge}; border-radius: 20px; }}
#glassCard:hover {{ background: {well_hi}; }}
#aside {{ background: {pane}; border: 1px solid {edge}; border-radius: 20px; }}
#bigTitle {{ font-size: 22px; font-weight: 700; }}
#section {{ color: {p['note']}; font-size: 13px; font-weight: 600; }}
#meterBack {{ background: {well_hi}; border-radius: 3px; }}
#meterFill {{ background: {p['accent']}; border-radius: 3px; }}
QPushButton#glassBtn {{ background: {well}; border: 1px solid {edge}; border-radius: 16px; padding: 7px 14px; }}
QPushButton#glassBtn:hover {{ background: {well_hi}; }}
QPushButton#primary {{ border-radius: 16px; padding: 7px 16px; }}
""" + U.popup_qss(p))


# ------------------------------------------------------------------ widgets
def tool(icon_name, tip, slot=None, checkable=False, size=20):
    b = QtWidgets.QToolButton()
    b.setObjectName("tool")
    b.setIcon(icon(icon_name))
    b.setIconSize(QtCore.QSize(size, size))
    b.setToolTip(tip)
    b.setCheckable(checkable)
    b.setCursor(Qt.CursorShape.PointingHandCursor)
    b._icon_name = icon_name
    if slot:
        b.clicked.connect(slot)
    return b


class Toast(QtWidgets.QLabel):
    def __init__(self, parent):
        super().__init__(parent)
        self.setObjectName("toast")
        self.hide()
        self._t = QtCore.QTimer(self, singleShot=True, timeout=self.hide)

    def show_text(self, text, ms=2600):
        self.setText(text)
        self.adjustSize()
        p = self.parentWidget()
        self.move((p.width() - self.width()) // 2, p.height() - self.height() - 28)
        self.raise_()
        self.show()
        self._t.start(ms)


class SunriseLine(QtWidgets.QWidget):
    """The opening of every Udaya app: a line of amber light runs out from the middle of the
    window's top edge, then fades to a soft glow (the same as the Control Center's)."""

    def __init__(self, parent):
        super().__init__(parent)
        self.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground)
        self._p = 0.0
        self.anim = QtCore.QVariantAnimation(self, startValue=0.0, endValue=1.0, duration=900)
        self.anim.setEasingCurve(QtCore.QEasingCurve.Type.OutCubic)
        self.anim.valueChanged.connect(self._step)

    def _step(self, v):
        self._p = v
        self.update()

    def play(self):
        self.setGeometry(0, 0, self.parent().width(), 4)
        self.raise_()
        self.show()
        self.anim.start()

    def paintEvent(self, _e):
        w = self.width() * min(1.0, self._p * 1.6) * 0.86
        if w <= 1:
            return
        fade = 1.0 if self._p < 0.6 else max(0.35, 1 - (self._p - 0.6) * 1.6)
        g = QtGui.QLinearGradient((self.width() - w) / 2, 0, (self.width() + w) / 2, 0)
        c = QtGui.QColor("#ffb547")
        c0 = QtGui.QColor(c); c0.setAlpha(0)
        c.setAlphaF(fade)
        g.setColorAt(0, c0); g.setColorAt(0.5, c); g.setColorAt(1, c0)
        p = QtGui.QPainter(self)
        p.fillRect(QtCore.QRectF((self.width() - w) / 2, 0, w, 2), g)


def reduce_motion():
    """Settings › Accessibility › Reduce motion (the same switch as lite mode)."""
    try:
        return open(os.path.expanduser("~/.config/udaya/lite")).read().strip() == "1"
    except OSError:
        return False


class AppWindow(QtWidgets.QMainWindow):
    """Frame for an Udaya app. Subclasses fill self.content (a QStackedWidget),
    add sidebar entries with add_nav(), header buttons with add_tool(), and
    menu entries with add_menu()."""

    APP_ID = "org.udaya.app"
    APP_NAME = "Udaya"
    APP_ICON = "sparkle"        # one of our line icons, for the sidebar and About
    APP_ABOUT = ""
    SIDEBAR = True
    SEARCH = True
    GLASS = False               # the see-through glass look (Files, for now)
    KEYS = []                   # [(keys, what)] for the Keyboard shortcuts sheet

    def __init__(self):
        super().__init__()
        self.setWindowTitle(self.APP_NAME)
        self._fit_screen()
        root = QtWidgets.QWidget()
        lay = QtWidgets.QHBoxLayout(root)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(0)
        if self.GLASS:
            # see-through: Hyprland blurs the desktop behind the window
            self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground)
            root.setObjectName("glassRoot")
            root.setAttribute(Qt.WidgetAttribute.WA_StyledBackground)
            lay.setContentsMargins(10, 10, 0, 10)
        self.setCentralWidget(root)

        # sidebar: the app's own icon and name, then its places
        self.side = QtWidgets.QFrame()
        self.side.setObjectName("appSide")
        self.side.setFixedWidth(220)
        if self.GLASS:
            self.side.setObjectName("sidePane")      # a pane floating inside the glass
            self.side.setFixedWidth(224)
        sl = QtWidgets.QVBoxLayout(self.side)
        sl.setContentsMargins(0, 14, 0, 10)
        sl.setSpacing(0)
        brand = QtWidgets.QHBoxLayout()
        brand.setContentsMargins(18, 4, 14, 10)
        brand.setSpacing(10)
        self.brand_icon = QtWidgets.QLabel()
        self.brand_icon.setStyleSheet("background: transparent;")
        brand.addWidget(self.brand_icon)
        name = QtWidgets.QLabel(self.APP_NAME)
        name.setObjectName("appName")
        brand.addWidget(name, 1)
        sl.addLayout(brand)
        # the places scroll when the window is short (they never squeeze on top of each other)
        side_inner = QtWidgets.QWidget()
        side_inner.setObjectName("appSide")
        self.side_lay = QtWidgets.QVBoxLayout(side_inner)
        self.side_lay.setContentsMargins(0, 0, 0, 0)
        self.side_lay.setSpacing(0)
        self._side_tail = QtWidgets.QSpacerItem(0, 0, QtWidgets.QSizePolicy.Policy.Minimum, QtWidgets.QSizePolicy.Policy.Expanding)
        self.side_lay.addItem(self._side_tail)
        side_scroll = QtWidgets.QScrollArea()
        side_scroll.setObjectName("appSide")
        side_scroll.setWidgetResizable(True)
        side_scroll.setFrameShape(QtWidgets.QFrame.Shape.NoFrame)
        side_scroll.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
        side_scroll.setWidget(side_inner)
        sl.addWidget(side_scroll, 1)
        self.side_bottom = QtWidgets.QVBoxLayout()
        self.side_bottom.setContentsMargins(10, 0, 10, 0)
        sl.addLayout(self.side_bottom)
        lay.addWidget(self.side)
        self.side.setVisible(self.SIDEBAR)

        main = QtWidgets.QWidget()
        main.setObjectName("glassMain")
        self.main_lay = ml = QtWidgets.QVBoxLayout(main)
        ml.setContentsMargins(0, 0, 0, 0)
        ml.setSpacing(0)
        # header bar
        self.header = QtWidgets.QFrame()
        self.header.setObjectName("header")
        self.header.setFixedHeight(72 if self.GLASS else 54)
        hl = self.head_lay = QtWidgets.QHBoxLayout(self.header)
        hl.setContentsMargins(16, 10, 14, 8) if self.GLASS else hl.setContentsMargins(10, 8, 10, 8)
        hl.setSpacing(4)
        self.head_left = QtWidgets.QHBoxLayout()
        self.head_left.setSpacing(2)
        hl.addLayout(self.head_left)
        self.title_box = QtWidgets.QHBoxLayout()
        self.title_box.setSpacing(0)
        self.head_title = QtWidgets.QLabel("")
        self.head_title.setObjectName("headTitle")
        self.title_box.addWidget(self.head_title)
        hl.addLayout(self.title_box, 1)
        self.search = QtWidgets.QLineEdit()
        self.search.setObjectName("search")
        self.search.setPlaceholderText(t("app_search", "Search"))
        self.search.setClearButtonEnabled(True)
        self.search.setFixedWidth(240)
        self.search.setVisible(self.SEARCH)
        self.search.addAction(icon("search", U.palette()["note"]), QtWidgets.QLineEdit.ActionPosition.LeadingPosition)
        hl.addWidget(self.search)
        self.head_right = QtWidgets.QHBoxLayout()
        self.head_right.setSpacing(2)
        hl.addLayout(self.head_right)
        self.menu = QtWidgets.QMenu(self)
        self.menu_btn = tool("menu", t("app_menu", "Menu"))
        self.menu_btn.setMenu(self.menu)
        self.menu_btn.setPopupMode(QtWidgets.QToolButton.ToolButtonPopupMode.InstantPopup)
        hl.addWidget(self.menu_btn)
        ml.addWidget(self.header)
        self.content = QtWidgets.QStackedWidget()
        ml.addWidget(self.content, 1)
        self.status = QtWidgets.QLabel("")
        self.status.setObjectName("statusBar")
        self.status.setVisible(False)
        ml.addWidget(self.status)
        lay.addWidget(main, 1)

        self.toast = Toast(root)
        self._menu_tail_added = False
        self._tools = []
        self.nav_lists = []
        self.restyle()
        QtGui.QShortcut(QtGui.QKeySequence("Ctrl+F"), self, self.focus_search)
        QtGui.QShortcut(QtGui.QKeySequence("Ctrl+Q"), self, self.close)
        QtGui.QShortcut(QtGui.QKeySequence("F1"), self, self.show_keys)

    # ---- size: never bigger than the screen, comfortable on any size
    def _fit_screen(self):
        scr = QtGui.QGuiApplication.primaryScreen()
        a = scr.availableGeometry() if scr else QtCore.QRect(0, 0, 1366, 768)
        # stay between the top bar and the dock (~130 px together)
        self.resize(min(1180, int(a.width() * 0.8)), min(760, int(a.height() - 150)))
        self.setMinimumSize(min(420, int(a.width() * 0.9)), min(340, int(a.height() * 0.8)))

    # ---- building blocks for subclasses
    def add_tool(self, icon_name, tip, slot=None, left=False, checkable=False):
        b = tool(icon_name, tip, slot, checkable)
        (self.head_left if left else self.head_right).addWidget(b)
        self._tools.append(b)
        return b

    def add_nav(self, heading=None):
        """A list of places/sections in the sidebar; returns the QListWidget."""
        if heading:
            h = QtWidgets.QLabel(heading.upper())
            h.setObjectName("sideHead")
            self.side_add(h)
        lst = QtWidgets.QListWidget()
        lst.setObjectName("nav")
        lst.setIconSize(QtCore.QSize(18, 18))
        lst.setVerticalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
        lst.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
        lst.setFocusPolicy(Qt.FocusPolicy.NoFocus)
        lst.setSizeAdjustPolicy(QtWidgets.QAbstractScrollArea.SizeAdjustPolicy.AdjustToContents)
        lst.setCursor(Qt.CursorShape.PointingHandCursor)
        self.side_add(lst)
        self.nav_lists.append(lst)
        # only one item selected across all the sidebar's lists
        lst.itemPressed.connect(lambda _i, me=lst: [o.clearSelection() for o in self.nav_lists if o is not me])
        lst.itemSelectionChanged.connect(self._tint_nav)
        return lst

    def _tint_nav(self):
        p = U.palette()
        for lst in self.nav_lists:
            for i in range(lst.count()):
                it = lst.item(i)
                if getattr(it, "_icon_name", None):
                    it.setIcon(icon(it._icon_name, p["onAccent"] if it.isSelected() else p["sub"]))

    def side_add(self, w, stretch=0):
        """Put a widget in the sidebar, under what is already there."""
        self.side_lay.insertWidget(self.side_lay.count() - 1, w, stretch)
        if stretch:
            self.side_lay.removeItem(self._side_tail)

    def nav_item(self, lst, text, icon_name, data=None, tile=None):
        """A sidebar row. With `tile` (a colour) its icon is a Pro line tile that keeps its colour."""
        it = QtWidgets.QListWidgetItem(tile_icon(icon_name, tile) if tile else icon(icon_name, U.palette()["sub"]), text)
        it.setData(Qt.ItemDataRole.UserRole, data)
        it._icon_name = None if tile else icon_name
        lst.addItem(it)
        self.fit_nav(lst)
        return it

    def fit_nav(self, lst):
        """The sidebar lists are as tall as their rows (no scrolling inside them)."""
        def fit():
            h = sum(lst.visualItemRect(lst.item(i)).height() + 2 for i in range(lst.count()))
            lst.setFixedHeight(h + 10 if lst.count() else 0)
        fit()
        QtCore.QTimer.singleShot(0, fit)

    def add_menu(self, text, slot, icon_name=None, shortcut=None):
        a = self.menu.addAction(icon(icon_name) if icon_name else QtGui.QIcon(), text, slot)
        if shortcut:
            a.setShortcut(QtGui.QKeySequence(shortcut))
            self.addAction(a)
        return a

    def finish_menu(self):
        if self._menu_tail_added:
            return
        self._menu_tail_added = True
        if self.menu.actions():
            self.menu.addSeparator()
        self.menu.addAction(icon("keyboard"), t("app_keys", "Keyboard shortcuts"), self.show_keys)
        self.menu.addAction(icon("info"), t("app_about", "About") + " " + self.APP_NAME, self.show_about)
        self.menu.addAction(icon("quit"), t("app_quit", "Quit"), self.close)

    def set_title(self, text):
        self.head_title.setText(text)

    def play_open(self):
        """Sunrise line along the top, then the content fades and rises into place."""
        if reduce_motion() or os.environ.get("UDAYA_SHOT"):
            return
        self._line = SunriseLine(self.centralWidget())
        self._line.play()
        eff = QtWidgets.QGraphicsOpacityEffect(self.content)
        eff.setOpacity(0.0)
        self.content.setGraphicsEffect(eff)
        fade = QtCore.QPropertyAnimation(eff, b"opacity", self)
        fade.setDuration(380)
        fade.setStartValue(0.0)
        fade.setEndValue(1.0)
        fade.setEasingCurve(QtCore.QEasingCurve.Type.OutCubic)
        # no effect left behind once it has faded in (effects slow scrolling down)
        fade.finished.connect(lambda: self.content.setGraphicsEffect(None))
        QtCore.QTimer.singleShot(160, fade.start)
        self._fade = fade

    def show_status(self, text):
        self.status.setText(text)
        self.status.setVisible(bool(text))

    def focus_search(self):
        if self.search.isVisible():
            self.search.setFocus()
            self.search.selectAll()

    def notify(self, text):
        self.toast.show_text(text)

    # ---- theme: follows Udaya's theme, live
    def restyle(self):
        p = U.palette()
        self.brand_icon.setPixmap(icon(self.APP_ICON, p["accent"], 26).pixmap(26, 26))
        for b in self._tools + [self.menu_btn]:
            b.setIcon(icon(b._icon_name))
        self._tint_nav()
        self.on_theme()

    def on_theme(self):
        """Subclasses redraw what they draw themselves."""

    # ---- About and Keyboard shortcuts: the same in every app
    def show_about(self):
        d = QtWidgets.QDialog(self)
        d.setWindowTitle(t("app_about", "About") + " " + self.APP_NAME)
        v = QtWidgets.QVBoxLayout(d)
        v.setContentsMargins(36, 30, 36, 26)
        v.setSpacing(8)
        ic = QtWidgets.QLabel()
        ic.setPixmap(icon(self.APP_ICON, U.palette()["accent"], 64).pixmap(64, 64))
        ic.setAlignment(Qt.AlignmentFlag.AlignCenter)
        v.addWidget(ic)
        n = QtWidgets.QLabel(self.APP_NAME)
        n.setObjectName("title")
        n.setAlignment(Qt.AlignmentFlag.AlignCenter)
        v.addWidget(n)
        ver = QtWidgets.QLabel(f"Udaya OS {os_version()}")
        ver.setObjectName("note")
        ver.setAlignment(Qt.AlignmentFlag.AlignCenter)
        v.addWidget(ver)
        if self.APP_ABOUT:
            a = QtWidgets.QLabel(self.APP_ABOUT)
            a.setObjectName("sub")
            a.setWordWrap(True)
            a.setAlignment(Qt.AlignmentFlag.AlignCenter)
            a.setMinimumWidth(320)
            v.addWidget(a)
        part = QtWidgets.QLabel(t("app_part", "Made for everyone, part of Udaya OS. Free and open source."))
        part.setObjectName("note")
        part.setWordWrap(True)
        part.setAlignment(Qt.AlignmentFlag.AlignCenter)
        v.addSpacing(8)
        v.addWidget(part)
        ok = QtWidgets.QPushButton(t("app_close", "Close"))
        ok.setObjectName("primary")
        ok.clicked.connect(d.accept)
        v.addSpacing(10)
        v.addWidget(ok, 0, Qt.AlignmentFlag.AlignCenter)
        d.exec()

    def show_keys(self):
        d = QtWidgets.QDialog(self)
        d.setWindowTitle(t("app_keys", "Keyboard shortcuts"))
        g = QtWidgets.QGridLayout(d)
        g.setContentsMargins(28, 24, 28, 24)
        g.setHorizontalSpacing(24)
        g.setVerticalSpacing(10)
        rows = list(self.KEYS) + [("Ctrl+F", t("app_search", "Search")), ("F1", t("app_keys", "Keyboard shortcuts")),
                                  ("Ctrl+Q", t("app_quit", "Quit"))]
        for i, (k, what) in enumerate(rows):
            kl = QtWidgets.QLabel(k)
            kl.setObjectName("pill")
            g.addWidget(kl, i, 0, Qt.AlignmentFlag.AlignLeft)
            g.addWidget(QtWidgets.QLabel(what), i, 1)
        d.exec()


def os_version():
    try:
        for line in Path("/etc/os-release").read_text().splitlines():
            if line.startswith("VERSION="):
                return line.split("=", 1)[1].strip('"')
    except OSError:
        pass
    return ""


def ask(parent, title, label, text=""):
    """A small question with a text box; returns the text or None."""
    v, ok = QtWidgets.QInputDialog.getText(parent, title, label, QtWidgets.QLineEdit.EchoMode.Normal, text)
    return v if ok and v.strip() else None


def confirm(parent, title, text, yes, danger=False):
    m = QtWidgets.QMessageBox(parent)
    m.setWindowTitle(title)
    m.setText(text)
    b = m.addButton(yes, QtWidgets.QMessageBox.ButtonRole.AcceptRole)
    b.setObjectName("primary")
    m.addButton(t("app_cancel", "Cancel"), QtWidgets.QMessageBox.ButtonRole.RejectRole)
    m.exec()
    return m.clickedButton() is b


def run(window_cls, argv=None):
    """Start an Udaya app: theme, icons, language, then the window."""
    argv = argv if argv is not None else sys.argv
    QtWidgets.QApplication.setDesktopFileName(window_cls.APP_ID)
    app = QtWidgets.QApplication(argv)
    app.setApplicationName(window_cls.APP_NAME)
    app.setStyle("Fusion")
    if not QtGui.QIcon.themeName() or QtGui.QIcon.themeName() == "hicolor":
        QtGui.QIcon.setThemeName("Udaya" if U.palette()["dark"] else "Udaya-Light")
    glass = getattr(window_cls, "GLASS", False)
    app.setStyleSheet(app_qss() + (glass_qss() if glass else ""))
    win = window_cls(*([argv[1:]] if getattr(window_cls, "TAKES_ARGS", False) else []))
    win.finish_menu()

    def changed():
        _icon_cache.clear()
        QtGui.QIcon.setThemeName("Udaya" if U.palette()["dark"] else "Udaya-Light")
        app.setStyleSheet(app_qss() + (glass_qss() if glass else ""))
        win.restyle()
    U.watch_theme(app, changed)
    size = os.environ.get("UDAYA_SHOT_SIZE")    # CI previews: a laptop-sized window
    if size:
        w, h = map(int, size.split("x"))
        win.setMinimumSize(0, 0)
        win.resize(w, h)
    win.show()
    win.play_open()
    for lst in win.nav_lists:
        win.fit_nav(lst)
    shot = os.environ.get("UDAYA_SHOT")      # CI previews: save a picture and quit
    if shot:
        delay = int(os.environ.get("UDAYA_SHOT_DELAY", "1200"))
        QtCore.QTimer.singleShot(delay, lambda: (win.grab().save(shot), app.quit()))
    return app.exec()
