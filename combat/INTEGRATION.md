# KAGEBOUND combat integration

## Run independently

From the repository root with Godot on PATH, run

```sh
godot --path . tests/combat/arena.tscn
godot --headless --path . -s tests/combat/run.gd
./check-game.sh
```

The arena opens against Kuroha in Forest of Lost Souls. B cycles through the bosses and scouts.
1–8 selects a hero in campaign order and restarts. Enter retries. Escape exits.
Move with WASD. L toggles lock, Tab cycles by distance, mouse rotates the free
camera and adjusts pitch. Left/right click attacks light/heavy. Hold F to
guard, press C after a perfect parry, Space to dodge, Q for skill and R for
ultimate. Gold marks a target and sweeps through red danger zones. Cyan
shows the active sword footprint. Models and ground are test primitives.

## Encounter ownership

Create one manager per encounter under a pausable node. Register actors after
their Node3Ds enter the tree. Positions use world metres at the feet, Y up,
local -Z forward. Keep the character controller responsible for walking,
gravity and camera. The manager handles facing during lock, AI movement,
dodge and displacement. CharacterBody3D uses move_and_collide. Plain Node3D
moves directly, so supply terrain constraints for production.

```gdscript
const Combat = preload("res://combat/combat_manager.gd")
var combat
var player
var guardian

func begin_encounter(hero_node, hero_id, boss_node, boss_id, region):
	combat = Combat.new()
	add_child(combat)
	combat.boss_phase_changed.connect(func(a, phase, form): print(a.id, phase, form))
	player = combat.attach(hero_node, hero_id)
	guardian = combat.enemy(boss_node, boss_id, [], 1.0, 240 + 20 * region)
	combat.switch_target(player)
```

Use ROSTER[chosen] and names_list[stage] from world.gd. For campaign gates,
register both sentries via enemy and set guardian.exposed = false before
the first physics tick. Set it true after both sentries die. Use deferred
handlers for actor removal, scene transitions and manager replacement.
Disable legacy strike, cast, AI, boss hazards, roll and HP updates for managed
actors to avoid double processing. Pause the manager during menus and
cinematics. Mirror player.hp, stamina and charge to the HUD. This module
uses stamina for skills. The existing spirit economy needs a mapping if
retained. The world owner should forward victory to existing frontier,
quest, region and checkpoint logic and player death to existing retry logic.
The manager never writes user data. No automatic world hookup is installed.

## Public manager API

- attach(body, id, hostile=false, health=100.0) returns a Fighter handle.
  Unknown hero IDs return null. A hostile attached directly is passive.
  Register each body once, with positive health.
- enemy(body, id, route=[], difficulty=1.0, health=0.0) attaches an AI.
  Unknown IDs use scout tactics. Default HP is 60 or 320 for a boss.
  Route is an array of global Vector3 patrol points. Difficulty clamps to
  0.5–2 and scales damage, movement speed, warning time and recovery delay.
  Patrol uses direct steering. Supply navigable points on level ground.
- detach(actor) removes registration and clears locks without killing the body.
- act(actor, action, direction=Vector3.ZERO) returns whether input was accepted.
  Actions are light, heavy, block, release, counter, dodge, skill and ultimate.
  Pass a world-space dodge direction or omit for a backstep. Send release
  on guard key up. Buffer the next sword attack after startup through recovery.
  Three links maximum. Read actor.chain when animation_requested fires.
- switch_target(actor, step=1) returns the selected handle or null. Use 0
  to clear, -1 for previous. Locks drop past 18 m or on lost visibility.
- advance(dt) steps seconds automatically in physics. For deterministic
  simulation disable physics processing on the manager and call manually.
- visible_to(a,b) checks line of sight. Set obstacle_mask to a physics layer
  mask containing only static cover. Zero assumes clear sight.
- overlaps(a,b) tests current geometry only. resolve(a,b) applies an already
  validated impact. Leave timing, visibility and duplicate filtering to advance.
- stagger(actor,seconds) interrupts an action. cue(actor,event) emits both
  effect signals. Fighter, Tactics and Elements helpers are internal.

