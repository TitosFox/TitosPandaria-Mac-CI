#!/bin/bash
# Local logic test; never downloads or starts WoW.
set -euo pipefail
HERE=$(cd -- "$(dirname -- "$0")" && pwd -P)
T=$(mktemp -d)
trap 'rm -rf -- "$T"' EXIT
mkdir -p "$T/source/WTF" "$T/source/Data" "$T/base" "$T/bad" "$T/restart"
printf 'dummy exe\n' > "$T/source/Wow-64.exe"
printf 'dummy config\n' > "$T/source/WTF/Config.wtf"
printf 'dummy MPQ\n' > "$T/source/Data/test file.MPQ"
for f in Wow-64.exe WTF/Config.wtf 'Data/test file.MPQ'; do
  hash=$(shasum -a 256 "$T/source/$f" | awk '{print $1}')
  bytes=$(wc -c < "$T/source/$f" | tr -d '[:space:]')
  printf '%s\t%s\t%s\t%s\n' "$hash" "$bytes" "$f" "${f// /%20}"
done > "$T/manifest.tsv"
run() { /bin/bash "$HERE/install-game-mac.sh" fixture "$1" "$T/manifest.tsv" "$T/source"; }
run "$T/base"
[[ -f "$T/base/WoW/.titos-install-complete" ]]
cmp "$T/source/Data/test file.MPQ" "$T/base/WoW/Data/test file.MPQ"
run "$T/base"
mkdir -p "$T/restart/WoW.titos-incomplete"
cp "$T/source/Wow-64.exe" "$T/restart/WoW.titos-incomplete/"
run "$T/restart"
[[ -f "$T/restart/WoW/.titos-install-complete" ]]
printf 'tampered\n' > "$T/source/WTF/Config.wtf"
if run "$T/bad"; then echo 'ERROR: accepted corrupt file'; exit 1; else rc=$?; [[ $rc == 48 ]]; fi
[[ ! -e "$T/bad/WoW" ]]
printf 'dummy config\n' > "$T/source/WTF/Config.wtf"
run "$T/bad"
[[ -f "$T/bad/WoW/.titos-install-complete" ]]
echo 'FIXTURE_OK: install, repeat, resume verified files, corrupt file rejection, retry.'
