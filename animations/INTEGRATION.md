# KAGEBOUND character preview

This is a standalone art and animation prototype. The existing world still loads Wanderer. No world script, input map, autoload or damage code is required.

Open `res://characters/showcase.tscn` and run the current scene (F6). Drag to orbit, scroll to zoom, choose a model and clip, and click Replay for one-shots. Low LOD reloads the selected model and starts Idle. Use the selector to return to Idle after a one-shot. The variants are separate GLBs so a caller can choose a budget before loading.

## Runtime API

Attach the following pattern to a Node3D in a consuming scene.

```gdscript
var actor = preload("res://animations/animation_manager.gd").new()

func _ready():
    add_child(actor)
    actor.cue.connect(on_cue)
    if actor.equip("Ren", false):
        actor.play("Combo")

func on_cue(clip: StringName, event: StringName):
    print(clip, " ", event)
```

`equip(character, low=false)` and `play(clip)` return false for unrecognized names. Both names are case sensitive. Equipping replaces the model and invalidates previous references to `actor.rig`, `actor.player` and their descendants. Recreate external attachments after each switch. Use `actor.player.animation_finished` for transitions. The caller owns movement, facing, state transitions and LOD policy. The character looks toward local +Z in the showcase. The Root stays fixed. Clips include local Hips offsets for visual motion.

## Playable roster

| Model | Element | Integrated weapon | Special clip |
| --- | --- | --- | --- |
| Ren | Storm | Stormfang and hip scabbard | RenUltimate |
| Aya | Tide | Twin Tides | AyaUltimate |
| Goro | Ember | Emberfall | GoroUltimate |
| Sora | Wind | Gale Hook | SoraUltimate |
| Yuki | Frost | Frostveil | YukiUltimate |
| Daichi | Stone | Stonebreaker | DaichiUltimate |
| Hana | Bloom | Petal Edge | HanaUltimate |
| Akio | Light | Dawnfire | AkioUltimate |

Kuroha, Suzu, Ibara, Kagami, Nuime, Sakuya, Rengan and Shion use the same base clip set and a name-prefixed Ultimate. Their additional `Transform` opens a character-specific mantle of feathers, bells, branches, crystals, puppet limbs, wings, stone arms or eclipse ornaments respectively. It ends in a held pose. Changing animations resets the mantle. This is a first transformation pass and does not swap to a separate final-form skeleton.

## Animation inventory

| Group | Exact names |
| --- | --- |
| Loops | Idle, Walk, Jog, Sprint, Backstep, StrafeLeft, StrafeRight |
| Traversal | Jump, Land, TurnLeft, TurnRight |
| Weapon | Draw, Sheathe, Light, Heavy, Combo |
| Defense | Block, PerfectParry, DodgeLeft, DodgeRight, RollForward, RollBack, RollLeft, RollRight |
| Reaction | Hit, Stagger, Death, Revive |
| Other | Cast, Victory, plus the special clips above |

Idle includes breathing. Blinks, brow movement, scarf and hair motion are baked into bone tracks. Backstep runs as a backward locomotion loop. Draw and Sheathe rotate the held weapon. Only Ren has scabbard geometry. The pose transition approximates the draw arc. Other clips assume a drawn weapon.

## Skeleton and attachments

All exports use 22 joints with the same names and parenting. Blender uses vertical rest axes and detached joint heads. Preserve the imported rest transforms. The hierarchy below uses R and L for the character's own sides.

```text
Root
  Hips
    Chest
      Head
        Eyes
        Brow
        Hair
      Silk
      Mantle
      Arm.R -> Elbow.R -> Hand.R -> Weapon
      Arm.L -> Elbow.L -> Hand.L
    Leg.R -> Knee.R -> Foot.R
    Leg.L -> Knee.L -> Foot.L
```

Use a BoneAttachment3D under `actor.rig` with `bone_name = "Weapon"` for right-hand effects. Its origin is the grip and it rotates independently of Hand.R. Aya's second blade follows Hand.L. The weapons are part of the skin. Attaching another visible weapon duplicates the mesh. Boss rigs reserve the same right-hand joint. Hair, Silk and Mantle are secondary motion anchors. Eyes scales for blinking. Brow controls expression. There is no facial morph or finger control rig.

## Presentation events

The manager emits `cue(clip, event)` on normalized forward playback crossings. Times are fractions of each clip length.

| Clip | Event | Phase |
| --- | --- | --- |
| Combo | swing | 0.17, 0.50, 0.83 |
| Light, Heavy | swing | 0.50 |
| PerfectParry | flash | 0.50 |
| Cast | release | 0.50 |
| Land | dust | 0.10 |
| Transform | reveal | 0.95 |

These are optional visual cues. Finishing a clip flushes remaining cues. Interrupting playback can skip cues. The GLBs contain pose tracks only.

## Build and check

Run from the repository root with Blender 4.3.2 and a Godot editor binary. Omit Ren after the separator to regenerate all models.

```sh
blender -b --python-exit-code 1 -P blender/forge.py -- Ren
python3 tests/animations/check_glb.py
godot --headless --import
godot --audio-driver Dummy -s tests/animations/validate.gd
godot --audio-driver Dummy -s tests/animations/capture.gd
godot res://characters/showcase.tscn
```

The last three commands require a display. The validation script uses a rendering driver for CPU mesh baking. Expect 32 result lines with positive Walk displacement. The capture script writes PNGs to the printed user data directory. Use an isolated copy for import tests to avoid generating sidecars in other developers' folders.

The tests cover Combo cue crossings, boss mantle scaling, structural validity, normalized weights, UV presence, clip availability, sampled grip placement, reduced vertex count and two Walk poses. They cannot assess foot sliding, garment intersections, artistic likeness or timing. Blender previews use Cycles. Materials use metallic and roughness values with solid colors and overlapping per-piece UVs. Unique painted textures, atlas packing, detailed face sculpting, cloth simulation, production retargeting and full motion review remain open.

## Handoff to the world owner

The original fighter constructor directly imports wanderer.glb and attaches blade.glb at RightCuff. That legacy skeleton and the procedural pose calls in world.gd are incompatible with these GLBs. To adopt the roster, create the manager under the existing movement pivot, pass the chosen name from the first eight ROSTER entries, and drive play only when the presentation state changes. Repeating play every physics tick restarts the clip. Keep the original movement pivot responsible for collision and orientation. Verify facing against the pivot before wiring directional inputs. Leave the legacy blade and pose driver off the new instance.

The final validation uses Godot 4.8 stable (6b1d9928d) with the compatibility renderer and software OpenGL. Device performance remains unverified. The roster is a stylized procedural pass using the silhouettes and palettes from art/09.jpg, art/11.jpg, art/13.jpg, art/14.jpg, art/22.jpg and art/31.jpg. Several faces, clothing patterns, attack timings and transformation mechanics share construction. Review the Blender stills and the Godot contact sheets in characters/previews before production sign-off.
