#!/usr/bin/env bash
# The quest bot alone: every tale played step by step in a fresh world (WQuestBot). Prints the totals and the budgets.
# Usage: bash tools/questbot_test.sh
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
cd "$(dirname "$0")/.."
L=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 900 "$G" --headless --path . -- level=12 call=debug_questbot > "$L" 2>&1
grep -h "^QBOT stuck\|^QBOT all\|^QBOT budgets\|^QBOT desync\|SCRIPT ERROR" "$L"
grep -q "SCRIPT ERROR" "$L" && echo "QUESTBOT script error (log: $L)" && exit 0
grep -q "QBOT budgets=ok" "$L" && echo "QUESTBOT ok" || echo "QUESTBOT failed (log: $L)"
