# KAGEBOUND

[Master development brief](MASTER_DEVELOPMENT.md)

## Team

| Member | Role |
| --- | --- |
| [Raghav Grover](https://github.com/raghavgro03) | `dev/testing` |

## Dawnkeep • PC open world

Choose **New journey** to start in Hana. Gather supplies, trade at market stalls and explore nine peaceful regions. Cross the northern bridge to visit Dawnkeep or follow the western road north to Raven hollow. Combat begins inside marked chambers.

![Dawnkeep gameplay](docs/realm/gameplay.jpg)

**WASD** moves, **Shift** sprints, **Space** dashes and **X** jumps outdoors. Press **E** to interact, **J** to manage items and skills, **T** for guidance and **F5** to save. See [PLAY.txt](PLAY.txt) for combat and graphics controls.

### Running from source

Use Godot 4.7.2 with Forward+ on desktop. Open `project.godot` or run
`./Launch.sh` on Linux. The launcher imports assets on first use. The project
also has desktop export presets for Linux and Windows x86-64. Use matching
Godot export templates and include Godot's license and third-party notices
with distributed builds.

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

### The Depths and four-player LAN

Press **G** at a cave or door to explore the underground passages. Light the west and east seals, then head north to claim treasure. **E** at the outdoor entrance still takes you straight to a solo duel.

Use **F8** to host or join on a trusted private network over UDP 28455. The game shares player movement, hero selection and dungeon seal activations. Each PC keeps its own inventory, progress, NPCs and combat. See [PLAY.txt](PLAY.txt) for setup.

Use the same Travellers build on every PC. The host accepts up to three guests. An ally label shows hero and health. If a guest leaves, other players can continue. When the host leaves, everyone returns to offline play.
