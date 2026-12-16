#!/bin/bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd -P)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
G="$T/Juego con espacios"; mkdir -p "$G/Data" "$G/WTF"
printf 'exe\n' > "$G/Wow-64.exe"; printf 'cfg\n' > "$G/WTF/Config.wtf"; printf 'data\n' > "$G/Data/a b.MPQ"
for f in Wow-64.exe WTF/Config.wtf 'Data/a b.MPQ'; do
  printf '%s\t%s\t%s\t%s\n' "$(shasum -a 256 "$G/$f" | awk '{print $1}')" "$(wc -c < "$G/$f" | tr -d '[:space:]')" "$f" "${f// /%20}"
done > "$G/game-files.tsv"
H=$(shasum -a 256 "$G/game-files.tsv" | awk '{print $1}')
run() { /bin/bash "$HERE/verify-local.sh" "$G" "$H" 3; }
run; run
printf 'bad\n' > "$G/Data/a b.MPQ"
if run; then exit 1; else [[ $? == 48 ]]; fi
printf 'data\n' > "$G/Data/a b.MPQ"
ln -s "$G/Data/a b.MPQ" "$G/link"
if run; then exit 1; else [[ $? == 45 ]]; fi
rm "$G/link"; run
printf '\n' >> "$G/game-files.tsv"
if run; then exit 1; else [[ $? == 41 ]]; fi
echo M07_LOCAL_FIXTURE_OK
