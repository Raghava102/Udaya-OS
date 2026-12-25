"""The classic-style pieces shared by Files, Settings and Clocks: dense rows, small mono
labels, a key bar at the bottom, switches, and panes. Colours come from the theme
(udaya_ui.palette), so every theme looks right."""
import math
import os
from datetime import datetime, timedelta, timezone

from PyQt6 import QtCore, QtGui, QtWidgets
from PyQt6.QtCore import Qt

import udaya_ui as U

MONO = "JetBrains Mono"
AMBER = "#ffb547"


def p():
    return U.palette()


def mono(size=11, bold=False):
    f = QtGui.QFont(MONO)
    f.setPixelSize(size)
    f.setStyleHint(QtGui.QFont.StyleHint.Monospace)
    if bold:
        f.setWeight(QtGui.QFont.Weight.DemiBold)
    return f


def label(text="", size=13, color=None, bold=False, is_mono=False):
    lab = QtWidgets.QLabel(text)
    css = f"background: transparent; color: {color or p()['text']}; font-size: {size}px;"
    if is_mono:
        css += f"font-family: '{MONO}', monospace;"
    if bold:
        css += "font-weight: 600;"
    lab.setStyleSheet(css)
    return lab


def muted(text="", size=11, is_mono=True):
    return label(text, size, p()["note"], is_mono=is_mono)


def tiles_qss():
    c = p()
    return f"""
QFrame#pane {{ background: {c['side']}; border: none; }}
QFrame#paneLine {{ background: {c['line']}; border: none; }}
QFrame#keyBar {{ background: {c['bg']}; border-top: 1px solid {c['line']}; }}
QLabel#key {{ font-family: '{MONO}'; font-size: 11px; color: {c['text']}; background: {c['side']};
             border: 1px solid {c['line']}; border-radius: 5px; padding: 1px 6px; }}
QPushButton#chip {{ font-family: '{MONO}'; font-size: 12px; padding: 5px 8px; border-radius: 7px;
                    border: 1px solid {c['line']}; background: transparent; color: {c['text']}; }}
QPushButton#chip:hover {{ background: {c['hover']}; }}
QPushButton#chip:checked, QPushButton#chipOn {{ background: {c['accent']}; color: {c['onAccent']}; border-color: {c['accent']}; font-weight: 600; }}
QPushButton#small {{ font-family: '{MONO}'; font-size: 11px; padding: 2px 8px; min-width: 14px; border-radius: 6px;
                     border: 1px solid {c['line']}; background: transparent; color: {c['text']}; }}
QPushButton#small:hover {{ background: {c['hover']}; }}
QLineEdit#ask {{ font-family: '{MONO}'; font-size: 12.5px; border: 1px solid {c['line']}; border-radius: 8px;
                 padding: 7px 10px; background: {c['side']}; color: {c['text']}; }}
QLineEdit#ask:focus {{ border-color: {c['accent']}; }}
QFrame#rowSel {{ background: {U.rgba(c['accent'], 0.16) if hasattr(U, 'rgba') else c['cardOn']}; border-left: 3px solid {c['accent']}; }}
"""


class Switch(QtWidgets.QAbstractButton):
    """A small on/off switch in the theme's accent."""

    def __init__(self, on=False, parent=None):
        super().__init__(parent)
        self.setCheckable(True)
        self.setChecked(on)
        self.setCursor(Qt.CursorShape.PointingHandCursor)
        self.setFixedSize(36, 21)

    def paintEvent(self, _e):
        c = p()
        q = QtGui.QPainter(self)
        q.setRenderHint(QtGui.QPainter.RenderHint.Antialiasing)
        q.setPen(Qt.PenStyle.NoPen)
        q.setBrush(QtGui.QColor(c["accent"] if self.isChecked() else c["line"]))
        q.drawRoundedRect(QtCore.QRectF(0, 0, 36, 21), 10.5, 10.5)
        q.setBrush(QtGui.QColor("#111111" if self.isChecked() else c["text"]))
        x = 18 if self.isChecked() else 3
        q.drawEllipse(QtCore.QRectF(x, 3, 15, 15))


class KeyBar(QtWidgets.QFrame):
    """The bottom bar: every key the app knows, and a note on the right."""

    def __init__(self, keys, note=""):
        super().__init__()
        self.setObjectName("keyBar")
        self.setFixedHeight(34)
        # in a narrow window the last keys are cut off instead of making the window wider
        self.setSizePolicy(QtWidgets.QSizePolicy.Policy.Ignored, QtWidgets.QSizePolicy.Policy.Fixed)
        h = QtWidgets.QHBoxLayout(self)
        h.setContentsMargins(14, 0, 14, 0)
        h.setSpacing(14)
        for k, what in keys:
            box = QtWidgets.QHBoxLayout()
            box.setSpacing(5)
            kl = QtWidgets.QLabel(k)
            kl.setObjectName("key")
            box.addWidget(kl)
            box.addWidget(muted(what, 11.5, is_mono=False))
            h.addLayout(box)
        h.addStretch(1)
        self.note = muted(note, 11.5, is_mono=False)
        h.addWidget(self.note)


