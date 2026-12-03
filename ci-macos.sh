#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]]
sw_vers
uname -m
for f in Source/*.sh; do /bin/bash -n "$f"; done
/bin/bash Source/test-install-fixture.sh
# Synthetic build inputs only. Never distribute this app or DMG.
T=$(mktemp -d)
trap 'rm -rf -- "$T"' EXIT
mkdir -p "$T/src" "$T/dmg"
cp Source/* "$T/src/"
printf '%064d\t1\tWow-64.exe\tWow-64.exe\n' 0 > "$T/src/game-files.tsv"
printf 'https://example.invalid/test-only\n' > "$T/src/download-base.txt"
/bin/bash "$T/src/build-app-mac.sh" "$T/out"
APP="$T/out/TitosPandaria HD.app"
/usr/bin/codesign --verify --strict --verbose=2 "$APP"
/usr/bin/plutil -lint "$APP/Contents/Info.plist"
[[ $(/bin/bash "$APP/Contents/Resources/launcher-mac.sh" status) == GAME_REQUIRED ]]
/bin/bash "$APP/Contents/Resources/launcher-mac.sh" progress
/bin/mv "$APP" "$T/dmg/M06 PRUEBA NO DISTRIBUIR.app"
printf 'M06: paquete de prueba, sin cliente y sin servidor. No instalar.\n' > "$T/dmg/NO DISTRIBUIR.txt"
/usr/bin/hdiutil create -quiet -volname 'M06 PRUEBA' -srcfolder "$T/dmg" -format UDZO "$T/M06-test.dmg"
/usr/bin/hdiutil verify "$T/M06-test.dmg"
echo BUILD_DMG_FIXTURE_OK
