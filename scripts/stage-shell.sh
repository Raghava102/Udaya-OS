#!/bin/sh
# Copy the Udaya shell and installer the way the ISO ships them.
#   stage-shell.sh <shell dir> <installer dir>
# Used by build-iso.sh and by the CI preview, so the preview runs exactly what ships.
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
S=$1; I=$2
rm -rf "$S" "$I"; mkdir -p "$S" "$I"
cp "$ROOT"/shell/*.qml "$ROOT"/shell/*.js "$S/"
cp -r "$ROOT/shell/themes" "$S/"
cp "$ROOT"/installer/*.qml "$ROOT/shell/Sky.qml" "$I/"
for d in "$S" "$I"; do cp "$ROOT/i18n/strings.json" "$d/"; done
