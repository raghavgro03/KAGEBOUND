#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export XDG_DATA_HOME="$scratch"
for test in journey walk routes forest survey campaign seams lod cache; do
    timeout 45 "${GODOT:-godot}" --headless --fixed-fps 60 -s "tests/world/$test.gd" 2>&1 | tee "$scratch/log"
    if grep -Eq 'ERROR:|WARNING:' "$scratch/log"; then exit 1; fi
    case "$test" in
        cache) grep -q "Cache PASS" "$scratch/log" ;;
        lod) grep -q "LOD PASS" "$scratch/log" ;;
        seams) grep -q "Seams PASS" "$scratch/log" ;;
        forest) grep -q "Forest crossing PASS" "$scratch/log" ;;
        survey) grep -q "Layout PASS" "$scratch/log" ;;
        campaign) grep -q "Campaign art PASS" "$scratch/log" ;;
        journey) grep -q 'Journey PASS' "$scratch/log" ;;
        walk) grep -q 'Walk PASS' "$scratch/log" ;;
        routes) test "$(grep -c '^Route .* OK' "$scratch/log")" = 9 ;;
    esac
done
