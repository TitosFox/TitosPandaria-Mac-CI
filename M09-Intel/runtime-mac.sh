#!/bin/bash
# TitosPandaria HD M03 - candidate runtime, not a standalone launcher.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
BASE="$HOME/Library/Application Support/TitosPandaria HD Intel"
VERSION=11.20
SHA=4df858c5e72920deaf123cbc29fa2b9e64c23bcf2dea59e0a7047b879b9cd952
NAME="wine-staging-$VERSION-macos-x64.tar.xz"
URL="https://github.com/Gcenx/macOS_Wine_builds/releases/download/$VERSION/$NAME"
MODE=${1:-check}
case "$MODE" in check|install|smoke) ;; *) echo 'Modo incorrecto'; exit 2;; esac
[[ $(uname -s) == Darwin ]] || { echo 'Solo macOS'; exit 2; }
[[ $(uname -m) == x86_64 && $(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null || true) != 1 ]] || { echo 'Mac Intel requerido'; exit 2; }
[[ $(id -u) != 0 ]] || { echo 'No ejecutar como root'; exit 2; }
mkdir -p "$BASE/Logs" "$BASE/Runtime"
LOG="$BASE/Logs/M03-$(date +%Y%m%d-%H%M%S)-$$.log"
exec > >(tee -a "$LOG") 2>&1
printf 'M03 %s | macOS %s | modo %s\n' "$VERSION" "$(sw_vers -productVersion)" "$MODE"
if ! /usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null; then
  echo 'ERROR_INTEL_NATIVE: no se pudo ejecutar x86_64.'
  exit 20
fi
DEST="$BASE/Runtime/$VERSION"
WINE="$DEST/Wine Staging.app/Contents/Resources/wine/bin/wine"
if [[ "$MODE" == check ]]; then
  if [[ -x "$WINE" ]]; then "$WINE" --version; else echo 'WINE_REQUIRED'; exit 21; fi
  exit 0
fi
if [[ ! -x "$WINE" ]]; then
  [[ "$MODE" == install ]] || { echo 'WINE_REQUIRED'; exit 21; }
  [[ ! -e "$DEST" ]] || { echo 'Runtime incompleto; requiere revision, no se sobrescribe.'; exit 22; }
  TMP=$(mktemp -d "$BASE/Runtime/.m03.XXXXXXXX")
  trap 'rm -rf -- "$TMP"' EXIT
  ARCHIVE="$TMP/$NAME"
  if [[ -n ${2:-} ]]; then /bin/cp "$2" "$ARCHIVE"; else
    /usr/bin/curl --fail --location --retry 3 --connect-timeout 30 --proto '=https' --proto-redir '=https' -o "$ARCHIVE" "$URL"
  fi
  ACTUAL=$(/usr/bin/shasum -a 256 "$ARCHIVE" | /usr/bin/awk '{print $1}')
  [[ "$ACTUAL" == "$SHA" ]] || { echo 'ERROR SHA256 Wine'; exit 23; }
  mkdir "$TMP/unpack" "$TMP/stage"
  /usr/bin/tar -xJf "$ARCHIVE" -C "$TMP/unpack"
  APP=$(/usr/bin/find "$TMP/unpack" -maxdepth 3 -type d -name 'Wine Staging.app' -print -quit)
  [[ -n "$APP" && -x "$APP/Contents/Resources/wine/bin/wine" ]] || { echo 'Estructura Wine inesperada'; exit 24; }
  /bin/mv "$APP" "$TMP/stage/Wine Staging.app"
  /bin/mv "$TMP/stage" "$DEST"
fi
VER=$("$WINE" --version)
printf 'Wine: %s\n' "$VER"
[[ "$VER" == wine-11.20* ]] || { echo 'Version inesperada'; exit 25; }
if [[ "$MODE" == smoke ]]; then
  export WINEPREFIX="$BASE/Prefix-11.20"
  export WINEARCH=win64 WINEDLLOVERRIDES='d3d9=b' WINEDEBUG=-all
  "$WINE" wineboot -u
  [[ -d "$WINEPREFIX/drive_c" ]] || { echo 'Prefix no creado'; exit 26; }
  # Only unlink mappings created by Wine, never delete host files.
  for userdir in "$WINEPREFIX"/drive_c/users/*; do
    [[ -d "$userdir" && ! -L "$userdir" ]] || continue
    for folder in Desktop Documents Downloads Music Pictures Videos; do
      p="$userdir/$folder"
      if [[ -L "$p" ]]; then /bin/rm "$p"; /bin/mkdir "$p"; fi
    done
  done
  "$WINE" cmd /c ver
  echo 'SMOKE_OK: Wine y prefix; no prueba de juego ni GPU.'
else
  echo 'RUNTIME_OK: instalado; falta smoke y juego.'
fi
