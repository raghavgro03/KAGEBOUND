# KAGEBOUND

## Team

| Member | Role |
| --- | --- |
| [Raghav Grover](https://github.com/raghavgro03) | `dev/testing` |

## Cinematic Wind edition

Use Godot 4.7.2 with Forward+ on desktop. Open `project.godot` or run
`./Launch.sh` on Linux. The launcher imports assets on first use. The project
also has desktop export presets for Linux and Windows x86-64. Use matching
Godot export templates and include Godot's license and third-party notices
with distributed builds.

**Enter** starts Road Trials. **J** opens the world. **F4** cycles through
Golden rain, Lantern night, Clear dawn and Regional. The first three override
the lighting and weather without changing the quest clock. Regional follows
the in-game clock and brings rain to regions 1, 2 and 7. **F2** changes
quality. **Space** or **B** on a controller dashes. **T** points toward the
next objective, **F6** reduces motion, **F7** toggles focus and **F10**
switches to monochrome. See [PLAY.txt](PLAY.txt) for controls and
[CINEMATIC.md](CINEMATIC.md) for measurements and limits.

Use `./Launch.sh --rendering-method gl_compatibility` for the OpenGL fallback.

### Rebuilding the art

The game ships with ready-to-import GLBs. To rebuild, run these from the
project root with Blender 4.3, Python 3, NumPy and Pillow installed.

```sh
python3 blender/weave.py
bash blender/rebuild_cast.sh
blender -b --factory-startup --python-exit-code 1 -P blender/cedar.py
godot --headless --import
```

Pass character names to the shell script for a partial rebuild. Run
`python3 blender/human/maps.py` first if you edited the colours or the
atlas generator. The mesh, rig, equipment, motions and both export variants
are built by the scripts in [blender/human](blender/human/).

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
