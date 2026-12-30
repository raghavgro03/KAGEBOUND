#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export XDG_DATA_HOME="$(mktemp -d)"
trap 'rm -rf -- "$XDG_DATA_HOME"' EXIT
run_case() {
    local match="$1"
    shift
    timeout 120 godot --headless --fixed-fps 60 "$@" 2>&1 | tee "$XDG_DATA_HOME/log"
    if grep -q 'ERROR:' "$XDG_DATA_HOME/log"; then exit 1; fi
    grep -q "$match" "$XDG_DATA_HOME/log"
}
run_case "CAMERA PASS" -s tests/integration/camera.gd
run_case "FREE GAITS PASS" --quit-after 180 -s tests/integration/gaits.gd
run_case "LAN DEPTHS PASS" --quit-after 500 -s tests/integration/depths.gd
run_case "KINETICS PASS" --quit-after 350 -s tests/integration/kinetics.gd
run_case "FOOTING PASS" --quit-after 160 -s tests/integration/footing.gd
run_case "OPEN WORLD PASS" --quit-after 500 -s tests/integration/realm.gd
run_case "WEATHER PASS" --quit-after 120 -s tests/integration/weather.gd
run_case "WIND PASS" --quit-after 400 -s tests/integration/wind.gd
run_case "PAD AND TRAVEL PASS" -s tests/integration/travel.gd
run_case "TITLE / RELOAD / JOURNEY PASS" -s tests/integration/routes.gd
run_case "JOURNEY INTEGRATION PASS" -- --journey-test
run_case "Replays 51 .* failures 0" -s tests/integration/combat/replay.gd
run_case "Layout PASS" -s tests/integration/world/survey.gd
run_case "Sentry low=true fps=60" -s tests/integration/measure.gd
