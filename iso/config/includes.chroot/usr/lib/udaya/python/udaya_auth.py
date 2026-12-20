"""Sign in with a fingerprint (and see whether the computer has a face-unlock camera).

Used by Udaya Welcome (Safety page) and Udaya Settings (Safety page):
  reader()          True when the computer has a fingerprint reader fprintd can use
  fingers()         the user's saved fingers, e.g. ["right-index-finger"]
  ir_camera()       the name of an infrared (Windows Hello style) camera, or ""
  FingerCard(...)   a card: "Unlock with your fingerprint" + Add / Remove
The Udaya lock screen checks the finger on its own (/etc/pam.d/udaya-fingerprint),
next to the password box; ~/.config/udaya/fingerprint says it is switched on.
"""
import getpass
import os
import re
import shutil
import subprocess
from pathlib import Path

from PyQt6 import QtCore, QtWidgets
from PyQt6.QtCore import Qt

import udaya_ui as U

FLAG = U.UDAYA / "fingerprint"
GOODIX5503_SETUP = "/usr/lib/udaya/goodix5503-setup"
FINGERS = ["right-index-finger", "left-index-finger", "right-thumb", "left-thumb", "right-middle-finger",
           "left-middle-finger", "right-ring-finger", "left-ring-finger", "right-little-finger", "left-little-finger"]


def t(key, en):
    v = U.tr(key)
    return en if v == key else v


def _run(*cmd, timeout=8):
    try:
        return subprocess.run(list(cmd), capture_output=True, text=True, timeout=timeout).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def reader():
    if not shutil.which("fprintd-list"):
        return False
    out = _run("fprintd-list", getpass.getuser())
    return "found" in out.lower() and "no devices" not in out.lower() and not re.search(r"found 0 devices", out, re.I)


def fingers():
    out = _run("fprintd-list", getpass.getuser())
    return re.findall(r"-\s*#\d+:\s*([a-z-]+)", out)


FP_ONLY = {"27c6": "Goodix", "138a": "Validity", "10a5": "FPC", "1c7a": "EgisTec", "2808": "FocalTech",
           "08ff": "AuthenTec", "147e": "Upek", "298d": "Next Biometrics", "2541": "Chipsailing"}
FP_SOMETIMES = {"06cb": "Synaptics", "04f3": "Elan"}      # these also make touchpads


def usb_reader():
    """The maker of a fingerprint reader seen on USB, whether Linux can use it or not."""
    for dev in Path("/sys/bus/usb/devices").glob("*"):
        try:
            vid = (dev / "idVendor").read_text().strip()
            pid = (dev / "idProduct").read_text().strip()
            prod = (dev / "product").read_text().strip() if (dev / "product").exists() else ""
        except OSError:
            continue
        if vid in FP_ONLY or (vid in FP_SOMETIMES and re.search(r"finger|\bFP\b|biometric", prod, re.I)):
            return f"{FP_ONLY.get(vid) or FP_SOMETIMES[vid]} {vid}:{pid}"
    return ""


def any_hardware():
    return reader() or bool(usb_reader()) or bool(ir_camera())


def ir_camera():
    """Face unlock needs an infrared camera (the kind Windows Hello uses)."""
    for d in sorted(Path("/sys/class/video4linux").glob("video*")):
        try:
            name = (d / "name").read_text().strip()
        except OSError:
            continue
        if re.search(r"\bIR\b|infrared|Hello", name, re.I):
            return name
    return ""


def set_on(on):
    U.UDAYA.mkdir(parents=True, exist_ok=True)
    FLAG.write_text("on\n" if on else "off\n")


def is_on():
    try:
        return FLAG.read_text().strip() == "on"
    except OSError:
        return False


