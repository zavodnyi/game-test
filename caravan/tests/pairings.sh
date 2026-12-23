#!/usr/bin/env bash
# Companion to measure.sh. Compare identical shots across the 16 loadouts.
set -eu
dest="${1:?Output directory outside the project required}"
mkdir -p "$dest"
for gun in 0 1 2 3; do
  file="$dest/pairings$gun.csv"
  "${GODOT:-godot}" --headless -s tests/pairings.gd -- "$gun" >"$file.raw" 2>&1 || { tail -12 "$file.raw"; exit 1; }
  if grep -m3 -E "ERROR|FAIL" "$file.raw"; then exit 1; fi
  grep -E '^(job|[0-9]+),' "$file.raw" >"$file"
  test "$(wc -l <"$file")" -eq 385
done
