#!/bin/bash
# Build Hyprland's hyprbars plugin (title bars with close / minimise / maximise)
# for exactly the Hyprland that Debian trixie-backports ships, so it can load.
# Runs as root in a debian:trixie container (CI).
#   build-hyprbars.sh <out-dir>   -> <out-dir>/hyprbars.so, hyprbars.version
set -euo pipefail
OUT=$1
echo "deb http://deb.debian.org/debian trixie-backports main" > /etc/apt/sources.list.d/backports.list
apt-get update -qq
apt-get install -y -q --no-install-recommends -t trixie-backports hyprland hyprland-dev >/dev/null
apt-get install -y -q --no-install-recommends g++ make pkg-config git ca-certificates \
    libpixman-1-dev libdrm-dev libinput-dev libudev-dev libwayland-dev libxkbcommon-dev >/dev/null
ver=$(dpkg-query -W -f '${Version}' hyprland-dev); ver=${ver%%+*}; ver=${ver%%~*}
hash=$(git ls-remote https://github.com/hyprwm/Hyprland "refs/tags/v$ver" | cut -f1)
rm -rf /tmp/hp && git clone -q https://github.com/hyprwm/hyprland-plugins /tmp/hp
# hyprland-plugins pins the plugin source that matches each Hyprland release
pin=$(grep -F "\"$hash\"" /tmp/hp/hyprpm.toml | sed -E 's/.*"[0-9a-f]+", *"([0-9a-f]+)".*/\1/' | head -n1)
[ -n "$pin" ] || { echo "::error::no hyprland-plugins pin for Hyprland $ver ($hash)"; exit 1; }
git -C /tmp/hp checkout -q "$pin"
# Debian built this Hyprland against older hyprutils / hyprlang / aquamarine than
# the -dev headers backports has now. Use the headers of the exact libraries the
# Hyprland binary depends on, so the plugin matches it.
INC=""
echo "hyprland depends: $(dpkg-query -W -f '${Depends}' hyprland)"
dpkg-query -W 'libhypr*' 'libaquamarine*' 2>/dev/null | sed 's/^/installed: /'
for pkg in $(dpkg-query -W -f '${Depends}' hyprland | tr ',' '\n' | sed -E 's/^ *//; s/[ (|].*//' \
             | grep -E '^lib(hyprutils|hyprlang|aquamarine|hyprgraphics|hyprcursor)[0-9]+(t64)?$' | sort -u); do
    repo=$(echo "$pkg" | sed -E 's/^lib//; s/t64$//; s/[0-9]+$//')
    v=$(dpkg-query -W -f '${Version}' "$pkg" 2>/dev/null); v=${v%%-*}; v=${v%%+*}; v=${v%%~*}
    [ -n "$v" ] || continue
    if git clone -q --depth 1 -b "v$v" "https://github.com/hyprwm/$repo" "/tmp/src/$repo" 2>/dev/null; then
        INC="$INC -I/tmp/src/$repo/include"
        echo "headers: $repo $v"
    fi
done
make -C /tmp/hp/hyprbars -s CXXFLAGS="-O2 -shared -fPIC -std=c++2b -Wno-c++11-narrowing $INC"
install -D -m 644 /tmp/hp/hyprbars/hyprbars.so "$OUT/hyprbars.so"
echo "$ver" > "$OUT/hyprbars.version"
echo "::notice title=hyprbars::built for Hyprland $ver (plugins $pin)"
