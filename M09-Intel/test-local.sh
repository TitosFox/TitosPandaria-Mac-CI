#!/bin/bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd -P)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
G="$T/Juego con espacios"; mkdir -p "$G/Data" "$G/WTF"
printf 'exe\n' > "$G/Wow-64.exe"
printf 'cfg\n' > "$G/WTF/Config.wtf"
for f in world model interface; do printf 'data\n' > "$G/Data/$f.MPQ"; done
H=$(shasum -a 256 "$G/Wow-64.exe" | awk '{print $1}')
run() { /bin/bash "$HERE/verify-local.sh" "$G" "$H"; }
run; run
# No game-files.tsv required; even an unrelated manifest is ignored.
printf 'unrelated\n' > "$G/game-files.tsv"; run
printf 'bad\n' > "$G/Wow-64.exe"
if run; then exit 1; else [[ $? == 48 ]]; fi
printf 'exe\n' > "$G/Wow-64.exe"
mv "$G/Data/world.MPQ" "$G/world.MPQ"
if run; then exit 1; else [[ $? == 42 ]]; fi
mv "$G/world.MPQ" "$G/Data/world.MPQ"
mv "$G/WTF/Config.wtf" "$G/backup.wtf"
if run; then exit 1; else [[ $? == 43 ]]; fi
printf 'realmlist\n' > "$G/realmlist.wtf"; run
echo M09_EXISTING_CLIENT_FIXTURE_OK
