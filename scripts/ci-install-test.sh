#!/bin/bash
# Install Udaya OS from the ISO into a QEMU VM with no questions asked
# (udaya-autoinstall: install.json on a UDAYACFG drive), then start the
# installed disk and take screenshots. Usage: ci-install-test.sh <iso> <outdir> [encrypt]
set -u
ISO=$1; OUT=$2; ENC=${3:-false}
mkdir -p "$OUT"
FW=/usr/share/OVMF/OVMF_CODE_4M.fd; VARS=/usr/share/OVMF/OVMF_VARS_4M.fd
[ -f "$FW" ] || { FW=/usr/share/OVMF/OVMF_CODE.fd; VARS=/usr/share/OVMF/OVMF_VARS.fd; }
cp "$VARS" /tmp/vars.fd
qemu-img create -f qcow2 /tmp/disk.qcow2 24G >/dev/null

# the answers
mkdir -p /tmp/cfg
# plain install in English, encrypted one in Telugu
if [ "$ENC" = true ]; then LANGV="te:en"; LOC="te_IN.UTF-8"; else LANGV="en_IN:en"; LOC="en_IN.UTF-8"; fi
cat > /tmp/cfg/install.json <<JSON
{"disk": "/dev/vda", "encrypt": $ENC, "fullname": "Udaya Test", "username": "test", "password": "udaya123",
 "hostname": "udaya-ci", "timezone": "Asia/Kolkata", "keyboard": "us", "locale": "$LOC", "language": "$LANGV"}
JSON
rm -f /tmp/cfg.img; mkfs.vfat -C -n UDAYACFG /tmp/cfg.img 8192 >/dev/null
mcopy -i /tmp/cfg.img /tmp/cfg/install.json ::/

ACCEL="-accel tcg"; [ -w /dev/kvm ] && ACCEL="-enable-kvm -cpu host"
common="-m 4096 -smp 4 $ACCEL -drive if=pflash,format=raw,readonly=on,file=$FW -drive if=pflash,format=raw,file=/tmp/vars.fd -vga virtio -display none"

shot() { echo "screendump /tmp/s.ppm" | socat - UNIX-CONNECT:/tmp/mon.sock >/dev/null 2>&1; sleep 1; convert /tmp/s.ppm "$OUT/$1.png" 2>/dev/null; }

echo "== installing (encrypt=$ENC)"
qemu-system-x86_64 $common -cdrom "$ISO" -boot d \
  -drive file=/tmp/disk.qcow2,if=virtio,format=qcow2 \
  -drive file=/tmp/cfg.img,if=virtio,format=raw \
  -monitor unix:/tmp/mon.sock,server,nowait -serial file:"$OUT/install-serial.log" &
QEMU=$!
# boot timeline: a picture every second from the boot menu to the desktop
# (Enter pressed at 3 s, like a person would)
mkdir -p "$OUT/boot"
for i in $(seq -w 1 60); do
  [ "$i" = 03 ] && echo "sendkey ret" | socat - UNIX-CONNECT:/tmp/mon.sock >/dev/null 2>&1
  echo "screendump /tmp/b.ppm" | socat - UNIX-CONNECT:/tmp/mon.sock >/dev/null 2>&1
  sleep 1; convert /tmp/b.ppm -resize 480x "$OUT/boot/$i.jpg" 2>/dev/null
