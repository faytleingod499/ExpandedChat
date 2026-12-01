#!/bin/bash
# Runs the headless test inside the decompiled game project:
#   GODOT=/path/to/Godot_v3.5.3-stable_linux_headless.64 GAME=/path/to/decomp ./tests/run.sh
# (decomp: git clone --depth 1 https://github.com/Blizzardfur-Maxxx/Webfishing-Decompiled)
# The "LOBBY_TYPE_PUBLIC" script error at start is the missing Steam library; it is expected.
set -e
cd "$(dirname "$0")/.."
REPO=$(pwd)
GODOT=${GODOT:-/home/claude/godot/Godot_v3.5.3-stable_linux_headless.64}
GAME=${GAME:-/home/claude/wf-game/decomp}
mkdir -p "$GAME/mods" "$GAME/tests"
ln -sfn "$REPO/source/mods/ExpandedChat" "$GAME/mods/ExpandedChat"
ln -sf "$REPO/tests/e_chat.gd" "$GAME/tests/e_chat.gd"
ln -sf "$REPO/tests/e_select.gd" "$GAME/tests/e_select.gd"
for T in e_chat e_select; do
  echo "== $T"
  timeout 180 "$GODOT" --path "$GAME" -s res://tests/$T.gd 2>&1 | grep -E "PASS|FAIL|RESULT|ExpandedChat|Parse Error" | grep -v "LOBBY_TYPE"
done
