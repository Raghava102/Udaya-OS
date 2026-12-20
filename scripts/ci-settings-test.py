#!/usr/bin/env python3
"""CI: opens every page of Udaya Settings (no screen needed) and works every control on
it: each switch on and off, each list through all its choices, each slider to both
ends, each text box. Reports any Python error a control raises and which files in
~/.config each page wrote, so "does this setting do anything?" has an answer.

    QT_QPA_PLATFORM=offscreen HOME=/tmp/x python3 scripts/ci-settings-test.py <settings> <report>
Dialogs are answered "cancel", root actions (pkexec) and detached programs are recorded
but not run. Buttons that restart, delete or erase are not pressed."""
import os
import sys
import time
import traceback
from pathlib import Path

SETTINGS = Path(sys.argv[1])
REPORT = Path(sys.argv[2])
HOME = Path.home()
errors = []
current = ["start"]


def hook(t, v, tb):
    errors.append((" / ".join(current), "".join(traceback.format_exception(t, v, tb))[-1500:]))


sys.excepthook = hook
import atexit  # noqa: E402
atexit.register(lambda: REPORT.exists() or [print(w, t, file=sys.stderr) for w, t in errors])
sys.argv = [str(SETTINGS)]
sys.path.insert(0, str(SETTINGS.parent.parent / "lib/udaya/python"))
__file__ = str(SETTINGS)
src = SETTINGS.read_text().replace('if __name__ == "__main__":\n    sys.exit(main())', "")
exec(compile(src, str(SETTINGS), "exec"), globals())          # noqa: S102  (our own file)

from PyQt6 import QtCore, QtWidgets, sip  # noqa: E402

started = []
QtCore.QProcess.startDetached = staticmethod(lambda *a, **k: started.append(a) or True)
_qstart = QtCore.QProcess.start


def fake_start(self, prog, args=(), *a):
    if prog in ("pkexec", "sudo"):
        started.append(("ROOT", prog, list(args)))
        QtCore.QTimer.singleShot(0, lambda: self.finished.emit(126, QtCore.QProcess.ExitStatus.NormalExit))
        return
    _qstart(self, prog, args, *a)


QtCore.QProcess.start = fake_start
QtWidgets.QDialog.exec = lambda self: 0
QtWidgets.QMessageBox.question = staticmethod(lambda *a, **k: QtWidgets.QMessageBox.StandardButton.No)
QtWidgets.QMessageBox.warning = staticmethod(lambda *a, **k: QtWidgets.QMessageBox.StandardButton.Ok)
QtWidgets.QMessageBox.information = staticmethod(lambda *a, **k: QtWidgets.QMessageBox.StandardButton.Ok)
QtWidgets.QFileDialog.getExistingDirectory = staticmethod(lambda *a, **k: "")
QtWidgets.QFileDialog.getOpenFileName = staticmethod(lambda *a, **k: ("", ""))
QtWidgets.QInputDialog.getText = staticmethod(lambda *a, **k: ("", False))

SKIP_WORDS = ("restart", "reboot", "shut", "power off", "delete", "remove", "erase", "forget", "update now",
              "install", "clean", "empty", "log out", "lock now", "reset")


def snapshot():
    out = {}
    for root in (HOME / ".config", HOME / ".local/share"):
        for f in root.rglob("*") if root.exists() else []:
            if f.is_file():
                try:
                    out[str(f.relative_to(HOME))] = f.stat().st_mtime_ns, f.stat().st_size
                except OSError:
                    pass
    return out


def pump(ms=60):
    end = time.time() + ms / 1000
    while time.time() < end:
        QtWidgets.QApplication.processEvents()
        time.sleep(0.01)


def label_of(w):
    p = w
    for _ in range(6):
        p = p.parentWidget()
        if p is None:
            break
        for lab in p.findChildren(QtWidgets.QLabel):
            if lab.text() and lab.objectName() == "cardTitle":
                return lab.text()[:60]
    return w.objectName() or type(w).__name__


def work(page):
    did = 0
    for c in page.findChildren(QtWidgets.QComboBox):
        if sip.isdeleted(c) or (not c.isVisibleTo(page) and not c.isEnabled()):
            continue
        first = c.currentIndex()
        for i in list(range(c.count())) + [first]:
            if sip.isdeleted(c):
                break
            current[1:] = [label_of(c) + f" → {c.itemText(i)}"]
            c.setCurrentIndex(i)
            c.activated.emit(i)
            pump(40)
            did += 1
    if sip.isdeleted(page):              # the page rebuilt the window (a new language)
        return did
    for b in page.findChildren(QtWidgets.QAbstractButton):
        if sip.isdeleted(b):
            continue
        text = (b.text() or "").lower()
        if not b.isEnabled() or any(w in text for w in SKIP_WORDS):
            continue
        current[1:] = [label_of(b) + f" [{b.text()[:30]}]"]
        if isinstance(b, QtWidgets.QCheckBox):
            b.click(); pump(40); b.click(); pump(40)
        elif b.objectName() in ("switch", "toggle") or b.isCheckable():
            b.click(); pump(60); b.click(); pump(60)
        else:
            b.click(); pump(80)
        did += 1
    if sip.isdeleted(page):
        return did
    for s in page.findChildren(QtWidgets.QSlider):
        current[1:] = [label_of(s) + " slider"]
        v = s.value()
        for x in (s.minimum(), s.maximum(), v):
            s.setValue(x); s.sliderReleased.emit(); pump(30)
        did += 1
    if sip.isdeleted(page):
        return did
    for e in page.findChildren(QtWidgets.QLineEdit):
        if e.isReadOnly() or e.echoMode() != QtWidgets.QLineEdit.EchoMode.Normal:
            continue
        current[1:] = [label_of(e) + " text"]
        old = e.text()
        e.setText("Hello VR"); e.editingFinished.emit(); pump(30)
        e.setText(old); e.editingFinished.emit(); pump(30)
        did += 1
    return did


app = QtWidgets.QApplication(sys.argv)
app.setStyleSheet(U.qss())                                       # noqa: F821
win = Settings("wifi")                                           # noqa: F821
win.resize(1100, 760)
win.show()
pump(300)
lines = []
for i, (pid, *_rest) in enumerate(PAGE_LIST):                    # noqa: F821
    current[:] = [pid]
    before = snapshot()
    n_err = len(errors)
    t0 = time.time()
    try:
        win.go(i)
        pump(200)
        n = 0 if sip.isdeleted(win.pages[i]) else work(win.pages[i])
        pump(1500)                       # let rebuilds and jobs finish
    except Exception:
        hook(*sys.exc_info())
        n = -1
    after = snapshot()
    wrote = sorted(k for k in after if after[k] != before.get(k))
    lines.append(f"{pid:14} {n:4} controls  {time.time() - t0:5.1f}s  errors: {len(errors) - n_err}"
                 f"  wrote: {', '.join(wrote) or '-'}")
roots = [s for s in started if s and s[0] == "ROOT"]
lines.append("")
lines.append("asked for the password (not run here): " + "; ".join(" ".join(r[2][:3]) for r in roots[:30]))
lines.append("programs started (not run here): " + "; ".join(" ".join(map(str, s[:2]))[:60] for s in started if s and s[0] != "ROOT")[:2000])
lines.append("")
for where, tb in errors:
    lines.append(f"== ERROR on {where}\n{tb}")
REPORT.write_text("\n".join(lines) + "\n")
print("\n".join(lines[:40]))
for where, tb in errors[:10]:
    last = tb.strip().splitlines()[-1]
    print(f"::error title=Settings {where}::{last[:250]}")
sys.exit(1 if errors else 0)
