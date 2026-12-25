#!/usr/bin/env python3
"""Draws the pictures for the Udaya boot splash (Plymouth theme "udaya"):
a dawn sky that warms up while Udaya starts, a rising sun, hills, the title
and a glass progress pill. Matches the "Starting" design (page H1).

Run:  QT_QPA_PLATFORM=offscreen python3 assets/make-splash.py
Out:  iso/config/includes.chroot/usr/share/udaya/plymouth/*.png
Needs PyQt6 and the fonts Inter + Noto Sans Telugu.
"""
import math
import os
import random
import sys
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PyQt6 import QtCore, QtGui, QtWidgets  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "iso/config/includes.chroot/usr/share/udaya/plymouth"
W, H = 1920, 1080
app = QtWidgets.QApplication(sys.argv)

C = QtGui.QColor


def img(w, h):
    i = QtGui.QImage(w, h, QtGui.QImage.Format.Format_ARGB32_Premultiplied)
    i.fill(QtCore.Qt.GlobalColor.transparent)
    return i


def painter(i):
    p = QtGui.QPainter(i)
    p.setRenderHints(QtGui.QPainter.RenderHint.Antialiasing | QtGui.QPainter.RenderHint.TextAntialiasing
                     | QtGui.QPainter.RenderHint.SmoothPixmapTransform)
    return p


def save(i, name):
    i.save(str(OUT / name), "PNG")


def sky(name, stops):
    # a narrow strip: the script stretches it to the screen's width
    i = img(8, H)
    p = painter(i)
    g = QtGui.QLinearGradient(0, 0, 0, H)
    for at, col in stops:
        g.setColorAt(at, C(col))
    p.fillRect(i.rect(), g)
    p.end()
    save(i, name)


def font(family, px, weight):
    f = QtGui.QFont(family)
    f.setPixelSize(px)
    f.setWeight(weight)
    f.setHintingPreference(QtGui.QFont.HintingPreference.PreferNoHinting)
    return f


