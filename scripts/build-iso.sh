#!/bin/bash
# Build the Udaya OS live ISO with live-build.
#
# Run on Debian 13 (trixie), as root, with ~15 GB free and a network
# connection. Takes 20-60 minutes the first time.
#
#   sudo apt install live-build
#   sudo ./scripts/build-iso.sh          # -> out/udaya-os-<version>-amd64.iso
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
ISO="$ROOT/iso"
VERSION=$(cat "$ROOT/VERSION")

[ "$(id -u)" -eq 0 ] || { echo "build-iso: run as root (sudo)" >&2; exit 1; }
command -v lb >/dev/null || { echo "build-iso: live-build missing - apt install live-build" >&2; exit 1; }

# 1. Branding artwork and version into the image
mkdir -p "$ISO/config/includes.chroot/usr/share/udaya/branding" \
         "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images"
cp "$ROOT"/assets/logo-*.png "$ROOT"/assets/welcome.png "$ROOT"/assets/boot-background.png "$ISO/config/includes.chroot/usr/share/udaya/branding/"
cp "$ROOT/assets/wallpaper-1920x1080.png" \
   "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images/1920x1080.png"
cp "$ROOT/assets/wallpaper-3840x2160.png" \
   "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images/3840x2160.png"
cp "$ROOT/VERSION" "$ISO/config/includes.chroot/usr/share/udaya/VERSION"

# udaya-shell (Quickshell QML), without the preview harness
rm -rf "$ISO/config/includes.chroot/usr/share/udaya-shell"
mkdir -p "$ISO/config/includes.chroot/usr/share/udaya-shell"
cp "$ROOT"/shell/*.qml "$ISO/config/includes.chroot/usr/share/udaya-shell/"
cp -r "$ROOT/shell/themes" "$ISO/config/includes.chroot/usr/share/udaya-shell/"

# Udaya Installer (Quickshell QML), with the living sky from the shell
rm -rf "$ISO/config/includes.chroot/usr/share/udaya-installer"
mkdir -p "$ISO/config/includes.chroot/usr/share/udaya-installer"
cp "$ROOT"/installer/*.qml "$ROOT/shell/Sky.qml" "$ISO/config/includes.chroot/usr/share/udaya-installer/"

# Theme wallpapers: the first 6 of every theme from the `wallpapers` branch
# (built by .github/workflows/wallpapers.yml; the rest: udaya-wallpapers more)
WP="$ISO/config/includes.chroot/usr/share/udaya/wallpapers"
rm -rf "$WP"; mkdir -p "$WP"
WPSRC="$ROOT/wallpapers-src"
if [ -f "$WPSRC/index.json" ]; then
    for d in "$WPSRC"/*/; do
        t=$(basename "$d"); [ "$t" = previews ] && continue
        mkdir -p "$WP/$t"
        find "$d" -maxdepth 1 -name '*.webp' | sort | head -n 6 | xargs -r cp -t "$WP/$t/"
    done
    cp "$WPSRC/CREDITS.md" "$WP/" 2>/dev/null || true
    echo "::notice::wallpapers: $(find "$WP" -name '*.webp' | wc -l) files, $(du -sh "$WP" | cut -f1)"
else
    echo "::warning::no wallpapers branch yet: themes fall back to the living sky"
fi
mkdir -p "$ISO/config/includes.chroot/usr/share/doc/udaya-os"
cp "$ROOT"/LICENSES/*.txt "$ISO/config/includes.chroot/usr/share/doc/udaya-os/"

# 2. Boot menu background (GRUB for UEFI, isolinux for BIOS)
for bl in grub-pc isolinux; do
    src="/usr/share/live/build/bootloaders/$bl"
    dst="$ISO/config/bootloaders/$bl"
    [ -d "$src" ] || continue
    rm -rf "$dst"; mkdir -p "$dst"
    cp -a "$src/." "$dst/"
    rm -f "$dst/splash.svg"
    cp "$ROOT/assets/boot-background.png" "$dst/splash.png"
done

# Boot menu waits 3 s, then starts Udaya by itself (live-build's GRUB menu
# otherwise waits for Enter forever)
for cfg in "$ISO/config/bootloaders/grub-pc/config.cfg" "$ISO/config/bootloaders/grub-pc/grub.cfg"; do
    [ -f "$cfg" ] || continue
    sed -i -E '/^\s*set timeout(_style)?=/d' "$cfg"
    printf '\nset timeout=3\nset timeout_style=menu\n' >> "$cfg"
    echo "::notice title=boot menu::timeout 3 s in $(basename "$cfg")"
    break
done

# Boot menu wording: "Udaya OS" title and "Try Udaya OS" entries instead of
# live-build's "Live Boot Menu with GRUB" / "Live system". Only touches the
# throwaway build container's copy of live-build.
for f in $(grep -rlE "Live Boot Menu|Live system" /usr/lib/live/build /usr/share/live/build "$ISO/config/bootloaders" 2>/dev/null); do
    sed -i -e 's/Live Boot Menu with GRUB/Udaya OS/g' \
           -e 's/Live Boot Menu with Syslinux/Udaya OS/g' \
           -e 's/Live system (fail-safe mode)/Try Udaya OS (safe graphics)/g' \
           -e 's/Live system/Try Udaya OS/g' "$f" || true
    echo "::notice title=boot menu::renamed entries in $f"
done

# 3. Build
cd "$ISO"
lb clean
lb config
lb build

mkdir -p "$ROOT/out"
OUT="$ROOT/out/udaya-os-${VERSION}-amd64.iso"
mv -f "$ISO"/udaya*.iso "$OUT"
(cd "$ROOT/out" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256")
echo
echo "Done: $OUT"
echo "Test it:  qemu-system-x86_64 -enable-kvm -m 4G -smp 4 -vga virtio -cdrom $OUT"
