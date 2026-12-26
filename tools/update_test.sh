#!/bin/bash
# Tests an update end to end, here, with a local server standing in for GitHub. The "installed" game is
# laid out as a release installs it (scripts/updater.gd): the program, its code pack beside it as
# Brelm.pck, and its parts in parts/. It finds a newer release, fetches what it lacks, closes, has the new
# code pack put in place beside the program, and the program comes up again as the new version.
#   code      a release changing only code: every part comes from the installed game
#   textures  its textures and sound parts are new: those are fetched, the rest come from the install.
#             The clean-up of fetched parts is run all through the download, as a real one meets it
#   whole     a release with no list of parts this build can use: the whole game's zip is put over it
#   old       the installed game is the last release before this layout (OLD_TAG, a whole pack inside the
#             program's folder and the updater of then): it must take the zip and come onto the layout
#   signed    as code, with the release's files signed by a key the game is given (BRELM_RELEASE_KEY)
#   forged    the same list signed by another key: the update is seen, nothing is fetched, the old runs on
#   voices    needs recorded clips in assets/voice (stage 1's, or fakes: python3 tools/voices/fake_clips.py),
#             and checks every voice part is fetched and its clips play
# The program here is the editor's, a debug build, which would take --main-pack where a release build
# refuses it: so each case also checks that the restart was made without it. RT=<a Linux release
# template> also starts the updated game with a release build and checks it comes up as the new version.
# Usage: bash tools/update_test.sh        (prints UPDATE ... ok / FAIL)
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
OLD_TAG=${OLD_TAG:-v0.47.0-alpha}
cd "$(dirname "$0")/.."
ROOT=$PWD
T=$(mktemp -d)
PORT=${PORT:-8766}
NEW=0.99.0-alpha
CASES=${CASES:-code textures whole old signed forged}
cp project.godot "$T/project.godot.keep"
cp scripts/updater.gd "$T/updater.gd.keep"
restore() { cp "$T/project.godot.keep" "$ROOT/project.godot"; cp "$T/updater.gd.keep" "$ROOT/scripts/updater.gd"; rm -f "$ROOT/parts.json"; }
trap restore EXIT
python3 tools/split_pack.py plan
$G --headless --path . --export-pack "Linux" "$T/full-a.pck" > "$T/export-a.log" 2>&1 || { echo "FAIL export"; exit 1; }
python3 tools/split_pack.py split "$T/full-a.pck" Linux "$T/split-a" > /dev/null
if [[ " $CASES " == *" old "* ]]; then
	# The game as the last release before this layout has it: that version's updater, a whole pack
	git show "$OLD_TAG:scripts/updater.gd" > scripts/updater.gd || { echo "FAIL no updater at $OLD_TAG"; exit 1; }
	$G --headless --path . --export-pack "Linux" "$T/full-old.pck" > "$T/export-old.log" 2>&1 || { echo "FAIL export"; exit 1; }
	cp "$T/updater.gd.keep" scripts/updater.gd
