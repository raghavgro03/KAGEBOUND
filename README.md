# KAGEBOUND

## Team

| Member | Role |
| --- | --- |
| [Raghav Grover](https://github.com/raghavgro03) | `dev/testing` |

## Golden Rain edition

Use Godot 4.7.2 with the Compatibility renderer. Open `project.godot` or run
`./Launch.sh` on Linux. The launcher imports assets on first use. The project
also has desktop export presets for Linux and Windows x86-64. Use matching
Godot export templates and include Godot's license and third-party notices
with distributed builds.

**Enter** starts Road Trials. **J** opens the world. **F4** cycles through
Golden rain, Lantern night, Clear dawn and Regional. The first three override
the lighting and weather without changing the quest clock. Regional follows
the in-game clock and brings rain to regions 1, 2 and 7. **F2** changes
quality. See [PLAY.txt](PLAY.txt) for controls.

### Graphics and tests

- `integration/rain/` contains two original GLBs, a shader-animated mantle,
  1024-pixel slate textures, wet paving, lens shaders and lighting controls.
  Rebuild the props with `blender -b --factory-startup -P blender/rain_props.py`.
  Rebuild the texture maps with `python blender/slate.py` using NumPy, SciPy
  and Pillow. Both commands run from the project root.
- The road uses environment reflections and local specular highlights.
  High quality adds animated puddle ripples, edge softness and grain.
  The reduced-motion toggle (F6) disables those ripples, blur and cape motion.
- After importing, run `bash check-game.sh` and `bash tests/integration/verify.sh`.
  On a graphical desktop, run `godot --fixed-fps 30 -s tests/integration/weather.gd`
  with a separate user-data directory for test saves and screenshots.