Read hp, maximum, stamina, charge, posture, guard, stun, roll, ward, counter,
cooldown, move, age, startup, duration, phase, target and brain.state for UI.
Set radius and height per hurt cylinder (defaults 0.38 and 1.9 m).
The sword uses a horizontal capsule of radius 0.32 m at heights 0.5–1.5 m,
length 2.1 m or 2.6 m heavy. Enemy attacks sample stationary discs or rings.
Each swing hits each victim at most once. These are gameplay volumes,
independent of bone motion. Use normal physics ticks for moving targets.

## Signals and animation timing

All actor arguments are Fighter handles. Access the scene node through body.
Connect before registering bosses to receive their opening form.

| Signal | Consumer |
| --- | --- |
| animation_requested(actor, action) | Play light, heavy, counter, block, dodge, skill, ultimate, stagger, transform, death or a named AI attack from ai/tactics.gd |
| damage(source, victim, amount) | Applied HP loss after phase limits |
| visual_effect(actor, effect) | Impact, action, element, form, weakness, block, parry or guard_break cue |
| sound_effect(actor, effect) | Same event keys as visual_effect |
| boss_phase_changed(actor, phase, form) | One-based form and display name |
| telegraph(actor, zones, seconds) | Snapshot of global center, inner and outer radii per zone until impact. Clear on interruption or death |
| target_changed(actor, target) | Update camera and marker, null clears |
| died(actor) | Death pose or defeat UI |
| victory(hero) | Last registered hostile killed, once per encounter |

No animation callbacks are required. Start clips at animation_requested,
align contact to startup and return to locomotion when move clears and
guard, roll and stun end. A clip must never apply damage itself. For trails
use the 100 ms active interval after startup. Light, heavy, counter, skill
and ultimate start at 120, 360, 60, 200 and 450 ms respectively. Recovery
ends 260 ms after startup (460 for heavy and ultimate). Guard parries the
first 160 ms from the front, then absorbs damage until stamina or posture
breaks. Counter lasts 800 ms after parry. Dodge lasts 360 ms with 260 ms
of invulnerability. Charge gains 15 per sword hit, ultimate costs 100.
Skills cost 40 stamina and have a three-second cooldown.

## Kits and transformations

Storm adds posture damage, Tide heals, Ember deals high burst damage,
Wind displaces and refunds stamina, Frost interrupts and freezes, Stone
wards, Bloom restores HP and clears posture, Light grants charge. Ultimates
expand range from 5 to 9 m, double base damage, heal 14 and enhance secondary
effects. Matching weaknesses multiply elemental damage by 1.5.

Sheets 13 and 31 guide the seven half-health transformations. Sheet 05
guides Shion at two-thirds and one-third HP. Each transition caps overkill,
clears the old attack, briefly wards the boss and starts a faster rotation.
Visual changes belong to the animation and graphics consumers.

| Boss | Weakness | New threat |
| --- | --- | --- |
| Kuroha | Storm | Black Wings spreads a broad feather line |
| Suzu | Stone | Great Bell adds a central strike inside a resonance ring |
| Ibara | Ember | Flowering Tree grows a five-root grove |
| Kagami | Wind | Crystal Halo surrounds a target with six facets |
| Nuime | Frost | Spider Loom traps the target inside eight thread anchors |
| Sakuya | Bloom | Moon Moth spreads eye spots across the escape path |
| Rengan | Tide | Gravity Well pulls toward a collapsing impact |
| Shion | Light | Eclipse Lord casts orbs and crescents, Nightfall adds moons and orbit, Totality opens with a pulling singularity and adds corona |

## Optional impact presentation

The integration reference is dev/testing at fc60af2b77ed55a1fc926e874bc877778504a4d6.
The combat branch does not install anything into the campaign. Use one pausable
feedback node per manager. Register after equip, before accepting inputs. Supply
a dedicated identity Node3D pivot under each gameplay body. Only visual nodes
belong under this pivot. Keep the +Z-facing animation manager rotated by PI
under it. No collision shapes, camera, movement or gameplay scripts belong
there. Re-register after replacing a model.

```gdscript
var fx = preload("res://combat/feedback.gd").new()
fight.add_child(fx)
fx.bind(fight, gfx) # omit gfx for local effects
fx.register(hero, hero_visual_pivot, champion)
fx.register(enemy, enemy_visual_pivot, guardian)
fx.camera_impact.connect(func(strength, _event):
    if strength > 0: shoulder.impact(strength))
```

