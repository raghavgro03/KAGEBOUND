#!/bin/bash
cd "$(dirname "$0")"
if command -v blender >/dev/null && [ ! -s blade.glb ]; then
 blender -b --factory-startup --python blade.py
fi
if ! compgen -G ".godot/imported/weave.png-*.ctex" >/dev/null || ! compgen -G ".godot/imported/RainKasa.glb-*.scn" >/dev/null || ! compgen -G ".godot/imported/Ren_low.glb-*.scn" >/dev/null || ! compgen -G ".godot/imported/Shion.glb-*.scn" >/dev/null; then
 godot --headless --import || exit 1
fi
exec godot --path . "$@"
