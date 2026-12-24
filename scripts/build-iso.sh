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
cp "$ROOT/assets/wallpaper-1920x1080.png" "$ISO/config/includes.chroot/usr/share/udaya/branding/boot-background-1920.png"
cp "$ROOT/assets/wallpaper-1920x1080.png" \
   "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images/1920x1080.png"
cp "$ROOT/assets/wallpaper-3840x2160.png" \
   "$ISO/config/includes.chroot/usr/share/wallpapers/Udaya/contents/images/3840x2160.png"
cp "$ROOT/VERSION" "$ISO/config/includes.chroot/usr/share/udaya/VERSION"

# udaya-shell and the Udaya Installer (Quickshell QML + JS), without the preview harness
"$ROOT/scripts/stage-shell.sh" "$ISO/config/includes.chroot/usr/share/udaya-shell" \
    "$ISO/config/includes.chroot/usr/share/udaya-installer"
mkdir -p "$ISO/config/includes.chroot/usr/share/udaya"
[ -f "$ROOT/i18n/strings.json" ] && cp "$ROOT/i18n/strings.json" "$ISO/config/includes.chroot/usr/share/udaya/i18n.json"

# Theme wallpapers: all 7 of every theme from the `wallpapers` branch (built by
# .github/workflows/wallpapers.yml); no picture is in two themes
WP="$ISO/config/includes.chroot/usr/share/udaya/wallpapers"
rm -rf "$WP"; mkdir -p "$WP"
WPSRC="$ROOT/wallpapers-src"
if [ -f "$WPSRC/index.json" ]; then
    for d in "$WPSRC"/*/; do
        t=$(basename "$d"); [ "$t" = previews ] && continue
        mkdir -p "$WP/$t"
        find "$d" -maxdepth 1 -name '*.webp' | sort | head -n 7 | xargs -r cp -t "$WP/$t/"
    done
    cp "$WPSRC/CREDITS.md" "$WP/" 2>/dev/null || true
    # a small picture of each theme for the theme picker: decoding 4K wallpapers there made
    # it slow to open and its cards came in one by one
    TH="$ISO/config/includes.chroot/usr/share/udaya/wallpaper-thumbs"
    rm -rf "$TH"; mkdir -p "$TH"
    python3 - "$WP" "$TH" <<'PY' || echo "::warning::theme picker thumbnails not made (python3-pil?)"
import os, sys
from PIL import Image, ImageOps
src, dst = sys.argv[1:3]
n = 0
for t in sorted(os.listdir(src)):
    d = os.path.join(src, t)
    if not os.path.isdir(d):
        continue
    pics = sorted(f for f in os.listdir(d) if f.lower().endswith((".webp", ".jpg", ".jpeg", ".png")))
    if not pics:
        continue
    im = Image.open(os.path.join(d, pics[0])).convert("RGB")
    ImageOps.fit(im, (640, 400), Image.LANCZOS).save(os.path.join(dst, t + ".jpg"), quality=84)
    n += 1
print(f"::notice::theme picker thumbnails: {n}")
PY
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

# Our own boot menu theme: sharp 1920x1080 background (the old one was 640x480
# and came out blurry), large centred menu, a countdown, and an invisible
# terminal box (GRUB drew a big black box there while Udaya loaded).
if [ -d "$ISO/config/bootloaders/grub-pc" ]; then
    command -v grub-mkfont >/dev/null || apt-get install -y -q grub-common >/dev/null
    [ -f /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf ] || apt-get install -y -q fonts-dejavu-core >/dev/null
    TH="$ISO/config/bootloaders/grub-pc/udaya-theme"
    rm -rf "$TH"; mkdir -p "$TH"
    cp "$ROOT"/assets/grub/* "$TH/"
    cp "$ROOT/assets/wallpaper-1920x1080.png" "$TH/background.png"
    for sz in 14 18 20; do
        grub-mkfont -s $sz -n Udaya -o "$TH/udaya-$sz.pf2" /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
    done
    for sz in 20 36; do
        grub-mkfont -s $sz -n Udaya -b -o "$TH/udaya-bold-$sz.pf2" /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
    done
    # the sharp picture behind the menu everywhere live-build uses its splash too
    cp "$ROOT/assets/wallpaper-1920x1080.png" "$ISO/config/bootloaders/grub-pc/splash.png"
    # appended to grub.cfg, after live-build's own settings, so ours win
    cat >> "$ISO/config/bootloaders/grub-pc/grub.cfg" <<'GRUBEOF'

# ---- Udaya OS boot menu ----
insmod all_video
insmod gfxterm
insmod png
set gfxmode=auto
set gfxpayload=keep
terminal_output gfxterm
loadfont $prefix/udaya-theme/udaya-14.pf2
loadfont $prefix/udaya-theme/udaya-18.pf2
loadfont $prefix/udaya-theme/udaya-20.pf2
loadfont $prefix/udaya-theme/udaya-bold-20.pf2
loadfont $prefix/udaya-theme/udaya-bold-36.pf2
set color_normal=white/black
set menu_color_normal=white/black
set menu_color_highlight=white/black
background_image $prefix/udaya-theme/background.png
set theme=$prefix/udaya-theme/theme.txt
export theme
GRUBEOF
    echo "::notice title=boot menu::Udaya GRUB theme with $(ls "$TH"/*.pf2 | wc -l) fonts"
fi

# Boot menu waits 3 s, then starts Udaya by itself (live-build's GRUB menu
# otherwise waits for Enter forever)
for cfg in "$ISO/config/bootloaders/grub-pc/config.cfg" "$ISO/config/bootloaders/grub-pc/grub.cfg"; do
    [ -f "$cfg" ] || continue
    sed -i -E '/^\s*set timeout(_style)?=/d' "$cfg"
    printf '\nset timeout=2\nset timeout_style=menu\n' >> "$cfg"
    echo "::notice title=boot menu::timeout 2 s in $(basename "$cfg")"
    break
done

# Boot menu wording: "Udaya OS" title and "Try Udaya OS" entries instead of
# live-build's "Live Boot Menu with GRUB" / "Live system". Only touches the
# throwaway build container's copy of live-build.
for f in $(grep -rlE "Live Boot Menu|Live system" /usr/lib/live/build /usr/share/live/build "$ISO/config/bootloaders" 2>/dev/null); do
    sed -i -e 's/Live Boot Menu with GRUB/Udaya OS/g' \
           -e 's/Live Boot Menu with Syslinux/Udaya OS/g' \
           -e 's/Live system (\([a-z0-9]*\) fail-safe mode)/Start Udaya OS (safe graphics)/g' \
           -e 's/Live system (fail-safe mode)/Start Udaya OS (safe graphics)/g' \
           -e 's/Live system (\([a-z0-9]*\))/Start Udaya OS/g' \
           -e 's/Live system/Start Udaya OS/g' \
           -e 's/Utilities\.\.\./More options…/g' "$f" || true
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