def vline():
    f = QtWidgets.QFrame()
    f.setObjectName("paneLine")
    f.setFixedWidth(1)
    return f


def hline():
    f = QtWidgets.QFrame()
    f.setObjectName("paneLine")
    f.setFixedHeight(1)
    return f


# ---- the sun: sunrise and sunset for a place and day (NOAA's simple formula) ---------------
def place():
    """(lat, lon, name) from Settings › Language and region › City, else Hyderabad."""
    try:
        f = open(os.path.expanduser("~/.config/udaya/location")).read().split(maxsplit=2)
        return float(f[0]), float(f[1]), (f[2] if len(f) > 2 else "")
    except (OSError, ValueError, IndexError):
        return 17.385, 78.4867, "Hyderabad"


def sun_times(day=None, lat=None, lon=None):
    """Local sunrise and sunset (datetimes) for `day`."""
    if lat is None:
        lat, lon, _n = place()
    day = day or datetime.now().astimezone()
    n = day.timetuple().tm_yday
    g = 2 * math.pi / 365 * (n - 1)
    eq = 229.18 * (0.000075 + 0.001868 * math.cos(g) - 0.032077 * math.sin(g) - 0.014615 * math.cos(2 * g) - 0.040849 * math.sin(2 * g))
    dec = (0.006918 - 0.399912 * math.cos(g) + 0.070257 * math.sin(g) - 0.006758 * math.cos(2 * g)
           + 0.000907 * math.sin(2 * g) - 0.002697 * math.cos(3 * g) + 0.00148 * math.sin(3 * g))
    la = math.radians(lat)
    try:
        ha = math.degrees(math.acos(math.cos(math.radians(90.833)) / (math.cos(la) * math.cos(dec)) - math.tan(la) * math.tan(dec)))
    except ValueError:
        ha = 90.0
    rise_utc = 720 - 4 * (lon + ha) - eq
    set_utc = 720 - 4 * (lon - ha) - eq
    base = datetime(day.year, day.month, day.day, tzinfo=timezone.utc)
    tz = day.tzinfo or datetime.now().astimezone().tzinfo
    return (base + timedelta(minutes=rise_utc)).astimezone(tz), (base + timedelta(minutes=set_utc)).astimezone(tz)


def h24():
    try:
        return open(os.path.expanduser("~/.config/udaya/clock")).read().strip() != "12"
    except OSError:
        return True


def hm(dt, with_ampm=None):
    if h24():
        return dt.strftime("%H:%M")
    s = dt.strftime("%I:%M").lstrip("0")
    return s + (dt.strftime(" %p").lower() if with_ampm else "")


class FlowLayout(QtWidgets.QLayout):
    """Buttons in a row that go on to a new line when the window is narrow, instead of
    making the window wider than the screen (or being cut off at the right)."""

    def __init__(self, parent=None, spacing=8):
        super().__init__(parent)
        self._items = []
        self._gap = spacing
        self.setContentsMargins(0, 0, 0, 0)

    def addItem(self, item):
        self._items.append(item)

    def addSpacing(self, w):
        self.addItem(QtWidgets.QSpacerItem(w, 1))

    def count(self):
        return len(self._items)

    def itemAt(self, i):
        return self._items[i] if 0 <= i < len(self._items) else None

    def takeAt(self, i):
        return self._items.pop(i) if 0 <= i < len(self._items) else None

    def expandingDirections(self):
        return Qt.Orientation(0)

    def hasHeightForWidth(self):
        return True

    def heightForWidth(self, w):
        return self._place(QtCore.QRect(0, 0, w, 0), True)

    def setGeometry(self, r):
        super().setGeometry(r)
        self._place(r, False)

    def sizeHint(self):
        return self.minimumSize()

    def minimumSize(self):
        s = QtCore.QSize()
        for it in self._items:
            s = s.expandedTo(it.minimumSize())
        m = self.contentsMargins()
        return s + QtCore.QSize(m.left() + m.right(), m.top() + m.bottom())

    def _place(self, r, test):
        m = self.contentsMargins()
        x0, y = r.x() + m.left(), r.y() + m.top()
        right = r.right() - m.right()
        x, line = x0, 0
        for it in self._items:
            w = it.widget()
            if w is not None and not w.isVisibleTo(w.parentWidget()) and w.parentWidget() is not None:
                continue
            sz = it.sizeHint()
            if x > x0 and x + sz.width() > right + 1:
                x, y, line = x0, y + line + self._gap, 0
            if not test:
                it.setGeometry(QtCore.QRect(QtCore.QPoint(x, y), sz))
            x += sz.width() + self._gap
            line = max(line, sz.height())
        return y + line - r.y() + m.bottom()
