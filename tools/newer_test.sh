#!/usr/bin/env bash
# A world saved by a newer Brelm is refused, not opened: it stays just as it was, nothing is moved aside, no new
# world or pilgrim is written, and the player is told why. Prints NEWER kept=.. not_moved=.. none_new=.. said=..
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
cd "$(dirname "$0")/.."
DATA=$(mktemp -d); U="$DATA/godot/app_userdata/Brelm- The Hermit of Nine Visions/wasteland"
mkdir -p "$U"
sed 's/^"v": [0-9]*,$/"v": 99,/' tools/fixtures/saves/v0.46.0-alpha/world_1.dat > "$U/world_1.dat"
grep -q '^"v": 99,$' "$U/world_1.dat" || { echo "NEWER setup failed"; exit 1; }
before=$(md5sum < "$U/world_1.dat")
L=$(mktemp)
XDG_DATA_HOME=$DATA timeout 120 "$G" --headless --path . -- level=12 > "$L" 2>&1
grep -h "SCRIPT ERROR" "$L" | head -3
kept=false; [ "$(md5sum < "$U/world_1.dat")" = "$before" ] && kept=true
not_moved=false; ls "$U" | grep -q "world_1.dat\." || not_moved=true
none_new=false; ls "$U" | grep -q "^char_" || none_new=true
said=false; grep -q "^REFUSED This save was made by a newer Brelm" "$L" && said=true
echo "NEWER kept=$kept not_moved=$not_moved none_new=$none_new said=$said   (log: $L, files: $(ls "$U" | tr '\n' ' '))"
