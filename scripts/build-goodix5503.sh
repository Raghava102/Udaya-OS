#!/bin/bash
# Community driver for the Goodix 27c6:5503 fingerprint reader (ThinkPad E14 Gen 3,
# IdeaPad 3 and other Lenovo laptops), from github.com/RubarMo/goodix-5503-10062-linux
# (LGPL-2.1+, based on Duro02/goodix-5503-linux). Upstream libfprint has no driver
# for this reader.
# We build its Debian package for Debian 13 and keep a copy of its sources. Nothing
# is installed by default: "udaya-goodix5503-setup" does that on a laptop that has
# the reader, after asking (it pairs the sensor with a new key, see that script).
# Runs as root in a debian:trixie container (CI).
#   build-goodix5503.sh <includes.chroot dir>
set -euo pipefail
INC=$(realpath -m "$1")
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=https://github.com/RubarMo/goodix-5503-10062-linux.git
PIN=7cbb3b5            # tested commit (2026-12-06)

apt-get update -qq
apt-get install -y -q --no-install-recommends build-essential git patch meson ninja-build pkg-config udev \
    gobject-introspection libgirepository1.0-dev libglib2.0-dev libcairo2-dev libopencv-dev libgudev-1.0-dev \
    libgusb-dev libssl-dev libpixman-1-dev python3 python3-venv python3-gi fprintd libpam-fprintd dpkg-dev \
    ca-certificates curl systemd-dev openssl >/dev/null

rm -rf /tmp/g5503
git clone -q "$REPO" /tmp/g5503
git -C /tmp/g5503 -c advice.detachedHead=false checkout -q "$PIN"
cd /tmp/g5503
DISTRO_TAG=debian13 bash packaging/debian/build-deb.sh > /tmp/g5503-build.log 2>&1 || { tail -n 60 /tmp/g5503-build.log; exit 1; }
deb=$(ls .tools/packages/libfprint-goodix5503_*.deb | head -n1)
dpkg-deb -I "$deb" | sed -n '/Package:/,/Description:/p'

mkdir -p "$INC/usr/share/udaya/drivers" "$INC/usr/share/udaya/goodix5503"
cp "$deb" "$INC/usr/share/udaya/drivers/"
# its sources (pairing tool, scripts) without git history or build files
git archive --format=tar HEAD | tar -x -C "$INC/usr/share/udaya/goodix5503"
echo "$PIN" > "$INC/usr/share/udaya/goodix5503/UDAYA_PINNED_COMMIT"
# Udaya's fix: some sensors refuse to hand out the old Windows pairing record (status
# 0x01); pairing doesn't need it, so the backup step goes on without it
patch -p1 -d "$INC/usr/share/udaya/goodix5503" < "$HERE/goodix5503-skip-unreadable-backup.patch"
echo "::notice title=goodix5503::built $(basename "$deb")"
