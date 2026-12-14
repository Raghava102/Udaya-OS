#!/bin/bash
# Fail fast if any package in the ISO lists doesn't exist in Debian 13.
# Runs inside a debian:trixie container (CI does this before the long build).
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)

cat > /etc/apt/sources.list.d/udaya-check.sources <<'EOF'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
EOF
apt-get update -qq

missing=()
while read -r pkg; do
    if [ -z "$(apt-cache policy "$pkg" 2>/dev/null | awk '/Candidate:/ {print $2}' | grep -v '(none)')" ]; then
        missing+=("$pkg")
    fi
done < <(grep -hvE '^\s*(#|$)' "$ROOT"/iso/config/package-lists/*.list.chroot | tr -s ' \t' '\n' | sort -u)

if [ "${#missing[@]}" -gt 0 ]; then
    echo "::error title=Missing packages::Not in Debian 13: ${missing[*]}"
    exit 1
fi
echo "All packages found in Debian 13."
