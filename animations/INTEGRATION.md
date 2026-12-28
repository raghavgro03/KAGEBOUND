# Forest sword rig · Godot 4.8

The optional human pipeline lives in `assets/characters/forest/`. The older Shrine assets and their `equip()` API remain available for existing scenes. Use the new API explicitly. The preview and its optional host load no saves, run no combat simulation and apply no damage.

## Current combined-game handoff

Use [forest_manifest.json](forest_manifest.json) for the 38 file hashes, adapter aliases, measured clip lengths, loop flags, travel and normalized presentation events. See [FOREST_VALIDATION.md](FOREST_VALIDATION.md) for the combined duel test. The older preview and probe below describe an earlier host.

For dev/testing at f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6 the integration owner should copy only the manifest's GLBs to their listed destinations. Retain the host's import UIDs, 60 Hz sampling, disabled optimizer and existing actor.gd plus its base. The testing subclass declares forest and FOREST_EVENTS itself. Replacing its base with this branch's full manager would redeclare both. Apply the host's PI yaw once. The authored model faces -Z, with +Y up and distances in metres.

The rig retains 57 joints. Scabbard is a new virtual socket at the sheath mouth, parented to Hips using the bind transform. Its local -Z points down the sheath. This branch resolves it via socket_world. To enable it in the combined build, also copy animations/forest_sockets.gd and have the testing actor's socket_world override return preload("res://animations/forest_sockets.gd").scabbard_world(rig) for a mounted forest actor requesting &"Scabbard". The testing snapshot only exposes the existing bone sockets. Weapon, Support and Tip work without the helper.

Map combat startup completion to normalized 0.5 for each cut. Cut1 crosses towards negative local X, Cut2 reverses towards positive X, and Cut3 descends with a deeper weight shift. Trail windows are given below. Combat owns hit timing. All clips stay in place, including Dodge. Host movement supplies travel. One step covers 0.23 m at the matched walk speed.

## First playable motion review

Run `godot res://characters/forest/duel.tscn`. On the combined game, the scene uses the existing world manager in non-standalone mode and calls `center(0)` and `stream()` to stage the duel on the Forest of Lost Souls road. With no world manager it uses a neutral background. Camera, lights and fog exist only in the preview. The recorded take used the combined world from dev/testing at d9aaaf7be688eed99536b4311e06e64f1b2cfaa2.

- The demo loops a timed guard, two exchanges, counter, overhead strike and recovery. Keys 1–7 jump to any beat.
- T switches to an eight-second orbit. W, A, S and D select in-place footwork in this view. Space returns to Idle.
- Brackets select the lead actor. L swaps its full and reduced assets. The opponent remains the masked Sentry.
- Gallery and video files belong under characters/previews, excluded from runtime import.

## Handoff

```gdscript
var actor = preload("res://animations/animation_manager.gd").new()

func _ready():
    add_child(actor)
    if actor.equip_forest("Ren", false):
        actor.cue.connect(_presentation)
        actor.perform("Cut1", 0.8, 0.09)

func _presentation(clip, event):
    if event == "trail_open":
        print(clip, actor.socket_world("Tip"))
```

The forest actor faces **negative Z**, with Y up, meters and a fixed Root. The host owns translation and yaw. Remove the legacy PI correction for this actor. For a direction vector use `look_at(position + direction)` in global coordinates, or yaw `atan2(-direction.x, -direction.z)`. The existing testing journey assumes positive Z for Shrine, so switching the loader alone would reverse facing. Use actor.rig for the current Skeleton3D and actor.player for the AnimationPlayer. Equipping invalidates both previous references. Missing assets return false. No automatic placeholder is loaded.

`perform(id, seconds=0, blend=0.30)` uses a caller-supplied duration or the authored length. Trigger once per state transition. 0.30 seconds is the tested mid-action recovery blend. The demo uses 0.09 seconds between authored endpoints. Blends use playback time. Never drive damage, counters or invulnerability from these visual phases. The combat system owns authoritative timing. Call `perform` rather than the legacy `play` to use aliases, custom duration or blending.

| Exact clip IDs | Authored seconds | Normalized visual cues |
| --- | --- | --- |
| Idle | 2.4 | loop |
| Walk, Backstep, StrafeLeft, StrafeRight | 1 each | loop |
| Cut1 | 0.8 | trail_open 0.25, trail_close 0.73 |
| Cut2 | 0.8 | trail_open 0.20, trail_close 0.75 |
| Cut3 | 1.1 | trail_open 0.31, trail_close 0.79 |
| Parry | 0.6 | guard_raise 0.21 |
| Dodge | 0.8 | in-place lateral evasion |
| Hit | 0.7 | recoil |
| Recovery | 0.7 | settle 0.88 |

