#!/bin/bash
# Builds everything a release needs. Run locally, or by the Release workflow when it is started by hand:
#   dist/Brelm-Setup.exe             Windows installer
#   dist/Brelm-Windows.zip           Windows, unzip and play
#   dist/Brelm-macOS.zip             macOS app                          (only with PLATFORMS naming macOS)
#   dist/Brelm-Linux.zip             Linux and Steam Deck, unzip and play (only with PLATFORMS naming Linux)
#   dist/split/<OS>/                 the game's data cut into a code pack and parts (tools/split_pack.py),
#                                    with their list: an update fetches only the parts that changed
# On Windows and Linux the game is installed as it updates: the program, its code pack beside it as
# Brelm.pck, and the parts in parts/ (scripts/updater.gd). No whole pack is published: an updater from
# before 0.48 would start it with --main-pack, which Godot 4.6's release builds refuse; finding none, it
# takes the whole zip instead, and so comes onto this layout.
# PLATFORMS picks the systems built and published: Windows alone unless set (Stefan, 29 December 2026: a
# release had grown to 42 files, most of them the macOS and Linux builds and their parts). For all three:
#   PLATFORMS="Windows macOS Linux" tools/release.sh   (and the same PLATFORMS for publish)
# Then, to publish (needs gh signed in):  tools/release.sh publish
# When cutting a release, once the version is raised and committed:  tools/release.sh fixture
#   makes this version's old-save fixture (tools/fixtures/saves/v<version>, for tools/oldsave_test.sh): commit it
set -e
cd "$(dirname "$0")/.."
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
NUM=${VERSION%%-*}
ENGINE=godot4.6-rtc1   # keep in step with Updater.LIBS
PLATFORMS=${PLATFORMS:-Windows}
has() { case " $PLATFORMS " in *" $1 "*) return 0;; esac; return 1; }
mkdir -p build build-mac build-linux dist

# Every release keeps a save of its own for the old-save test, so later versions are checked against it
# (Stefan, 26 December 2026: 0.42 to 0.46 had gone without one)
if [ "$1" = "fixture" ]; then
  [ -d "tools/fixtures/saves/v$VERSION" ] && { echo "tools/fixtures/saves/v$VERSION is already made"; exit 0; }
  GODOT=$G NAME="v$VERSION" bash tools/save_fixtures.sh HEAD
  [ -f "tools/fixtures/saves/v$VERSION/expect.txt" ] || { echo "the fixture was not made" >&2; exit 1; }
  echo "Made tools/fixtures/saves/v$VERSION: commit it with the release."
  exit 0
fi
[ -d "tools/fixtures/saves/v$VERSION" ] || echo "WARNING: no old-save fixture for v$VERSION yet (tools/release.sh fixture, then commit it)" >&2

