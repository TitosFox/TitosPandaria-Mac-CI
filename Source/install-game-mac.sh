#!/bin/bash
# M05: manifest-pinned initial install. Caller serializes invocations.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
HERE=$(cd -- "$(dirname -- "$0")" && pwd -P)
BASE="$HOME/Library/Application Support/TitosPandaria HD"
GAME="$BASE/Prefix-11.20/drive_c/WoW"
MANIFEST="$HERE/game-files.tsv"
URLFILE="$HERE/download-base.txt"
MODE=${1:-install}
# Local fixture mode is for CI only, not a launcher option.
if [[ "$MODE" == fixture ]]; then
  BASE=${2:?fixture base}; GAME="$BASE/WoW"; MANIFEST=${3:?fixture manifest}; LOCAL=${4:?fixture source}; URLFILE=/dev/null
elif [[ "$MODE" == install ]]; then
  [[ $(uname -s) == Darwin && $(id -u) != 0 ]] || exit 40
else exit 40; fi
STAGE="$GAME.titos-incomplete"
MARKER=.titos-install-complete
hash() { /usr/bin/shasum -a 256 "$1" | /usr/bin/awk '{print $1}'; }
size() { if [[ $(uname -s) == Darwin ]]; then /usr/bin/stat -f %z "$1"; else /usr/bin/stat -c %s "$1"; fi; }
valid() { [[ -f "$1" && ! -L "$1" && $(size "$1") == "$2" ]] && [[ $(hash "$1") == "$3" ]]; }
[[ -f "$MANIFEST" && ! -L "$MANIFEST" ]] || exit 41
MANHASH=$(hash "$MANIFEST")
if [[ -e "$GAME" || -L "$GAME" ]]; then
  [[ -d "$GAME" && ! -L "$GAME" && -f "$GAME/$MARKER" && ! -L "$GAME/$MARKER" && $(cat "$GAME/$MARKER") == "$MANHASH" ]] || exit 42
  echo GAME_ALREADY_INSTALLED; exit 0
fi
if [[ "$MODE" == install ]]; then
  [[ -f "$URLFILE" ]] || exit 43
  URL=$(cat "$URLFILE")
  [[ "$URL" =~ ^https://[A-Za-z0-9][A-Za-z0-9.:-]*(/[A-Za-z0-9._~/-]*)?$ ]] || exit 43
  URL=${URL%/}
fi
# Check all manifest entries before touching the destination.
count=0; total=0; exe=0; cfg=0
while IFS=$'\t' read -r digest bytes rel encoded extra; do
  [[ -z "$extra" && "$digest" =~ ^[0-9a-f]{64}$ && "$bytes" =~ ^(0|[1-9][0-9]{0,11})$ ]] || exit 44
  [[ -n "$rel" && "$rel" != /* && "$rel" != *\\* && "$rel" != *:* && "$rel" != *$'\r'* && "$rel" != *'.titos-part' && "$rel" != *"$MARKER"* ]] || exit 44
  case "/$rel/" in */../*|*/./*|*//* ) exit 44;; esac
  [[ "$encoded" =~ ^[A-Za-z0-9._~%/-]+$ && "$encoded" != /* ]] || exit 44
  case "$rel" in Wow-64.exe) exe=$((exe+1));; WTF/Config.wtf) cfg=$((cfg+1));; esac
  count=$((count+1)); total=$((total+bytes))
done < "$MANIFEST"
[[ $count -gt 0 && $exe == 1 && $cfg == 1 ]] || exit 44
if [[ "$MODE" == install ]]; then [[ $count == 772 ]] || exit 44; fi
[[ -d "$(dirname "$GAME")" && ! -L "$(dirname "$GAME")" ]] || exit 45
mkdir -p "$STAGE"
[[ -d "$STAGE" && ! -L "$STAGE" ]] || exit 45
# Never follow symlinks in an interrupted installation.
[[ -z $(find "$STAGE" -type l -print -quit) ]] || exit 45
if [[ -f "$STAGE/$MARKER" ]]; then
  [[ $(cat "$STAGE/$MARKER") == "$MANHASH" ]] || exit 45
  rm -f -- "$STAGE/$MARKER"
fi
if [[ -f "$STAGE/.manifest-sha256" ]]; then [[ $(cat "$STAGE/.manifest-sha256") == "$MANHASH" ]] || exit 45; else printf '%s\n' "$MANHASH" > "$STAGE/.manifest-sha256"; fi
remaining=0; donebytes=0; donecount=0
while IFS=$'\t' read -r digest bytes rel encoded; do
  f="$STAGE/$rel"
  if valid "$f" "$bytes" "$digest"; then donebytes=$((donebytes+bytes)); donecount=$((donecount+1)); else remaining=$((remaining+bytes)); fi
done < "$MANIFEST"
free=$(df -Pk "$STAGE" | awk 'END {print $4}')
# Reserve 1 GiB for working space; existing partials are counted conservatively.
[[ $free =~ ^[0-9]+$ && $((free*1024)) -ge $((remaining+1073741824)) ]] || exit 46
printf 'Descarga: %s/%s archivos\n' "$donecount" "$count" > "$BASE/install-progress.txt"
while IFS=$'\t' read -r digest bytes rel encoded; do
  f="$STAGE/$rel"; part="$f.titos-part"
  if valid "$f" "$bytes" "$digest"; then continue; fi
  mkdir -p "$(dirname "$f")"
  [[ ! -L "$f" && ! -L "$part" && ! -d "$f" && ! -d "$part" ]] || exit 45
  if [[ -e "$f" ]]; then rm -f -- "$f"; fi
  if [[ "$MODE" == fixture ]]; then
    cp "$LOCAL/$rel" "$part"
  else
    if [[ -f "$part" ]] && valid "$part" "$bytes" "$digest"; then :
    else
      if [[ -f "$part" && $(size "$part") -ge $bytes ]]; then rm -f -- "$part"; fi
      if [[ -f "$part" && -s "$part" ]]; then
        set +e
        /usr/bin/curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --connect-timeout 30 --speed-limit 1024 --speed-time 90 --continue-at - --output "$part" "$URL/$encoded"
        rc=$?
        set -e
        if [[ $rc == 33 ]]; then rm -f -- "$part"; else [[ $rc == 0 ]] || exit 47; fi
      fi
      if [[ ! -f "$part" || ! -s "$part" ]]; then
        /usr/bin/curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --connect-timeout 30 --speed-limit 1024 --speed-time 90 --output "$part" "$URL/$encoded" || exit 47
      fi
    fi
  fi
  if ! valid "$part" "$bytes" "$digest"; then rm -f -- "$part"; exit 48; fi
  mv -- "$part" "$f"
  donebytes=$((donebytes+bytes)); donecount=$((donecount+1))
  pct=$((100*donebytes/total))
  printf 'Descarga: %s%% (%s/%s archivos)\n' "$pct" "$donecount" "$count" > "$BASE/install-progress.txt"
done < "$MANIFEST"
[[ $donecount == "$count" && $donebytes == "$total" ]] || exit 49
# No unexpected files are expected: only listed payload and our stage marker.
actual=$(find "$STAGE" -type f | wc -l | tr -d '[:space:]')
[[ $actual == $((count+1)) ]] || exit 49
printf '%s\n' "$MANHASH" > "$STAGE/$MARKER"
rm -f -- "$STAGE/.manifest-sha256"
[[ ! -e "$GAME" && ! -L "$GAME" ]] || exit 42
mv -- "$STAGE" "$GAME"
printf 'Instalacion completada\n' > "$BASE/install-progress.txt"
echo INSTALL_OK