Aliases are Light → Cut1, Combo → Cut2, Heavy → Cut3, PerfectParry → Parry, RollForward → Dodge, Stagger → Hit and Jog/Sprint → Walk. These aliases reuse the target motion. There are no dedicated running or rolling takes in this set. The authoring stride is 0.46 m per cycle. For a steady pace of v m/s pass 0.46/v seconds. For the first half of a cycle the right foot plants, then the left. Foot contact is validated on level ground at the authored speed. Fast traversal, slopes and interrupted locomotion need host foot IK. The presentation signal emits forward cue crossings and flushes the last interval on completion. Clear transient effects on interruption.

## Rig and socket adapter

The optional skeleton has 57 joints. Root parents Hips and Weapon. Hips drives Spine → Chest → Neck → Head → Hair. Chest also drives Silk and Shoulder.R/L → Arm.R/L → Elbow.R/L. Hips drives Leg.R/L → Knee.R/L → Foot.R/L → Toe.R/L. Each Hand has Finger1_1 through Finger5_3 with .R or .L suffix. Fingers 1 through 5 run thumb to little finger. Three phalange bones per digit have skin influences. The closed grip is maintained throughout this set.

Weapon drives both Hand bones, Support and Tip to preserve a two-handed grip through interpolation. Use `socket_world("Weapon")` for the primary grip, `socket_world("Support")` for the second grip and `socket_world("Tip")` for the sharpened point. The blade's direction follows local -Z with a curved edge. Support is 123 mm behind the main grip. Hand origins are wrists. Wrist offsets in the corresponding grip frame are (±0.061, -0.067, 0) m. Avoid relying on the legacy parent chain or numerical indices. The mesh includes the weapon. There is no need to spawn blade.glb.

## Production scope and sources

The optional set is a shared katana exercise. Ren and Sentry are the lead pair. Aya, Goro, Sora, Yuki, Daichi, Hana, Akio, Kuroha, Suzu, Ibara, Kagami, Nuime, Sakuya, Rengan and Shion use the same 12 takes with costume variations. Lost ronin maps to Ronin and Gate warden to Warden. Boss designs here depict their human training form. Keep the existing Shrine path for special weapons, transformations, ultimates and other unavailable actions. The generator uses a licensed mesh, tailored panel surfaces, lacing, hand-shaped blade profiles and a tiled material atlas. Body islands use the supplied UVs. Panel UVs follow the cut pattern and overlap by material. Shared normal, roughness and metallic maps and costume albedos are available at 1024 and 512 px. Roughness and metalness are packed into G and B of ORM on export. Normal and ORM are linear. Import settings retain the embedded textures and 60 Hz baked motion. Keep the tracked .glb.import sidecars. Default optimization changes foot and wrist samples.

Read `blender/human/PROVENANCE.md` for the CC0 topology source, rights, motion IDs and mocap replacement procedure. The source builder requires Blender 4.3.2. Map regeneration uses Python with NumPy and Pillow. Run from the project root. Use a disposable checkout and fresh XDG_DATA_HOME for engine tests.

```sh
python3 blender/human/maps.py Ren Sentry
blender -b --python-exit-code 1 -P blender/human/forest.py -- Ren Sentry
python3 blender/human/import_settings.py
python3 tests/animations/forest/asset_check.py
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --import
godot --headless -s tests/animations/forest/measure.gd
godot --audio-driver Dummy -s tests/animations/forest/capture.gd
godot --audio-driver Dummy --fixed-fps 24 --write-movie /tmp/duel.avi -s tests/animations/forest/movie.gd
```

The last two commands require a display. For a roster of stills run the same capture command with gallery.gd. In an isolated export of the combined game, run `godot --fixed-fps 60 --audio-driver Dummy -s tests/animations/forest/journey_probe.gd`. It enters the first encounter via the existing host, equips the new Ren for that test instance and maps a real light attack request to Cut1 using the host duration. Its screenshot is user://forest-probe.png. This probe depends on the dev/testing journey interface and leaves the normal host unchanged.

Measure samples every clip at 30 and 60 FPS, evaluates a 48% interruption into Idle, measures planted ankle travel after host translation, evaluates the two wrist references, checks distal finger joint radius and validates Cut1 duration and cue order. These tests measure joint positions. They cannot prove skin-to-hilt contact, collision-free cloth, silhouette quality, visual realism or realtime throughput. The movie is a fixed-step engine recording.

---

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
