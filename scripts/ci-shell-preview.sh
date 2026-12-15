#!/bin/bash
# Run udaya-shell under real Quickshell, headless, and take screenshots.
# Runs inside a debian:trixie container (.github/workflows/shell-preview.yml).
# Output: preview/*.png and preview/*.log
set -u
cd "$(dirname "$0")/.." || exit 1
OUT=preview
rm -rf "$OUT"; mkdir -p "$OUT"
export DEBIAN_FRONTEND=noninteractive

echo "deb http://deb.debian.org/debian trixie-backports main" > /etc/apt/sources.list.d/backports.list
apt-get update -q > "$OUT/apt.log" 2>&1
apt-get install -y -q -t trixie-backports quickshell >> "$OUT/apt.log" 2>&1 || { tail -30 "$OUT/apt.log"; exit 1; }
apt-get install -y -q python3 sway grim fonts-inter fonts-noto-core papirus-icon-theme fonts-jetbrains-mono \
    qt6-svg-plugins libgl1-mesa-dri libnotify-bin dbus-x11 fonts-noto-ui-core >> "$OUT/apt.log" 2>&1
dpkg-query -W -f '${Package} ${Version}\n' quickshell sway > "$OUT/versions.log"

export HOME=/root USER=root
export XDG_RUNTIME_DIR=/tmp/xdg; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
# a session bus, for notifications (UPower and PipeWire are simply absent here)
eval "$(dbus-launch --sh-syntax)"
# Quickshell reads the icon theme from QS_ICON_THEME when no desktop theme is set
export QS_ICON_THEME=Papirus-Dark

cat > /tmp/sway.conf <<'SWAY'
output HEADLESS-1 resolution 1440x900 position 0 0
default_border none
SWAY
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
  sway -c /tmp/sway.conf > "$OUT/sway.log" 2>&1 &
for _ in $(seq 1 50); do ls "$XDG_RUNTIME_DIR"/wayland-* >/dev/null 2>&1 && break; sleep 0.2; done
WAYLAND_DISPLAY=$(basename "$(ls "$XDG_RUNTIME_DIR"/wayland-? | head -n1)"); export WAYLAND_DISPLAY
export QT_QUICK_BACKEND=software QT_QPA_PLATFORM=wayland

SHELL_DIR=$PWD/shell
for h in 6.7 12.5 17.6 21; do
  UDAYA_DEMO_HOUR=$h qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
  QS=$!
  sleep 8
  grim "$OUT/desktop-$h.png" 2>> "$OUT/grim.log"
  kill $QS; wait $QS 2>/dev/null; sleep 1
done

# A few themes (with a photo wallpaper if the wallpapers branch is checked out)
for t in udaya tokyo-night nord deccan student; do
  UDAYA_PREVIEW=1 UDAYA_THEME=$t UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
  QS=$!; sleep 5
  grim "$OUT/theme-$t.png" 2>> "$OUT/grim.log"
  kill $QS; wait $QS 2>/dev/null; sleep 0.5
done

# Sunrise launcher and Control Center, opened over IPC like the Meta key does
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 6
qs -p "$SHELL_DIR" ipc call launcher toggle >> "$OUT/shell.log" 2>&1
sleep 0.4; grim "$OUT/launcher-opening.png" 2>> "$OUT/grim.log"
sleep 2.5; grim "$OUT/launcher.png" 2>> "$OUT/grim.log"
qs -p "$SHELL_DIR" ipc call launcher toggle >> "$OUT/shell.log" 2>&1; sleep 1.5
qs -p "$SHELL_DIR" ipc call control toggle >> "$OUT/shell.log" 2>&1
sleep 1.5; grim "$OUT/control-center.png" 2>> "$OUT/grim.log"
mkdir -p "$HOME/.cache/udaya"
printf '[{"id":"{a}","title":"Home","app":"dolphin","desktop":"org.kde.dolphin","active":true,"minimized":false},{"id":"{b}","title":"VLC","app":"vlc","desktop":"vlc","active":false,"minimized":false}]' > "$HOME/.cache/udaya/windows.json"
printf '{"kind":"volume","value":60,"text":"","t":%s}' "$(date +%s)" > "$HOME/.cache/udaya/osd.json"
sleep 0.6; grim "$OUT/osd-and-running.png" 2>> "$OUT/grim.log"
notify-send "Your apps are ready" "8 of 8 apps installed." 2>> "$OUT/shell.log" || true
sleep 1.5; grim "$OUT/notification.png" 2>> "$OUT/grim.log"
kill $QS; wait $QS 2>/dev/null; sleep 1

# Lite mode: same shell, no animations
touch /run/udaya-lowmem
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 8; grim "$OUT/desktop-lite.png" 2>> "$OUT/grim.log"; kill $QS
ls -la "$OUT"