class EnrollDialog(QtWidgets.QDialog):
    """Touch the reader again and again until the finger is saved."""

    def __init__(self, parent, finger):
        super().__init__(parent)
        self.setWindowTitle(t("fp_add", "Add a fingerprint"))
        self.setMinimumWidth(420)
        v = QtWidgets.QVBoxLayout(self)
        v.setContentsMargins(28, 24, 28, 22)
        v.setSpacing(12)
        self.big = QtWidgets.QLabel("☝")
        self.big.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self.big.setStyleSheet("font-size: 64px; background: transparent;")
        v.addWidget(self.big)
        self.msg = QtWidgets.QLabel(t("fp_touch", "Touch the fingerprint reader with your finger"))
        self.msg.setObjectName("h2")
        self.msg.setWordWrap(True)
        self.msg.setAlignment(Qt.AlignmentFlag.AlignCenter)
        v.addWidget(self.msg)
        self.sub = QtWidgets.QLabel(t("fp_touch_sub", "Lift it and touch again each time it asks. Move it a little each time."))
        self.sub.setObjectName("sub")
        self.sub.setWordWrap(True)
        self.sub.setAlignment(Qt.AlignmentFlag.AlignCenter)
        v.addWidget(self.sub)
        self.bar = QtWidgets.QProgressBar()
        self.bar.setRange(0, 0)
        self.bar.setTextVisible(False)
        v.addWidget(self.bar)
        self.btn = QtWidgets.QPushButton(t("app_cancel", "Cancel"))
        self.btn.clicked.connect(self.stop)
        v.addWidget(self.btn, 0, Qt.AlignmentFlag.AlignCenter)
        self.passes = 0
        self.ok = False
        self.proc = QtCore.QProcess(self)
        self.proc.setProcessChannelMode(QtCore.QProcess.ProcessChannelMode.MergedChannels)
        self.proc.readyRead.connect(self.read)
        self.proc.finished.connect(self.done_)
        self.proc.start("fprintd-enroll", ["-f", finger])

    def read(self):
        for line in bytes(self.proc.readAll()).decode(errors="ignore").splitlines():
            r = line.split("Enroll result:")[-1].strip() if "Enroll result:" in line else ""
            if r == "enroll-stage-passed":
                self.passes += 1
                self.bar.setRange(0, max(8, self.passes + 2))
                self.bar.setValue(self.passes)
                self.msg.setText(t("fp_again", "Good. Touch it again"))
            elif r == "enroll-completed":
                self.ok = True
                self.bar.setRange(0, 1)
                self.bar.setValue(1)
                self.big.setText("✓")
                self.msg.setText(t("fp_done", "Fingerprint saved"))
                self.sub.setText(t("fp_done_sub", "Now you can unlock with your finger. Your password still works too."))
                self.btn.setText(t("fp_ok", "Done"))
            elif r in ("enroll-retry-scan", "enroll-swipe-too-short", "enroll-finger-not-centered", "enroll-remove-and-retry"):
                self.msg.setText(t("fp_retry", "Not clear. Lift your finger and touch again"))
            elif r == "enroll-duplicate":
                self.msg.setText(t("fp_dup", "This finger is already saved"))
            elif r in ("enroll-failed", "enroll-data-full", "enroll-unknown-error", "enroll-disconnected"):
                self.msg.setText(t("fp_fail", "That didn't work. Try again"))

    def done_(self, *_):
        if self.ok:
            set_on(True)
        elif self.passes == 0 and "saved" not in self.msg.text():
            self.msg.setText(t("fp_fail", "That didn't work. Try again"))
        self.btn.setText(t("fp_ok", "Done") if self.ok else t("app_close", "Close"))

    def stop(self):
        if self.proc.state() != QtCore.QProcess.ProcessState.NotRunning:
            self.proc.terminate()
            self.proc.waitForFinished(1500)
        self.accept() if self.ok else self.reject()


