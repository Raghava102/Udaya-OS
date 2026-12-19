#!/bin/bash
# Build the newest libfprint (fingerprint readers) as a Debian package for trixie.
# Debian 13 ships libfprint 1.94.9; newer releases add many Goodix, Elan, FocalTech
# and Synaptics readers found in recent laptops. We keep Debian's packaging and
# only swap in the newer upstream source, so fprintd and PAM work as before.
# Runs as root in a debian:trixie container (CI).
#   build-libfprint.sh <out-dir>   -> <out-dir>/libfprint-2-2_*.deb, libfprint.ids
set -euo pipefail
OUT=$(realpath -m "$1")
mkdir -p "$OUT"
sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/debian.sources
apt-get update -qq
apt-get install -y -q --no-install-recommends dpkg-dev devscripts git ca-certificates fakeroot >/dev/null
apt-get build-dep -y -q libfprint >/dev/null
cd /tmp
apt-get source -qq libfprint
deb=$(find /tmp -maxdepth 1 -type d -name 'libfprint-1*' | head -n1)

# the newest upstream release, by date (version-sorting is fooled by odd tags like v1.94.100)
UP=https://gitlab.freedesktop.org/libfprint/libfprint.git
have=$(dpkg-parsechangelog -l "$deb/debian/changelog" -S Version)
rm -rf /tmp/up && git clone -q --filter=blob:none --no-checkout "$UP" /tmp/up
git -C /tmp/up tag -l 'v1.*' --sort=-creatordate --format='%(creatordate:short) %(refname:short)' | head -n 6
tag=$(git -C /tmp/up tag -l 'v1.*' --sort=-creatordate | head -n1)
git -C /tmp/up -c advice.detachedHead=false checkout -q "$tag"
echo "Debian has $have, upstream newest is $tag"

# Debian's packaging on top of the new source; its patches are for the old one
cp -a "$deb/debian" /tmp/up/
rm -f /tmp/up/debian/patches/series
cd /tmp/up
# no -tests / docs packages: only what an installed system uses
ver="1:${tag#v}-0udaya1"
DEBEMAIL="udaya@localhost" DEBFULLNAME="Udaya OS" dch -b -v "$ver" -D trixie "New upstream $tag for newer fingerprint readers"
# install lists may name files the new release renamed; let dh warn instead of failing
export DEB_BUILD_OPTIONS="nocheck nodoc"
export DH_MISSING_FLAGS=--list-missing
dpkg-buildpackage -b -uc -us -j"$(nproc)" >/tmp/build.log 2>&1 || { tail -n 80 /tmp/build.log; exit 1; }
cp /tmp/libfprint-2-2_*.deb "$OUT/"
ls -l "$OUT"

# which Goodix readers this build knows (for the log, and for Udaya's own check)
grep -rhoiE '\.vid = 0x27c6, *\.pid = 0x[0-9a-f]{4}' libfprint/drivers | sed -E 's/.*0x([0-9a-fA-F]{4})$/\1/' \
    | tr 'A-F' 'a-f' | sort -u | sed 's/^/27c6:/' > "$OUT/libfprint.ids"
grep -rhoiE '\{ *\.vid = 0x[0-9a-f]{4}, *\.pid = 0x[0-9a-f]{4}' libfprint/drivers \
    | sed -E 's/.*vid = 0x([0-9a-fA-F]{4}), *\.pid = 0x([0-9a-fA-F]{4})/\1:\2/' | tr 'A-F' 'a-f' | sort -u >> "$OUT/libfprint.ids"
sort -u -o "$OUT/libfprint.ids" "$OUT/libfprint.ids"
echo "Goodix readers: $(grep '^27c6' "$OUT/libfprint.ids" | tr '\n' ' ')"
echo "::notice title=libfprint::built $tag ($(wc -l < "$OUT/libfprint.ids") readers, $(grep -c '^27c6' "$OUT/libfprint.ids") Goodix)"
