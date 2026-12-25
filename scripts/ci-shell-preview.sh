#!/bin/bash
# Run the Udaya desktop headless and take screenshots: real Hyprland (from
# trixie-backports) with the Udaya config and keys, and the Udaya shell on top.
# Falls back to headless sway if Hyprland can't start without a GPU.
# Runs inside a debian:trixie container (.github/workflows/shell-preview.yml).
# Output: preview/*.png and preview/*.log
set -u
cd "$(dirname "$0")/.." || exit 1
ROOT=$PWD
OUT=$ROOT/preview
rm -rf "$OUT"; mkdir -p "$OUT"
export DEBIAN_FRONTEND=noninteractive

echo "deb http://deb.debian.org/debian trixie-backports main" > /etc/apt/sources.list.d/backports.list
apt-get update -q > "$OUT/apt.log" 2>&1
apt-get install -y -q -t trixie-backports quickshell hyprland >> "$OUT/apt.log" 2>&1 || { tail -30 "$OUT/apt.log"; exit 1; }
apt-get install -y -q python3 python3-pyqt6 sway grim foot fonts-inter fonts-noto-core papirus-icon-theme fonts-jetbrains-mono \
    qt6-svg-plugins libgl1-mesa-dri libegl-mesa0 mesa-utils libnotify-bin dbus-x11 qt6-image-formats-plugins fonts-noto-ui-core \
    breeze-cursor-theme wtype librsvg2-bin libgtk-3-bin poppler-utils libarchive-tools python3-psutil zip xdg-user-dirs wlrctl \
    qml6-module-qtquick-effects qml6-module-qt-labs-folderlistmodel >> "$OUT/apt.log" 2>&1
dpkg-query -W -f '${Package} ${Version}\n' quickshell hyprland sway > "$OUT/versions.log"

export HOME=/root USER=root
export XDG_RUNTIME_DIR=/tmp/xdg; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
eval "$(dbus-launch --sh-syntax)"
INC=$ROOT/iso/config/includes.chroot
# the Udaya icon themes (Pro line), made as the ISO makes them
mkdir -p /usr/share/udaya && cp -a "$INC/usr/share/udaya/icon-src" /usr/share/udaya/
python3 "$INC/usr/lib/udaya/build-icon-themes" > "$OUT/icons.log" 2>&1 || echo "build-icon-themes failed" >> "$OUT/icons.log"
export QS_ICON_THEME=Udaya

# ---- 1. The Hyprland config, checked by Hyprland itself ------------------------
mkdir -p "$HOME/.config"
cp -a "$INC/etc/skel/.config/." "$HOME/.config/"
# title bars (hyprbars), built for this very Hyprland, as the ISO does
if bash "$ROOT/scripts/build-hyprbars.sh" /tmp/hyprbars >> "$OUT/apt.log" 2>&1; then
    export UDAYA_HYPRBARS_DIR=/tmp/hyprbars UDAYA_HYPR_SHARE="$INC/usr/share/udaya/hypr"
    [ "$(sh "$INC/usr/lib/udaya/titlebars")" = on ] && export UDAYA_TITLEBARS=1
else
    echo "# (CI) hyprbars did not build" > "$HOME/.config/udaya/plugins.conf"
fi
echo "titlebars: ${UDAYA_TITLEBARS:-0}" >> "$OUT/versions.log"
# use the repo copy of the Udaya defaults; no session helper in CI
sed -e "s|/usr/share/udaya/hypr/udaya.conf|/tmp/udaya.conf|" -i "$HOME/.config/hypr/hyprland.conf"
sed -e "s|^exec-once = .*|# (CI) no session helper|" \
    -e "s|^monitor = .*|monitor = , 1440x900@60, 0x0, 1|" \
    "$INC/usr/share/udaya/hypr/udaya.conf" > /tmp/udaya.conf
Hyprland --i-am-really-stupid --verify-config -c "$HOME/.config/hypr/hyprland.conf" > "$OUT/hypr-verify.log" 2>&1
echo "verify exit: $?" >> "$OUT/hypr-verify.log"

