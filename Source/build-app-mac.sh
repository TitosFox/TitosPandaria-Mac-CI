#!/bin/bash
# Run on macOS only. Compilation/GUI execution pending macOS.
set -euo pipefail
HERE=$(cd -- "$(dirname -- "$0")" && pwd -P)
[[ $(uname -s) == Darwin ]] || { echo 'Compilar en macOS'; exit 2; }
OUT=${1:?Indica un directorio de salida}
mkdir -p "$OUT"
APP="$OUT/TitosPandaria HD.app"
[[ ! -e "$APP" ]] || { echo 'No se sobrescribe una app existente'; exit 3; }
/usr/bin/osacompile -o "$APP" "$HERE/launcher.applescript"
RES="$APP/Contents/Resources"
/bin/cp "$HERE/launcher-mac.sh" "$HERE/runtime-mac.sh" "$HERE/install-game-mac.sh" "$HERE/game-files.tsv" "$HERE/download-base.txt" "$RES/"
/bin/chmod 755 "$RES/launcher-mac.sh" "$RES/runtime-mac.sh" "$RES/install-game-mac.sh"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier org.titospandaria.hd.launcher' "$APP/Contents/Info.plist" || /usr/libexec/PlistBuddy -c 'Add :CFBundleIdentifier string org.titospandaria.hd.launcher' "$APP/Contents/Info.plist"
/usr/bin/plutil -lint "$APP/Contents/Info.plist"
/usr/bin/codesign --force --sign - "$APP"
/usr/bin/codesign --verify --strict "$APP"
printf 'APP_CANDIDATA: %s\n' "$APP"
