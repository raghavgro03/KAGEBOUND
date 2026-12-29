#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch"
for test in test campaign road controls; do
  godot --headless --quit-after 120 res://world.tscn -- "--$test" 2>&1 | tee "$scratch/log"
  if grep -q 'ERROR:' "$scratch/log"; then exit 1; fi
  case "$test" in
    test) grep -q 'RESTART PASS' "$scratch/log" ;;
    campaign) grep -q 'CAMPAIGN PASS' "$scratch/log" ;;
    road) grep -q 'ROAD PASS' "$scratch/log" ;;
    controls) grep -q "CONTROLS PASS" "$scratch/log" ;;
  esac
done