# ---- 2. A compositor -------------------------------------------------------------
COMP=none
start_hyprland() {
    HYPRLAND_HEADLESS_ONLY=1 AQ_BACKENDS=headless LIBGL_ALWAYS_SOFTWARE=1 \
        Hyprland --i-am-really-stupid -c "$HOME/.config/hypr/hyprland.conf" > "$OUT/hyprland.log" 2>&1 &
    for _ in $(seq 1 60); do
        sig=$(ls "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -n1)
        [ -n "$sig" ] && [ -S "$XDG_RUNTIME_DIR/hypr/$sig/.socket.sock" ] && break
        sleep 0.25
    done
    [ -n "${sig:-}" ] || return 1
    export HYPRLAND_INSTANCE_SIGNATURE=$sig
    hyprctl monitors 2>/dev/null | grep -q Monitor || hyprctl output create headless >> "$OUT/hyprland.log" 2>&1
    sleep 1
    hyprctl monitors >> "$OUT/hyprland.log" 2>&1
    for _ in $(seq 1 20); do ls "$XDG_RUNTIME_DIR"/wayland-* >/dev/null 2>&1 && break; sleep 0.2; done
    WAYLAND_DISPLAY=$(basename "$(ls "$XDG_RUNTIME_DIR"/wayland-? | head -n1)") || return 1
    export WAYLAND_DISPLAY
    hyprctl monitors 2>/dev/null | grep -q Monitor
}
start_sway() {
    printf 'output HEADLESS-1 resolution 1440x900 position 0 0\ndefault_border none\n' > /tmp/sway.conf
    WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c /tmp/sway.conf > "$OUT/sway.log" 2>&1 &
    for _ in $(seq 1 50); do ls "$XDG_RUNTIME_DIR"/wayland-* >/dev/null 2>&1 && break; sleep 0.2; done
    WAYLAND_DISPLAY=$(basename "$(ls "$XDG_RUNTIME_DIR"/wayland-? | head -n1)"); export WAYLAND_DISPLAY
}
mkdir -p "$HOME/.config/udaya"; printf 'monitor = , preferred, auto, 1\n' > "$HOME/.config/udaya/monitors.conf"
if start_hyprland; then COMP=hyprland; else
    pkill -x Hyprland; sleep 1; rm -f "$XDG_RUNTIME_DIR"/wayland-*
    start_sway; COMP=sway
fi
echo "compositor: $COMP" | tee "$OUT/compositor.log"
cp "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log "$OUT/hyprland-full.log" 2>/dev/null
export QT_QUICK_BACKEND=software QT_QPA_PLATFORM=wayland TZ=Asia/Kolkata

# exactly what the ISO ships (catches files missing from the copy)
"$ROOT/scripts/stage-shell.sh" /tmp/udaya-shell /tmp/udaya-installer
SHELL_DIR=/tmp/udaya-shell
shot() { grim "$OUT/$1.png" 2>> "$OUT/grim.log"; }
ipc() { qs -p "$SHELL_DIR" ipc call "$@" >> "$OUT/shell.log" 2>&1; }

# ---- 3. The desktop at different hours (living sky, no photo) ---------------------
for h in 6.3 12 17.3 18.2 22; do
    UDAYA_DEMO_HOUR=$h qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
    QS=$!; sleep 8; shot "desktop-$h"
    kill $QS; wait $QS 2>/dev/null; sleep 1
done

# ---- 4. A few themes ---------------------------------------------------------------
for t in udaya tokyo-night deccan; do
    UDAYA_PREVIEW=1 UDAYA_THEME=$t UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
    QS=$!; sleep 5; shot "theme-$t"
    kill $QS; wait $QS 2>/dev/null; sleep 0.5
done

# ---- 5. The session: windows, launcher, Control Center, keys, lock -----------------
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 6
if [ "$COMP" = hyprland ]; then
    # two terminals: tiled side by side, the dock shows them running
    hyprctl dispatch exec "foot -T Terminal" >> "$OUT/hyprland.log" 2>&1
    sleep 1.5
    hyprctl dispatch exec "foot -T Notes" >> "$OUT/hyprland.log" 2>&1
    sleep 2; shot "tiled-windows"
    # the green button: maximised between the top bar and the dock, its own title bar kept
    "$INC/usr/lib/udaya/full-screen" >> "$OUT/hyprland.log" 2>&1; sleep 1.5; shot "window-maximised"
    hyprctl activewindow -j | grep -E '"(fullscreen|fullscreenClient|at|size)"' >> "$OUT/maximise.log" 2>&1
    # opening Control Center over a maximised app must not resize the app (it went see-through)
    echo "--- with Control Center open:" >> "$OUT/maximise.log"
    ipc control toggle; sleep 1.2; shot "window-maximised-cc"
    hyprctl activewindow -j | grep -E '"(at|size)"' >> "$OUT/maximise.log" 2>&1
    hyprctl layers -j > "$OUT/layers-cc.json" 2>&1
    ipc control toggle; sleep 0.8
    "$INC/usr/lib/udaya/full-screen" >> "$OUT/hyprland.log" 2>&1; sleep 1.2; shot "window-unmaximised"
    hyprctl dispatch movetoworkspacesilent special:minimized >> "$OUT/hyprland.log" 2>&1; sleep 1.5; shot "window-minimized"
    hyprctl clients >> "$OUT/hyprland.log" 2>&1
    hyprctl dispatch workspace 2 >> "$OUT/hyprland.log" 2>&1; sleep 1.5
    # click the title bar buttons with a (virtual) mouse, like a person would
    bash "$ROOT/scripts/ci-titlebar-test.sh" "$OUT/titlebar.log"
fi
ipc launcher toggle; sleep 0.4; shot launcher-opening
sleep 2.5; shot launcher
ipc launcher find "25*4"; sleep 1.5; shot launcher-calc
ipc launcher find "fire"; sleep 1.5; shot launcher-search
# the Apps window moved to the bottom left, as if dragged there
ipc launcher find ""; ipc launcher move 0.05 0.9; sleep 1; shot launcher-moved
ipc launcher move 0.5 0.06
ipc launcher toggle; sleep 1.5
ipc control toggle; sleep 0.25; shot control-opening
sleep 1.3; shot control-center
ipc control expand wifi; sleep 1.5; shot control-wifi
ipc control expand bluetooth; sleep 1.5; shot control-bluetooth
ipc control expand projector; sleep 1; shot control-projector
ipc control expand capture; sleep 1; shot control-capture
ipc control expand capture; ipc control ask "konchem dim"; sleep 1; shot control-ask
ipc control ask "make it fly"; sleep 1; shot control-ask-unknown
ipc control toggle; sleep 1
# Edit Controls: the gallery, a control added, a size changed, and the result saved
ipc control edit; sleep 1.5; shot control-edit
ipc control add hotspot; ipc control add timer; ipc control size music w; sleep 1; shot control-edit-changed
ipc control done; sleep 1; shot control-after-edit
cat "$HOME/.config/udaya/control-center.json" > "$OUT/control-center.json" 2>&1 || true
rm -f "$HOME/.config/udaya/control-center.json"
ipc control toggle; sleep 1
ipc barmenu open wifi; sleep 2; shot menu-wifi; ipc barmenu close; sleep 0.6
ipc barmenu open sound; sleep 1.2; shot menu-sound; ipc barmenu close; sleep 0.6
ipc barmenu open udaya; sleep 1.2; shot menu-udaya; ipc barmenu close; sleep 0.6
if [ "$COMP" = hyprland ]; then
    # Stage Manager: three windows; one in the middle, two in the strip on the left
    install -D -m 755 "$INC/usr/lib/udaya/stage" /usr/lib/udaya/stage
    hyprctl dispatch workspace 3 >> "$OUT/hyprland.log" 2>&1; sleep 0.5
    for t in Mail Music Notes; do hyprctl dispatch exec "foot -T $t" >> "$OUT/hyprland.log" 2>&1; sleep 1.2; done
    ipc stage on; sleep 3; shot stage-manager
    /usr/lib/udaya/stage list > "$OUT/stage.log" 2>&1
    hyprctl clients >> "$OUT/stage.log" 2>&1
    ipc stage off; sleep 2; shot stage-off
    hyprctl dispatch workspace 2 >> "$OUT/hyprland.log" 2>&1; sleep 0.5
fi
ipc keys toggle; sleep 1.2; shot keys
ipc keys toggle; sleep 1
mkdir -p "$HOME/.cache/udaya"
printf '{"kind":"volume","value":60,"text":"","t":%s}' "$(date +%s)" > "$HOME/.cache/udaya/osd.json"
sleep 2.5; shot osd
notify-send "Your apps are ready" "8 of 8 apps installed." 2>> "$OUT/shell.log" || true
sleep 1.5; shot notification
kill $QS; wait $QS 2>/dev/null; sleep 1

# ---- 5a. The desktop in Telugu (language picked in the installer) -------------------
printf 'te:en\n' > "$HOME/.config/udaya/language"
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 6; shot te-desktop
ipc launcher toggle; sleep 3; shot te-launcher; ipc launcher toggle; sleep 1.5
ipc control toggle; sleep 1.5; shot te-control-center; ipc control toggle; sleep 1
ipc keys toggle; sleep 1.2; shot te-keys; ipc keys toggle
kill $QS; wait $QS 2>/dev/null; rm -f "$HOME/.config/udaya/language"

# ---- 5b2. The newer desktop widgets (weather needs the internet; the rest work offline) --
install -D -m 644 "$INC/usr/share/udaya/festivals.json" /usr/share/udaya/festivals.json
printf '[{"t":"Finish the DBMS record","done":false},{"t":"Pay the Wi-Fi bill","done":true},{"t":"Call Amma","done":false}]' > "$HOME/.config/udaya/todo.json"
printf '[{"date":"2027-01-20","name":"Semester exams"}]' > "$HOME/.config/udaya/countdowns.json"
printf '17.385 78.487 Hyderabad\n' > "$HOME/.config/udaya/location"
printf 'weather festival focus notes network music photos batteries\n' > "$HOME/.config/udaya/widgets"
qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 12; shot desktop-new-widgets
kill $QS; wait $QS 2>/dev/null
printf 'catppuccin-latte\n' > "$HOME/.config/udaya/theme"
qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 10; shot light-desktop-new-widgets
kill $QS; wait $QS 2>/dev/null; rm -f "$HOME/.config/udaya/location"

# ---- 5c. A light theme everywhere, all widgets, theme picker, "All" apps, Settings ------
printf 'catppuccin-latte\n' > "$HOME/.config/udaya/theme"
printf 'clock calendar system\n' > "$HOME/.config/udaya/widgets"
UDAYA_DEMO_HOUR=21 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 7; shot light-desktop-widgets
ipc control toggle; sleep 1.5; shot light-control-center; ipc control toggle; sleep 1
ipc launcher all; sleep 3; shot launcher-all-apps; ipc launcher toggle; sleep 1.5
ipc launcher category util; sleep 2; shot launcher-category; ipc launcher toggle; sleep 1.5
ipc launcher find movie; sleep 2; shot launcher-light-movie; ipc launcher toggle; sleep 1
ipc themes toggle; sleep 2; shot theme-picker; ipc themes toggle; sleep 1
# screens picker (Super+P): extend / duplicate / second only / main only
ipc screens toggle; sleep 1.5; shot screens-picker; ipc screens toggle; sleep 0.5
# right-click menus (Windows-like): dock app, desktop, widget; then pin an app and see the dock
ipc menu dock; sleep 1.2; shot menu-dock; ipc menu close; sleep 0.5
ipc menu desktop; sleep 1.2; shot menu-desktop; ipc menu close; sleep 0.5
ipc menu widget; sleep 1.2; shot menu-widget; ipc menu close; sleep 0.5
ipc menu pin foot; ipc menu pin org.udaya.welcome; sleep 1.5; shot dock-pinned
if python3 -c 'import PyQt6' 2>/dev/null; then
    for pg in bluetooth appearance widgets display safety power input notifications users apps privacy storage a11y lock screensaver; do
        QT_QPA_PLATFORM=wayland python3 "$INC/usr/bin/udaya-settings" --page $pg >> "$OUT/settings.log" 2>&1 &
        SP=$!; sleep 4; shot "settings-light-$pg"; kill $SP; wait $SP 2>/dev/null
    done
    # a drop-down list open (light theme, then dark): it must be a solid panel
    UDAYA_CI_POPUP=1 QT_QPA_PLATFORM=wayland python3 "$INC/usr/bin/udaya-settings" --page power >> "$OUT/settings.log" 2>&1 &
    SP=$!; sleep 4; shot settings-light-popup; kill $SP; wait $SP 2>/dev/null
    printf 'udaya\n' > "$HOME/.config/udaya/theme"
    UDAYA_CI_POPUP=1 QT_QPA_PLATFORM=wayland python3 "$INC/usr/bin/udaya-settings" --page screensaver >> "$OUT/settings.log" 2>&1 &
    SP=$!; sleep 4; shot settings-popup; kill $SP; wait $SP 2>/dev/null
    printf 'udaya\n' > "$HOME/.config/udaya/theme"; printf 'te:en\n' > "$HOME/.config/udaya/language"
    QT_QPA_PLATFORM=wayland python3 "$INC/usr/bin/udaya-settings" --page appearance >> "$OUT/settings.log" 2>&1 &
    SP=$!; sleep 4; shot settings-te-appearance; kill $SP; wait $SP 2>/dev/null
    rm -f "$HOME/.config/udaya/language"; printf 'udaya\n' > "$HOME/.config/udaya/theme"
    # ---- 5c. Udaya's own apps (no KDE): one kit, one look ----------------------------
    mkdir -p "$HOME/Pictures" "$HOME/Documents" "$HOME/Downloads" "$HOME/Desktop" "$HOME/Music" "$HOME/Videos"
    QT_QPA_PLATFORM=offscreen python3 - "$HOME" <<'PYEOF' >> "$OUT/apps.log" 2>&1
import sys
from pathlib import Path
from PyQt6 import QtGui, QtWidgets, QtCore
app = QtWidgets.QApplication([])
home = Path(sys.argv[1])
for i, c in enumerate(["#ff8a4c", "#4f7fe0", "#3cb478", "#c850a0", "#f0c850", "#6a5acd"]):
    img = QtGui.QImage(1200, 800, QtGui.QImage.Format.Format_RGB32); img.fill(QtGui.QColor(c))
    qp = QtGui.QPainter(img); qp.setPen(QtGui.QColor("white")); f = qp.font(); f.setPixelSize(120); qp.setFont(f)
    qp.drawText(img.rect(), QtCore.Qt.AlignmentFlag.AlignCenter, f"Photo {i + 1}"); qp.end()
    img.save(str(home / f"Pictures/photo-{i + 1}.jpg"))
w = QtGui.QPdfWriter(str(home / "Documents/Udaya notes.pdf")); qp = QtGui.QPainter(w)
for pg in range(3):
    f = qp.font(); f.setPointSize(26); qp.setFont(f); qp.drawText(400, 900, f"Chapter {pg + 1}")
    f.setPointSize(11); qp.setFont(f)
    for j in range(30): qp.drawText(400, 1500 + j * 260, f"Line {j + 1}: Udaya Reader shows PDF books, notes and bills.")
    if pg < 2: w.newPage()
qp.end()
(home / "Documents/todo.txt").write_text("Udaya OS\n- own apps, no KDE\n- Files, Store, Text, Photos, Reader\n")
(home / "Documents/hello.py").write_text("import sys\n\n# Udaya Text: colours for code\ndef hello(name):\n    return f\"Hello, {name}!\"\n\nprint(hello(\"Udaya\"))\n")
print("sample files ready")
PYEOF
    (cd "$HOME/Documents" && zip -q -r "$HOME/Downloads/project.zip" .)
    # a small fake Flathub list for the App Store picture (no flatpak in this container)
    AS=/tmp/udaya-appstream; mkdir -p $AS
    printf '%s' '<components><component type="desktop-application"><id>org.telegram.desktop</id><name>Telegram</name><summary>Fast and secure messaging</summary><categories><category>Network</category><category>Chat</category></categories><bundle type="flatpak">app/org.telegram.desktop/x86_64/stable</bundle></component><component type="desktop-application"><id>com.spotify.Client</id><name>Spotify</name><summary>Online music streaming service</summary><categories><category>Audio</category></categories><bundle type="flatpak">app/com.spotify.Client/x86_64/stable</bundle></component><component type="desktop-application"><id>org.gimp.GIMP</id><name>GIMP</name><summary>Create images and edit photographs</summary><categories><category>Graphics</category></categories><bundle type="flatpak">app/org.gimp.GIMP/x86_64/stable</bundle></component><component type="desktop-application"><id>com.visualstudio.code</id><name>Visual Studio Code</name><summary>Code editing. Redefined.</summary><categories><category>Development</category></categories><bundle type="flatpak">app/com.visualstudio.code/x86_64/stable</bundle></component></components>' > $AS/appstream.xml
    appshot() {    # appshot NAME COMMAND...
        n=$1; shift
        QT_QPA_PLATFORM=wayland UDAYA_STORE_APPSTREAM=$AS "$@" >> "$OUT/apps.log" 2>&1 &
        AP=$!; sleep 5; shot "app-$n"; kill $AP 2>/dev/null; wait $AP 2>/dev/null
    }
    # a few files "opened lately", for Files' "Jump back in" row
    python3 - <<'XB'
import os, pathlib
h = pathlib.Path.home()
fs = [p for p in [h / "Pictures/photo-2.jpg", h / "Documents/todo.txt", h / "Documents/hello.py", h / "Downloads/project.zip"] if p.exists()]
b = "".join(f'<bookmark href="file://{f}" added="2026-12-19T10:0{i}:00Z" modified="2026-12-19T10:0{i}:00Z" visited="2026-12-19T10:0{i}:00Z"/>' for i, f in enumerate(fs))
(h / ".local/share").mkdir(parents=True, exist_ok=True)
(h / ".local/share/recently-used.xbel").write_text(f'<?xml version="1.0"?><xbel version="1.0">{b}</xbel>')
XB
    appshot files-home python3 "$INC/usr/bin/udaya-files"
    appshot files python3 "$INC/usr/bin/udaya-files" "$HOME/Pictures"
    appshot files-list sh -c "printf '[General]\nview=list\n' > $HOME/.config/udaya/files.conf; exec python3 $INC/usr/bin/udaya-files $HOME/Documents"
    appshot store python3 "$INC/usr/bin/udaya-store"
    # a real glass app maximised: open and close Control Center and the Udaya menu over it, with
    # pictures taken while they close (on the laptop a dark band showed through the app)
    if [ "$COMP" = hyprland ]; then
        QT_QPA_PLATFORM=wayland UDAYA_STORE_APPSTREAM=$AS python3 "$INC/usr/bin/udaya-store" >> "$OUT/apps.log" 2>&1 &
        AP=$!; sleep 5; "$INC/usr/lib/udaya/full-screen" >> "$OUT/hyprland.log" 2>&1; sleep 1.5
        hyprctl cursorpos >> "$OUT/maximise.log" 2>&1
        ipc control toggle; sleep 1; shot "glass-cc-open"
        ipc control toggle; for t in 05 15 30 60 120; do sleep 0.$t 2>/dev/null || sleep 1.2; shot "glass-cc-closing-$t"; done
        ipc barmenu open udaya; sleep 1; shot "glass-menu-open"
        ipc barmenu close; for t in 05 15 30 60; do sleep 0.$t; shot "glass-menu-closing-$t"; done
        kill $AP 2>/dev/null; wait $AP 2>/dev/null
    fi
    # Ask Udaya (Super+U): a sum, a how-to, a fix-it, and the "no AI yet" card
    mkdir -p /usr/lib/udaya; install -m 755 "$INC/usr/lib/udaya/ask" "$INC/usr/lib/udaya/ai" /usr/lib/udaya/
    cp -r "$INC/usr/lib/udaya/python" /usr/lib/udaya/ 2>/dev/null; mkdir -p /usr/share/udaya; cp "$ROOT/i18n/strings.json" /usr/share/udaya/i18n.json
    for q in "25% of 1200" "how do I change the wallpaper" "no sound" "write a poem about the sea"; do
        ipc ask ask "$q"; sleep 2.5; shot "ask-$(echo "$q" | tr -cs 'a-z0-9' '-' | cut -c1-20)"
    done
    ipc ask close; sleep 0.5
    # Dark switch off: light backgrounds, same theme and wallpaper
    printf 'light\n' > "$HOME/.config/udaya/mode"; sleep 1.5
    ipc control toggle; sleep 1; shot "mode-light-cc"; ipc control toggle; sleep 0.5
    rm -f "$HOME/.config/udaya/mode"; sleep 1
    appshot text python3 "$INC/usr/bin/udaya-text" "$HOME/Documents/hello.py"
    appshot photos python3 "$INC/usr/bin/udaya-photos"
    appshot photo-one python3 "$INC/usr/bin/udaya-photos" "$HOME/Pictures/photo-2.jpg"
    appshot reader python3 "$INC/usr/bin/udaya-reader" "$HOME/Documents/Udaya notes.pdf"
    appshot archive python3 "$INC/usr/bin/udaya-archive" "$HOME/Downloads/project.zip"
    appshot calculator python3 "$INC/usr/bin/udaya-calculator"
    cat > "$HOME/.config/udaya/clocks.json" <<'CK'
{"alarms":[{"id":"a1","time":"06:30","name":"Wake up","days":[0,1,2,3,4],"on":true},{"id":"a2","time":"07:15","name":"College bus","days":[0,1,2,3,4,5],"on":true},{"id":"a3","time":"21:00","name":"Study","days":[0,1,2,3,4],"on":false}],
 "timers":[],"family":[{"name":"Amma","city":"dubai","tz":"Asia/Dubai"},{"name":"Ravi","city":"london","tz":"Europe/London"},{"name":"Sai","city":"new york","tz":"America/New_York"}],
 "focus":{"work":25,"rest":5,"rounds":4,"label":"Study · DBMS"}}
CK
    appshot clocks python3 "$INC/usr/bin/udaya-clocks"
    export UDAYA_BACKUPS_DEMO="$(python3 -c "
import json,datetime as d
n=d.datetime.now(); ago=[d.timedelta(hours=1),d.timedelta(days=1,hours=2),d.timedelta(days=3),d.timedelta(days=4),d.timedelta(days=11)]
print(json.dumps({'ready':True,'device':'/dev/sda2','free':'212 GB','schedule':'daily','keep':5,'before_update':True,
 'snapshots':[{'name':(n-a).strftime('%Y-%m-%d_%H-%M-%S'),'tags':tg,'desc':ds} for a,tg,ds in zip(ago,'ODDWW',['Before software changes','','','',''])]}))")"
    appshot backups python3 "$INC/usr/bin/udaya-backups"
    unset UDAYA_BACKUPS_DEMO
    UDAYA_CAMERA_DEMO="$ROOT/scripts/ci-camera-demo.jpg" appshot camera python3 "$INC/usr/bin/udaya-camera"
    appshot monitor python3 "$INC/usr/bin/udaya-monitor"
    printf 'catppuccin-latte\n' > "$HOME/.config/udaya/theme"
    appshot files-light python3 "$INC/usr/bin/udaya-files" "$HOME/Pictures"
    printf 'te:en\n' > "$HOME/.config/udaya/language"
    appshot files-te python3 "$INC/usr/bin/udaya-files" "$HOME"
    rm -f "$HOME/.config/udaya/language"; printf 'udaya\n' > "$HOME/.config/udaya/theme"
fi
# ---- 5c. Every shortcut, pressed on a virtual keyboard (wtype), and what happened ---------
if [ "$COMP" = hyprland ] && command -v wtype >/dev/null; then
    ln -sfn "$SHELL_DIR" /usr/share/udaya-shell
    for f in close-window full-screen screenshot show-desktop; do install -D -m 755 "$INC/usr/lib/udaya/$f" /usr/lib/udaya/$f; done
    K="$OUT/keys.txt"; : > "$K"; touch /tmp/shot0; sleep 1
    hyprctl binds -j > "$OUT/binds.json" 2>&1
    nwin() { hyprctl clients -j | python3 -c 'import json,sys; print(len([c for c in json.load(sys.stdin) if c["workspace"]["id"] > 0]))'; }
    layer() { hyprctl layers -j | grep -c "\"namespace\": \"$1\""; }
    aw() { hyprctl activewindow -j | python3 -c "import json,sys; w=json.load(sys.stdin); print(w.get('$1'))"; }
    aws() { hyprctl activeworkspace -j | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])'; }
    # wtype's key presses don't reach Hyprland's shortcuts in this headless session, so each
    # shortcut is looked up in Hyprland's own list (hyprctl binds) and its action run from there:
    # this checks that the shortcut exists and that what it does works
    press() { # press MODS... KEY  (mods: logo ctrl shift alt)
        k=${@: -1}; set -- "${@:1:$(($#-1))}"; mm=0
        for m in "$@"; do case $m in logo) mm=$((mm|64));; shift) mm=$((mm|1));; ctrl) mm=$((mm|4));; alt) mm=$((mm|8));; esac; done
        if [ "$mm" = 0 ] && [ "$k" = Escape ]; then wtype -k Escape 2>>"$OUT/wtype.log"; hyprctl dispatch sendshortcut ,Escape, >/dev/null 2>&1; sleep 0.6
            for n in udaya-launcher:launcher udaya-keys:keys udaya-themes:themes udaya-ask:ask; do
                [ "$(layer ${n%%:*})" = 1 ] && qs -p "$SHELL_DIR" ipc call ${n##*:} toggle >/dev/null 2>&1; done; sleep 0.4; return; fi
        hyprctl binds -j | python3 -c '
import json, sys, subprocess
mm, key = int(sys.argv[1]), sys.argv[2].lower()
for b in json.load(sys.stdin):
    if b["modmask"] == mm and b["key"].lower() == key and not b.get("submap"):
        # the shell runs from the checkout here, not /usr/share/udaya-shell
        arg = b["arg"].replace("qs -p /usr/share/udaya-shell", "qs -p " + sys.argv[3])
        subprocess.run(["hyprctl", "dispatch", b["dispatcher"], arg], stdout=subprocess.DEVNULL)
        sys.exit(0)
print("no shortcut for", mm, key)
sys.exit(1)' "$mm" "$k" "$SHELL_DIR" >> "$OUT/keys-missing.log" 2>&1 || echo "FAIL  no shortcut: $* $k" >> "$K"
        sleep 0.9
    }
    check() { if [ "$2" = "$3" ]; then echo "ok    $1" >> "$K"; else echo "FAIL  $1   (wanted $3, got $2)" >> "$K"; fi; }
    hyprctl dispatch workspace 1 >/dev/null; sleep 0.5
    n0=$(nwin); press logo Return; sleep 1; check "Super+Return opens a terminal" "$(nwin)" "$((n0 + 1))"
    ws1() { hyprctl clients -j | python3 -c 'import json,sys; print(len([c for c in json.load(sys.stdin) if c["workspace"]["id"] == 1]))'; }
    w1=$(ws1); press logo d; check "Super+D shows the desktop" "$(ws1)" "0"
    press logo d; check "Super+D again brings windows back" "$(ws1)" "$w1"
    press logo f; check "Super+F maximises" "$(aw fullscreen)" "1"
    press logo f; check "Super+F again restores" "$(aw fullscreen)" "0"
    press logo ctrl f; check "Super+Ctrl+F full screen" "$(aw fullscreen)" "2"
    press logo ctrl f; check "Super+Ctrl+F again" "$(aw fullscreen)" "0"
    f0=$(aw floating); press logo t; check "Super+T float" "$(aw floating)" "$([ "$f0" = True ] && echo False || echo True)"; press logo t
    press logo 2; check "Super+2 workspace 2" "$(aws)" "2"
    press logo 1; check "Super+1 workspace 1" "$(aws)" "1"
    press logo Tab; check "Super+Tab next workspace" "$([ "$(aws)" != 1 ] && echo moved || echo same)" "moved"; press logo 1
    press logo a; check "Super+A Control Center" "$(layer udaya-control)" "1"; press logo a
    press logo space; check "Super+Space Apps" "$(layer udaya-launcher)" "1"; press Escape
    press logo k; check "Super+K shortcuts sheet" "$(hyprctl layers -j | grep -c '"namespace": "udaya-keys"')" "1"; press Escape
    press logo ctrl shift space; check "Super+Ctrl+Shift+Space themes" "$(layer udaya-themes)" "1"; press Escape
    press logo u; check "Super+U Ask Udaya" "$(layer udaya-ask)" "1"; press Escape
    press logo m; check "Super+M minimise" "$(nwin)" "$n0"
    press logo shift m; sleep 0.5; hyprctl dispatch togglespecialworkspace minimized >/dev/null; sleep 0.5
    hyprctl dispatch movetoworkspace 1,class:foot >/dev/null 2>&1; sleep 0.5
    on3() { hyprctl clients -j | python3 -c 'import json,sys; print(len([c for c in json.load(sys.stdin) if c["workspace"]["id"] == 3]))'; }
    c3=$(on3); press logo shift 3; check "Super+Shift+3 sends to workspace 3" "$(on3)" "$((c3 + 1))"
    press logo 3; c3=$(on3); press logo w; sleep 1; check "Super+W closes" "$(on3)" "$((c3 - 1))"
    press logo 1
    s0=$(find "$HOME/Pictures" -newer /tmp/shot0 -name '*.png' 2>/dev/null | wc -l)
    press shift Print; sleep 1.5
    check "Shift+Print screenshot" "$(find "$HOME/Pictures" -newer /tmp/shot0 -name '*.png' 2>/dev/null | wc -l)" "$((s0 + 1))"
    # Super+Escape: read the bind, don't press it. A real lock stays on after the shell
    # quits below, and Hyprland then shows its "lockscreen died" page for every later picture.
    lockbind=$(hyprctl binds -j | python3 -c 'import json,sys; print(" ".join(b.get("arg","") for b in json.load(sys.stdin) if b.get("key", "").lower() == "escape" and b.get("modmask") == 64))')
    check "Super+Escape is bound to lock" "$(printf '%s' "$lockbind" | grep -c 'lock')" "1"
    cat "$K"
