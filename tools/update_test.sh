#!/bin/bash
# Tests a split update end to end, here, with a local server standing in for GitHub:
#   the "installed" game (this project as it is, a full pack beside the program) finds a newer release,
#   fetches its code pack and only the parts it lacks, restarts onto it, and the new version runs.
# Two releases are tried: one changing only code (every part comes from the installed game), and one
# whose textures and sound parts are new (those are fetched, the rest come from the installed game). The
# clean-up of fetched parts is run all through the download, as a real one meets it half done.
# Usage: bash tools/update_test.sh        (prints UPDATE ... ok / FAIL)
#        CASES=voices bash tools/update_test.sh   needs recorded clips in assets/voice (stage 1's, or fakes:
#        python3 tools/voices/fake_clips.py), and checks every voice part is fetched and its clips play
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
ROOT=$PWD
T=$(mktemp -d)
PORT=${PORT:-8766}
VER=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
NEW=0.99.0-alpha
cp project.godot "$T/project.godot.keep"
restore() { cp "$T/project.godot.keep" "$ROOT/project.godot"; rm -f "$ROOT/parts.json"; }
trap restore EXIT
python3 tools/split_pack.py plan
mkdir -p "$T/inst"
cp "$G" "$T/inst/Brelm"
$G --headless --path . --export-pack "Linux" "$T/inst/Brelm.pck" > "$T/export-a.log" 2>&1 || { echo "FAIL export"; exit 1; }
sed -i "s/^config\/version=.*/config\/version=\"$NEW\"/" project.godot
$G --headless --path . --export-pack "Linux" "$T/full-b.pck" > "$T/export-b.log" 2>&1 || { echo "FAIL export"; exit 1; }
restore
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$T/srv" > /dev/null 2>&1 &
SRV=$!
mkdir -p "$T/srv"
trap 'restore; kill $SRV 2>/dev/null' EXIT
fail=0
# Release keys for the signed cases: A signs the release, B is a stranger's
KEYS="$T/keys"; mkdir -p "$KEYS"
openssl genrsa -out "$KEYS/a.pem" 2048 2>/dev/null && openssl rsa -in "$KEYS/a.pem" -pubout -out "$KEYS/a.pub" 2>/dev/null
openssl genrsa -out "$KEYS/b.pem" 2048 2>/dev/null
for CASE in ${CASES:-code textures whole signed forged}; do
	D="$T/srv/releases/download/v$NEW"
	rm -rf "$T/srv/releases"; mkdir -p "$D"
	CHANGED=$([ $CASE = textures ] && echo textures,sound || echo "")
	[ $CASE = voices ] && CHANGED=voice0,voice1,voice2,voice3,voice4,voice5,voice6,voice7
	if [ $CASE = whole ]; then
		# A release this build has no pack for (a new engine or plugin): only the whole game, zipped
		rm -rf "$T/zipsrc"; mkdir -p "$T/zipsrc"; cp "$G" "$T/zipsrc/Brelm"; cp "$T/full-b.pck" "$T/zipsrc/Brelm.pck"
		(cd "$T/zipsrc" && python3 -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1],'w',zipfile.ZIP_DEFLATED); [z.write(n) for n in ('Brelm','Brelm.pck')]" "$D/Brelm-Linux.zip")
	else
		SPLIT_TEST_CHANGED=$CHANGED python3 tools/split_pack.py split "$T/full-b.pck" Linux "$D" > /dev/null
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
	# First the installed game alone, as a player would have started it before (it notes its parts),
	# then the update: the second start is the new version, started by the first
	(cd "$T" && timeout 300 "$T/inst/Brelm" --headless -- level=12 call=debug_folk > "$T/$CASE-0.log" 2>&1)
	(cd "$T" && timeout 600 "$T/inst/Brelm" --headless -- level=12 call=debug_updtest > "$T/$CASE-1.log" 2>&1)
	# the restarted game writes to the same terminal; wait for it to end
	for i in $(seq 1 150); do pgrep -f "inst/Brelm|put-in-place" > /dev/null || break; sleep 2; done
	grep -h UPDTEST "$T/$CASE-1.log"
	if [ $CASE = whole ]; then
		want=$(grep "UPDTEST on $NEW code_pack=false" "$T/$CASE-1.log")
		grep -q "UPDTEST leftovers=false" "$T/$CASE-1.log" || want=""
	elif [ $CASE = code ]; then
		want=$(grep "UPDTEST on" "$T/$CASE-1.log" | grep -c fetched | grep -x 0)   # every part from the installed game
	elif [ $CASE = voices ]; then
		# the recorded voices (stage 1 is about 135 MB): every voice part fetched, and the clips play from them
		want=$(grep "UPDTEST on" "$T/$CASE-1.log" | grep '"voice0": "fetched"' | grep '"voice7": "fetched"' | grep "missing=0")
		grep -q "UPDTEST voices 20/20" "$T/$CASE-1.log" || want=""
	else
		want=$(grep "UPDTEST on" "$T/$CASE-1.log" | grep '"textures": "fetched"' | grep '"sound": "fetched"' | grep "missing=0")
	fi
	if [ $CASE = forged ]; then
		# a list signed by another key: the update is seen but never fetched, and the old version runs on
		if grep -q "UPDTEST from .* latest=$NEW can_patch=false whole=false" "$T/$CASE-1.log" && ! grep -q "UPDTEST on $NEW" "$T/$CASE-1.log"; then
			echo "UPDATE $CASE ok"
		else
			echo "UPDATE $CASE FAIL (logs in $T)"; fail=1
		fi
		continue
	fi
	[ $CASE = signed ] && want=$(grep "UPDTEST on" "$T/$CASE-1.log" | grep -c fetched | grep -x 0)
	if grep -q "UPDTEST on $NEW" "$T/$CASE-1.log" && [ -n "$want" ] && grep -q "UPDTEST folk ok" "$T/$CASE-1.log"; then
		echo "UPDATE $CASE ok"
	else
		echo "UPDATE $CASE FAIL (logs in $T)"; fail=1
	fi
	unset XDG_DATA_HOME WANT BRELM_RELEASES BRELM_PACK_HOME BRELM_RELEASE_KEY
done
exit $fail