if [ "$1" != "publish" ]; then
  # A fresh checkout has no import cache; make it before exporting
  [ -d .godot/imported ] || $G --headless --import >/dev/null 2>&1 || true
  python3 tools/split_pack.py plan   # parts.json: every pack knows its own parts
  cp "tools/launchers/Brelm (compatibility mode).bat" "tools/launchers/Brelm Server.bat" build/
  has macOS && cp "tools/launchers/Brelm Server.command" build-mac/
  has Linux && cp "tools/launchers/Brelm Server.sh" "tools/launchers/Brelm (compatibility mode).sh" build-linux/
  $G --headless --path . --export-release "Windows Desktop" build/Brelm.exe
  has macOS && $G --headless --path . --export-release "macOS" build-mac/Brelm.zip
  has Linux && $G --headless --path . --export-release "Linux" build-linux/Brelm.x86_64
  $G --headless --path . --export-pack "Windows Desktop" "dist/Brelm-Windows-$ENGINE.pck"
  has macOS && $G --headless --path . --export-pack "macOS" "dist/Brelm-macOS-$ENGINE.pck"
  has Linux && $G --headless --path . --export-pack "Linux" "dist/Brelm-Linux-$ENGINE.pck"
  rm -rf dist/split
  for OS in $PLATFORMS; do
    python3 tools/split_pack.py split "dist/Brelm-$OS-$ENGINE.pck" "$OS" "dist/split/$OS"
  done
  rm -f parts.json
  # Windows and Linux: the program with its code pack and parts beside it, as the updater keeps them
  for B in "build Windows" "build-linux Linux"; do
    set -- $B
    has "$2" || continue
    rm -rf "$1/parts" && mkdir -p "$1/parts"
    cp "dist/split/$2/Brelm-$2-$ENGINE-code.pck" "$1/Brelm.pck"
    for F in dist/split/$2/*.pck; do
      case "$F" in *-code.pck) ;; *) cp "$F" "$1/parts/";; esac
    done
  done
  PLATFORMS="$PLATFORMS" python3 tools/package.py dist
  (cd tools/installer && makensis -V2 -DVERSION="$NUM" -DSRC="../../build" -DOUT="../../dist/Brelm-Setup.exe" brelm.nsi)
  ls -la dist
  exit 0
fi

TAG="v$VERSION"
REPO=Stebbi-92/Speeb-game
# Parts whose sources did not change since the last release keep their name: they are not sent again,
# and the list points to the release that holds them (so never delete an old release's files)
PREV=$(gh release list --repo $REPO --limit 5 --json tagName --jq '.[].tagName' | grep -vx "$TAG" | head -1)
rm -rf dist/prev && mkdir -p dist/prev
[ -n "$PREV" ] && gh release download "$PREV" --repo $REPO -p "*-parts*.json" -D dist/prev 2>/dev/null || true
# The list is named for split_pack.PARTS_LIST (raised when games out there must stop fetching parts);
# the last release's may still carry an older name
LIST=$(python3 -c "import sys; sys.path.insert(0, 'tools'); import split_pack; print(split_pack.PARTS_LIST)")
UPLOAD=()
ZIPS=()
for OS in $PLATFORMS; do
  ZIPS+=("dist/Brelm-$OS.zip")
  M="dist/split/$OS/Brelm-$OS-$ENGINE-$LIST.json"
  OLD="dist/prev/Brelm-$OS-$ENGINE-$LIST.json"
  for L in parts2 parts; do [ -f "$OLD" ] || OLD="dist/prev/Brelm-$OS-$ENGINE-$L.json"; done
  mapfile -t KEEP < <(python3 tools/split_pack.py reuse "$M" "$OLD" "$PREV")
  UPLOAD+=("$M" "dist/split/$OS/Brelm-$OS-$ENGINE-code.pck")
  for F in dist/split/$OS/*.pck; do
    case "$F" in *-code.pck) continue;; esac
    printf '%s\n' "${KEEP[@]}" | grep -qx "$(basename "$F")" || UPLOAD+=("$F")
  done
done
# The release's notes are the newest entry of NEWS.txt only (NEWS.txt keeps every version's)
if [ -z "$NOTES" ]; then
  NOTES=dist/notes.txt
  awk '/^Brelm alpha / { n++ } n == 1' NEWS.txt > "$NOTES"
fi
# The signed list: every file of this release by its SHA-256, signed with the release key (the private half,
# the Release workflow's BRELM_SIGN_KEY secret). A game that knows the key takes nothing it does not name.
FILES=(dist/Brelm-Setup.exe "${ZIPS[@]}" "${UPLOAD[@]}")
SIGNED=()
if [ -n "$BRELM_SIGN_KEY" ]; then
  python3 tools/sign_release.py "$TAG" dist/Brelm-signed.json "${FILES[@]}"
  KEYF=$(mktemp); printf '%s\n' "$BRELM_SIGN_KEY" > "$KEYF"
  openssl dgst -sha256 -sign "$KEYF" -out dist/Brelm-signed.json.sig dist/Brelm-signed.json
  rm -f "$KEYF"
  SIGNED=(dist/Brelm-signed.json dist/Brelm-signed.json.sig)
elif grep -q 'BEGIN PUBLIC KEY' scripts/updater.gd; then
  echo "The game checks signed releases, but BRELM_SIGN_KEY is not set: games out there would refuse this update." >&2
  exit 1
fi
gh release create "$TAG" --repo $REPO --target "${GITHUB_SHA:-main}" --prerelease --title "Brelm alpha $NUM" \
  --notes-file "$NOTES" \
  dist/Brelm-Setup.exe "${ZIPS[@]}" \
  "${UPLOAD[@]}" "${SIGNED[@]}"
