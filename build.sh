#!/usr/bin/env bash
# usage: ./build.sh [version]    build everything; the version only names the zip
#        ./build.sh --save-id    only copy a new Steam item ID from build/ into src/steam/
#
# Makes:
#   build/workshop/sawnoff_sidearm.pack    the only thing players get from the Workshop
#   build/steam/                           preview image and .vdf for the upload
#   dist/sawnoff_sidearm-<version>.zip     loose files for installing by hand
#
# What it needs and where to get it: README.md, "What you need".
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
ROOT=$PWD NAME=sawnoff_sidearm VER=${1:-1.0.0}
TEMPLATE=src/steam/$NAME.vdf UPLOAD_VDF=build/steam/$NAME.vdf
PACKER_SHA=5c2f6d981d03cda02db3793b664b29fd1f2d8d24d2a711a6cab7e8aaad421179

die() { echo "error: $*" >&2; exit 1; }
item_id() { sed -nE 's/^[[:space:]]*"publishedfileid"[[:space:]]*"([0-9]+)".*/\1/Ip' "$1"; }
vdf_escape() { printf '%s' "$1" | sed 's/[\\"]/\\&/g'; }

# SteamCMD writes a new item's ID into build/, which the next build deletes.
# Without the ID, the next upload would create a second item.
save_id() {
  [ -f "$UPLOAD_VDF" ] || return 0
  local new old
  new=$(item_id "$UPLOAD_VDF") old=$(item_id "$TEMPLATE")
  [[ $new =~ ^[0-9]+$ ]] || die "can't read the item ID in $UPLOAD_VDF. Look at that file, then delete build/."
  [ "$new" != 0 ] && [ "$new" != "$old" ] || return 0
  [ "$old" = 0 ] || die "$TEMPLATE has item ID '$old', but $UPLOAD_VDF has $new.
Put the right one in $TEMPLATE, then delete build/."
  sed -i -E "s/^([[:space:]]*\"publishedfileid\"[[:space:]]*\")0+\"/\1$new\"/I" "$TEMPLATE"
  [ "$(item_id "$TEMPLATE")" = "$new" ] || die "could not save item ID $new. Write it into $TEMPLATE by hand."
  echo "saved item ID $new in $TEMPLATE, commit this file"
}

save_id
[ "$VER" != --save-id ] || exit 0

[[ $VER =~ ^[0-9A-Za-z._-]+$ ]] || die "bad version: $VER"
ID=$(item_id "$TEMPLATE")
[[ $ID =~ ^[0-9]+$ ]] || die "$TEMPLATE needs one publishedfileid line with a number (0 = new item)"

missing=()
command -v wine >/dev/null && command -v winepath >/dev/null || missing+=("wine: install the package 'wine'")
command -v zip >/dev/null || missing+=("zip: install the package 'zip'")
command -v magick >/dev/null || missing+=("magick: install ImageMagick 7 (package 'imagemagick')")
[ -f tools/xrCompress.exe ] || missing+=("tools/xrCompress.exe: GSC's packer, from the workshop/ folder in https://modio.stalker-game.com/assets/ee/stk-utils.7z")
if [ ${#missing[@]} -gt 0 ]; then
  printf 'missing %s\n' "${missing[@]}" >&2
  die "install these first, see \"What you need\" in README.md"
fi
echo "$PACKER_SHA  tools/xrCompress.exe" | sha256sum -c --quiet - \
  || die "wrong tools/xrCompress.exe. Take the one in workshop/, not in modio/, which leaves out config/ and scripts/"

# Always this folder's own prefix, never an inherited one (it could be the game's).
export WINEPREFIX=$ROOT/.wine WINEDEBUG=-all WINEDLLOVERRIDES='mscoree=;mshtml='

rm -rf build dist
mkdir -p build/workshop build/steam dist
cp -r src/gamedata build/gamedata

# Players get only the first part of the README, without the picture, which is not in the zip.
sed -e '/^<!-- end of the player part/,$d' -e '/^!\[/d' README.md > "build/$NAME-readme.md"
(cd build && zip -qrX "../dist/$NAME-$VER.zip" gamedata "$NAME-readme.md")

(cd tools && wine xrCompress.exe "$(winepath -w "$ROOT/build/gamedata")" -store) > build/xrCompress.log 2>&1 \
  || die "packer failed, see build/xrCompress.log"
[ -f build/gamedata.xdb0 ] || die "no pack produced, see build/xrCompress.log"
[ ! -e build/gamedata.xdb1 ] || die "packer split the output, which is not expected here"
mv build/gamedata.xdb0 "build/workshop/$NAME.pack"

# Steam refuses preview images of 1 MB or more.
magick src/steam/preview.png -resize 1024x1024 -strip -quality 90 build/steam/preview.jpg
size=$(stat -c %s build/steam/preview.jpg)
[ "$size" -lt 1000000 ] || die "build/steam/preview.jpg has $size bytes, Steam needs less than 1000000"

# The description always comes from this file, so an upload replaces the text on the website.
description=$(<src/steam/description.txt)
[ -n "$description" ] || die "src/steam/description.txt is empty"
[[ $description != *[\"\\]* ]] || die "src/steam/description.txt contains \" or \\, which can break the .vdf. Use ' instead"
[ "$(printf '%s' "$description" | wc -c)" -lt 8000 ] || die "src/steam/description.txt is too long, Steam allows less than 8000 bytes"

# SteamCMD needs absolute paths. Title and visibility are changed on the website after the
# first upload, and sending them again would overwrite that.
first_upload_only='^[[:space:]]*"(visibility|title)"'
root=$(vdf_escape "$ROOT") note=$(vdf_escape "${CHANGE_NOTE:-Version $VER}")
while IFS= read -r line || [ -n "$line" ]; do
  if [ "$ID" != 0 ] && [[ $line =~ $first_upload_only ]]; then continue; fi
  line=${line//@ROOT@/"$root"}
  line=${line//@DESCRIPTION@/"$description"}
  printf '%s\n' "${line//@CHANGENOTE@/"$note"}"
done < "$TEMPLATE" > "$UPLOAD_VDF"

ls -l build/workshop build/steam dist
