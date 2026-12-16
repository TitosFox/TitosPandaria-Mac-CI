#!/bin/bash
# M09.4: existing local game, no manifest or game download.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
HERE=$(cd -- "$(dirname -- "$0")" && pwd -P)
BASE="$HOME/Library/Application Support/TitosPandaria HD Intel"
PREFIX="$BASE/Prefix-11.20"
GAME=""
GAMEPATH="$BASE/game-location.txt"
if [[ -f "$GAMEPATH" && ! -L "$GAMEPATH" ]]; then GAME=$(cat "$GAMEPATH"); fi
WINE="$BASE/Runtime/11.20/Wine Staging.app/Contents/Resources/wine/bin/wine"
RUNTIME="$HERE/runtime-mac.sh"
ARCHIVE="$HERE/wine-staging-11.20-macos-x64.tar.xz"
EXE_SHA=15080a74443f2cd3caa85c81b5e049bf8b2411f619554dd57c20bae95f671367
MODE=${1:-status}
[[ $(uname -s) == Darwin ]] || { echo 'Solo macOS'; exit 2; }
[[ $(uname -m) == x86_64 && $(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null || true) != 1 ]] || { echo 'Mac Intel requerido'; exit 2; }
[[ $(id -u) != 0 ]] || { echo 'No ejecutar como root'; exit 2; }
mkdir -p "$BASE/Logs" "$BASE/Diagnostics"
game_present() { [[ -n "$GAME" ]] && /bin/bash "$HERE/verify-local.sh" "$GAME" "$EXE_SHA" >/dev/null 2>&1; }
dialog() {
  /usr/bin/osascript - "$1" <<'APPLESCRIPT'
on run argv
    display dialog (item 1 of argv) with title "TitosPandaria HD" buttons {"Aceptar"} default button 1
end run
APPLESCRIPT
}
notify() {
  /usr/bin/osascript - "$1" <<'APPLESCRIPT' || true
on run argv
    display notification (item 1 of argv) with title "TitosPandaria HD"
end run
APPLESCRIPT
}
case "$MODE" in
  status) if game_present; then echo GAME_PRESENT; else echo GAME_REQUIRED; fi; exit 0;;
  progress)
    if [[ -f "$BASE/last-status.txt" ]]; then cat "$BASE/last-status.txt"; else echo "Todavia no se ha iniciado la instalacion."; fi; exit 0;;
  diagnose)
    REPORT=$(mktemp "$BASE/Diagnostics/Diagnostico-XXXXXXXX")
    {
      echo 'TitosPandaria HD | M09.4 Local Intel | diagnostico sin cuentas'
      printf 'macOS: %s\n' "$(sw_vers -productVersion)"
      printf 'Arquitectura: %s\n' "$(uname -m)"
      printf 'RAM (bytes): %s\n' "$(sysctl -n hw.memsize)"
      echo 'Rosetta: no necesaria (Intel nativo)'
      if [[ -x "$WINE" ]]; then echo 'Wine 11.20: presente'; else echo 'Wine 11.20: pendiente'; fi
      if [[ -d "$PREFIX/drive_c" ]]; then echo 'Prefix: presente'; else echo 'Prefix: pendiente'; fi
      if game_present; then echo 'Cliente: presente'; else echo 'Cliente: pendiente'; fi
      if [[ -f "$BASE/last-status.txt" ]]; then printf 'Ultima etapa: '; cat "$BASE/last-status.txt"; fi
          printf 'Espacio disponible (KiB): %s\n' "$(df -Pk "$BASE" | awk 'END {print $4}')"
      echo 'No contiene realmlist, usuario, contrasena, rutas personales ni logs brutos.'
    } > "$REPORT"
    mv "$REPORT" "$REPORT.txt"
    /usr/bin/open -R "$REPORT.txt"
    exit 0;;
  play) ;;
  *) echo 'Modo incorrecto'; exit 2;;
esac
LOCK="$BASE/.launcher-lock"
if ! mkdir "$LOCK" 2>/dev/null; then
  dialog 'Ya hay un inicio en curso o un inicio anterior no termino correctamente. Si el juego no esta abierto, contacta con el responsable para revisar el bloqueo.' || true
  exit 3
fi
LOG="$BASE/Logs/M09-$(date +%Y%m%d-%H%M%S)-$$.log"
exec >> "$LOG" 2>&1
STAGE=START
stage() { STAGE=$1; printf '%s\n' "$STAGE" > "$BASE/last-status.txt"; printf '%s\n' "$STAGE"; }
finish() {
  rc=$?
  trap - EXIT
  rmdir "$LOCK" 2>/dev/null || true
  if [[ $rc != 0 ]]; then
    printf '%s (codigo %s)\n' "$STAGE" "$rc" > "$BASE/last-status.txt"
    dialog 'No se pudo iniciar el juego. Abre otra vez TitosPandaria HD y selecciona Generar diagnostico.' || true
  fi
  exit "$rc"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
stage CLIENT_CHECK
if [[ -n ${2:-} ]] || ! game_present; then
  GAME=${2:-}
  [[ "$GAME" == /* && "$GAME" != *$'\n'* && "$GAME" != *$'\r'* && -d "$GAME" && -w "$GAME" ]] || exit 30
  GAME=$(cd "$GAME" && pwd -P)
  stage CLIENT_VERIFY
  notify 'Comprobando la carpeta del juego.'
  if /bin/bash "$HERE/verify-local.sh" "$GAME" "$EXE_SHA"; then :; else
    verify_rc=$?
    case "$verify_rc" in
      48) dialog 'El Wow-64.exe no coincide con el cliente TitosPandaria 5.4.8 esperado. Contacta con el responsable.' || true;;
      43) dialog 'Falta la configuracion del servidor en la carpeta del juego.' || true;;
      *) dialog 'Selecciona la carpeta que contiene Wow-64.exe y Data completos.' || true;;
    esac
    exit "$verify_rc"
  fi
  tmp=$(mktemp "$BASE/.location.XXXXXXXX")
  printf '%s\n' "$GAME" > "$tmp"
  mv -f "$tmp" "$GAMEPATH"
fi
[[ -f "$RUNTIME" ]] || exit 32
stage INTEL_NATIVE
stage WINE_INSTALL
notify 'Preparando el motor de juego. La primera vez puede tardar.'
if [[ -f "$(dirname "$GAME")/wine-staging-11.20-macos-x64.tar.xz" ]]; then ARCHIVE="$(dirname "$GAME")/wine-staging-11.20-macos-x64.tar.xz"; fi
if [[ -f "$ARCHIVE" ]]; then /bin/bash "$RUNTIME" install "$ARCHIVE"; else /bin/bash "$RUNTIME" install; fi
stage PREFIX
if [[ ! -f "$PREFIX/.titos-m03-smoke-ok" || ! -d "$PREFIX/drive_c/windows" ]]; then
  /bin/bash "$RUNTIME" smoke
  touch "$PREFIX/.titos-m03-smoke-ok"
fi
actual=$(shasum -a 256 "$GAME/Wow-64.exe" | awk '{print $1}')
[[ "$actual" == "$EXE_SHA" ]] || exit 31
stage LAUNCH
export WINEPREFIX="$PREFIX" WINEARCH=win64 WINEDLLOVERRIDES='d3d9=b' WINEDEBUG=-all
cd "$GAME"
notify 'Abriendo TitosPandaria HD.'
"$WINE" ./Wow-64.exe
stage GAME_EXITED
