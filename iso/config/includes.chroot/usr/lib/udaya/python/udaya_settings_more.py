"""Udaya Settings, the newer pages: Battery and power, Keyboard mouse and touchpad,
Notifications, Users and password, Default apps, Privacy, Storage, Accessibility.

Imported by udaya-settings (after its helpers exist) and uses them from there:
Page, row_card, switch, button, label, card, run, detach, save, read, tr, SHELL.
Choices for Hyprland (input, pointer, zoom) are kept in ~/.config/udaya/prefs.json and
written to ~/.config/udaya/hypr-prefs.conf (sourced by Udaya's Hyprland config), and
applied at once with `hyprctl keyword`. Idle times go to ~/.config/hypr/hypridle.conf.
Root-only changes go through pkexec /usr/lib/udaya/system-prefs.
"""
import grp
import json
import math
import os
import pwd
import re
import subprocess
from pathlib import Path

import __main__ as S
import udaya_ui as U
import udaya_tiles as T
from PyQt6 import QtCore, QtGui, QtWidgets

Qt = QtCore.Qt
tr = S.tr
HOME = Path.home()
HELPER = "/usr/lib/udaya/system-prefs"
PREFS = U.UDAYA / "prefs.json"
HYPR_PREFS = U.UDAYA / "hypr-prefs.conf"
IDLE = U.CONFIG / "hypr" / "hypridle.conf"

DEFAULTS = {"kb_layout": "us", "kb_variant": "", "repeat_delay": 400, "repeat_rate": 30, "numlock": False, "sensitivity": 0.0,
            "mouse_natural": False, "left_handed": False, "tp_tap": True, "tp_natural": True, "tp_dwt": True,
            "tp_scroll": 1.0, "swipe": True, "cursor_size": 24, "zoom": 1.0,
            "screen_off": 330, "lock": True, "sleep": 0}


def prefs():
    p = dict(DEFAULTS)
    try:
        p.update(json.loads(PREFS.read_text()))
    except (OSError, ValueError):
        pass
    return p


def hypr_conf(p):
    b = lambda v: "true" if v else "false"      # noqa: E731
    lines = ["# Written by Udaya Settings (keyboard, mouse, touchpad, accessibility). Changes here are",
             "# replaced when you change those settings; put your own lines in ~/.config/hypr/hyprland.conf.",
             "input {",
             f"    kb_layout = {p['kb_layout']}",
             f"    kb_variant = {p.get('kb_variant', '')}",
             f"    repeat_delay = {int(p['repeat_delay'])}",
             f"    repeat_rate = {int(p['repeat_rate'])}",
             f"    numlock_by_default = {b(p['numlock'])}",
             f"    sensitivity = {float(p['sensitivity']):.2f}",
             f"    natural_scroll = {b(p['mouse_natural'])}",
             f"    left_handed = {b(p['left_handed'])}",
             "    touchpad {",
             f"        tap-to-click = {b(p['tp_tap'])}",
             f"        natural_scroll = {b(p['tp_natural'])}",
             f"        disable_while_typing = {b(p['tp_dwt'])}",
             f"        scroll_factor = {float(p['tp_scroll']):.2f}",
             "    }",
             "}",
             f"cursor {{\n    zoom_factor = {float(p['zoom']):.2f}\n}}",
             f"env = XCURSOR_SIZE,{int(p['cursor_size'])}",
             f"exec-once = hyprctl setcursor Udaya {int(p['cursor_size'])}"]
    if p["swipe"]:
        lines.append("gesture = 3, horizontal, workspace")
    return "\n".join(lines) + "\n"


# what each choice is called by `hyprctl keyword`, to apply it at once
LIVE = {"kb_layout": "input:kb_layout", "kb_variant": "input:kb_variant", "repeat_delay": "input:repeat_delay", "repeat_rate": "input:repeat_rate",
        "numlock": "input:numlock_by_default", "sensitivity": "input:sensitivity",
        "mouse_natural": "input:natural_scroll", "left_handed": "input:left_handed",
        "tp_tap": "input:touchpad:tap-to-click", "tp_natural": "input:touchpad:natural_scroll",
        "tp_dwt": "input:touchpad:disable_while_typing", "tp_scroll": "input:touchpad:scroll_factor",
        "zoom": "cursor:zoom_factor"}


def set_pref(key, value):
    p = prefs()
    old = p.get(key)
    p[key] = value
    U.UDAYA.mkdir(parents=True, exist_ok=True)
    PREFS.write_text(json.dumps(p, indent=1))
    HYPR_PREFS.write_text(hypr_conf(p))
    if key in LIVE:
        v = ("true" if value else "false") if isinstance(value, bool) else str(value)
        S.run("hyprctl", "keyword", LIVE[key], v)
    elif key == "cursor_size":
        S.run("hyprctl", "setcursor", "Udaya", str(int(value)))
        S.run("gsettings", "set", "org.gnome.desktop.interface", "cursor-size", str(int(value)))
    elif key == "swipe" and old != value:
        S.run("hyprctl", "reload")
    elif key in ("screen_off", "lock", "sleep"):
        write_idle(p)


SAVER = U.UDAYA / "screensaver.json"
SAVER_DEFAULTS = {"on": True, "after": 30, "kind": "text", "clock": True, "effect": "random", "art": "udaya", "words": "",
                  "colours": "theme"}
# what VR kept (Dec 2026): the Mac-like ones; the scene backgrounds were taken out
LOCK_STYLES = ["tahoe", "reflection", "desktop", "waves", "photos"]
SAVER_KINDS = ["text"]


def saver_conf():
    c = dict(SAVER_DEFAULTS)
    try:
        c.update(json.loads(SAVER.read_text()))
    except (OSError, ValueError):
        pass
    return c


def write_idle(p):
    """~/.config/hypr/hypridle.conf from the Battery and power choices, then restart hypridle."""
    off, lock, sleep = int(p["screen_off"]), bool(p["lock"]), int(p["sleep"])
    out = ["# Written by Udaya Settings > Battery and power",
           "general {",
           "    lock_cmd = qs -p /usr/share/udaya-shell ipc call lock lock",
           "    before_sleep_cmd = loginctl lock-session",
           "    after_sleep_cmd = hyprctl dispatch dpms on",
           "}"]
    # the screensaver: the desktop shell starts it too (screensaver.json); this is the
    # second way, so it comes even if one of them misses the idle time
    saver = saver_conf()
    sav = int(saver.get("after", 30)) if saver.get("on", True) else 0
    if sav > 0:
        out += ["# the screensaver (Settings > Screensaver)", "listener {", f"    timeout = {sav}",
                "    on-timeout = udaya-screensaver", "    on-resume = udaya-screensaver stop", "}"]
    if off > 0:
        lock_at = max(min(off, 30), off - 30)
        if sav > 0:
            # the screensaver comes first, whatever time was chosen for it
            lock_at = max(lock_at, sav + 30)
            off = max(off, lock_at + 30)
        if lock:
            out += ["listener {", f"    timeout = {lock_at}", "    on-timeout = loginctl lock-session", "}"]
        out += ["listener {", f"    timeout = {off}", "    on-timeout = hyprctl dispatch dpms off",
                "    on-resume = hyprctl dispatch dpms on", "}"]
    if sleep > 0:
        out += ["listener {", f"    timeout = {sleep}", "    on-timeout = systemctl suspend", "}"]
    IDLE.parent.mkdir(parents=True, exist_ok=True)
    IDLE.write_text("\n".join(out) + "\n")
    if re.search(r"boot=live", Path("/proc/cmdline").read_text()):
        return
    # idle-keeper starts hypridle again by itself, with the new times
    keeper = subprocess.run(["pgrep", "-f", "/usr/lib/udaya/idle-keeper"], capture_output=True).returncode == 0
    subprocess.run(["pkill", "-x", "hypridle"], capture_output=True)
    if not keeper:
        QtCore.QProcess.startDetached("/usr/lib/udaya/idle-keeper", [])


def combo(items, current, cb):
    """items: [(value, text)]"""
    c = QtWidgets.QComboBox()
    c.setMinimumWidth(150)
    for v, t in items:
        c.addItem(t, v)
        if v == current:
            c.setCurrentIndex(c.count() - 1)
    c.activated.connect(lambda i: cb(c.itemData(i)))
    return c


def slider(lo, hi, value, cb, scale=1.0):
    s = QtWidgets.QSlider(Qt.Orientation.Horizontal)
    s.setRange(int(lo * scale), int(hi * scale))
    s.setValue(int(value * scale))
    s.setMinimumWidth(240)
    s.sliderReleased.connect(lambda: cb(s.value() / scale))
    s.valueChanged.connect(lambda v: None if s.isSliderDown() else cb(v / scale))
    return s


def pref_switch(key):
    b = S.switch(bool(prefs()[key]))
    b.clicked.connect(lambda on: set_pref(key, bool(on)))
    return b


def human(n):
    n = float(n)
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if n < 1024 or unit == "TB":
            return f"{n:.0f} {unit}" if unit in ("B", "KB") else f"{n:.1f} {unit}"
        n /= 1024
    return ""


def flag(name, default="0"):
    return S.read(name, default)


def ask_root(parent, args, stdin=None, done=None):
    """pkexec system-prefs ... (asks for the password); done(ok, output)."""
    p = QtCore.QProcess(parent)
    p.setProcessChannelMode(QtCore.QProcess.ProcessChannelMode.MergedChannels)

    def fin(code, _s):
        out = bytes(p.readAll()).decode(errors="replace").strip()
        p.deleteLater()
        if done:
            done(code == 0, out)
    p.finished.connect(fin)
    p.start("pkexec", [HELPER] + list(args))
    if stdin is not None:
        p.waitForStarted(3000)
        p.write((stdin + "\n").encode())
        p.closeWriteChannel()
    return p


def info(parent, ok, text_ok, out):
    if ok:
        QtWidgets.QMessageBox.information(parent, tr("d_settings"), text_ok)
    elif "dismissed" not in out.lower() and "not authorized" not in out.lower():
        QtWidgets.QMessageBox.warning(parent, tr("d_settings"), tr("sx_failed") + ("\n\n" + out[-400:] if out else ""))


# ======================================================================= Battery and power
def battery_info():
    bats = sorted(Path("/sys/class/power_supply").glob("BAT*"))
    if not bats:
        return None
    b = bats[0]
    rd = lambda n: (b / n).read_text().strip() if (b / n).exists() else ""      # noqa: E731
    pct = int(rd("capacity") or 0)
    status = rd("status")
    full, design = rd("energy_full") or rd("charge_full"), rd("energy_full_design") or rd("charge_full_design")
    health = round(100 * int(full) / int(design)) if full and design and int(design) > 0 else None
    left = ""
    dev = next((d for d in S.run("upower", "-e").split() if "battery_" in d), "")
    up = S.run("upower", "-i", dev) if dev else ""
    m = re.search(r"time to (empty|full):\s+([\d.,]+)\s+(\w+)", up)
    if m:
        left = f"{m.group(2)} {m.group(3)}"
    return {"pct": pct, "status": status, "health": health, "left": left, "full_word": m.group(1) if m else ""}


class PowerPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_power"), tr("sx_power_sub"))
        p = prefs()
        self.bat = S.label("", "cardTitle")
        self.bat_sub = S.label("", "cardSub")
        f, lay = S.card()
        col = QtWidgets.QVBoxLayout()
        col.addWidget(self.bat)
        col.addWidget(self.bat_sub)
        lay.addLayout(col, 1)
        self.bat_card = self.add(f)
        # really changes the processor (/usr/lib/udaya/power-mode), and says what it did
        modes = [("saver", tr("sx_saver")), ("balanced", tr("sx_balanced")), ("performance", tr("sx_perf"))]
        st = self.power_status()
        self.mode_box = combo(modes, st.get("mode", "balanced"), self.set_mode)
        self.add(S.row_card(tr("sx_mode"), tr("sx_mode_sub"), self.mode_box))
        self.mode_now = self.add(S.label("", "note"))
        self.show_mode(st)
        pc = S.switch(flag("battery-percent", "1") != "0")
        pc.clicked.connect(lambda on: S.save("battery-percent", "1" if on else "0"))
        self.add(S.row_card(tr("sx_pct"), tr("sx_pct_sub"), pc))

        self.add(S.label(tr("sx_idle"), "h2"))
        mins = lambda m: tr("sx_min").replace("{n}", str(m))       # noqa: E731
        offs = [(30, tr("sx_sec").replace("{n}", "30")), (60, tr("sx_1min")), (120, mins(2)), (300, mins(5)), (600, mins(10)),
                (900, mins(15)), (1800, mins(30)), (0, tr("sx_never"))]
        self.add(S.row_card(tr("sx_screenoff"), tr("sx_screenoff_sub"),
                            combo(offs, int(p["screen_off"]) if int(p["screen_off"]) in [o[0] for o in offs] else 300,
                                  lambda v: set_pref("screen_off", v))))
        self.add(S.row_card(tr("sx_lock"), tr("sx_lock_sub"), pref_switch("lock")))
        sleeps = [(900, mins(15)), (1800, mins(30)), (3600, tr("sx_hour")), (7200, tr("sx_hours").replace("{n}", "2")),
                  (0, tr("sx_never"))]
        self.add(S.row_card(tr("sx_sleep"), tr("sx_sleep_sub"), combo(sleeps, int(p["sleep"]), lambda v: set_pref("sleep", v))))

        self.add(S.label(tr("sx_buttons"), "h2"))
        lid = self.logind("HandleLidSwitch", "udaya-lid.conf", "suspend")
        self.add(S.row_card(tr("sx_lid"), tr("sx_lid_sub"), combo(
            [("suspend", tr("sx_do_sleep")), ("lock", tr("sx_do_lock")), ("ignore", tr("sx_do_nothing"))], lid,
            lambda v: ask_root(self, ["lid", v]))))
        # the desktop handles a short press (/usr/lib/udaya/power-button); holding it turns off
        pk = S.read("power-button", "lock") or "lock"
        self.add(S.row_card(tr("sx_pkey"), tr("sx_pkey_sub2"), combo(
            [("lock", tr("sx_do_lock")), ("menu", tr("sx_do_menu")), ("suspend", tr("sx_do_sleep")), ("poweroff", tr("sx_do_off"))],
            pk if pk in ("lock", "menu", "suspend", "poweroff") else "lock",
            lambda v: S.save("power-button", v))))
        self.end()
        self.timer = QtCore.QTimer(self, interval=20000, timeout=self.shown)

    @staticmethod
    def power_status(out=None):
        out = out if out is not None else S.run("/usr/lib/udaya/power-mode", "status")
        return dict(l.split("=", 1) for l in out.splitlines() if "=" in l)

    def show_mode(self, st):
        speed, turbo = st.get("speed", "100"), st.get("turbo", "on")
        self.mode_now.setText(tr("sx_mode_now").replace("{speed}", speed).replace("{turbo}", tr("cc_on") if turbo == "on" else tr("cc_off")))

    def set_mode(self, v):
        self.mode_now.setText(tr("st_bt_turning").replace("…", "") + "…")
        p = QtCore.QProcess(self)

        def done(*_):
            st = self.power_status(bytes(p.readAllStandardOutput()).decode(errors="replace"))
            if st.get("mode") != v:
                self.mode_now.setText(tr("sx_mode_fail"))
            else:
                self.show_mode(st)
        p.finished.connect(done)
        p.start("pkexec", ["/usr/lib/udaya/power-mode", v])

    @staticmethod
    def logind(key, file, default):
        for f in (Path("/etc/systemd/logind.conf.d") / file, Path("/etc/systemd/logind.conf")):
            try:
                m = re.search(rf"^{key}=(\w+)", f.read_text(), re.M)
                if m:
                    return m.group(1)
            except OSError:
                pass
        return default

    def shown(self):
        b = battery_info()
        self.bat_card.setVisible(b is not None)
        if b:
            st = {"Charging": tr("sx_charging"), "Discharging": tr("sx_onbat"), "Full": tr("sx_full")}.get(b["status"], b["status"])
            self.bat.setText(f"{tr('wg_battery')}: {b['pct']}%  ·  {st}")
            parts = []
            if b["left"]:
                parts.append((tr("sx_left") if b["full_word"] == "empty" else tr("sx_tofull")).replace("{t}", b["left"]))
            if b["health"]:
                parts.append(tr("sx_health").replace("{n}", str(min(100, b["health"]))))
            self.bat_sub.setText("  ·  ".join(parts))
        self.timer.start()

    def hidden(self):
        self.timer.stop()


# ======================================================================= Keyboard, mouse, touchpad
LAYOUTS = [("us", "English (US)"), ("gb", "English (UK)"), ("us(intl)", "English (US, international)"),
           ("in(eng)", "English (India, with ₹)"), ("fr", "Français"), ("de", "Deutsch"), ("es", "Español"),
           ("ara", "العربية"), ("ru", "Русский"), ("jp", "日本語")]


class InputPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_input"), tr("sx_input_sub"))
        p = prefs()
        self.add(S.label(tr("kb_title"), "h2"))

        def layout(v):
            lay, var = (v.split("(")[0], v.split("(")[1].rstrip(")")) if "(" in v else (v, "")
            set_pref("kb_variant", var)
            set_pref("kb_layout", lay)
        cur = p["kb_layout"] + (f"({p['kb_variant']})" if p.get("kb_variant") else "")
        self.add(S.row_card(tr("sx_layout"), tr("kb_sub"), combo(LAYOUTS, cur, layout)))
        self.add(S.row_card(tr("sx_delay"), tr("sx_delay_sub"),
                            slider(200, 800, p["repeat_delay"], lambda v: set_pref("repeat_delay", int(v)))))
        self.add(S.row_card(tr("sx_rate"), tr("sx_rate_sub"),
                            slider(10, 60, p["repeat_rate"], lambda v: set_pref("repeat_rate", int(v)))))
        self.add(S.row_card(tr("sx_numlock"), tr("sx_numlock_sub"), pref_switch("numlock")))
        self.add(S.label(tr("sx_mouse"), "h2"))
        self.add(S.row_card(tr("sx_speed"), tr("sx_speed_sub"),
                            slider(-1, 1, p["sensitivity"], lambda v: set_pref("sensitivity", round(v, 2)), 100)))
        self.add(S.row_card(tr("sx_mnatural"), tr("sx_mnatural_sub"), pref_switch("mouse_natural")))
        self.add(S.row_card(tr("sx_lefthand"), tr("sx_lefthand_sub"), pref_switch("left_handed")))
        self.add(S.label(tr("sx_touchpad"), "h2"))
        self.add(S.row_card(tr("sx_tap"), tr("sx_tap_sub"), pref_switch("tp_tap")))
        self.add(S.row_card(tr("sx_tnatural"), tr("sx_tnatural_sub"), pref_switch("tp_natural")))
        self.add(S.row_card(tr("sx_dwt"), tr("sx_dwt_sub"), pref_switch("tp_dwt")))
        self.add(S.row_card(tr("sx_scroll"), tr("sx_scroll_sub"),
                            slider(0.3, 2.0, p["tp_scroll"], lambda v: set_pref("tp_scroll", round(v, 2)), 100)))
        self.add(S.row_card(tr("sx_swipe"), tr("sx_swipe_sub"), pref_switch("swipe")))
        row = QtWidgets.QHBoxLayout()
        row.addWidget(S.button(tr("k_title"), cb=lambda: S.detach(*S.SHELL, "keys", "toggle")))
        row.addStretch(1)
        self.lay.addLayout(row)
        self.end()


# ======================================================================= Notifications
class DockPage(S.Page):
    """Desktop and Dock: Stage Manager, like a Mac's (the desktop follows these files live)."""
    def __init__(self):
        super().__init__(tr("sx_dock"), tr("sx_dock_sub"))
        self.add(S.label(tr("sx_windows"), "h2"))
        self.sm = S.switch(flag("stage-manager") == "1")
        self.sm.clicked.connect(self.set_sm)
        self.add(S.row_card(tr("cc_stage"), tr("sx_stage_sub"), self.sm))
        rec = S.switch(flag("stage-recent", "1") != "0")
        rec.clicked.connect(lambda on: S.save("stage-recent", "1" if on else "0"))
        self.r1 = self.add(S.row_card(tr("sx_stage_recent"), tr("sx_stage_recent_sub"), rec))
        self.r2 = self.add(S.row_card(tr("sx_stage_group"), tr("sx_stage_group_sub"),
                                      combo([("all", tr("sx_stage_all")), ("one", tr("sx_stage_one"))], flag("stage-group", "all"),
                                            lambda v: S.save("stage-group", v))))
        self.add(S.label(tr("sx_stage_tip"), "note"))
        self.end()
        self.opts()

    def set_sm(self, on):
        S.save("stage-manager", "1" if on else "0")
        self.opts()

    def opts(self):
        for w in (self.r1, self.r2):
            w.setEnabled(self.sm.isChecked())


class NotifyPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_notify"), tr("sx_notify_sub"))
        self.dnd = S.switch(flag("silent") == "1")
        self.dnd.clicked.connect(lambda on: S.save("silent", "1" if on else "0"))
        self.add(S.row_card(tr("sx_dnd"), tr("sx_dnd_sub"), self.dnd))
        times = [(4000, tr("sx_sec").replace("{n}", "4")), (6000, tr("sx_sec").replace("{n}", "6")),
                 (10000, tr("sx_sec").replace("{n}", "10")), (0, tr("sx_untilclosed"))]
        cur = int(flag("notify-time", "6000") or 6000)
        self.add(S.row_card(tr("sx_ntime"), tr("sx_ntime_sub"), combo(times, cur, lambda v: S.save("notify-time", str(v)))))
        self.add(S.label(tr("sx_apps"), "h2"))
        self.add(S.label(tr("sx_apps_sub"), "note"))
        self.box = QtWidgets.QVBoxLayout()
        self.box.setSpacing(10)
        self.lay.addLayout(self.box)
        self.empty = self.add(S.label(tr("sx_noapps"), "note"))
        self.end()

    def shown(self):
        self.dnd.setChecked(flag("silent") == "1")
        while self.box.count():
            w = self.box.takeAt(0).widget()
            if w:
                w.deleteLater()
        apps = [a for a in S.read("notify-apps").splitlines() if a.strip()]
        muted = set(S.read("notify-muted").splitlines())
        self.empty.setVisible(not apps)
        for a in sorted(set(apps), key=str.lower):
            b = S.switch(a not in muted)
            b.clicked.connect(lambda on, a=a: self.mute(a, not on))
            self.box.addWidget(S.row_card(a, "", b))

    def mute(self, app, off):
        m = set(x for x in S.read("notify-muted").splitlines() if x)
        (m.add if off else m.discard)(app)
        S.save("notify-muted", "\n".join(sorted(m)))


# ======================================================================= Users and password
def people():
    out = []
    sudo = set(grp.getgrnam("sudo").gr_mem) if "sudo" in {g.gr_name for g in grp.getgrall()} else set()
    for u in pwd.getpwall():
        if 1000 <= u.pw_uid < 60000 and not u.pw_shell.endswith(("nologin", "/false")):
            out.append({"name": u.pw_name, "full": u.pw_gecos.split(",")[0] or u.pw_name, "admin": u.pw_name in sudo,
                        "home": u.pw_dir})
    return out