done
montage "$OUT"/boot/*.jpg -tile 6x -geometry +2+2 -pointsize 14 -label '%t s' "$OUT/boot-timeline.jpg" 2>/dev/null || true
t=60
while kill -0 $QEMU 2>/dev/null; do
  sleep 20; t=$((t + 20))
  case $t in 60|120|240|420|900|1800) shot "install-$t" ;; esac
  [ $t -ge 2700 ] && { echo "install timed out"; shot install-timeout; kill $QEMU; break; }
done
mcopy -i /tmp/cfg.img ::/udaya-install.log "$OUT/udaya-install.log" 2>/dev/null
mcopy -i /tmp/cfg.img ::/journal.log "$OUT/journal.log" 2>/dev/null
tail -5 "$OUT/udaya-install.log" 2>/dev/null
grep -q '"done": true' "$OUT/udaya-install.log" 2>/dev/null || { echo "::error title=install::the unattended install did not finish"; exit 1; }
echo "::notice title=install::installed in about $t s"

# plain install: ask the installed desktop to time every app's start (read back below)
if [ "$ENC" != true ]; then
  sudo modprobe nbd max_part=8 && sudo qemu-nbd -c /dev/nbd0 /tmp/disk.qcow2 && sleep 2
  sudo mkdir -p /mnt/uh && sudo mount -o subvol=@home /dev/nbd0p3 /mnt/uh 2>/dev/null && {
    o=$(sudo stat -c %u:%g /mnt/uh/test 2>/dev/null || echo 1000:1000)
    sudo install -d -o "${o%:*}" -g "${o#*:}" /mnt/uh/test/.config /mnt/uh/test/.config/udaya
    sudo touch /mnt/uh/test/.config/udaya/ci-app-timing && sudo chown "$o" /mnt/uh/test/.config/udaya/ci-app-timing
    sudo umount /mnt/uh
  }
  sudo qemu-nbd -d /dev/nbd0 >/dev/null 2>&1; sleep 1
fi
echo "== first start of the installed disk"
qemu-system-x86_64 $common -drive file=/tmp/disk.qcow2,if=virtio,format=qcow2 \
  -monitor unix:/tmp/mon.sock,server,nowait -serial file:"$OUT/boot-serial.log" &
QEMU=$!
if [ "$ENC" = true ]; then
  sleep 50; shot boot-disk-password
  # type the disk password at the unlock prompt
  for k in u d a y a 1 2 3 ret; do echo "sendkey $k" | socat - UNIX-CONNECT:/tmp/mon.sock >/dev/null; sleep 0.3; done
fi
sleep 90; shot boot-90s
sleep 60; shot boot-150s
[ "$ENC" != true ] && { sleep 240; shot boot-app-timing; }
echo "system_powerdown" | socat - UNIX-CONNECT:/tmp/mon.sock >/dev/null
sleep 20; kill $QEMU 2>/dev/null
ls -la "$OUT"

# Look inside the installed disk (plain install only): did the desktop start?
if [ "$ENC" != true ]; then
  sudo modprobe nbd max_part=8 && sudo qemu-nbd -c /dev/nbd0 /tmp/disk.qcow2 && sleep 2
  # the boot splash: which theme, which logo files, what the initramfs carries
  sudo mkdir -p /mnt/ur /mnt/ub
  if sudo mount -o ro,subvol=@ /dev/nbd0p3 /mnt/ur && sudo mount -o ro /dev/nbd0p2 /mnt/ub; then
    {
      echo "== plymouthd.conf"; cat /mnt/ur/etc/plymouth/plymouthd.conf 2>&1
      echo "== /usr/share/plymouth"; ls -la /mnt/ur/usr/share/plymouth/ 2>&1
      echo "== themes/udaya"; ls -la /mnt/ur/usr/share/plymouth/themes/udaya/ 2>&1
      echo "== themes/spinner"; ls -la /mnt/ur/usr/share/plymouth/themes/spinner/ 2>&1
      echo "== default.plymouth"; ls -la /mnt/ur/usr/share/plymouth/themes/default.plymouth 2>&1
      echo "== alternatives"; ls -la /mnt/ur/etc/alternatives/ | grep -i -E "plymouth|logo" 2>&1
      echo "== initrd"; for i in /mnt/ub/initrd.img-*; do echo "$i"; lsinitramfs "$i" | grep -E "plymouth/(themes|.*png)" | head -60; done
    } > "$OUT/splash.txt" 2>&1
    sudo cp /mnt/ur/var/log/udaya/boot-time.txt "$OUT/boot-time.txt" 2>/dev/null && sudo chmod a+r "$OUT/boot-time.txt" \
      && echo "::notice title=installed boot::$(head -n1 "$OUT/boot-time.txt")"
    sudo cp /mnt/ur/usr/share/plymouth/debian-logo.png "$OUT/initrd-debian-logo.png" 2>/dev/null
    sudo umount /mnt/ub /mnt/ur
  fi
  sudo mkdir -p /mnt/ud && sudo mount -o ro,subvol=@home /dev/nbd0p3 /mnt/ud 2>/dev/null && {
    sudo cp /mnt/ud/test/.cache/udaya/shell.log "$OUT/shell.log" 2>/dev/null
    sudo cp /mnt/ud/test/.cache/udaya/app-timing.txt "$OUT/app-timing.txt" 2>/dev/null && sudo chmod a+r "$OUT/app-timing.txt" \
      && echo "::notice title=app start times::$(grep -A3 'slowest first' "$OUT/app-timing.txt" | tail -3 | tr '\n' ';')"
    sudo chmod a+r "$OUT/shell.log" 2>/dev/null
    # real errors only: Quickshell's ERROR level or a QML that failed to load (not WARN lines)
    if grep -vi "WARN" "$OUT/shell.log" 2>/dev/null | grep -qE "ERROR|failed to load"; then
      grep -vi "WARN" "$OUT/shell.log" | grep -E "ERROR|failed to load" | head -5 | while IFS= read -r l; do echo "::error title=installed desktop::${l:0:300}"; done
      sudo umount /mnt/ud; sudo qemu-nbd -d /dev/nbd0; exit 1
    fi
    echo "::notice title=installed desktop::shell log has no errors ($(wc -l < "$OUT/shell.log" 2>/dev/null || echo 0) lines)"
    sudo umount /mnt/ud
  }
  sudo qemu-nbd -d /dev/nbd0 >/dev/null 2>&1
fi
