#!/usr/bin/python3
"""Udaya's own mouse pointers (cursor theme "Udaya"), drawn at build time.

  make-cursors.py OUTDIR      writes OUTDIR/Udaya/{index.theme,cursors/*}

Needs PyQt6 (to draw) and xcursorgen (to pack). White with a soft dark edge,
rounded, the same at sizes 24, 32 and 48.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PyQt6 import QtCore, QtGui, QtWidgets  # noqa: E402

SIZES = (24, 32, 48)
ACCENT = QtGui.QColor("#ff8a4c")


def pen(w, s):
    p = QtGui.QPen(QtGui.QColor(30, 26, 40), w * s / 24)
    p.setJoinStyle(QtCore.Qt.PenJoinStyle.RoundJoin)
    p.setCapStyle(QtCore.Qt.PenCapStyle.RoundCap)
    return p


def canvas(s):
    img = QtGui.QImage(s, s, QtGui.QImage.Format.Format_ARGB32)
    img.fill(0)
    qp = QtGui.QPainter(img)
    qp.setRenderHint(QtGui.QPainter.RenderHint.Antialiasing)
    qp.scale(s / 24, s / 24)
    return img, qp


def shadowed(qp, path, fill=QtGui.QColor("white")):
    qp.save()
    qp.translate(0.6, 0.9)
    qp.fillPath(path, QtGui.QColor(0, 0, 0, 70))
    qp.restore()
    qp.fillPath(path, fill)
    qp.setPen(pen(1.3, 24))
    qp.drawPath(path)


def arrow(qp):
    p = QtGui.QPainterPath()
    p.moveTo(3, 2)
    p.lineTo(3, 18.5)
    p.lineTo(7.2, 14.6)
    p.lineTo(10, 21)
    p.lineTo(12.8, 19.8)
    p.lineTo(10.1, 13.6)
    p.lineTo(15.8, 13.4)
    p.closeSubpath()
    shadowed(qp, p)


def hand(qp):
    p = QtGui.QPainterPath()
    p.addRoundedRect(QtCore.QRectF(8, 2, 3.4, 11), 1.7, 1.7)
    body = QtGui.QPainterPath()
    body.addRoundedRect(QtCore.QRectF(5, 9.5, 13, 12), 4, 4)
    for x in (11.2, 13.8):
        f = QtGui.QPainterPath()
        f.addRoundedRect(QtCore.QRectF(x, 7.5, 3, 7), 1.5, 1.5)
        body = body.united(f)
    shadowed(qp, p.united(body))


def ibeam(qp):
    p = QtGui.QPainterPath()
    p.addRect(QtCore.QRectF(11, 4, 2, 16))
    p.addRoundedRect(QtCore.QRectF(8, 3, 8, 2), 1, 1)
    p.addRoundedRect(QtCore.QRectF(8, 19, 8, 2), 1, 1)
    shadowed(qp, p.simplified())


def cross(qp):
    p = QtGui.QPainterPath()
    p.addRect(QtCore.QRectF(11, 3, 2, 18))
    p.addRect(QtCore.QRectF(3, 11, 18, 2))
    shadowed(qp, p.simplified())


def ring(qp, progress=False):
    if progress:
        arrow(qp)
        qp.translate(8, 8)
        qp.scale(0.62, 0.62)
    p = QtGui.QPainterPath()
    p.addEllipse(QtCore.QRectF(4, 4, 16, 16))
    shadowed(qp, p)
    qp.setPen(QtGui.QPen(ACCENT, 3, cap=QtCore.Qt.PenCapStyle.RoundCap))
    qp.drawArc(QtCore.QRectF(7.5, 7.5, 9, 9), 90 * 16, -250 * 16)


def double_arrow(qp, angle):
    qp.translate(12, 12)
    qp.rotate(angle)
    qp.translate(-12, -12)
    p = QtGui.QPainterPath()
    p.moveTo(12, 2)
    p.lineTo(17, 7.5)
    p.lineTo(13.4, 7.5)
    p.lineTo(13.4, 16.5)
    p.lineTo(17, 16.5)
    p.lineTo(12, 22)
    p.lineTo(7, 16.5)
    p.lineTo(10.6, 16.5)
    p.lineTo(10.6, 7.5)
    p.lineTo(7, 7.5)
    p.closeSubpath()
    shadowed(qp, p)


def move(qp):
    p = QtGui.QPainterPath()
    for a in (0, 90):
        t = QtGui.QTransform().translate(12, 12).rotate(a).translate(-12, -12)
        q = QtGui.QPainterPath()
        q.moveTo(12, 2)
        q.lineTo(15.5, 6)
        q.lineTo(13, 6)
        q.lineTo(13, 18)
        q.lineTo(15.5, 18)
        q.lineTo(12, 22)
        q.lineTo(8.5, 18)
        q.lineTo(11, 18)
        q.lineTo(11, 6)
        q.lineTo(8.5, 6)
        q.closeSubpath()
        p = p.united(t.map(q))
    shadowed(qp, p)


def no(qp):
    p = QtGui.QPainterPath()
    p.addEllipse(QtCore.QRectF(3, 3, 18, 18))
    shadowed(qp, p)
    qp.setPen(QtGui.QPen(QtGui.QColor("#e5484d"), 2.6, cap=QtCore.Qt.PenCapStyle.RoundCap))
    qp.drawEllipse(QtCore.QRectF(6.5, 6.5, 11, 11))
    qp.drawLine(QtCore.QPointF(8.3, 15.7), QtCore.QPointF(15.7, 8.3))


def help_(qp):
    arrow(qp)
    qp.setPen(QtGui.QPen(QtGui.QColor(30, 26, 40), 1.2))
    qp.setBrush(ACCENT)
    qp.drawEllipse(QtCore.QRectF(13, 13, 9.5, 9.5))
    f = qp.font()
    f.setPixelSize(8)
    f.setBold(True)
    qp.setFont(f)
    qp.setPen(QtGui.QColor("white"))
    qp.drawText(QtCore.QRectF(13, 13, 9.5, 9.5), QtCore.Qt.AlignmentFlag.AlignCenter, "?")


# name: (draw, hotspot in 24-px units, other names)
CURSORS = {
    "default": (arrow, (3, 2), ["left_ptr", "arrow", "top_left_arrow", "context-menu", "copy", "alias", "dnd-copy", "dnd-link",
                                "dnd-move", "dnd-none", "cell", "vertical-text", "color-picker", "pencil", "right_ptr",
                                "center_ptr", "draft", "draft_large", "draft_small", "icon", "link", "dotbox", "draped_box",
                                "target", "sb_left_arrow", "sb_right_arrow", "sb_up_arrow", "sb_down_arrow",
                                "ul_angle", "ur_angle", "ll_angle", "lr_angle", "top_tee", "bottom_tee", "left_tee",
                                "right_tee", "based_arrow_up", "based_arrow_down", "zoom-in", "zoom-out", "pointer-move",
                                "wayland-cursor", "default-cursor"]),
    "pointer": (hand, (9.7, 2), ["hand", "hand1", "hand2", "pointing_hand", "e29285e634086352946a0e7090d73106",
                                  "9d800788f1b08800ae810202380a0822"]),
    "text": (ibeam, (12, 12), ["xterm", "ibeam"]),
    "crosshair": (cross, (12, 12), ["cross", "tcross", "plus"]),
    "wait": (lambda q: ring(q), (12, 12), ["watch"]),
    "progress": (lambda q: ring(q, True), (3, 2), ["left_ptr_watch", "half-busy", "08e8e1c95fe2fc01f976f1e063a24ccd",
                                                     "3ecb610c1bf2410f44200f48c40d3599"]),
    "ns-resize": (lambda q: double_arrow(q, 0), (12, 12), ["size_ver", "v_double_arrow", "row-resize", "n-resize", "s-resize",
                                                          "sb_v_double_arrow", "top_side", "bottom_side", "split_v"]),
    "ew-resize": (lambda q: double_arrow(q, 90), (12, 12), ["size_hor", "h_double_arrow", "col-resize", "e-resize", "w-resize",
                                                           "sb_h_double_arrow", "left_side", "right_side", "split_h"]),
    "nwse-resize": (lambda q: double_arrow(q, -45), (12, 12), ["size_fdiag", "nw-resize", "se-resize", "top_left_corner",
                                                              "bottom_right_corner", "bd_double_arrow"]),
    "nesw-resize": (lambda q: double_arrow(q, 45), (12, 12), ["size_bdiag", "ne-resize", "sw-resize", "top_right_corner",
                                                             "bottom_left_corner", "fd_double_arrow"]),
    "move": (move, (12, 12), ["fleur", "all-scroll", "size_all", "grab", "grabbing", "closedhand", "openhand", "dnd-ask",
                     "all-resize", "4498f0e0c1937ffe01fd06f973665830", "9081237383d90e509aa00f00170e968f"]),
    "not-allowed": (no, (12, 12), ["no-drop", "no_drop", "forbidden", "crossed_circle", "circle", "X_cursor", "pirate", "kill",
                                     "03b6e0fcb3499374a867c041f52298f0"]),
    "help": (help_, (3, 2), ["question_arrow", "whats_this", "left_ptr_help", "d9ce0ab605698f320427677b458ad60b"]),
}


def main(out):
    app = QtWidgets.QApplication([])      # keep it: drawing text needs it alive
    theme = Path(out) / "Udaya"
    cur = theme / "cursors"
    cur.mkdir(parents=True, exist_ok=True)
    # any pointer an app asks for that isn't drawn here comes from Breeze or Adwaita,
    # never from nowhere (a missing name makes the pointer vanish over that app)
    (theme / "index.theme").write_text("[Icon Theme]\nName=Udaya\nComment=Udaya OS mouse pointers\n"
                                       "Inherits=Adwaita,hicolor\n")
    (theme / "cursor.theme").write_text("[Icon Theme]\nName=Udaya\nInherits=Adwaita\n")
    with tempfile.TemporaryDirectory() as tmp:
        for name, (draw, hot, aliases) in CURSORS.items():
            cfg = []
            for s in SIZES:
                img, qp = canvas(s)
                draw(qp)
                qp.end()
                png = Path(tmp) / f"{name}-{s}.png"
                img.save(str(png))
                cfg.append(f"{s} {round(hot[0] * s / 24)} {round(hot[1] * s / 24)} {png}")
            conf = Path(tmp) / f"{name}.in"
            conf.write_text("\n".join(cfg) + "\n")
            subprocess.run(["xcursorgen", str(conf), str(cur / name)], check=True)
            for a in aliases:
                link = cur / a
                if not link.exists():
                    link.symlink_to(name)
    del app
    print(f"Udaya cursors: {len(CURSORS)} pointers, {sum(len(a) for _d, _h, a in CURSORS.values())} other names")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "/usr/share/icons")