class FingerCard(QtWidgets.QFrame):
    """For the Safety pages: fingerprint unlock (and a note about face unlock)."""

    def __init__(self, parent=None):
        super().__init__(parent)
        self.setObjectName("card")
        v = QtWidgets.QVBoxLayout(self)
        v.setContentsMargins(18, 14, 18, 14)
        row = QtWidgets.QHBoxLayout()
        col = QtWidgets.QVBoxLayout()
        title = QtWidgets.QLabel(t("fp_title", "Unlock with your fingerprint"))
        title.setObjectName("cardTitle")
        self.sub = QtWidgets.QLabel("")
        self.sub.setObjectName("cardSub")
        self.sub.setWordWrap(True)
        col.addWidget(title)
        col.addWidget(self.sub)
        row.addLayout(col, 1)
        self.add = QtWidgets.QPushButton(t("fp_add", "Add a fingerprint"))
        self.add.setObjectName("primary")
        self.add.clicked.connect(self.enroll)
        self.remove = QtWidgets.QPushButton(t("fp_remove", "Remove all"))
        self.remove.clicked.connect(self.delete)
        row.addWidget(self.add)
        row.addWidget(self.remove)
        v.addLayout(row)
        self.works = reader()
        self.fixable = False
        if not self.works:          # a reader Linux can't use yet: say so plainly
            title.setText(t("fp_unsupported_t", "A fingerprint reader was found"))
            self.add.hide()
            # Goodix 27c6:5503: a community driver comes with Udaya; set it up on request
            self.fixable = "27c6:5503" in usb_reader() and os.path.exists(GOODIX5503_SETUP) \
                and any(Path("/usr/share/udaya/drivers").glob("libfprint-goodix5503_*.deb"))
            if self.fixable:
                self.setup = QtWidgets.QPushButton(t("fp_setup", "Set up this reader"))
                self.setup.setObjectName("primary")
                self.setup.clicked.connect(self.setup_driver)
                row.addWidget(self.setup)
        cam = ir_camera()
        self.face = QtWidgets.QLabel(t("fp_face", "Face unlock: this computer has an infrared camera ({cam}). "
                                                  "Face unlock is coming in an update.").replace("{cam}", cam))
        self.face.setObjectName("note")
        self.face.setWordWrap(True)
        self.face.setVisible(bool(cam))
        v.addWidget(self.face)
        self.refresh()

    def setup_driver(self):
        """Guided set-up in a terminal (it explains each step and asks before pairing)."""
        QtCore.QProcess.startDetached("foot", ["--title", t("fp_setup", "Set up this reader"),
                                               "--window-size-chars=90x34", GOODIX5503_SETUP])

    def refresh(self):
        if not self.works and self.fixable:
            self.sub.setText(t("fp_fixable", "Linux has no driver for this {maker} reader, but a community driver "
                                             "came with Udaya. Set-up needs the internet and about 5 minutes.")
                             .replace("{maker}", usb_reader()))
            self.remove.hide()
            return
        if not self.works:
            self.sub.setText(t("fp_unsupported", "This {maker} reader doesn't work on Linux yet. Use your password for now; "
                                                 "an update may add it.").replace("{maker}", usb_reader()))
            self.remove.hide()
            return
        saved = fingers()
        if saved:
            self.sub.setText(t("fp_saved", "{n} finger(s) saved. Touch the reader on the lock screen to unlock.")
                             .replace("{n}", str(len(saved))))
        else:
            self.sub.setText(t("fp_sub", "Touch the reader instead of typing your password."))
        self.remove.setVisible(bool(saved))
        self.add.setText(t("fp_addmore", "Add another") if saved else t("fp_add", "Add a fingerprint"))

    def enroll(self):
        saved = set(fingers())
        finger = next((f for f in FINGERS if f not in saved), FINGERS[0])
        EnrollDialog(self.window(), finger).exec()
        self.refresh()

    def delete(self):
        _run("fprintd-delete", getpass.getuser(), timeout=20)
        set_on(False)
        self.refresh()
