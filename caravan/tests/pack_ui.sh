#!/usr/bin/env bash
# Run from caravan/ after build.sh with an X11 display (or xvfb-run -a).
# Read every game script and asset from the Android export. Only the test
# driver lives outside the pack. Optional second argument selects one size.
set -eu
dest="${1:?Output directory outside the project required}"
mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"
pack="$PWD/android/build/game.zip"
test -s "$pack"
stage="$dest/drivers"
mkdir -p "$stage"
for n in chart screens atelier summit range pilot tide; do
  sed "s@res://tests/@$stage/@g" "tests/$n.gd" >"$stage/$n.gd"
done
test_size() {
  local size="$1" failed=0
  local shot name report
  for name in tide atelier summit screens chart; do
    shot=""
    if [[ "$size" == 1280x720 && "$name" == tide ]]; then
      shot="$dest/screenshots"
      mkdir -p "$shot"
    fi
    report="$dest/$size-$name.log"
    if CARAVAN_CAPTURE="$shot" "${GODOT:-godot}" --audio-driver Dummy --main-pack "$pack" \
      --rendering-method gl_compatibility --resolution "$size" --fixed-fps 60 -s "$stage/$name.gd" >"$report" 2>&1 \
      && ! grep -Eq 'ERROR|FAIL|[Mm]issing|Overlapping|Issues [1-9]' "$report"; then
      echo "$size $name OK"
    else
      echo "$size $name FAIL"
      grep -m8 -E 'ERROR|FAIL|[Mm]issing|Overlapping|Issues|Mission' "$report" || true
      failed=1
    fi
  done
  return "$failed"
}
if [[ -n "${2:-}" ]]; then
  test_size "$2"
else
  pids=()
  for size in 1280x720 960x720 1600x720; do
    test_size "$size" &
    pids+=("$!")
  done
  status=0
  for id in "${pids[@]}"; do wait "$id" || status=1; done
  exit "$status"
fi
