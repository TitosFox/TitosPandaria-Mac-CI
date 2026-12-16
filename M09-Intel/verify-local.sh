#!/bin/bash
# Verify an extracted, manifest-pinned distribution without modifying it.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
GAME=${1:?}; EXPECTED=${2:?}; COUNT=${3:?}
MAN="$GAME/game-files.tsv"
hash() { shasum -a 256 "$1" | awk '{print $1}'; }
size() { if [[ $(uname -s) == Darwin ]]; then stat -f %z "$1"; else stat -c %s "$1"; fi; }
[[ -d "$GAME" && ! -L "$GAME" && -f "$MAN" && ! -L "$MAN" && $(hash "$MAN") == "$EXPECTED" ]] || exit 41
[[ -z $(find "$GAME" -type l -print -quit) ]] || exit 45
n=0; exe=0; cfg=0
while IFS=$'\t' read -r digest bytes rel encoded extra; do
  [[ -z "$extra" && "$digest" =~ ^[0-9a-f]{64}$ && "$bytes" =~ ^(0|[1-9][0-9]{0,11})$ ]] || exit 44
  [[ -n "$rel" && "$rel" != /* && "$rel" != *\\* && "$rel" != *:* && "$rel" != *$'\r'* ]] || exit 44
  case "/$rel/" in */../*|*/./*|*//* ) exit 44;; esac
  f="$GAME/$rel"
  [[ -f "$f" && ! -L "$f" && $(size "$f") == "$bytes" && $(hash "$f") == "$digest" ]] || { echo "Archivo incorrecto: $rel"; exit 48; }
  case "$rel" in Wow-64.exe) exe=$((exe+1));; WTF/Config.wtf) cfg=$((cfg+1));; esac
  n=$((n+1))
done < "$MAN"
[[ "$n" == "$COUNT" && "$exe" == 1 && "$cfg" == 1 && -d "$GAME/Data" ]] || exit 44
echo LOCAL_VERIFY_OK