def text_image(text, px, colour, weight=QtGui.QFont.Weight.Medium, family="Inter", pad=4):
    f = font(family, px, weight)
    m = QtGui.QFontMetrics(f)
    r = m.boundingRect(text)
    i = img(m.horizontalAdvance(text) + pad * 2, m.height() + pad * 2)
    p = painter(i)
    p.setFont(f)
    p.setPen(C(colour))
    p.drawText(QtCore.QRectF(0, 0, i.width(), i.height()), QtCore.Qt.AlignmentFlag.AlignCenter, text)
    p.end()
    return i


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # night at power-on, dusk when Udaya is ready (same colours as the design)
    sky("sky-night.png", [(0, "#0b0a24"), (0.6, "#1c1440"), (1, "#2b1f55")])
    sky("sky-dawn.png", [(0, "#2b1f55"), (0.62, "#7b4a8a"), (1, "#e08a6a")])

    # stars, fading out as the sky warms
    i = img(W, H)
    p = painter(i)
    rnd = random.Random(7)
    for _ in range(170):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H * 0.7)
        r = rnd.choice([0.9, 1.1, 1.4, 1.8])
        p.setPen(QtCore.Qt.PenStyle.NoPen)
        p.setBrush(C(255, 245, 235, rnd.randint(90, 230)))
        p.drawEllipse(QtCore.QPointF(x, y), r, r)
    p.end()
    save(i, "stars.png")

    # sun and its glow
    i = img(1000, 1000)
    p = painter(i)
    g = QtGui.QRadialGradient(500, 500, 500)
    g.setColorAt(0, C(255, 150, 70, 128))
    g.setColorAt(0.6, C(255, 150, 70, 0))
    p.fillRect(i.rect(), g)
    p.end()
    save(i, "glow.png")
    i = img(210, 210)
    p = painter(i)
    p.setPen(QtCore.Qt.PenStyle.NoPen)
    p.setBrush(C("#ffcf6a"))
    p.drawEllipse(QtCore.QRectF(0, 0, 210, 210))
    p.end()
    save(i, "sun.png")

    # hills: two layers, the front one hides the sun's lower half
    i = img(W, 380)
    p = painter(i)
    sx = W / 1400
    back = QtGui.QPainterPath()
    back.moveTo(0, 140 * sx * 0.75)
    back.cubicTo(250 * sx, 70 * sx * 0.75, 450 * sx, 110 * sx * 0.75, 700 * sx, 130 * sx * 0.75)
    back.cubicTo(950 * sx, 150 * sx * 0.75, 1150 * sx, 80 * sx * 0.75, W, 110 * sx * 0.75)
    back.lineTo(W, 380)
    back.lineTo(0, 380)
    back.closeSubpath()
    p.fillPath(back, C("#2a1a52"))
    front = QtGui.QPainterPath()
    front.moveTo(0, 250)
    front.cubicTo(W * 0.21, 205, W * 0.43, 240, W * 0.61, 250)
    front.cubicTo(W * 0.79, 262, W * 0.89, 215, W, 228)
    front.lineTo(W, 380)
    front.lineTo(0, 380)
    front.closeSubpath()
    p.fillPath(front, C("#170f33"))
    p.end()
    save(i, "hills.png")

    # title: "Udaya" from white to sunrise, and the Telugu name under it
    big = font("Inter Display", 190, QtGui.QFont.Weight.ExtraBold)
    if QtGui.QFontInfo(big).family() != "Inter Display":
        big = font("Inter", 190, QtGui.QFont.Weight.ExtraBold)
    big.setLetterSpacing(QtGui.QFont.SpacingType.PercentageSpacing, 102)
    m = QtGui.QFontMetrics(big)
    tw = m.horizontalAdvance("Udaya")
    sub_te = text_image("ఉదయ", 44, "#ffce5c", QtGui.QFont.Weight.DemiBold, "Noto Sans Telugu", 0)
    sub_en = text_image("·  a new morning", 42, "#ffce5c", QtGui.QFont.Weight.DemiBold, "Inter", 0)
    sw = sub_te.width() + 14 + sub_en.width()
    w = max(tw, sw) + 40
    i = img(w, m.height() + 90)
    p = painter(i)
    path = QtGui.QPainterPath()
    path.addText((w - tw) / 2, m.ascent() + 6, big, "Udaya")
    g = QtGui.QLinearGradient(0, 20, 0, m.ascent() + 10)
    g.setColorAt(0, C("#ffffff"))
    g.setColorAt(0.45, C("#fff3e0"))
    g.setColorAt(1, C("#ffb550"))
    p.fillPath(path, g)
    y = m.ascent() + m.descent() - 6
    x = (w - sw) / 2
    p.drawImage(QtCore.QPointF(x, y + (sub_en.height() - sub_te.height()) / 2), sub_te)
    p.drawImage(QtCore.QPointF(x + sub_te.width() + 14, y), sub_en)
    p.end()
    save(i, "title.png")

    # glass pill for the progress, with its track and fill
    pw, ph = 520, 64
    i = img(pw, ph)
    p = painter(i)
    p.setPen(QtGui.QPen(C(255, 255, 255, 64), 1.5))
    p.setBrush(C(20, 14, 40, 150))
    p.drawRoundedRect(QtCore.QRectF(1, 1, pw - 2, ph - 2), ph / 2 - 1, ph / 2 - 1)
    p.end()
    save(i, "pill.png")
    for name, col in (("track.png", C(255, 245, 235, 60)), ("fill.png", C("#ffb550"))):
        i = img(110, 6)
        p = painter(i)
        p.setPen(QtCore.Qt.PenStyle.NoPen)
        p.setBrush(col)
        p.drawRoundedRect(QtCore.QRectF(0, 0, 110, 6), 3, 3)
        p.end()
        save(i, name)
    for n, t in enumerate(["Waking up", "Finding Wi-Fi and sound", "Getting your desktop ready", "Almost there"]):
        save(text_image(t, 26, "#fff5eb", QtGui.QFont.Weight.Medium), f"status-{n}.png")

    # disk password: a glass card, its words, a field and a dot per letter
    cw, ch = 640, 230
    i = img(cw, ch)
    p = painter(i)
    p.setPen(QtGui.QPen(C(255, 255, 255, 64), 1.5))
    p.setBrush(C(20, 14, 40, 170))
    p.drawRoundedRect(QtCore.QRectF(1, 1, cw - 2, ch - 2), 32, 32)
    p.setPen(QtGui.QPen(C("#ffb550"), 2))
    p.setBrush(C(255, 245, 235, 18))
    p.drawRoundedRect(QtCore.QRectF(48, 120, cw - 96, 60), 18, 18)
    p.end()
    save(i, "box.png")
    save(text_image("Type your disk password", 30, "#fff5eb", QtGui.QFont.Weight.DemiBold), "prompt.png")
    i = img(20, 20)
    p = painter(i)
    p.setPen(QtCore.Qt.PenStyle.NoPen)
    p.setBrush(C("#fff5eb"))
    p.drawEllipse(QtCore.QRectF(3, 3, 14, 14))
    p.end()
    save(i, "bullet.png")
    print("wrote", len(list(OUT.glob("*.png"))), "pictures to", OUT.relative_to(ROOT))


main()
