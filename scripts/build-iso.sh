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
cp "$ROOT"/assets/logo-*.png "$ROOT"/assets/welcome.png "$ISO/config/includes.chroot/usr/share/udaya/branding/"
cp "$ROOT/assets/wallpaper-1920x1080.png" \
   "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images/1920x1080.png"
cp "$ROOT/assets/wallpaper-3840x2160.png" \
   "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images/3840x2160.png"
cp "$ROOT/VERSION" "$ISO/config/includes.chroot/usr/share/udaya/VERSION"

# Global theme: previews (System Settings) and splash artwork
LNF="$ISO/config/includes.chroot/usr/share/plasma/look-and-feel/org.udaya.desktop/contents"
mkdir -p "$LNF/previews" "$LNF/splash/images"
cp "$ROOT/assets/desktop-preview-small.png" "$LNF/previews/preview.png"
cp "$ROOT/assets/desktop-preview.png"       "$LNF/previews/fullscreenpreview.png"
cp "$ROOT/assets/desktop-preview-small.png" "$LNF/previews/splash.png"
cp "$ROOT/assets/wallpaper-1920x1080.png"   "$LNF/splash/images/background.png"
cp "$ROOT/assets/logo-256.png"              "$LNF/splash/images/logo.png"

# udaya-shell (Quickshell QML), without the preview harness
rm -rf "$ISO/config/includes.chroot/usr/share/udaya-shell"
mkdir -p "$ISO/config/includes.chroot/usr/share/udaya-shell"
cp "$ROOT"/shell/*.qml "$ISO/config/includes.chroot/usr/share/udaya-shell/"
cp -r "$ROOT/shell/themes" "$ISO/config/includes.chroot/usr/share/udaya-shell/"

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
