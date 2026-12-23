#!/usr/bin/env bash
# Run from caravan/ after importing the game. Store raw results outside the project.
set -eu
dest="${1:?Use a directory outside the project for results}"

mkdir -p "$dest"
# Fail early if checkpoint settlement, permanent bonuses or survival pay incorrectly.
for test in ledger wardrobe crags salt_test; do
  "${GODOT:-godot}" --headless -s "tests/$test.gd" >"$dest/$test.log" 2>&1 || { tail -10 "$dest/$test.log"; exit 1; }
  if grep -m3 -E "ERROR|FAIL" "$dest/$test.log"; then exit 1; fi
done
sample(){
 local filename="$dest/$1.csv"
 local script=range
 shift
 if [[ "$1" == progression || "$1" == orders ]]; then script="$1"; shift; fi
 "${GODOT:-godot}" --headless -s "tests/$script.gd" -- "$@" >"$filename" 2>&1 || { tail -5 "$filename";exit 1; }
 if grep -m3 -E "ERROR|FAIL" "$filename";then exit 1;fi
 # Omit the engine banner, preserving a single header.
 grep -E '^(style,seed|style,date|profile,id|precise|mixed|slow|hold|spam|[0-9]+),' "$filename" >"$filename.clean"
 mv "$filename.clean" "$filename"
}
one_gun(){
 local g="$1"
 sample "precise$g" precise 3 "$g" 0 0 56 0
 sample "alt$g" precise 3 "$g" 0 0 56 1 alternate open_only
 sample "hold$g" hold 3 "$g" 7 0 56 0
 sample "spam$g" spam 3 "$g" 7 0 56 0
 sample "mixed$g" mixed 6 "$g" 2 0 56 0
 sample "slow$g" slow 6 "$g" 7 0 56 0 open_only
 sample "max$g" mixed 6 "$g" 7 0 56 0 open_only
 sample "zero$g" mixed 6 "$g" 0 0 56 0 open_only
}
pids=()
for g in 0 1 2 3; do
  one_gun "$g" &
  pids+=("$!")
done
sample orders orders 20 &
pids+=("$!")
for career in profiles sakura video;do
  sample "$career" progression 1 12 "$career" &
  pids+=("$!")
done
status=0
for pid in "${pids[@]}"; do
  wait "$pid" || status=1
done
if (( status != 0 )); then exit 1; fi
wc -l "$dest/"*.csv
python3 tests/economy.py "$dest"
python3 -B tests/audit_test.py "$dest"
