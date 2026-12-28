# Shrine character pipeline

Use Blender 4.3.2 and standard Godot 4.8 stable. From the repository root run

```sh
godot --headless --import
godot characters/showcase.tscn
```

Drag to orbit and scroll to zoom. The selectors change actor and action.
Replay restarts the clip. Low LOD swaps the entire instance and returns to Idle.
The world still loads the original wanderer. The showcase has no gameplay dependencies.

## Embedding

```gdscript
var actor = preload("res://animations/animation_manager.gd").new()
add_child(actor)
actor.cue.connect(func(clip, event): print(clip, " ", event))
if actor.equip("Aya", false):
    actor.play("AyaUltimate")
```

Use exact case from ROSTER. The second argument requests the lower resolution
mesh. The caller chooses the LOD and handles transition back to Idle.
Reacquire actor.rig and actor.player after equip. Models face local +Z in Godot.
No root displacement is applied to the manager. Turns, dodges and rolls are
local poses. The controller owns heading and travel.

## Skeleton and sockets

Both GLBs use the same per-character hierarchy and bind pose. The Shrine
armature has a Root with Hips below it. Each side uses Leg → Knee → Foot.
Chest drives Head, Silk, Mantle and paired Arm → Elbow → Hand chains.
Head drives Eyes, Brow and Hair. Side suffixes are .L and .R.
Use BoneAttachment3D on Weapon under Hand.R for trails and effects.
Aya's second blade follows Hand.L. Weapons are skinned into the mesh.
Draw and Sheathe move the wrist and blade without switching sockets.
Silk and Hair use keyed motion. Mantle expands the boss ornaments in Transform.
The rig has no finger controls or facial shape keys.

## Actions and cues

| Use | Exact clip names |
| --- | --- |
| Loops | Idle, Walk, Jog, Sprint, StrafeLeft, StrafeRight, Backstep |
| Traversal | Jump, Land, TurnLeft, TurnRight, DodgeLeft, DodgeRight, RollForward, RollBack |
| Weapon | Draw, Sheathe, Light, Heavy, Combo, Block, PerfectParry |
| Reactions | Hit, Stagger, Death, Revive |
| Special | Cast, Victory, character name followed by Ultimate, e.g. RenUltimate |
| Boss only | Transform |

The manager emits cue(clip, event) on crossing a fraction of clip duration.
Light and Heavy emit swing at 50%. Combo emits swing at 17%, 50% and 83%.
PerfectParry emits flash at 50%, Cast emits release at 50%, Land emits
dust at 10% and Transform emits reveal at 95%. These are presentation cues.
Use play() to reset the cursor. Seeking directly can skip or retrigger cues.

## Regeneration and checks

```sh
blender -b -t 3 --python-exit-code 1 -P blender/forge.py -- Ren Aya
godot --headless --import
godot --audio-driver Dummy -s tests/animations/validate.gd
godot --audio-driver Dummy -s tests/animations/capture.gd
bash check-game.sh
```

Pass only the names you want to rebuild. An empty list after -- rebuilds all.
Blender writes both meshes and a Cycles preview. Capture writes Godot PNGs
to characters/previews. Use a display for the last two Godot commands.
The headless dummy renderer cannot bake a skinned mesh. A virtual X display
with Mesa works. Check the log for assertion errors and 32 validation rows.
Keep generated import metadata and caches out of commits.

These stylized prototypes share tailoring and motion curves. UVs are local to
each part and overlap. Materials use solid PBR colors. Texture baking would
require a packed atlas. The mantle expansion is a temporary animation and
does not create a persistent alternate rig.