- Replace journey.gd's damage shake and parry shake with the one connection
  above. Keep HUD and audio listeners. Remove the duplicate PerfectParry call.
  If supplying gfx, remove the cast burst if only contact bursts are wanted.
  Its optional burst(world_position, element_index) receives roster order
  0–7 once per elemental target. Local tinted motes work without graphics.
- Replace the timed attack cases in animate with this adapter. Leave dodge,
  block, stagger, transform, death, locomotion and victory to the host. Do
  not play a loop over a timed clip. The adapter owns local player.speed_scale
  while sampling attacks and holds. Call fx.unregister(actor) before equip,
  detach or moving visuals to another scene. Freeing fx restores its pivots
  and player speeds. Bind only once. The fourth register argument is an
  optional local +Y test sword pivot for models without a Weapon bone.
- Manager contact_confirmed(event) fires synchronously in resolve after a
  confirmed result, before damage or the parry/block effect. Treat event as
  read-only. attacker and target are Fighter handles. action, age, startup
  and duration snapshot the original attack in seconds. position is an
  estimated world contact on the hurt cylinder or guard, in metres.
  blade_direction is the normalized gameplay -Z attack axis, not a triangle
  intersection. direction is attacker-to-target. intensity is normalized.
  outcome is hit, guard_break, block or parry. amount is applied HP loss,
  zero for a successful defense. A guard break emits once. No contact for
  misses, invulnerability or repeated overlap in the same swing. Multi-target
  attacks emit once per confirmed victim. Never call resolve from a callback.
- Feedback camera_impact(strength, event) forwards each confirmation once.
  Set reduced_motion to true for zero strength and no recoil, hit-stop,
  particles or trails. Camera ownership remains with integration.
- Feedback clip_phase(actor, action, phase, progress) marks windup, contact
  and recovery when sampled. Light and Heavy use individual clips per link,
  counter uses Light to avoid Combo's three markers, skill uses Cast,
  ultimate uses the named Ultimate, enemy attacks use Heavy as a proxy.
  The first half ends at startup, the second spans the active 100 ms and
  recovery. The 50% marker for ultimates is an assumption. PerfectParry
  starts at the flash marker. Stagger or cancellation can truncate phases.
  Use contacts as the sole authority. Animation cues have no gameplay role.
- stop_min and stop_max default to 35 and 65 ms. Holds overlap by maximum,
  never stack. Visual sampling catches up to attack age after a hold.
  Display frames quantize the envelope. A slow render can skip intermediate
  poses. Input, AI, cooldowns, saves, UI, physics and global time stay live.
  Trails follow the Weapon bone's local +Y estimate or a fallback arc.
  The adapter uses no global random numbers.

### Reproduction and assets

Use isolated user data in a shell at the project root.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless -s tests/combat/run.gd
godot --headless -s tests/combat/replay.gd
godot --headless --fixed-fps 60 -s tests/combat/forest.gd
./check-game.sh
```

The 17 traces store hashes of serialized 60 Hz state and original events
from 113bbf7, plus confirmation counts inferred from damage, block and parry.
Binary hashes are checked on Godot 4.7.2. Other versions compare off, on and
reduced modes in the same process. Forest repeats the approach, parry,
pause, return cut and teardown with fresh scene instances. Run without
--headless on a graphical display to save deflect.png and return-cut.png
in isolated user data. The interactive arena uses M for reduced motion,
H for sword geometry and B to rotate encounters on the same stage.

For the exact optional two-rig fixture, use the isolated directory above
and the already fetched reference commit. No integration assets are tracked
here. The fixture uses the pinned manager's play API and raw GLB loader,
bypassing its imported-scene equip path.

```sh
ref="$XDG_DATA_HOME/godot/app_userdata/Kagebound/ref"
mkdir -p "$ref"
for file in animations/animation_manager.gd assets/characters/Ren_low.glb assets/characters/Kuroha_low.glb; do
  git show "fc60af2b77ed55a1fc926e874bc877778504a4d6:$file" > "$ref/${file##*/}"
done
godot --headless --fixed-fps 60 -s tests/combat/forest.gd -- --reference
godot tests/combat/arena.tscn -- --reference
```

Ribbons, recoil and particles are original procedural KAGEBOUND code,
with no external asset dependencies or new third-party redistribution
conditions. The arena reuses existing project wanderer.glb, blade.glb
and stage-zero landscape. Optional models and clips remain with the
animation team. No external redistribution license is granted or assumed
for these private repository assets. No reference game content is included.