fi
kill $QS; wait $QS 2>/dev/null
rm -f "$HOME/.config/udaya/theme" "$HOME/.config/udaya/widgets" "$HOME/.config/udaya/language"

# ---- 5d. The lock screen pictures (Settings > Lock screen), in a plain window ----------
LP=/tmp/udaya-lockprev; rm -rf $LP; mkdir -p $LP
# Quickshell only loads files inside the config folder: copy the shell's pieces next to it
cp -r "$SHELL_DIR"/*.qml "$SHELL_DIR"/*.js "$SHELL_DIR"/themes "$SHELL_DIR"/strings.json $LP/; rm -f $LP/shell.qml
cat > $LP/shell.qml <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
ShellRoot {
    id: sr
    property var theme: null
    property var words: ({})
    FileView { path: Quickshell.shellDir + "/themes/" + (Quickshell.env("UDAYA_THEME") || "udaya") + ".json"; blockLoading: true
               onLoaded: sr.theme = JSON.parse(text()) }
    FileView { path: Quickshell.shellDir + "/strings.json"; blockLoading: true
               onLoaded: { const d = JSON.parse(text()); const o = {}; for (const k in d.strings) o[k] = d.strings[k].en; sr.words = o } }
    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        color: "black"
        LockScreen {
            anchors.fill: parent; standalone: false; locked: true; viewVisible: true
            userName: "Vishnu Raghava"; theme: sr.theme
            tr: function (k) { return sr.words[k] || k }
            bgStyle: Quickshell.env("UDAYA_LOCK_STYLE") || "aurora"
            wallpaper: Quickshell.env("UDAYA_WALLPAPER") || ""
            photos: Quickshell.env("HOME") + "/Pictures"
        }
    }
}
QML
hyprctl dispatch movecursor 5000 5000 >/dev/null 2>&1
# a real wallpaper for "tahoe" and "desktop": the first Udaya one, from the wallpapers branch
WP=/tmp/udaya-wall.webp
command -v git >/dev/null || apt-get install -y -q git >> "$OUT/apt.log" 2>&1
git config --global --add safe.directory '*' 2>/dev/null
if git -C "$ROOT" fetch -q --depth 1 origin wallpapers 2>/dev/null; then
    f=$(git -C "$ROOT" ls-tree -r --name-only FETCH_HEAD udaya/ | grep -E '\.(webp|jpg|png)$' | head -n1)
    [ -n "$f" ] && git -C "$ROOT" show "FETCH_HEAD:$f" > $WP
fi
[ -s $WP ] && export UDAYA_WALLPAPER=$WP
for st in tahoe reflection desktop sky aurora stars waves glow fireflies rain photos; do
    UDAYA_LOCK_STYLE=$st UDAYA_DEMO_HOUR=19 qs -p $LP >> "$OUT/lock-styles.log" 2>&1 &
    QL=$!; sleep 5; shot "lock-$st"; kill $QL; wait $QL 2>/dev/null
done
UDAYA_THEME=catppuccin-latte UDAYA_LOCK_STYLE=glow qs -p $LP >> "$OUT/lock-styles.log" 2>&1 &
QL=$!; sleep 5; shot "lock-glow-latte"; kill $QL; wait $QL 2>/dev/null

# ---- 5e. Widget sizes: small, medium and large ------------------------------------------
printf 'clock calendar system weather festival focus notes music photos network\n' > "$HOME/.config/udaya/widgets"
printf '17.385 78.487 Hyderabad\n' > "$HOME/.config/udaya/location"
printf '{"clock":"s","calendar":"s","system":"s","weather":"s","festival":"s","focus":"s","notes":"s","music":"s","photos":"s","network":"s"}' > "$HOME/.config/udaya/widget-sizes.json"
install -D -m 755 "$INC/usr/lib/udaya/icon-map" /usr/lib/udaya/icon-map
hyprctl dispatch movecursor 5000 5000 >/dev/null 2>&1
UDAYA_DEMO_BATTERY=64 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 12; shot widgets-small
printf '{"clock":"m","calendar":"m","system":"m","weather":"m","festival":"m","focus":"m","notes":"m","music":"m","photos":"m","network":"m"}' > "$HOME/.config/udaya/widget-sizes.json"
sleep 3; shot widgets-medium
printf '{"clock":"l","calendar":"l","system":"l","weather":"l","festival":"l","focus":"l","notes":"l","music":"l","photos":"l","network":"l"}' > "$HOME/.config/udaya/widget-sizes.json"
sleep 3; shot widgets-large
printf '{"clock":"l","calendar":"s","system":"s","weather":"m","festival":"s","focus":"s","notes":"m","music":"m","photos":"l","network":"m"}' > "$HOME/.config/udaya/widget-sizes.json"
sleep 3; shot widgets-mixed
ipc menu widget; sleep 1.2; shot menu-widget-sizes; ipc menu close; sleep 0.5
# notifications: a normal one, an urgent one, Do Not Disturb, a muted app
notify-send -a Firefox -i firefox-esr "Download finished" "udaya-os.iso (2.4 GB) is in Downloads" >> "$OUT/notify.log" 2>&1
sleep 0.6
notify-send -a Telegram "Ravi" "Are you coming to the lab today?" >> "$OUT/notify.log" 2>&1
sleep 1.5; shot notify-two
notify-send -u critical -a Battery "Battery low" "10% left. Plug in soon." >> "$OUT/notify.log" 2>&1
sleep 1.5; shot notify-critical
echo 1 > "$HOME/.config/udaya/silent"; sleep 1
notify-send -a Firefox "This should not show" "Do Not Disturb is on" >> "$OUT/notify.log" 2>&1
sleep 1.5; shot notify-silent; echo 0 > "$HOME/.config/udaya/silent"; sleep 1
printf 'Telegram\n' > "$HOME/.config/udaya/notify-muted"; sleep 1
notify-send -a Telegram "Muted app" "This should not show" >> "$OUT/notify.log" 2>&1
sleep 1.5; shot notify-muted; rm -f "$HOME/.config/udaya/notify-muted"
echo "apps seen: $(tr '\n' ',' < "$HOME/.config/udaya/notify-apps" 2>/dev/null)" >> "$OUT/notify.log"
sleep 7; shot notify-gone
ipc notes toggle; sleep 1.2; shot notify-centre; ipc notes toggle; sleep 0.6
# the screensaver's scenes (drawn by the shell)
for sc in aurora stars waves glow fireflies rain sky photos; do
    ipc saver play $sc; sleep 4; shot "saver-$sc"; ipc saver stop; sleep 0.8
done
# the screensaver starts by itself when nothing is touched ("Start after", 30 s here)
if [ "$COMP" = hyprland ]; then
    install -D -m 755 "$INC/usr/bin/udaya-screensaver" /usr/bin/udaya-screensaver
    [ -e /usr/share/udaya-shell ] || ln -s "$SHELL_DIR" /usr/share/udaya-shell
    # does the compositor report idle at all? hypridle, same protocol, 10 s
    apt-get install -y -q -t trixie-backports hypridle >> "$OUT/apt.log" 2>&1 || apt-get install -y -q hypridle >> "$OUT/apt.log" 2>&1
    printf 'listener {\n    timeout = 10\n    on-timeout = touch /tmp/hypridle-fired\n}\n' > /tmp/hi.conf
    (hypridle -c /tmp/hi.conf > "$OUT/hypridle.log" 2>&1 &)
    printf '{"on": true, "after": 30, "kind": "aurora", "clock": true}' > "$HOME/.config/udaya/screensaver.json"
    ipc saver reload; sleep 2
    qs -p "$SHELL_DIR" ipc call saver state >> "$OUT/saver-idle.log" 2>&1
    # no keyboard or mouse here: say the last key was 100 s ago (what input-activity notes)
    mkdir -p /run/udaya && touch -d '-100 seconds' /run/udaya/last-input
    sleep 34; shot saver-idle
    qs -p "$SHELL_DIR" ipc call saver state >> "$OUT/saver-idle.log" 2>&1
    echo "saver layers: $(hyprctl layers 2>&1 | grep -c udaya-saver)" >> "$OUT/saver-idle.log"
    echo "hypridle fired: $([ -e /tmp/hypridle-fired ] && echo yes || echo no)" >> "$OUT/saver-idle.log"
    pkill -x hypridle; rm -f /run/udaya/last-input
    ipc saver stop; sleep 0.8
    rm -f "$HOME/.config/udaya/screensaver.json"
    [ -L /usr/share/udaya-shell ] && rm /usr/share/udaya-shell
fi
kill $QS; wait $QS 2>/dev/null
rm -f "$HOME/.config/udaya/widgets" "$HOME/.config/udaya/location" "$HOME/.config/udaya/widget-sizes.json"

# ---- 5f. The screensaver (TerminalTextEffects, like Omarchy) ---------------------------
if [ "$COMP" = hyprland ]; then
    apt-get install -y -q python3-pip >> "$OUT/apt.log" 2>&1
    pip install -q --break-system-packages --no-compile --target /usr/lib/udaya/tte terminaltexteffects==0.15.0 >> "$OUT/screensaver.log" 2>&1
    install -D -m 755 "$INC/usr/bin/udaya-screensaver" /usr/bin/udaya-screensaver
    install -D -m 755 "$INC/usr/lib/udaya/screensaver-run" /usr/lib/udaya/screensaver-run
    mkdir -p /usr/share/udaya/screensaver; cp "$INC"/usr/share/udaya/screensaver/*.txt /usr/share/udaya/screensaver/
    mkdir -p /usr/share/udaya-shell; cp -r "$SHELL_DIR/themes" /usr/share/udaya-shell/ 2>/dev/null || true
    for art in udaya charminar lotus himalaya clock words; do
        printf '{"on": true, "effect": "%s", "art": "%s", "words": "Hello VR", "colours": "theme"}' \
            "$(case $art in udaya) echo beams;; clock) echo matrix;; words) echo fireworks;; charminar) echo print;; lotus) echo bubbles;; *) echo rain;; esac)" "$art" > "$HOME/.config/udaya/screensaver.json"
        udaya-screensaver preview >> "$OUT/screensaver.log" 2>&1
        sleep 2.5; shot "screensaver-$art-moving"
        sleep 6; shot "screensaver-$art"
        hyprctl clients >> "$OUT/screensaver.log" 2>&1
        udaya-screensaver stop; sleep 1
    done
    rm -f "$HOME/.config/udaya/screensaver.json"
fi

# ---- 5g. Every Settings control, worked one by one (no screen needed) -----------------
mkdir -p /tmp/st-home/.config/udaya /tmp/st-home/Pictures
HOME=/tmp/st-home QT_QPA_PLATFORM=offscreen timeout 600 python3 "$ROOT/scripts/ci-settings-test.py" \
    "$INC/usr/bin/udaya-settings" "$OUT/settings-test.txt" > "$OUT/settings-test.log" 2>&1 \
    && echo "settings test: every page passed" || echo "::warning title=Settings test::see settings-test.txt"
grep -E "::error" "$OUT/settings-test.log" || true

# ---- 5b. Lite mode -------------------------------------------------------------------
touch /run/udaya-lowmem
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 8; shot desktop-lite; kill $QS; wait $QS 2>/dev/null; rm -f /run/udaya-lowmem

# ---- 6. The Udaya Installer (demo mode: no disk is touched) ----------------------------
IDIR=/tmp/udaya-installer
iipc() { qs -p "$IDIR" ipc call installer "$@" >> "$OUT/installer.log" 2>&1; }
UDAYA_INSTALLER_AUTH='{"fingerprint":true,"reader":"Goodix","face":"Integrated IR Camera"}' UDAYA_ENGINE="$INC/usr/lib/udaya/installer/engine" UDAYA_INSTALLER_DEMO=1 qs -p "$IDIR" >> "$OUT/installer.log" 2>&1 &
QI=$!; sleep 6; shot installer-0-welcome
"$INC/usr/lib/udaya/installer/engine" --disks > "$OUT/engine-disks.json" 2>> "$OUT/installer.log"
iipc demoFill
for n in 1 2 3 4 5; do iipc page $n; sleep 1.2; shot "installer-$n"; done
iipc progress 18; sleep 1.5; shot installer-6-progress
iipc page 7; sleep 1; shot installer-7-done
for l in te hi ta; do iipc lang $l; iipc page 3; sleep 1; shot "installer-$l"; done
iipc lang te; iipc page 0; sleep 1; shot installer-te-welcome
kill $QI; wait $QI 2>/dev/null

# ---- 6a. The login screen (greetd isn't here, so it only shows itself) -----------------
qs -p "$INC/usr/share/udaya/greeter" >> "$OUT/greeter.log" 2>&1 &
QG=$!; sleep 5; shot login-screen; kill $QG; wait $QG 2>/dev/null
# the password prompt module (Quickshell.Services.Polkit) must load
timeout 8 qs -p "$INC/usr/share/udaya/polkit" >> "$OUT/polkit.log" 2>&1; echo "polkit agent exit: $?" >> "$OUT/polkit.log"

# ---- 6b. Lock screen (last: it stays locked) ------------------------------------------
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 6
ipc lock lock; sleep 2.5; shot lock-screen
# notifications while locked: app name only until unlocked (Settings > Lock screen > Show previews)
notify-send -a Telegram "Ravi" "Are you coming to the lab today?" >> "$OUT/notify.log" 2>&1
notify-send -a Firefox "Download finished" "udaya-os.iso is in Downloads" >> "$OUT/notify.log" 2>&1
sleep 1.5; shot lock-notes
# Settings > Lock screen > Customize: serif clock in Telugu digits, date below, light rays
mkdir -p "$HOME/.config/udaya"
printf '{"font":"serif","weight":600,"color":"theme","num":"telugu","date":"short","place":"below","ambient":"rays","secs":true}\n' > "$HOME/.config/udaya/lock-clock.json"
sleep 2.5; shot lock-custom

kill $QS
cp "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log "$OUT/hyprland-full.log" 2>/dev/null
ls -la "$OUT"
