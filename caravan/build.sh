#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p android/build
engine="${GODOT:-godot}"
"$engine" --headless --path . --import
"$engine" --headless --path . --export-pack Android android/build/game.zip
"$engine" --headless --path . --script "$PWD/tests/pack_art.gd"
"$engine" --headless --path . --main-pack "$PWD/android/build/game.zip" --script "$PWD/tests/check_pack.gd" --quit-after 30 | grep CARAVAN_PACK_OK
cd android
"${GRADLE:-./gradlew}" --no-daemon :app:testDebugUnitTest :app:assembleDebug "$@"
