#!/usr/bin/env bash
# Run from a Linux desktop. All saves, imports and captures stay in scratch.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d)
echo "Study directory $scratch"
export XDG_DATA_HOME="$scratch/data"
export XDG_CONFIG_HOME="$scratch/config"
export XDG_CACHE_HOME="$scratch/cache"
mkdir "$scratch/game"
ref=HEAD
for option in "$@"; do
    if [[ $option == --combined ]]; then
        ref=${KAGEBOUND_REFERENCE:-origin/dev/testing}
    fi
done
git archive "$ref" | tar -xC "$scratch/game"
cp -r graphics shaders "$scratch/game/"
mkdir -p "$scratch/game/assets" "$scratch/game/tests"
cp -r assets/graphics "$scratch/game/assets/"
cp -r tests/graphics "$scratch/game/tests/"
cd "$scratch/game"
engine=${GODOT:-godot}
"$engine" --headless --import
"$engine" --resolution 640x360 --rendering-method "${RENDERER:-gl_compatibility}" res://tests/graphics/forest.tscn -- "$@"
