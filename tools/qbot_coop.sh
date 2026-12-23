#!/usr/bin/env bash
# The quest bot with a friend: a headless host plays every tale while a headless friend is joined; after each tale
# the host asks the friend what they see of it (stage and state) and counts any disagreement. Fails on a stuck tale,
# a disagreement or a feel budget. Usage: bash tools/qbot_coop.sh
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
cd "$(dirname "$0")/.."
PORT=${PORT:-24650}
H=$(mktemp); C=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 1500 "$G" --headless --path . -- host=$PORT begin=12 call=debug_questbot coop name=Host > "$H" 2>&1 &
HP=$!
sleep 25
XDG_DATA_HOME=$(mktemp -d) timeout 1500 "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_qbotclient name=Friend > "$C" 2>&1 &
CP=$!
wait $HP
kill $CP 2>/dev/null
grep -h "^QBOT\|QBOTCLIENT\|SCRIPT ERROR" "$H" "$C" | grep -v "^QBOT tale" 
grep -q "QBOT coop players=2" "$H" && grep -q "QBOT budgets=ok" "$H" && echo "QBOTCOOP ok" || echo "QBOTCOOP failed (host: $H friend: $C)"
