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
    qt6-svg-plugins libgl1-mesa-dri >> "$OUT/apt.log" 2>&1
dpkg-query -W -f '${Package} ${Version}\n' quickshell sway > "$OUT/versions.log"

export HOME=/root USER=root
export XDG_RUNTIME_DIR=/tmp/xdg; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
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

# Every theme at sunrise and at dusk
for t in $(python3 -c 'import json; print(" ".join(x["id"] for x in json.load(open("shell/themes/index.json"))))'); do
  for h in 7 18.2; do
    UDAYA_PREVIEW=1 UDAYA_THEME=$t UDAYA_DEMO_HOUR=$h qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
    QS=$!; sleep 5
    grim "$OUT/theme-$t-$h.png" 2>> "$OUT/grim.log"
    kill $QS; wait $QS 2>/dev/null; sleep 0.5
  done
done

# Lite mode: same shell, no animations
touch /run/udaya-lowmem
UDAYA_DEMO_HOUR=7 qs -p "$SHELL_DIR" >> "$OUT/shell.log" 2>&1 &
QS=$!; sleep 8; grim "$OUT/desktop-lite.png" 2>> "$OUT/grim.log"; kill $QS
ls -la "$OUT"
