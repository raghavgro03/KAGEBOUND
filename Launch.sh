#!/bin/bash
cd "$(dirname "$0")"
if command -v blender >/dev/null && [ ! -s blade.glb ]; then
 blender -b --factory-startup --python blade.py
fi
exec godot --path . "$@"