fi
sed -i "s/^config\/version=.*/config\/version=\"$NEW\"/" project.godot
$G --headless --path . --export-pack "Linux" "$T/full-b.pck" > "$T/export-b.log" 2>&1 || { echo "FAIL export"; exit 1; }
restore
python3 tools/split_pack.py split "$T/full-b.pck" Linux "$T/split-b" > /dev/null
mkdir -p "$T/srv"
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$T/srv" > /dev/null 2>&1 &
SRV=$!
trap 'restore; kill $SRV 2>/dev/null' EXIT
fail=0
# Release keys for the signed cases: A signs the release (the game knows it), B is a stranger's
KEYS="$T/keys"; mkdir -p "$KEYS"
openssl genrsa -out "$KEYS/a.pem" 2048 2>/dev/null && openssl rsa -in "$KEYS/a.pem" -pubout -out "$KEYS/a.pub" 2>/dev/null
openssl genrsa -out "$KEYS/b.pem" 2048 2>/dev/null
for CASE in $CASES; do
	D="$T/srv/releases/download/v$NEW"
	rm -rf "$T/srv/releases"; mkdir -p "$D"
	# The installed game
	rm -rf "$T/inst"; mkdir -p "$T/inst/parts"
	cp "$G" "$T/inst/Brelm"
	if [ $CASE = old ]; then
		cp "$T/full-old.pck" "$T/inst/Brelm.pck"; rmdir "$T/inst/parts"
	else
		cp "$T/split-a/"*-code.pck "$T/inst/Brelm.pck"
		for F in "$T/split-a/"*.pck; do case "$F" in *-code.pck) ;; *) cp "$F" "$T/inst/parts/";; esac; done
	fi
	# The release
	CHANGED=$([ $CASE = textures ] && echo textures,sound || echo "")
	[ $CASE = voices ] && CHANGED=voice0,voice1,voice2,voice3,voice4,voice5,voice6,voice7
	SPLIT_TEST_CHANGED=$CHANGED python3 tools/split_pack.py split "$T/full-b.pck" Linux "$D" > /dev/null
	if [ $CASE = whole ] || [ $CASE = old ]; then
		# The whole game, zipped as tools/package.py does: the program, its code pack, its parts. "whole"
		# carries no list of parts at all, "old" the list as a release does (under a name the old game
		# does not know)
		rm -rf "$T/zipsrc"; mkdir -p "$T/zipsrc/parts"; cp "$G" "$T/zipsrc/Brelm"; cp "$T/split-b/"*-code.pck "$T/zipsrc/Brelm.pck"
		for F in "$T/split-b/"*.pck; do case "$F" in *-code.pck) ;; *) cp "$F" "$T/zipsrc/parts/";; esac; done
		(cd "$T/zipsrc" && python3 -c "import zipfile,sys,os; z=zipfile.ZipFile(sys.argv[1],'w',zipfile.ZIP_STORED); [z.write(n) for n in ['Brelm','Brelm.pck']+['parts/'+p for p in sorted(os.listdir('parts'))]]" "$D/Brelm-Linux.zip")
		[ $CASE = whole ] && rm -f "$D/"*.json
	fi
	if [ $CASE = signed ] || [ $CASE = forged ]; then
		# signed: the list is signed with the key the game knows; forged: with another, so nothing is taken
		python3 tools/sign_release.py "v$NEW" "$D/Brelm-signed.json" "$D"/* > /dev/null
		openssl dgst -sha256 -sign "$KEYS/$([ $CASE = signed ] && echo a || echo b).pem" -out "$D/Brelm-signed.json.sig" "$D/Brelm-signed.json"
	fi
	python3 - "$T/srv" "$NEW" "$PORT" <<'P'
import json, os, sys, hashlib
srv, new, port = sys.argv[1:4]
d = os.path.join(srv, "releases/download/v" + new)
assets = []
for n in sorted(os.listdir(d)):
	h = hashlib.sha256(open(os.path.join(d, n), "rb").read()).hexdigest()
	assets.append({"name": n, "browser_download_url": "http://127.0.0.1:%s/releases/download/v%s/%s" % (port, new, n), "size": os.path.getsize(os.path.join(d, n)), "digest": "sha256:" + h})
json.dump([{"tag_name": "v" + new, "name": "Test " + new, "body": "", "html_url": "", "draft": False, "assets": assets}], open(os.path.join(srv, "releases.json"), "w"))
P
	DATA=$(mktemp -d)
	export XDG_DATA_HOME=$DATA WANT=$NEW BRELM_RELEASES="http://127.0.0.1:$PORT/releases.json" BRELM_PACK_HOME="http://127.0.0.1:$PORT/releases/download/"
	if [ $CASE = signed ] || [ $CASE = forged ]; then export BRELM_RELEASE_KEY="$KEYS/a.pub"; else unset BRELM_RELEASE_KEY; fi
	# First the installed game alone, as a player would have started it before, then the update: the
	# second start is the new version, started by the little script once the first has closed
	(cd "$T" && timeout 300 "$T/inst/Brelm" --headless -- level=12 call=debug_folk > "$T/$CASE-0.log" 2>&1)
	(cd "$T" && timeout 600 "$T/inst/Brelm" --headless -- level=12 call=debug_updtest > "$T/$CASE-1.log" 2>&1)
	# the restarted game writes to the same terminal; wait for it to end
	for i in $(seq 1 150); do pgrep -f "inst/Brelm|put-in-place" > /dev/null || break; sleep 2; done
	grep -h UPDTEST "$T/$CASE-1.log"
	U=$(ls -d "$DATA"/godot/app_userdata/*/update)
	nomain=true; grep -q -- "--main-pack" "$U/put-in-place.sh" 2>/dev/null && nomain=false
	[ -f "$U/put-in-place.sh" ] || nomain=false
	on=$(grep "UPDTEST on $NEW code_pack=true .*missing=0" "$T/$CASE-1.log")
	if [ $CASE = forged ]; then
		# a list signed by another key: the update is seen but never fetched, and the old version runs on
		if grep -q "UPDTEST from .* latest=$NEW can_patch=false whole=false" "$T/$CASE-1.log" && ! grep -q "UPDTEST on $NEW" "$T/$CASE-1.log"; then
			echo "UPDATE $CASE ok"
		else
			echo "UPDATE $CASE FAIL (logs in $T)"; fail=1
		fi
		unset XDG_DATA_HOME WANT BRELM_RELEASES BRELM_PACK_HOME BRELM_RELEASE_KEY
		continue
	fi
	if [ $CASE = whole ] || [ $CASE = old ]; then
		want=$([ -n "$on" ] && ! echo "$on" | grep -q fetched && echo yes)   # every part from the zip's parts/
		grep -q "UPDTEST leftovers=false" "$T/$CASE-1.log" || want=""
	elif [ $CASE = code ] || [ $CASE = signed ]; then
		want=$([ -n "$on" ] && ! echo "$on" | grep -q fetched && echo yes)   # every part from the installed game
	elif [ $CASE = voices ]; then
		# the recorded voices (stage 1 is about 135 MB): every voice part fetched, and the clips play from them
		want=$(grep "UPDTEST on" "$T/$CASE-1.log" | grep '"voice0": "fetched"' | grep '"voice7": "fetched"' | grep "missing=0")
		grep -q "UPDTEST voices 20/20" "$T/$CASE-1.log" || want=""
	else
		want=$(grep "UPDTEST on" "$T/$CASE-1.log" | grep '"textures": "fetched"' | grep '"sound": "fetched"' | grep "missing=0")
	fi
	rt=""
	if [ -n "$RT" ] && [ -n "$want" ]; then
		# The same updated game, started by a release build (which refuses --main-pack) as a player's is
		rm -rf "$T/rt"; mkdir -p "$T/rt"; cp "$RT" "$T/rt/Brelm"; cp "$T/inst/Brelm.pck" "$T/rt/"; cp -r "$T/inst/parts" "$T/rt/"
		(cd "$T" && timeout 300 "$T/rt/Brelm" --headless -- level=12 call=debug_updtest > "$T/$CASE-rt.log" 2>&1)
		grep -q "UPDTEST on $NEW code_pack=true .*missing=0" "$T/$CASE-rt.log" && rt=" (release build ok)" || { rt=" (release build FAIL)"; want=""; }
	fi
	if grep -q "UPDTEST on $NEW" "$T/$CASE-1.log" && [ -n "$want" ] && $nomain && grep -q "UPDTEST folk ok" "$T/$CASE-1.log"; then
		echo "UPDATE $CASE ok$rt"
	else
		echo "UPDATE $CASE FAIL$rt (main-pack-free=$nomain; logs in $T)"; fail=1
	fi
	unset XDG_DATA_HOME WANT BRELM_RELEASES BRELM_PACK_HOME BRELM_RELEASE_KEY
done
exit $fail
