#!/usr/bin/env bash
# Disposable overlay for the combined host. No checkout, merge or host source edits.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d)
echo "Review directory $scratch"
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
game="$scratch/game"
mkdir "$game"
git archive "${KAGEBOUND_REFERENCE:-origin/dev/testing}" | tar -xC "$game"
entry=tests/integration/render.gd
if [[ ${BASELINE:-0} != 1 ]]; then
    cp graphics/{render_profile,golden_hour,grass,testing_profile}.gd "$game/graphics/"
    cp shaders/*.gdshader "$game/shaders/"
    cp -r assets/graphics "$game/assets/"
    cp tests/graphics/forest.{gd,tscn} "$game/tests/graphics/"
    entry=tests/graphics/combined.gd
    cp tests/graphics/combined.gd.in "$game/$entry"
fi
cd "$game"
engine=${GODOT:-godot}
checked() {
    local log=$1
    shift
    timeout 480 "$engine" "$@" 2>&1 | tee "$scratch/$log"
    if grep -Eq '(^| )(SCRIPT |SHADER )?ERROR:' "$scratch/$log"; then
        echo "Engine error in $log" >&2
        return 1
    fi
}
checked import.log --headless --import
opts=(--audio-driver Dummy --rendering-method "${RENDERER:-gl_compatibility}")
case ${1:-shots} in
    low|high)
        checked orbit.log "${opts[@]}" --resolution 1920x1080 -s "$entry" -- bench "$1"
        grep -q 'SIZE (1920, 1080)' "$scratch/orbit.log" ;;
    shots)
        checked shots.log "${opts[@]}" --resolution 960x540 -s "$entry"
        for name in road hana forest; do
            test -s "$XDG_DATA_HOME/godot/app_userdata/Kagebound/$name.png"
        done ;;
    cycle)
        checked cycle.log "${opts[@]}" --resolution 960x540 -s "$entry" -- cycle
        grep -q 'PASS rainy duel and release 1' "$scratch/cycle.log" ;;
    --combined)
        "$engine" --resolution 640x360 --rendering-method "${RENDERER:-gl_compatibility}" res://tests/graphics/forest.tscn -- "$@" ;;
    *) echo 'Expected shots, low, high, cycle or --combined' >&2; exit 2 ;;
esac
