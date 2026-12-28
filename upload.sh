#!/usr/bin/env bash
# usage: ./upload.sh STEAM_LOGIN_NAME ["change note"]
#
# Builds the mod and uploads it to the Steam Workshop with SteamCMD.
# SteamCMD asks for the password itself: never pass it to this script.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
TEMPLATE=src/steam/sawnoff_sidearm.vdf UPLOAD_VDF=build/steam/sawnoff_sidearm.vdf

die() { echo "error: $*" >&2; exit 1; }
item_id() { sed -nE 's/^[[:space:]]*"publishedfileid"[[:space:]]*"([0-9]+)".*/\1/Ip' "$1"; }

[ $# -ge 1 ] && [ $# -le 2 ] || die 'usage: ./upload.sh STEAM_LOGIN_NAME ["change note"]'
LOGIN=$1
[[ $LOGIN =~ ^[0-9A-Za-z_][0-9A-Za-z_.@-]*$ ]] || die "bad Steam login name: $LOGIN"
command -v steamcmd >/dev/null || die "steamcmd is missing: install the AUR package 'steamcmd', see README.md"
command -v pgrep >/dev/null || die "pgrep is missing: install the package 'procps-ng'"

CHANGE_NOTE=${2:-} ./build.sh
ID=$(item_id "$UPLOAD_VDF")

echo
if [ "$ID" = 0 ]; then
  echo "This will CREATE a new private Workshop item."
else
  echo "This will UPDATE Workshop item $ID."
fi
echo "Steam login: $LOGIN"
grep '"changenote"' "$UPLOAD_VDF"
if pgrep -x steam >/dev/null; then
  cat <<'EOF'

WARNING: Steam is running. SteamCMD logs in with the same account, which can log Steam out.
If you continue:
  - Steam may go offline, and you have to log in or reconnect
  - a running game may lose its connection to Steam, and downloads may stop
  - if Steam reconnects by itself, it may interrupt this upload; then run this script again
To avoid this, answer "no", quit Steam (Steam > Exit) and start again.

EOF
fi
read -rp 'Type "yes" to upload: ' answer || true
[ "${answer:-}" = yes ] || die "cancelled, nothing was uploaded"

# SteamCMD gets its own home folder. The AUR package would otherwise share ~/.steam with the normal client.
STEAMCMD_HOME=$HOME/.local/share/steamcmd-home
mkdir -p "$STEAMCMD_HOME"
chmod 700 "$STEAMCMD_HOME"
rc=0
HOME=$STEAMCMD_HOME steamcmd +login "$LOGIN" +workshop_build_item "$PWD/$UPLOAD_VDF" +quit || rc=$?

# Before anything else, also after an error: the item may exist already.
echo
./build.sh --save-id
NEW_ID=$(item_id "$TEMPLATE")

if [ "$NEW_ID" = 0 ]; then
  cat >&2 <<EOF
WARNING: SteamCMD wrote no item ID (exit code $rc).
Don't run this script again yet: if the item was created, you would get a second one.
Look for it on the website: your Steam profile > Workshop Items.
  It is there:      put the number from its address into "publishedfileid" in $TEMPLATE
  It is not there:  read SteamCMD's messages above, fix the problem, then run this script again
EOF
  exit 1
fi

echo "Item page: https://steamcommunity.com/sharedfiles/filedetails/?id=$NEW_ID"
[ "$rc" = 0 ] || die "SteamCMD failed with exit code $rc. Item $NEW_ID may be incomplete; running this script again updates it"
echo "SteamCMD finished. Check its messages above for errors: its exit code is not always reliable."
