#!/bin/bash
# M09.4 Local: check existing game, without requiring a distribution manifest.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
GAME=${1:?}; EXPECTED=${2:?}
[[ "$GAME" == /* && -d "$GAME" && -w "$GAME" ]] || { echo CLIENT_FOLDER_INVALID; exit 41; }
for rel in Wow-64.exe Data/world.MPQ Data/model.MPQ Data/interface.MPQ; do
  [[ -f "$GAME/$rel" && -s "$GAME/$rel" ]] || { echo "CLIENT_MISSING: $rel"; exit 42; }
done
# Keep the server configuration already supplied with the game, do not read or replace it.
if [[ ! -s "$GAME/WTF/Config.wtf" && ! -s "$GAME/realmlist.wtf" && ! -s "$GAME/Data/esES/realmlist.wtf" && ! -s "$GAME/Data/enUS/realmlist.wtf" && ! -s "$GAME/Data/enGB/realmlist.wtf" ]]; then
  echo CLIENT_CONFIG_MISSING; exit 43
fi
actual=$(shasum -a 256 "$GAME/Wow-64.exe" | awk '{print $1}')
[[ "$actual" == "$EXPECTED" ]] || { echo CLIENT_EXE_MISMATCH; exit 48; }
echo LOCAL_CLIENT_OK