def round_pic(path, size, letter, color):
    pm = QtGui.QPixmap(size, size)
    pm.fill(Qt.GlobalColor.transparent)
    p = QtGui.QPainter(pm)
    p.setRenderHint(QtGui.QPainter.RenderHint.Antialiasing)
    clip = QtGui.QPainterPath()
    clip.addEllipse(0, 0, size, size)
    p.setClipPath(clip)
    img = QtGui.QImage(str(path)) if path and Path(path).exists() else QtGui.QImage()
    if not img.isNull():
        img = img.scaled(size, size, Qt.AspectRatioMode.KeepAspectRatioByExpanding, Qt.TransformationMode.SmoothTransformation)
        p.drawImage((size - img.width()) // 2, (size - img.height()) // 2, img)
    else:
        g = QtGui.QLinearGradient(0, 0, size, size)
        g.setColorAt(0, QtGui.QColor("#ffd16b"))
        g.setColorAt(1, QtGui.QColor(color))
        p.fillRect(0, 0, size, size, g)
        f = p.font()
        f.setPixelSize(int(size * 0.42))
        f.setBold(True)
        p.setFont(f)
        p.setPen(QtGui.QColor("#1a1430"))
        p.drawText(QtCore.QRect(0, 0, size, size), Qt.AlignmentFlag.AlignCenter, letter.upper())
    p.end()
    return pm


class PasswordDialog(QtWidgets.QDialog):
    def __init__(self, parent, title, with_name=False):
        super().__init__(parent)
        self.setWindowTitle(title)
        self.setMinimumWidth(420)
        v = QtWidgets.QVBoxLayout(self)
        v.setContentsMargins(24, 20, 24, 20)
        v.addWidget(S.label(title, "h2"))
        form = QtWidgets.QFormLayout()
        self.full = QtWidgets.QLineEdit()
        self.user = QtWidgets.QLineEdit()
        self.admin = QtWidgets.QCheckBox(tr("sx_admin_can"))
        if with_name:
            form.addRow(tr("sx_fullname"), self.full)
            form.addRow(tr("sx_username"), self.user)
            self.full.textChanged.connect(lambda t: self.user.setText(re.sub(r"[^a-z0-9]", "", t.lower().split(" ")[0])[:16]))
        self.pw1 = QtWidgets.QLineEdit()
        self.pw2 = QtWidgets.QLineEdit()
        for e in (self.pw1, self.pw2):
            e.setEchoMode(QtWidgets.QLineEdit.EchoMode.Password)
        form.addRow(tr("sx_newpw"), self.pw1)
        form.addRow(tr("sx_newpw2"), self.pw2)
        v.addLayout(form)
        if with_name:
            v.addWidget(self.admin)
        self.err = S.label("", "note")
        v.addWidget(self.err)
        row = QtWidgets.QHBoxLayout()
        row.addStretch(1)
        row.addWidget(S.button(tr("cancel"), cb=self.reject))
        row.addWidget(S.button(tr("sx_save"), True, self.check))
        v.addLayout(row)
        self.with_name = with_name

    def check(self):
        if self.with_name and not re.fullmatch(r"[a-z_][a-z0-9_-]{0,31}", self.user.text()):
            self.err.setText(tr("sx_baduser"))
        elif len(self.pw1.text()) < 4:
            self.err.setText(tr("sx_shortpw"))
        elif self.pw1.text() != self.pw2.text():
            self.err.setText(tr("sx_pwmatch"))
        else:
            self.accept()


class UsersPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_users"), tr("sx_users_sub"))
        self.me = pwd.getpwuid(os.getuid())
        f, lay = S.card()
        self.pic = QtWidgets.QLabel()
        lay.addWidget(self.pic)
        col = QtWidgets.QVBoxLayout()
        self.full = QtWidgets.QLineEdit(self.me.pw_gecos.split(",")[0] or self.me.pw_name)
        self.full.setMaximumWidth(320)
        self.full.editingFinished.connect(self.rename)
        col.addWidget(self.full)
        col.addWidget(S.label(f"{self.me.pw_name}  ·  " + (tr("sx_admin") if any(p['name'] == self.me.pw_name and p['admin'] for p in people()) else tr("sx_standard")), "cardSub"))
        btns = T.FlowLayout()
        btns.addWidget(S.button(tr("sx_photo"), cb=self.photo))
        btns.addWidget(S.button(tr("sx_chpw"), True, self.password))
        col.addLayout(btns)
        lay.addLayout(col, 1)
        self.add(f)
        self.add(S.label(tr("sx_others"), "h2"))
        self.box = QtWidgets.QVBoxLayout()
        self.box.setSpacing(10)
        self.lay.addLayout(self.box)
        row = QtWidgets.QHBoxLayout()
        row.addWidget(S.button(tr("sx_adduser"), cb=self.add_user))
        row.addStretch(1)
        self.lay.addLayout(row)
        self.add(S.label(tr("sx_users_note"), "note"))
        self.end()

    def shown(self):
        self.pic.setPixmap(round_pic(HOME / ".face", 84, self.me.pw_name[0], U.palette()["accent"]))
        while self.box.count():
            w = self.box.takeAt(0).widget()
            if w:
                w.deleteLater()
        others = [p for p in people() if p["name"] != self.me.pw_name]
        if not others:
            self.box.addWidget(S.label(tr("sx_noothers"), "note"))
        for p in others:
            btns = QtWidgets.QWidget()
            h = QtWidgets.QHBoxLayout(btns)
            h.setContentsMargins(0, 0, 0, 0)
            h.setSpacing(8)
            # Switch user, like a Mac: your screen locks, your apps keep running, their screen opens
            h.addWidget(S.button(tr("pw_switch"), True, lambda _c=False, p=p: self.switch_to(p)))
            h.addWidget(S.button(tr("sx_remove"), cb=lambda _c=False, p=p: self.remove(p)))
            self.box.addWidget(S.row_card(p["full"], f"{p['name']}  ·  {tr('sx_admin') if p['admin'] else tr('sx_standard')}", btns))

    def switch_to(self, p):
        # the desktop locks this screen first, then opens theirs (/usr/lib/udaya/switch-user)
        import subprocess
        try:
            ok = subprocess.run(["qs", "-p", "/usr/share/udaya-shell", "ipc", "call", "lock", "switchTo", p["name"]],
                                capture_output=True, timeout=5).returncode == 0
        except (OSError, subprocess.SubprocessError):
            ok = False
        if not ok:
            S.detach("env", "SHELL=/bin/sh", "pkexec", "/usr/lib/udaya/switch-user", p["name"])

    def rename(self):
        name = self.full.text().strip()
        if name and name != (self.me.pw_gecos.split(",")[0] or self.me.pw_name):
            ask_root(self, ["realname", self.me.pw_name, name])

    def photo(self):
        f, _ = QtWidgets.QFileDialog.getOpenFileName(self, tr("sx_photo"), str(HOME / "Pictures"),
                                                     "Images (*.png *.jpg *.jpeg *.webp)")
        if not f:
            return
        img = QtGui.QImage(f)
        if img.isNull():
            return
        side = min(img.width(), img.height())
        img = img.copy((img.width() - side) // 2, (img.height() - side) // 2, side, side).scaled(
            256, 256, Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
        img.save(str(HOME / ".face"), "PNG")
        self.shown()
        ask_root(self, ["avatar", self.me.pw_name, str(HOME / ".face")])     # for the login screen

    def password(self):
        d = PasswordDialog(self, tr("sx_chpw"))
        if d.exec():
            ask_root(self, ["setpw", self.me.pw_name], d.pw1.text(),
                     lambda ok, out: info(self, ok, tr("sx_pwdone"), out))

    def add_user(self):
        d = PasswordDialog(self, tr("sx_adduser"), with_name=True)
        if d.exec():
            ask_root(self, ["adduser", d.user.text(), d.full.text() or d.user.text(),
                            "admin" if d.admin.isChecked() else "standard"], d.pw1.text(),
                     lambda ok, out: (info(self, ok, tr("sx_userdone"), out), self.shown()))

    def remove(self, p):
        q = QtWidgets.QMessageBox.question(self, tr("sx_remove"), tr("sx_remove_q").replace("{name}", p["full"]))
        if q == QtWidgets.QMessageBox.StandardButton.Yes:
            ask_root(self, ["deluser", p["name"]], done=lambda ok, out: (info(self, ok, tr("sx_removed"), out), self.shown()))


# ======================================================================= Default apps
KINDS = [("sx_web", ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"]),
         ("sx_mail", ["x-scheme-handler/mailto"]),
         ("sx_files", ["inode/directory"]),
         ("sx_music", ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/aac"]),
         ("sx_video", ["video/mp4", "video/x-matroska", "video/webm", "video/x-msvideo", "video/quicktime"]),
         ("sx_photos", ["image/jpeg", "image/png", "image/webp", "image/gif", "image/bmp"]),
         ("sx_pdf", ["application/pdf"]),
         ("sx_textf", ["text/plain", "text/markdown"]),
         ("sx_zip", ["application/zip", "application/x-7z-compressed", "application/x-tar", "application/gzip",
                     "application/x-rar"])]


APP_DIRS = [HOME / ".local/share/applications", HOME / ".local/share/flatpak/exports/share/applications",
            Path("/var/lib/flatpak/exports/share/applications"), Path("/usr/local/share/applications"),
            Path("/usr/share/applications")]
MIMEAPPS = [U.CONFIG / "mimeapps.list", Path("/etc/xdg/mimeapps.list"), Path("/usr/share/applications/mimeapps.list")]


def desktop_entries():
    """{file name: (Name, [mime types])} for every app that can be shown."""
    out = {}
    for d in reversed(APP_DIRS):          # earlier folders win
        for f in d.glob("*.desktop") if d.is_dir() else []:
            try:
                t = f.read_text(errors="replace")
            except OSError:
                continue
            main = t.split("\n[", 1)[0]
            if re.search(r"^(NoDisplay|Hidden)=true", main, re.M) or not re.search(r"^Type=Application", main, re.M):
                if f.name in out:
                    del out[f.name]
                continue
            name = re.search(r"^Name=(.+)$", main, re.M)
            mimes = re.search(r"^MimeType=(.+)$", main, re.M)
            ms = mimes.group(1).strip(";").split(";") if mimes else []
            cats = re.search(r"^Categories=(.+)$", main, re.M)
            cats = cats.group(1) if cats else ""
            # a browser that forgot to say it opens links (Tor Browser's launcher does) is still a browser
            if "WebBrowser" in cats or re.search(r"^Name=.*\b(Browser|Chrome|Chromium|Brave|Firefox)\b", main, re.M):
                ms = ms + [m for m in ("x-scheme-handler/http", "x-scheme-handler/https", "text/html") if m not in ms]
            if "Email" in cats and "x-scheme-handler/mailto" not in ms:
                ms.append("x-scheme-handler/mailto")
            out[f.name] = (name.group(1).strip() if name else f.stem, ms)
    return out


def defaults():
    """mime -> app.desktop, from the mimeapps.list files (yours first)."""
    import configparser
    out = {}
    for f in reversed(MIMEAPPS):
        cp = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
        cp.optionxform = str
        try:
            cp.read(f, encoding="utf-8")
        except (configparser.Error, UnicodeDecodeError):
            continue
        if cp.has_section("Default Applications"):
            for k, v in cp.items("Default Applications"):
                first = v.strip(";").split(";")[0]
                if first:
                    out[k] = first
    return out


def set_default(mimes, app):
    """Write [Default Applications] in ~/.config/mimeapps.list (keeps everything else in it)."""
    import configparser
    f = U.CONFIG / "mimeapps.list"
    cp = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    cp.optionxform = str
    try:
        cp.read(f, encoding="utf-8")
    except (configparser.Error, UnicodeDecodeError):
        pass
    if not cp.has_section("Default Applications"):
        cp.add_section("Default Applications")
    for m in mimes:
        cp.set("Default Applications", m, app + ";")
    # the app also goes first in [Added Associations], which some apps read instead
    if not cp.has_section("Added Associations"):
        cp.add_section("Added Associations")
    for m in mimes:
        old = [a for a in (cp.get("Added Associations", m, fallback="").strip(";").split(";")) if a and a != app]
        cp.set("Added Associations", m, ";".join([app] + old) + ";")
    f.parent.mkdir(parents=True, exist_ok=True)
    with f.open("w") as fh:
        cp.write(fh, space_around_delimiters=False)
    # a desktop-specific list would win over ours: keep it in step
    for g in (U.CONFIG / "hyprland-mimeapps.list", HOME / ".local/share/applications/mimeapps.list"):
        if g.exists():
            try:
                g.unlink()
            except OSError:
                pass
    if "x-scheme-handler/http" in mimes:
        S.run("xdg-settings", "set", "default-web-browser", app, timeout=5)
        for m in ("x-scheme-handler/about", "x-scheme-handler/unknown", "application/xhtml+xml"):
            S.run("xdg-mime", "default", app, m, timeout=5)


class AppsPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_defaults"), tr("sx_defaults_sub"))
        self.rows = []
        for key, mimes in KINDS:
            c = QtWidgets.QComboBox()
            c.setMinimumWidth(240)
            c.activated.connect(lambda i, c=c, mimes=mimes: self.pick(c, mimes))
            self.rows.append((c, mimes))
            self.add(S.row_card(tr(key), "", c))
        self.end()

    def shown(self):
        # read again every time: an app installed a minute ago shows up straight away
        apps, cur = desktop_entries(), defaults()
        self.apps = apps
        for c, mimes in self.rows:
            web = "x-scheme-handler/http" in mimes
            want = [m for m in mimes if not web or m.startswith("x-scheme-handler/")]   # a text editor that reads .html is no browser
            can = [a for a, (_n, ms) in apps.items() if any(m in ms for m in want) and a != "org.udaya.install-package.desktop"]
            default = next((cur[m] for m in mimes if cur.get(m) in apps), "")
            if default and default not in can:
                can.insert(0, default)
            can.sort(key=lambda a: apps[a][0].lower())
            c.clear()
            c.setEnabled(bool(can))
            if not can:
                c.addItem(tr("sx_noapp"), "")
            names = [apps[a][0] for a in can]
            for a in can:
                n = apps[a][0]
                # two apps with one name (Firefox from Debian and from Flathub): say which
                c.addItem(n + ("  (" + ("Flathub" if a.count(".") >= 3 else "Debian") + ")" if names.count(n) > 1 else ""), a)
                if a == default:
                    c.setCurrentIndex(c.count() - 1)
            if can:
                c.insertSeparator(c.count())
                c.addItem(tr("sx_otherapp"), "__other__")
            c.setProperty("was", c.currentIndex())

    def pick(self, c, mimes):
        app = c.currentData()
        if app == "__other__":
            names = sorted(((n, a) for a, (n, _m) in self.apps.items() if a != "org.udaya.install-package.desktop"),
                           key=lambda x: x[0].lower())
            got, ok = QtWidgets.QInputDialog.getItem(self, tr("sx_otherapp"), tr("sx_otherapp_sub"), [n for n, _a in names], 0, False)
            if not ok:
                c.setCurrentIndex(c.property("was") or 0)
                return
            app = dict((n, a) for n, a in names)[got]
            set_default(mimes, app)
            self.shown()
            return
        if app:
            set_default(mimes, app)
            c.setProperty("was", c.currentIndex())
            # check it took: what the system now opens for this kind
            got = S.run("xdg-mime", "query", "default", mimes[0], timeout=5).strip()
            if got and got != app:
                QtWidgets.QMessageBox.warning(self, tr("sx_defaults"), tr("sx_default_fail").replace("{app}", self.apps.get(app, (app,))[0]))


# ======================================================================= Privacy
def camera_users():
    names = set()
    for p in Path("/proc").iterdir():
        if not p.name.isdigit():
            continue
        try:
            for fd in (p / "fd").iterdir():
                if os.readlink(fd).startswith("/dev/video"):
                    names.add((p / "comm").read_text().strip())
                    break
        except OSError:
            continue
    return sorted(names)


def mic_users():
    try:
        nodes = json.loads(S.run("pw-dump", timeout=5) or "[]")
    except ValueError:
        return []
    out = set()
    for n in nodes:
        props = ((n.get("info") or {}).get("props") or {})
        if props.get("media.class") == "Stream/Input/Audio":
            out.add(props.get("application.name") or props.get("node.name") or "?")
    return sorted(out)


class PrivacyPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_privacy"), tr("sx_privacy_sub"))
        self.cam = S.label("", "cardSub")
        self.mic = S.label("", "cardSub")
        for t, w in ((tr("sx_camera"), self.cam), (tr("sx_mic"), self.mic)):
            f, lay = S.card()
            col = QtWidgets.QVBoxLayout()
            col.addWidget(S.label(t, "cardTitle"))
            col.addWidget(w)
            lay.addLayout(col, 1)
            self.add(f)
        self.add(S.label(tr("pv_dot"), "note"))
        # apps you allowed (Flathub apps ask first, through the system's permission store)
        self.add(S.label(tr("pv_allowed"), "h2"))
        self.allowed = QtWidgets.QVBoxLayout()
        self.allowed.setSpacing(10)
        self.lay.addLayout(self.allowed)
        # your files: other people on this computer can't open them
        self.add(S.label(tr("pv_files"), "h2"))
        self.home_sw = S.switch((HOME.stat().st_mode & 0o077) == 0)
        self.home_sw.clicked.connect(self.set_home)
        card = S.row_card(tr("pv_home"), tr("pv_home_sub"), self.home_sw)
        self.home_sub = card.findChildren(QtWidgets.QLabel)[-1]
        self.add(card)
        self.add(S.label(tr("sx_history"), "h2"))
        rec = S.switch(flag("recent", "1") != "0")
        rec.clicked.connect(self.set_recent)
        self.add(S.row_card(tr("sx_recent"), tr("sx_recent_sub"), rec))
        self.add(S.row_card(tr("sx_clearrecent"), tr("sx_clearrecent_sub"), S.button(tr("sx_clear"), cb=self.clear_recent)))
        days = [(0, tr("sx_never")), (7, tr("sx_days").replace("{n}", "7")), (30, tr("sx_days").replace("{n}", "30")),
                (90, tr("sx_days").replace("{n}", "90"))]
        self.add(S.row_card(tr("sx_trashauto"), tr("sx_trashauto_sub"),
                            combo(days, int(flag("trash-days", "0") or 0), lambda v: S.save("trash-days", str(v)))))
        self.add(S.label(tr("sx_location"), "h2"))
        self.add(S.row_card(tr("sx_loc"), tr("sx_loc_sub"),
                            S.button(tr("st_city"), cb=lambda: S.detach("udaya-settings", "--page", "language"))))
        self.add(S.label(tr("pv_nothing"), "note"))
        self.end()
        self.timer = QtCore.QTimer(self, interval=3000, timeout=self.refresh)

    def refresh(self):
        c, m = camera_users(), mic_users()
        self.cam.setText(tr("sx_inuse").replace("{apps}", ", ".join(c)) if c else tr("sx_notinuse"))
        self.mic.setText(tr("sx_inuse").replace("{apps}", ", ".join(m)) if m else tr("sx_notinuse"))

    def shown(self):
        self.refresh()
        self.timer.start()
        self.fill_allowed()
        self.show_home()

    def show_home(self):
        private = (HOME.stat().st_mode & 0o077) == 0
        self.home_sw.blockSignals(True)
        self.home_sw.setChecked(private)
        self.home_sw.blockSignals(False)
        self.home_sub.setText(tr("pv_home_on" if private else "pv_home_off").replace("{dir}", str(HOME)))

    def hidden(self):
        self.timer.stop()

    # ---- apps allowed to use the camera / know the location / record the screen
    PERMS = [("devices", "camera", "pv_cam_app"), ("location", "location", "pv_loc_app"),
             ("screenshot", "screenshot", "pv_shot_app"), ("background", "background", "pv_bg_app")]

    def fill_allowed(self):
        while self.allowed.count():
            w = self.allowed.takeAt(0).widget()
            if w:
                w.deleteLater()
        names = {a.removesuffix(".desktop"): n for a, (n, _m) in desktop_entries().items()}
        rows = 0
        for table, ident, key in self.PERMS:
            out = S.run("flatpak", "permissions", table, ident, timeout=5)
            for line in out.splitlines():
                f = line.split()
                if len(f) < 4 or f[0] != table or f[1] != ident or not f[2]:
                    continue
                app = f[2]
                ok = f[3].strip("[]',") == "yes"
                sw = S.switch(ok)
                sw.clicked.connect(lambda on, t=table, i=ident, a=app: S.run(
                    "flatpak", "permission-set", t, i, a, "yes" if on else "no", timeout=5))
                self.allowed.addWidget(S.row_card(names.get(app, app.split(".")[-1]), tr(key), sw))
                rows += 1
        if not rows:
            self.allowed.addWidget(S.label(tr("pv_none"), "note"))

    def set_home(self, on):
        # only you (on) or everyone on this computer may look in (off): no password needed, it's yours
        try:
            HOME.chmod(0o700 if on else 0o755)
            # folders others were given before (Public, Shared) stay as they were: only the door is locked
        except OSError:
            pass
        self.show_home()

    def set_recent(self, on):
        S.save("recent", "1" if on else "0")
        S.run("gsettings", "set", "org.gnome.desktop.privacy", "remember-recent-files", "true" if on else "false")
        for g in ("gtk-3.0", "gtk-4.0"):
            f = U.CONFIG / g / "settings.ini"
            try:
                t = f.read_text() if f.exists() else "[Settings]\n"
                t = re.sub(r"^gtk-recent-files-enabled=.*\n?", "", t, flags=re.M)
                t = t.replace("[Settings]\n", f"[Settings]\ngtk-recent-files-enabled={'true' if on else 'false'}\n", 1)
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_text(t)
            except OSError:
                pass
        if not on:
            self.clear_recent(quiet=True)

    def clear_recent(self, quiet=False):
        for g in (U.UDAYA / "reader-recent.txt",):          # Udaya Reader keeps its own list
            try:
                g.write_text("")
            except OSError:
                pass
        f = HOME / ".local/share/recently-used.xbel"
        try:
            f.write_text('<?xml version="1.0" encoding="UTF-8"?>\n<xbel version="1.0"\n      xmlns:bookmark='
                         '"http://www.freedesktop.org/standards/desktop-bookmarks"\n      xmlns:mime='
                         '"http://www.freedesktop.org/standards/shared-mime-info"\n></xbel>\n')
        except OSError:
            pass
        if not quiet:
            QtWidgets.QMessageBox.information(self, tr("sx_privacy"), tr("sx_cleared"))


# ======================================================================= Storage
SPACE = [("Documents", "sx_docs", "#4c8dff"), ("Downloads", "sx_downloads", "#36c98a"), ("Pictures", "sx_pics", "#ff9f45"),
         ("Videos", "sx_vids", "#b36bff"), ("Music", "sx_musicf", "#ff6b88"), ("Desktop", "sx_desktop", "#2ec5c5")]


class Bar(QtWidgets.QWidget):
    """One wide bar split into coloured parts: [(fraction, colour)]."""
    def __init__(self):
        super().__init__()
        self.parts = []
        self.setMinimumHeight(22)

    def paintEvent(self, _e):
        p = QtGui.QPainter(self)
        p.setRenderHint(QtGui.QPainter.RenderHint.Antialiasing)
        r = QtCore.QRectF(self.rect()).adjusted(0, 2, 0, -2)
        path = QtGui.QPainterPath()
        path.addRoundedRect(r, 9, 9)
        p.setClipPath(path)
        p.fillRect(r, QtGui.QColor(U.mix(U.palette()["bg"], U.palette()["text"], 0.14)))
        x = r.x()
        for frac, col in self.parts:
            w = r.width() * frac
            p.fillRect(QtCore.QRectF(x, r.y(), w, r.height()), QtGui.QColor(col))
            x += w
        p.end()


class StoragePage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_storage"), tr("sx_storage_sub"))
        self.total = S.label("", "h2")
        self.add(self.total)
        self.bar = self.add(Bar())
        self.legend = QtWidgets.QGridLayout()
        self.legend.setHorizontalSpacing(24)
        self.lay.addLayout(self.legend)
        self.add(S.label(tr("sx_cleanup"), "h2"))
        self.trash_btn = S.button(tr("sx_empty"), cb=self.empty_trash)
        self.trash_card = self.add(S.row_card(tr("sx_trash"), "", self.trash_btn))
        self.cache_btn = S.button(tr("sx_clear"), cb=self.clear_cache)
        self.cache_card = self.add(S.row_card(tr("sx_cache"), "", self.cache_btn))
        self.add(S.row_card(tr("sx_unused"), tr("sx_unused_sub"), S.button(tr("sx_clean"), cb=self.clean)))
        self.add(S.label(tr("sx_big"), "h2"))
        self.big = QtWidgets.QVBoxLayout()
        self.big.setSpacing(8)
        self.lay.addLayout(self.big)
        self.end()
        self.busy = False

    def card_sub(self, card, text):
        subs = card.findChildren(QtWidgets.QLabel, "cardSub")
        if subs:
            subs[0].setText(text)
        else:
            card.layout().itemAt(0).layout().addWidget(S.label(text, "cardSub"))

    def shown(self):
        if self.busy:
            return
        self.busy = True
        st = os.statvfs("/")
        total, free = st.f_blocks * st.f_frsize, st.f_bavail * st.f_frsize
        self.total.setText(tr("sx_used").replace("{u}", human(total - free)).replace("{t}", human(total))
                           .replace("{f}", human(free)))
        dirs = " ".join(f'"{HOME / d}"' for d, *_ in SPACE)
        cmd = (f'du -sb {dirs} "{HOME}" "{HOME}/.local/share/Trash" "{HOME}/.cache" "{HOME}/.local/share/flatpak" 2>/dev/null;'
               f' echo ===; find "{HOME}" -xdev -type f -size +150M -not -path "*/.local/share/flatpak/*" '
               f'-not -path "*/.cache/*" -printf "%s\\t%p\\n" 2>/dev/null | sort -rn | head -n 8')
        self.job(["sh", "-c", cmd], lambda _c, out: self.got(out, total, free))

    def got(self, out, total, free):
        self.busy = False
        du, _, big = out.partition("===")
        size = {}
        for line in du.strip().splitlines():
            n, _, p = line.partition("\t")
            if n.isdigit():
                size[p] = int(n)
        home = size.get(str(HOME), 0)
        parts, shown = [], 0
        while self.legend.count():
            w = self.legend.takeAt(0).widget()
            if w:
                w.deleteLater()
        rows = [(tr(k), size.get(str(HOME / d), 0), c) for d, k, c in SPACE]
        apps = size.get(str(HOME / ".local/share/flatpak"), 0)
        rows.append((tr("sx_appsdata"), apps, "#8f9bb8"))
        other = max(0, home - sum(r[1] for r in rows))
        rows.append((tr("sx_otherhome"), other, "#6b7590"))
        rows.append((tr("sx_system"), max(0, total - free - home), "#8a7cf0"))
        for i, (name, n, col) in enumerate(rows):
            parts.append((n / total if total else 0, col))
            shown += n
            dot = QtWidgets.QLabel(f'<span style="color:{col}">●</span>  {name}  <b>{human(n)}</b>')
            self.legend.addWidget(dot, i // 3, i % 3)
        self.bar.parts = parts
        self.bar.update()
        t, c = size.get(str(HOME / ".local/share/Trash"), 0), size.get(str(HOME / ".cache"), 0)
        self.card_sub(self.trash_card, human(t))
        self.trash_btn.setEnabled(t > 4096)
        self.card_sub(self.cache_card, human(c) + "  ·  " + tr("sx_cache_sub"))
        while self.big.count():
            w = self.big.takeAt(0).widget()
            if w:
                w.deleteLater()
        lines = [l for l in big.strip().splitlines() if "\t" in l]
        if not lines:
            self.big.addWidget(S.label(tr("sx_nobig"), "note"))
        for l in lines:
            n, _, p = l.partition("\t")
            b = S.button(tr("sx_show"), cb=lambda _c=False, p=p: S.detach("udaya-files", "--select", p))
            self.big.addWidget(S.row_card(Path(p).name, f"{human(int(n))}  ·  {str(Path(p).parent).replace(str(HOME), '~', 1)}", b))

    def empty_trash(self):
        if QtWidgets.QMessageBox.question(self, tr("sx_trash"), tr("sx_empty_q")) != QtWidgets.QMessageBox.StandardButton.Yes:
            return
        self.job(["sh", "-c", f'rm -rf "{HOME}/.local/share/Trash/files/"* "{HOME}/.local/share/Trash/files/".[!.]* '
                              f'"{HOME}/.local/share/Trash/info/"* 2>/dev/null; true'], lambda *_: self.shown())

    def clear_cache(self):
        # keeps Udaya's own small files and the font cache; everything else here is rebuilt when needed
        self.job(["sh", "-c", f'cd "{HOME}/.cache" && find . -mindepth 1 -maxdepth 1 ! -name udaya ! -name fontconfig '
                              f'-exec rm -rf {{}} + 2>/dev/null; true'], lambda *_: self.shown())

    def clean(self):
        self.job(["sh", "-c", "flatpak uninstall --user --unused -y --noninteractive 2>/dev/null; true"])
        ask_root(self, ["clean"], done=lambda ok, out: (info(self, ok, tr("sx_cleandone"), out), self.shown()))


# ======================================================================= Accessibility
class A11yPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_a11y"), tr("sx_a11y_sub"))
        p = prefs()
        sizes = [("1.0", tr("sx_normal")), ("1.15", tr("sx_large")), ("1.3", tr("sx_larger"))]
        self.add(S.row_card(tr("sx_text"), tr("sx_text_sub"), combo(sizes, flag("textscale", "1.0"), self.text)))
        con = S.switch(flag("contrast") == "1")
        con.clicked.connect(lambda on: (S.save("contrast", "1" if on else "0"), self.restyle()))
        self.add(S.row_card(tr("sx_contrast"), tr("sx_contrast_sub"), con))
        lite = S.switch(flag("lite") == "1")
        lite.clicked.connect(lambda on: S.save("lite", "1" if on else "0"))
        self.add(S.row_card(tr("sx_motion"), tr("sx_motion_sub"), lite))
        self.add(S.label(tr("sx_seeing"), "h2"))
        cur = [(24, tr("sx_normal")), (32, tr("sx_large")), (48, tr("sx_larger"))]
        self.add(S.row_card(tr("sx_pointer"), tr("sx_pointer_sub"),
                            combo(cur, int(p["cursor_size"]), lambda v: set_pref("cursor_size", v))))
        self.zoom = slider(1.0, 3.0, p["zoom"], lambda v: set_pref("zoom", round(v, 2)), 100)
        self.add(S.row_card(tr("sx_zoom"), tr("sx_zoom_sub"), self.zoom))
        self.end()

    def text(self, v):
        S.save("textscale", v)
        S.run("gsettings", "set", "org.gnome.desktop.interface", "text-scaling-factor", v)
        self.restyle()

    def restyle(self):
        QtWidgets.QApplication.instance().setStyleSheet(U.qss())


# ======================================================================= Lock screen
PREVIEWS = Path("/usr/share/udaya/previews")


def rounded(pm, w, h, r=12):
    """Crop a picture to fill w x h, with rounded corners."""
    pm = pm.scaled(w, h, QtCore.Qt.AspectRatioMode.KeepAspectRatioByExpanding, QtCore.Qt.TransformationMode.SmoothTransformation)
    out = QtGui.QPixmap(w, h)
    out.fill(QtCore.Qt.GlobalColor.transparent)
    q = QtGui.QPainter(out)
    q.setRenderHint(QtGui.QPainter.RenderHint.Antialiasing)
    clip = QtGui.QPainterPath()
    clip.addRoundedRect(QtCore.QRectF(0, 0, w, h), r, r)
    q.setClipPath(clip)
    q.drawPixmap((w - pm.width()) // 2, (h - pm.height()) // 2, pm)
    q.end()
    return out


def shipped(name, w=232, h=130):
    """A real screenshot of it, made when Udaya was built (None if there is none)."""
    f = PREVIEWS / f"{name}.jpg"
    if f.exists():
        pm = QtGui.QPixmap(str(f))
        if not pm.isNull():
            return rounded(pm, w, h)
    return None


def saver_thumb(kind, w=232, h=130):
    got = shipped("saver-" + kind, w, h)
    if got:
        return got
    if kind != "text":
        return lock_thumb(kind, w, h, clock=False)
    img = QtGui.QPixmap(w, h)
    img.fill(QtGui.QColor("#000000"))
    p = QtGui.QPainter(img)
    f = QtGui.QFont("JetBrains Mono")
    f.setPixelSize(15)
    f.setBold(True)
    p.setFont(f)
    th = U.load_theme()
    p.setPen(QtGui.QColor(th.get("accent", "#ff8a4c")))
    p.drawText(QtCore.QRectF(0, 0, w, h), QtCore.Qt.AlignmentFlag.AlignCenter, "█ █ ██  ███ █ █ ███\n█ █ █ █ █▄█  █  █▄█\n▀▀▀ ██  █ █  █  █ █")
    p.end()
    return rounded(img, w, h)


def lock_thumb(style, w=232, h=130, clock=True):
    """A small picture of each lock screen style: a real screenshot when Udaya ships one,
    else a painted sketch (your wallpaper and your photos are always drawn from the real files)."""
    if style not in ("desktop", "photos", "tahoe"):
        got = shipped("lock-" + style, w, h) if clock else None
        if got:
            return got
    img = QtGui.QPixmap(w, h)
    img.fill(QtGui.QColor("#000000"))
    p = QtGui.QPainter(img)
    p.setRenderHint(QtGui.QPainter.RenderHint.Antialiasing)
    th = U.load_theme()
    acc = QtGui.QColor(th.get("accent", "#ff8a4c"))

    def vgrad(*stops):
        g = QtGui.QLinearGradient(0, 0, 0, h)
        for pos, c in stops:
            g.setColorAt(pos, QtGui.QColor(c))
        p.fillRect(0, 0, w, h, g)

    def stars(n, top):
        p.setPen(QtCore.Qt.PenStyle.NoPen)
        for i in range(n):
            x = (i * 73.7) % w
            y = (i * 37.3) % (h * top)
            p.setBrush(QtGui.QColor(255, 255, 255, 90 + (i * 37) % 150))
            p.drawEllipse(QtCore.QPointF(x, y), 0.9 + (i % 3) * 0.4, 0.9 + (i % 3) * 0.4)

    def glow(x, y, r, c, a=150):
        g = QtGui.QRadialGradient(x, y, r)
        cc = QtGui.QColor(c)
        cc.setAlpha(a)
        g.setColorAt(0, cc)
        cc.setAlpha(0)
        g.setColorAt(1, cc)
        p.setPen(QtCore.Qt.PenStyle.NoPen)
        p.setBrush(g)
        p.drawEllipse(QtCore.QPointF(x, y), r, r)

    if style == "reflection":
        vgrad((0, "#0b0a24"), (0.36, "#2e2158"), (0.55, "#7a3f7c"), (0.62, "#f08a5d"), (0.63, "#c9705e"), (0.75, "#6e3a6c"), (1, "#0b0a24"))
        stars(26, 0.4)
        glow(w * 0.14, h * 0.62, 34, "#ffd696", 170)
    elif style in ("desktop", "photos", "tahoe"):
        src = ""
        if style in ("desktop", "tahoe"):
            src = S.read("wallpaper", "")
        else:
            d = Path(S.read("lock-photos", "") or Path.home() / "Pictures")
            pics = sorted([f for f in d.glob("*") if f.suffix.lower() in (".jpg", ".jpeg", ".png", ".webp")]) if d.is_dir() else []
            src = str(pics[0]) if pics else ""
        pm = QtGui.QPixmap(src) if src else QtGui.QPixmap()
        if not pm.isNull():
            pm = pm.scaled(w, h, QtCore.Qt.AspectRatioMode.KeepAspectRatioByExpanding, QtCore.Qt.TransformationMode.SmoothTransformation)
            p.drawPixmap((w - pm.width()) // 2, (h - pm.height()) // 2, pm)
            p.fillRect(0, 0, w, h, QtGui.QColor(0, 0, 0, 70))
        else:
            vgrad((0, "#3a5fb8"), (0.6, "#ffc9a0"), (1, "#2b3770"))
            if style == "photos":
                p.setPen(QtGui.QColor(255, 255, 255, 160))
                for i in range(3):
                    p.drawRoundedRect(QtCore.QRectF(w * 0.2 + i * 22, h * 0.28 + i * 8, w * 0.38, h * 0.4), 6, 6)
    elif style == "sky":
        vgrad((0, "#24184d"), (0.4, "#7a3a78"), (0.62, "#ff9a52"), (0.75, "#ffd59a"), (0.76, "#5b2e5e"), (1, "#1f1433"))
        glow(w * 0.62, h * 0.72, 30, "#ffb070", 200)
    elif style == "aurora":
        vgrad((0, "#020611"), (0.6, "#061a2a"), (1, "#0b2a34"))
        stars(30, 0.7)
        for x, c in ((0.28, "#3dffa8"), (0.55, "#2fe0d0"), (0.75, "#7c5cff")):
            g = QtGui.QLinearGradient(0, 0, 0, h * 0.7)
            for pos, a in ((0, 0), (0.6, 150), (1, 0)):
                cc = QtGui.QColor(c)
                cc.setAlpha(a)
                g.setColorAt(pos, cc)
            p.setPen(QtCore.Qt.PenStyle.NoPen)
            p.setBrush(g)
            p.drawEllipse(QtCore.QRectF(w * x - 34, 0, 68, h * 0.75))
        path = QtGui.QPainterPath(QtCore.QPointF(0, h))
        for x, y in ((0, 0.8), (0.2, 0.62), (0.35, 0.74), (0.5, 0.56), (0.7, 0.76), (0.85, 0.6), (1, 0.72), (1, 1)):
            path.lineTo(w * x, h * y)
        p.fillPath(path, QtGui.QColor("#03090f"))
    elif style == "stars":
        vgrad((0, "#03020a"), (1, "#151030"))
        p.setPen(QtGui.QPen(QtGui.QColor(235, 240, 255, 200), 1.2))
        cx, cy = w / 2, h * 0.42
        for i in range(48):
            a = i * 2.39996
            r1 = 8 + (i * 13) % 60
            r2 = r1 + 6 + (i % 5) * 3
            p.drawLine(QtCore.QPointF(cx + r1 * 1.6 * math.cos(a), cy + r1 * math.sin(a)),
                       QtCore.QPointF(cx + r2 * 1.6 * math.cos(a), cy + r2 * math.sin(a)))
    elif style == "waves":
        vgrad((0, "#060b1f"), (0.55, "#2a3f6e"), (1, "#0a1430"))
        stars(18, 0.45)
        glow(w * 0.75, h * 0.22, 26, "#c9d6ff", 90)
        p.setBrush(QtGui.QColor("#f4f1ff"))
        p.drawEllipse(QtCore.QPointF(w * 0.75, h * 0.22), 7, 7)
        for k, (yy, c) in enumerate(((0.62, "#283e70"), (0.72, "#1c2e5c"), (0.84, "#0a1432"))):
            path = QtGui.QPainterPath(QtCore.QPointF(0, h))
            for i in range(0, w + 8, 8):
                path.lineTo(i, h * yy + 4 * math.sin(i / 18 + k * 1.7))
            path.lineTo(w, h)
            p.fillPath(path, QtGui.QColor(c))
    elif style == "glow":
        bg = QtGui.QColor(th.get("bg", "#1c1730")).darker(125)
        p.fillRect(0, 0, w, h, bg)
        for x, y, r, c in ((0.25, 0.35, 60, acc.name()), (0.7, 0.25, 55, th.get("sun", "#ffb347")),
                           (0.55, 0.8, 50, "#c58ad6"), (0.9, 0.75, 40, acc.lighter(140).name())):
            glow(w * x, h * y, r, c, 170)
    elif style == "fireflies":
        vgrad((0, "#050a12"), (0.6, "#0b1a1f"), (1, "#08130f"))
        for i in range(22):
            glow(w * ((i * 0.37) % 1), h * (0.45 + 0.5 * ((i * 0.61) % 1)), 7, "#f3ff9a", 200)
    elif style == "rain":
        vgrad((0, "#0b1020"), (1, "#1c1726"))
        for i, c in enumerate(("#ffb35c", "#ff7a59", "#7fb4ff", "#ff5c8a", "#ffd88a", "#9bf0ff")):
            glow(w * (0.1 + i * 0.16), h * (0.45 + 0.2 * ((i * 0.7) % 1)), 18, c, 140)
        p.setPen(QtGui.QPen(QtGui.QColor(200, 215, 255, 60), 1))
        for i in range(40):
            x, y = (i * 37) % w, (i * 53) % h
            p.drawLine(QtCore.QPointF(x, y), QtCore.QPointF(x - 2, y + 12))
    if not clock:
        p.end()
        return rounded(img, w, h)
    # the clock, so it reads like a lock screen
    if style == "tahoe":                       # date and a big bold clock on top, you at the bottom
        f = QtGui.QFont("Inter")
        f.setPixelSize(int(h * 0.075))
        f.setWeight(QtGui.QFont.Weight.DemiBold)
        p.setFont(f)
        p.setPen(QtGui.QColor(255, 255, 255, 230))
        p.drawText(QtCore.QRectF(0, h * 0.06, w, h * 0.1), QtCore.Qt.AlignmentFlag.AlignCenter, "Monday, 21 December")
        f.setPixelSize(int(h * 0.3))
        f.setWeight(QtGui.QFont.Weight.Bold)
        p.setFont(f)
        p.setPen(QtGui.QColor(255, 255, 255, 220))
        p.drawText(QtCore.QRectF(0, h * 0.12, w, h * 0.34), QtCore.Qt.AlignmentFlag.AlignCenter, "9:41")
        p.setPen(QtCore.Qt.PenStyle.NoPen)
        p.setBrush(QtGui.QColor(255, 255, 255, 70))
        p.drawEllipse(QtCore.QPointF(w / 2, h * 0.7), 9, 9)
        p.drawRoundedRect(QtCore.QRectF(w * 0.36, h * 0.82, w * 0.28, 10), 5, 5)
        p.end()
        return rounded(img, w, h)
    f = QtGui.QFont("Inter")
    f.setPixelSize(int(h * 0.26))
    f.setWeight(QtGui.QFont.Weight.Light)
    p.setFont(f)
    p.setPen(QtGui.QColor(255, 248, 240, 235))
    p.drawText(QtCore.QRectF(0, h * (0.36 if style == "reflection" else 0.24), w, h * 0.3), QtCore.Qt.AlignmentFlag.AlignCenter, "9:41")
    p.setPen(QtCore.Qt.PenStyle.NoPen)
    p.setBrush(QtGui.QColor(255, 255, 255, 40))
    p.drawRoundedRect(QtCore.QRectF(w * 0.3, h * (0.8 if style == "reflection" else 0.6), w * 0.4, 12), 6, 6)
    p.end()
    return rounded(img, w, h)


def today_or(text, fmt):
    """The date samples show today's date (they said "Tuesday, 22 December" every day).
    In English only: the other languages' samples are written out in their own words."""
    if U.language() != "en":
        return text
    import time
    return time.strftime(fmt)


class LockPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_lockscr"), tr("sx_lockscr_sub"))
        cur = S.read("lock-style", "tahoe") or "tahoe"
        if cur not in LOCK_STYLES:
            cur = "tahoe"
        items = [(st, tr("lk_st_" + st), tr("lk_st_" + st + "_sub")) for st in LOCK_STYLES]
        grid, self.btns = choice_grid(self, items, cur, lock_thumb, self.pick)
        self.lay.addLayout(grid)
        self.add(S.label(tr("lk_more"), "h2"))
        self.folder = S.label(S.read("lock-photos", "") or str(Path.home() / "Pictures"), "cardSub")
        f, fl = S.card()
        col = QtWidgets.QVBoxLayout()
        col.addWidget(S.label(tr("lk_photos_dir"), "cardTitle"))
        col.addWidget(self.folder)
        fl.addLayout(col, 1)
        fl.addWidget(S.button(tr("lk_choose"), cb=self.choose))
        self.add(f)
        # notifications on the lock screen, like a Mac: what they show before you unlock
        cur_p = S.read("lock-previews", "unlocked") or "unlocked"
        self.add(S.row_card(tr("lk_previews"), tr("lk_previews_sub"),
                            combo([("unlocked", tr("lk_prev_unlocked")), ("always", tr("lk_prev_always")), ("never", tr("lk_prev_never"))],
                                  cur_p if cur_p in ("always", "unlocked", "never") else "unlocked",
                                  lambda v: S.save("lock-previews", v))))
        self.customize()
        self.mark()          # show the chosen font and colour from the start
        self.add(S.row_card(tr("lk_try"), tr("lk_try_sub"), S.button(tr("lk_lock_now"), True,
                                                                        lambda: S.detach(*S.SHELL, "lock", "lock"))))
        self.add(S.label(tr("lk_when"), "note"))
        self.end()

    def pick(self, st):
        S.save("lock-style", st)

    # ---- the clock, the date and the animations, like customizing a Mac's lock screen
    FONTS = [("glass", "Inter", 700), ("thin", "Inter", 200), ("serif", "Noto Serif", 600),
             ("round", "Comfortaa", 700), ("mono", "JetBrains Mono", 600), ("tall", "DejaVu Sans Condensed", 700)]
    COLOURS = [("glass", "rgba(255,255,255,150)"), ("white", "#ffffff"), ("sun", "#ffb46b"), ("sky", "#9fd3ff"),
               ("rose", "#ff9fb8"), ("mint", "#9ff0c8"), ("theme", None)]

    def look(self):
        try:
            return json.loads(S.read("lock-clock.json", "{}") or "{}")
        except ValueError:
            return {}

    def set_look(self, key, value):
        d = self.look()
        d[key] = value
        S.save("lock-clock.json", json.dumps(d, indent=1))
        self.mark()

    def customize(self):
        d = self.look()
        self.add(S.label(tr("lc_title"), "h2"))
        self.add(S.label(tr("lc_sub"), "note"))
        # clock font: six "12"s, each in its font
        card, fl = S.card()
        col = QtWidgets.QVBoxLayout()
        col.addWidget(S.label(tr("lc_font"), "cardTitle"))
        row = T.FlowLayout(spacing=8)       # two lines in a narrow window
        self.font_btns = {}
        for key, fam, w in self.FONTS:
            b = QtWidgets.QPushButton("12")
            b.setCheckable(True)
            b.setCursor(Qt.CursorShape.PointingHandCursor)
            b.setMinimumSize(62, 54)
            # the chosen font is coloured in, like every other choice in Settings
            pal = U.palette()
            b.setStyleSheet(f"QPushButton {{ border-radius: 12px; border: 2px solid transparent; }}"
                            f"QPushButton:checked {{ background: {pal['accent']}; color: {pal['onAccent']}; border: 2px solid {pal['accent']}; }}")
            f = QtGui.QFont(fam, 20)
            f.setWeight(QtGui.QFont.Weight(w))
            b.setFont(f)
            b.setToolTip(tr("lc_f_" + key))
            b.clicked.connect(lambda _c=False, k=key, w=w: (self.set_look("font", k), self.set_look("weight", w), self.weight.setValue(w)))
            self.font_btns[key] = b
            row.addWidget(b)
        col.addLayout(row)
        fl.addLayout(col, 1)
        self.add(card)
        self.weight = slider(100, 900, d.get("weight", 700), lambda v: self.set_look("weight", int(v)))
        self.weight.setSingleStep(50)
        self.add(S.row_card(tr("lc_weight"), tr("lc_weight_sub"), self.weight))
        self.add(S.row_card(tr("lc_size"), tr("lc_size_sub"), slider(40, 115, d.get("size", 100), lambda v: self.set_look("size", int(v)))))
        # colour
        sw = QtWidgets.QWidget()
        h = QtWidgets.QHBoxLayout(sw)
        h.setContentsMargins(0, 0, 0, 0)
        h.setSpacing(8)
        self.col_btns = {}
        for key, c in self.COLOURS:
            b = QtWidgets.QPushButton("")
            b.setCheckable(True)
            b.setFixedSize(30, 30)
            b.setCursor(Qt.CursorShape.PointingHandCursor)
            b.setToolTip(tr("lc_c_" + key))
            fill = c or "qlineargradient(x1:0,y1:0,x2:1,y2:1,stop:0 #ff8a4c,stop:1 #7a4b8f)"
            b.setStyleSheet(f"QPushButton{{background:{fill};border-radius:15px;border:2px solid rgba(128,128,128,90)}}"
                            "QPushButton:checked{border:3px solid #0a7aff}")
            b.clicked.connect(lambda _c=False, k=key: self.set_look("color", k))
            self.col_btns[key] = b
            h.addWidget(b)
        self.add(S.row_card(tr("lc_colour"), tr("lc_colour_sub"), sw))
        nums = [("latin", "123"), ("telugu", "౧౨౩ Telugu"), ("deva", "१२३ Devanagari"), ("bengali", "১২৩ Bengali"),
                ("tamil", "௧௨௩ Tamil"), ("kannada", "೧೨೩ Kannada")]
        self.add(S.row_card(tr("lc_nums"), tr("lc_nums_sub"), combo(nums, d.get("num", "latin"), lambda v: self.set_look("num", v))))
        self.add(S.row_card(tr("lc_clock"), "", combo([("auto", tr("lc_auto")), ("12", tr("lc_12")), ("24", tr("lc_24"))],
                                                     d.get("clock", "auto"), lambda v: self.set_look("clock", v))))
        secs = S.switch(bool(d.get("secs", False)))
        secs.clicked.connect(lambda on: self.set_look("secs", bool(on)))
        self.add(S.row_card(tr("lc_secs"), "", secs))
        # day and date
        self.add(S.row_card(tr("lc_date"), "", combo([("long", today_or(tr("lc_d_long"), "%A, %-d %B")), ("short", today_or(tr("lc_d_short"), "%a %-d %b")), ("day", tr("lc_d_day")), ("none", tr("lc_d_none"))],
                                                    d.get("date", "long"), lambda v: self.set_look("date", v))))
        self.add(S.row_card(tr("lc_place"), "", combo([("above", tr("lc_above")), ("below", tr("lc_below"))],
                                                     d.get("place", "above"), lambda v: self.set_look("place", v))))
        self.add(S.row_card(tr("lc_pos"), "", combo([("top", tr("lc_top")), ("mid", tr("lc_mid"))],
                                                   d.get("pos", "top"), lambda v: self.set_look("pos", v))))
        # animations
        self.add(S.label(tr("lc_anim"), "h2"))
        self.add(S.row_card(tr("lc_enter"), tr("lc_enter_sub"), combo(
            [("rise", tr("lc_e_rise")), ("fade", tr("lc_e_fade")), ("glass", tr("lc_e_glass")), ("zoom", tr("lc_e_zoom")), ("none", tr("lc_none"))],
            d.get("enter", "rise"), lambda v: self.set_look("enter", v))))
        self.add(S.row_card(tr("lc_exit"), tr("lc_exit_sub"), combo(
            [("zoom", tr("lc_x_zoom")), ("slide", tr("lc_x_slide")), ("dissolve", tr("lc_x_dissolve")), ("none", tr("lc_none"))],
            d.get("exit", "zoom"), lambda v: self.set_look("exit", v))))
        self.add(S.row_card(tr("lc_motion"), tr("lc_motion_sub"), combo(
            [("drift", tr("lc_m_drift")), ("parallax", tr("lc_m_parallax")), ("still", tr("lc_m_still"))],
            d.get("motion", "drift"), lambda v: self.set_look("motion", v))))
        self.add(S.row_card(tr("lc_ambient"), tr("lc_ambient_sub"), combo(
            [("none", tr("lc_none")), ("rays", tr("lc_a_rays")), ("sparkle", tr("lc_a_sparkle"))],
            d.get("ambient", "none") if d.get("ambient") != "motes" else "none", lambda v: self.set_look("ambient", v))))
        for key, default in (("glow", True), ("roll", True), ("blink", False)):
            b = S.switch(bool(d.get(key, default)))
            b.clicked.connect(lambda on, k=key: self.set_look(k, bool(on)))
            self.add(S.row_card(tr("lc_" + key), tr("lc_" + key + "_sub"), b))
        self.add(S.row_card(tr("lc_reset"), tr("lc_reset_sub"), S.button(tr("ce_reset"), cb=self.reset_look)))
        self.mark()

    def mark(self):
        d = self.look()
        for k, b in self.font_btns.items():
            b.setChecked(d.get("font", "glass") == k)
        for k, b in self.col_btns.items():
            b.setChecked(d.get("color", "glass") == k)

    def reset_look(self):
        S.save("lock-clock.json", "{}")
        self.mark()

    def choose(self):
        d = QtWidgets.QFileDialog.getExistingDirectory(self, tr("lk_photos_dir"), self.folder.text())
        if d:
            S.save("lock-photos", d)
            self.folder.setText(d)
            self.btns["photos"].findChild(QtWidgets.QLabel).setPixmap(lock_thumb("photos"))


# ======================================================================= Screensaver
EFFECT_NAMES = ["beams", "binarypath", "blackhole", "bouncyballs", "bubbles", "burn", "colorshift", "crumble",
                "decrypt", "errorcorrect", "expand", "fireworks", "highlight", "laseretch", "matrix", "middleout",
                "orbittingvolley", "overflow", "pour", "print", "rain", "randomsequence", "rings", "scattered",
                "slice", "slide", "smoke", "spotlights", "spray", "swarm", "sweep", "synthgrid", "thunderstorm",
                "unstable", "vhstape", "waves", "wipe"]
NICE = {"binarypath": "Binary path", "blackhole": "Black hole", "bouncyballs": "Bouncy balls", "colorshift": "Colour shift",
        "errorcorrect": "Error correct", "laseretch": "Laser etch", "middleout": "Middle out",
        "orbittingvolley": "Orbiting volley", "randomsequence": "Random sequence", "synthgrid": "Synth grid",
        "vhstape": "VHS tape"}


def choice_grid(page, items, current, thumb, on_pick, cols=3):
    """Picture cards to choose one of (lock screen styles, screensavers)."""
    grid = QtWidgets.QGridLayout()
    grid.setSpacing(12)
    group = QtWidgets.QButtonGroup(page)
    btns = {}
    for i, (key, title, sub) in enumerate(items):
        b = QtWidgets.QPushButton()
        b.setObjectName("choice")
        b.setCheckable(True)
        b.setChecked(key == current)
        b.setCursor(QtCore.Qt.CursorShape.PointingHandCursor)
        b.setSizePolicy(QtWidgets.QSizePolicy.Policy.Expanding, QtWidgets.QSizePolicy.Policy.Preferred)
        v = QtWidgets.QVBoxLayout(b)
        v.setContentsMargins(10, 10, 10, 12)
        v.setSpacing(6)
        pic = QtWidgets.QLabel()
        pic.setPixmap(thumb(key))
        pic.setAlignment(QtCore.Qt.AlignmentFlag.AlignCenter)
        name = S.label(title, "cardTitle")
        note = S.label(sub, "cardSub")
        note.setWordWrap(True)
        for w_ in (pic, name, note):
            w_.setAttribute(QtCore.Qt.WidgetAttribute.WA_TransparentForMouseEvents)
            w_.setStyleSheet("background: transparent; border: none;")
            v.addWidget(w_)
        v.addStretch(1)
        b.setMinimumHeight(214)
        b.clicked.connect(lambda _c=False, k=key: on_pick(k))
        group.addButton(b)
        btns[key] = b
        grid.addWidget(b, i // cols, i % cols)
    return grid, btns


class SaverPage(S.Page):
    def __init__(self):
        super().__init__(tr("sx_scrsaver"), tr("sx_scrsaver_sub"))
        c = saver_conf()
        on = S.switch(bool(c.get("on", True)))
        on.clicked.connect(lambda v: self.set("on", bool(v), idle=True))
        self.add(S.row_card(tr("ss_on"), tr("ss_on_sub"), on))
        # 1 minute unless you choose more; whatever you choose, the lock and the screen
        # turning off wait until the screensaver has had its turn
        after = [(30, tr("ss_30sec")), (60, tr("ss_1min"))] + [(n * 60, tr("ss_min").replace("{n}", str(n))) for n in (2, 5, 10, 15, 30)]
        cur = int(c.get("after", 30))
        if cur not in [a for a, _ in after]:
            after.append((cur, tr("ss_min").replace("{n}", f"{cur / 60:g}")))
        self.add(S.row_card(tr("ss_after"), tr("ss_after_sub"), combo(after, cur, lambda v: self.set("after", v, idle=True))))

        # which screensaver: the letters (like Omarchy), or one of the scenes
        self.add(S.label(tr("ss_which"), "h2"))
        kind = c.get("kind", "text") if c.get("kind", "text") in SAVER_KINDS else "text"
        items = [("text", tr("ss_k_text"), tr("ss_k_text_sub"))] + \
                [(k, tr("lk_st_" + k), tr("lk_st_" + k + "_sub")) for k in SAVER_KINDS[1:]]
        grid, self.cards = choice_grid(self, items, kind, saver_thumb, self.pick)
        self.lay.addLayout(grid)

        self.clock = S.switch(bool(c.get("clock", True)))
        self.clock.clicked.connect(lambda v: self.set("clock", bool(v)))
        self.clock_row = S.row_card(tr("ss_clock"), tr("ss_clock_sub"), self.clock)
        self.add(self.clock_row)

        # the letters' own choices
        self.text_head = S.label(tr("ss_look"), "h2")
        self.add(self.text_head)
        arts = [("udaya", tr("ss_art_udaya")), ("charminar", tr("ss_art_charminar")), ("lotus", tr("ss_art_lotus")),
                ("himalaya", tr("ss_art_himalaya")), ("clock", tr("ss_art_clock")), ("words", tr("ss_art_words"))]
        self.art_row = S.row_card(tr("ss_art"), tr("ss_art_sub"), combo(arts, c.get("art", "udaya"), self.art))
        self.add(self.art_row)
        self.words = QtWidgets.QLineEdit(c.get("words", ""))
        self.words.setPlaceholderText(tr("ss_words_hint"))
        self.words.setMaxLength(60)
        self.words.setMinimumWidth(260)
        self.words.editingFinished.connect(lambda: self.set("words", self.words.text().strip()))
        self.words_row = S.row_card(tr("ss_words"), tr("ss_words_sub"), self.words)
        self.add(self.words_row)
        effects = [("random", tr("ss_random"))] + [(e, NICE.get(e, e.capitalize())) for e in EFFECT_NAMES]
        self.effect_row = S.row_card(tr("ss_effect"), tr("ss_effect_sub"), combo(effects, c.get("effect", "random"), lambda v: self.set("effect", v)))
        self.add(self.effect_row)
        cols = [("theme", tr("ss_col_theme")), ("effect", tr("ss_col_effect"))]
        self.colour_row = S.row_card(tr("ss_colours"), tr("ss_colours_sub"), combo(cols, c.get("colours", "theme"), lambda v: self.set("colours", v)))
        self.add(self.colour_row)
        self.note = S.label(tr("ss_note"), "note")
        self.note.setWordWrap(True)
        self.add(self.note)

        self.add(S.row_card(tr("ss_preview"), tr("ss_preview_sub"),
                            S.button(tr("ss_preview_btn"), True, lambda: S.detach("udaya-screensaver", "preview"))))
        self.end()
        self.show_for(kind, c.get("art"))

    def show_for(self, kind, art):
        text = kind == "text"
        for w_ in (self.text_head, self.art_row, self.effect_row, self.colour_row, self.note):
            w_.setVisible(text)
        self.words_row.setVisible(text and art == "words")
        self.clock_row.setVisible(not text)

    def pick(self, kind):
        self.set("kind", kind)
        self.show_for(kind, saver_conf().get("art"))

    def art(self, v):
        self.set("art", v)
        self.words_row.setVisible(v == "words")

    def set(self, key, value, idle=False):
        c = saver_conf()
        c[key] = value
        SAVER.parent.mkdir(parents=True, exist_ok=True)
        SAVER.write_text(json.dumps(c, indent=1, ensure_ascii=False) + "\n")
        # the desktop starts the screensaver: tell it now
        QtCore.QProcess.startDetached("qs", ["-p", "/usr/share/udaya-shell", "ipc", "call", "saver", "reload"])
        if idle:
            write_idle(prefs())


# ---------------------------------------------------------------- Ask Udaya and AI
AI = "/usr/lib/udaya/ai" if os.path.exists("/usr/lib/udaya/ai") else str(Path(__file__).resolve().parents[1] / "ai")
# OpenAI-compatible services: the person brings their own key (model names can be changed)
PROVIDERS = [
    ("gemini", "Google Gemini", "https://generativelanguage.googleapis.com/v1beta/openai", "gemini-2.5-flash"),
    ("openai", "OpenAI", "https://api.openai.com/v1", "gpt-4o-mini"),
    ("groq", "Groq", "https://api.groq.com/openai/v1", "llama-3.3-70b-versatile"),
    ("openrouter", "OpenRouter", "https://openrouter.ai/api/v1", "openrouter/auto"),
    ("other", "Other (OpenAI-compatible)", "", ""),
]


def ai_cfg():
    try:
        return json.loads((Path.home() / ".config/udaya/ai.json").read_text())
    except (OSError, ValueError):
        return {}


def ai_save(c):
    p = Path.home() / ".config/udaya/ai.json"
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_suffix(".tmp")
    tmp.write_text(json.dumps(c, indent=1))
    os.chmod(tmp, 0o600)                 # it holds the online key
    tmp.replace(p)


class AiPage(S.Page):
    def __init__(self):
        super().__init__(tr("ai_title"), tr("ai_sub"))
        try:
            self.hw = json.loads(subprocess.run([AI, "detect"], capture_output=True, text=True, timeout=15).stdout)
        except (OSError, ValueError, subprocess.SubprocessError):
            self.hw = {"cpu": "?", "cores": 0, "ram": 0, "gpu": None, "free": 0, "recommend": "tiny", "models": {}}
        # this computer, in four tiles
        tiles = T.FlowLayout(spacing=8)
        g = self.hw.get("gpu") or {}
        gtxt = (g.get("name", "") + (f" · {g['vram']:g} GB" if g.get("vram") else "")) if g else tr("ai_nogpu")
        for k, v in ((tr("ai_cpu"), f"{self.hw.get('cpu', '?')} · {self.hw.get('cores', 0)} {tr('mon_cores')}"),
                     (tr("ai_ram"), f"{self.hw.get('ram', 0)} GB"), (tr("ai_gpu"), gtxt),
                     (tr("ai_free"), f"{self.hw.get('free', 0)} GB")):
            f = QtWidgets.QFrame()
            f.setObjectName("card")
            f.setStyleSheet("QFrame#card { border: 1px solid " + U.palette()["line"] + "; border-radius: 10px; }")
            v_ = QtWidgets.QVBoxLayout(f)
            v_.setContentsMargins(10, 6, 10, 6)
            v_.setSpacing(0)
            v_.addWidget(S.label(k, "cardSub", wrap=False))
            v_.addWidget(S.label(v, "cardTitle", wrap=False))
            tiles.addWidget(f)
        self.lay.addLayout(tiles)

        # offline AI
        self.add(S.label(tr("ai_offline"), "h2"))
        self.add(S.label(tr("ai_offline_sub"), "note"))
        rec = self.hw.get("recommend", "gemma3-1b")
        models = self.hw.get("models", {})
        # every model, under the memory it needs; the suggested one is ticked
        self.size = QtWidgets.QComboBox()
        self.size.setMaxVisibleItems(16)
        tag = {"good": "", "slow": tr("ai_slow"), "big": tr("ai_toobig"), "space": tr("ai_nospace")}
        for grp in self.hw.get("groups", []):
            ids = [k for k, m in models.items() if m.get("group") == grp]
            if not ids:
                continue
            self.size.addItem("—  " + tr("ai_g_" + grp) + "  —", None)
            it = self.size.model().item(self.size.count() - 1)
            it.setEnabled(False)
            for k in ids:
                m = models[k]
                label = f"{m['name']} · {m['gb']:g} GB"
                if k == rec:
                    label += "  ✓ " + tr("ai_rec")
                elif tag.get(m.get("state"), ""):
                    label += "  · " + tag[m["state"]]
                self.size.addItem(label, k)
        st = self.status()
        cur = st.get("tier") or rec
        i = self.size.findData(cur)
        self.size.setCurrentIndex(i if i >= 0 else max(0, self.size.findData(rec)))
        self.add(S.row_card(tr("ai_size"), tr("ai_size_sub"), self.size))
        self.about = S.label("", "note")
        self.add(self.about)
        self.size.currentIndexChanged.connect(self.describe)
        self.describe()
        self.state = S.label("", "note")
        self.bar = QtWidgets.QProgressBar()
        self.bar.setTextVisible(False)
        self.bar.setFixedHeight(8)
        self.bar.hide()
        self.dl = S.button(tr("ai_download"), True, self.install)
        self.rm = S.button(tr("ai_remove"), cb=self.remove)
        btns = T.FlowLayout()
        btns.addWidget(self.dl)
        btns.addWidget(self.rm)
        self.lay.addLayout(btns)
        self.add(self.bar)
        self.add(self.state)

        # online AI
        self.add(S.label(tr("ai_online"), "h2"))
        self.add(S.label(tr("ai_online_sub"), "note"))
        c = ai_cfg()
        self.online = S.switch(bool(c.get("online")))
        self.online.clicked.connect(self.save_online)
        self.add(S.row_card(tr("ai_online_use"), "", self.online))
        self.prov = QtWidgets.QComboBox()
        for pid, name, _u, _m in PROVIDERS:
            self.prov.addItem(name, pid)
        ids = [p[0] for p in PROVIDERS]
        self.prov.setCurrentIndex(ids.index(c.get("provider", "gemini")) if c.get("provider", "gemini") in ids else 0)
        self.prov.activated.connect(self.picked_provider)
        self.add(S.row_card(tr("ai_provider"), "", self.prov))
        self.key = QtWidgets.QLineEdit(c.get("key", ""))
        self.key.setEchoMode(QtWidgets.QLineEdit.EchoMode.Password)
        self.key.setPlaceholderText(tr("ai_key_ph"))
        self.add(S.row_card(tr("ai_key"), tr("ai_key_sub"), self.key))
        self.model = QtWidgets.QLineEdit(c.get("model", PROVIDERS[0][3]))
        self.add(S.row_card(tr("ai_model"), "", self.model))
        self.url = QtWidgets.QLineEdit(c.get("base_url", PROVIDERS[0][2]))
        self.url_row = self.add(S.row_card(tr("ai_url"), "", self.url))
        self.url_row.setVisible(self.prov.currentData() == "other")
        srow = T.FlowLayout()
        srow.addWidget(S.button(tr("ai_save"), cb=self.save_online))
        self.lay.addLayout(srow)
        self.prefer = QtWidgets.QComboBox()
        self.prefer.addItem(tr("ai_pref_off"), "offline")
        self.prefer.addItem(tr("ai_pref_on"), "online")
        self.prefer.setCurrentIndex(0 if c.get("prefer", "offline") == "offline" else 1)
        self.prefer.activated.connect(lambda _i: self.save_online())
        self.add(S.row_card(tr("ai_prefer"), tr("ai_prefer_sub"), self.prefer))
        self.add(S.label(tr("ai_keys_note"), "note"))
        self.end()
        self.proc = None
        self.show_state()

    def status(self):
        try:
            return json.loads(subprocess.run([AI, "status"], capture_output=True, text=True, timeout=8).stdout)
        except (OSError, ValueError, subprocess.SubprocessError):
            return {}

    def show_state(self):
        st = self._st = self.status()
        if st.get("installed"):
            self.state.setText(tr("ai_ready").replace("{name}", st.get("name", "")).replace("{size}", f"{st.get('size', 0):g}")
                               + " · " + (tr("ai_on_gpu") if st.get("backend") == "gpu" else tr("ai_on_cpu")))
            self.dl.setText(tr("ai_change") if st.get("tier") != self.size.currentData() else tr("ai_installed"))
            self.rm.show()
        else:
            self.state.setText(tr("ai_notyet"))
            self.dl.setText(tr("ai_download"))
            self.rm.hide()

    def describe(self, *_):
        m = self.hw.get("models", {}).get(self.size.currentData() or "", {})
        if not m:
            self.about.setText("")
            return
        need = tr("ai_need").format(ram=f"{m['ram']:g}", vram=f"{m['vram']:g}")
        self.about.setText(tr("ai_n_" + m.get("note", "langs")) + "  " + need)
        st = getattr(self, "_st", None)
        if st and st.get("installed") and hasattr(self, "dl"):
            self.dl.setText(tr("ai_change") if st.get("tier") != self.size.currentData() else tr("ai_installed"))

    def install(self):
        if self.proc is not None:
            return
        tier = self.size.currentData()
        self.bar.setValue(0)
        self.bar.show()
        self.dl.setEnabled(False)
        self.state.setText(tr("ai_starting"))
        p = QtCore.QProcess(self)
        p.setProcessChannelMode(QtCore.QProcess.ProcessChannelMode.SeparateChannels)
        buf = [b""]

        def read():
            buf[0] += bytes(p.readAllStandardOutput())
            *lines, buf[0] = buf[0].split(b"\n")
            for ln in lines:
                try:
                    d = json.loads(ln.decode())
                except ValueError:
                    continue
                stg = d.get("stage")
                if stg in ("engine", "model") and d.get("total"):
                    self.bar.setMaximum(1000)
                    self.bar.setValue(int(d.get("done", 0) / d["total"] * 1000))
                    what = tr("ai_dl_engine") if stg == "engine" else tr("ai_dl_model")
                    self.state.setText(f"{what} · {d.get('done', 0) / 1e9:.2f} / {d['total'] / 1e9:.2f} GB")
                elif stg == "error":
                    self.state.setText(tr("ai_failed") + " " + d.get("text", ""))
                elif stg == "done":
                    self.state.setText(tr("ai_done"))

        def done(code, _s):
            self.proc = None
            self.dl.setEnabled(True)
            self.bar.hide()
            if code == 0:
                self.show_state()
        p.readyReadStandardOutput.connect(read)
        p.finished.connect(done)
        self.proc = p
        p.start(AI, ["install", tier])

    def remove(self):
        subprocess.run([AI, "remove"], capture_output=True, timeout=30)
        self.show_state()

    def picked_provider(self, _i):
        pid = self.prov.currentData()
        for p_, _n, url, model in PROVIDERS:
            if p_ == pid:
                if url:
                    self.url.setText(url)
                if model:
                    self.model.setText(model)
        self.url_row.setVisible(pid == "other")
        self.save_online()

    def save_online(self, *_):
        c = ai_cfg()
        c.update(online=self.online.isChecked(), provider=self.prov.currentData(), key=self.key.text().strip(),
                 model=self.model.text().strip(), base_url=self.url.text().strip(), prefer=self.prefer.currentData())
        ai_save(c)

    def hidden(self):
        if self.proc is None:
            return
        # the download goes on in the background when the page is left (it's a long one)
        self.proc.setParent(None)
