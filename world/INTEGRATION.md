# KAGEBOUND exploration

Use Godot 4.8 from the repository root. The production launch path is unchanged.

```sh
godot --path . res://world/explore.tscn
GODOT=godot tests/world/verify.sh
```

Walk with WASD and aim with the mouse. Shift sprints. Escape releases the pointer and clicking captures it. E interacts with the nearest labeled point within 3.25 m. Use 1 or 2 when prompted. J opens the journal and inventory, C brews a tonic, H drinks it and I toggles Stormfang. M opens the illustrated map. Number keys 1–9 travel to bound shrines while the map is open. R returns to the last checkpoint. F5 writes a new snapshot and F9 loads the latest compatible one.

## First trip

From Hana, visit Genzo west of the starting road and Tomoe near the red gate. Follow the west road to Bell Temple and turn north across its bridge to reach Lost Souls. At the forest crossroads, go east to gather herbs. Follow the stones south into the crystal cave for Tomoe's iron. Return to the crossroads and head north. Bind the shrine at the right gatepost and cross the bridge. Press E at Kuroha inside the sanctum. The standalone scene uses this interaction to simulate a cleared encounter. Return to Hana via M then 9. Genzo offers either coins or tonics. The remaining seals follow the numbered map order.

## Layout and ownership

Sheet 28 supplies the illustrated map. The grid compresses distance and keeps north along negative Z. Each cell is 80 m square. Coordinates are local to the manager. Hana is at the origin. Region IDs use the original zero-based boss order and Hana is 8.

| West | Center | East |
| --- | --- | --- |
| Lost Souls | Eclipse Citadel | Palace of Mirrors |
| Bell Temple and Riverbend | Hana | Puppet Village and Pinewatch |
| Bamboo Valley | Floating Ruins | Eternal Dreams |

Sheets 00, 07, 16 and 27 guide the village, cave and biome palette. Sheets 08, 23 and 26 inform residents, quest names and navigation. See [the Blender kit](../assets/world/ARTWORK.md) for regeneration and rights. Package cedar.glb, pavilion.glb and the map JPEG as raw files accessible to FileAccess. Test exports separately.

## Host integration

Attach `res://world/world_manager.gd` to a Node3D. Leave standalone false for host-owned movement, lighting, camera, input and UI. Set terrain_material before entering the tree to override the ground and foothills. Connect region_loaded and region_unloading before adding the manager so the initial Hana event is observed.

```gdscript
var world = preload("res://world/world_manager.gd").new()

func _ready():
    world.region_loaded.connect(on_region_loaded)
    add_child(world)

func _physics_process(_delta):
    world.stream(world.to_local(hero.global_position))

func on_region_loaded(id, tile):
    for point in tile.points:
        print(id, point.get_meta("kind"), point.global_position)
```

- Use current(local_position) and center(id) for lookup. A tile loads within 72 m of its center on both axes and unloads beyond 82 m on either axis. The manager constructs the fixed nine-tile cache during scene setup. Navigation bakes asynchronously on first activation. Wait for the navigation map to synchronize before querying paths. Road links connect adjacent tiles.
- Each Marker3D carries kind, title and region metadata and belongs to the corresponding kage_ group. NPCs have role and home metadata. Attach models as children so they inherit schedule movement. The NPC markers retain their labels and have no placeholder body meshes. Release host actors and disconnect per-visit signals on region_unloading. Tile and marker identities persist.
- Spawn enemies at enemy and boss points. Hana's boss point is for training. On confirmed victory call `world.journey.act("boss", id)` once. The host should gate this call on combat completion. Use `world.journey.act(role, id, option)` for services and dialogue and pass the marker kind for chests, herbs or shrines. The return value is display text. Read journey.data for UI, equipped state, unlocked shrines and quest progress. Integrate equipment effects and HP with the combat owner. Standalone poison and checkpoint movement live in the sample controller.
- A day lasts six real minutes. Residents offset from home at noon and at night. Their movement uses simple local waypoints.

## Active and parked tiles

Use `world.loaded` and the existing region signals to discover active tiles.
All nine static tile trees remain parented until manager teardown. Parked
tiles are invisible, disabled for processing and navigation, have their
static bodies removed from physics through inherited process mode, and
withdraw their kage_ marker groups. Do not enumerate manager children as
a list of active regions. Keep host-owned children on inherited process
mode and release them in the unloading callback as before.

On reentry, NPCs start at their recorded homes and chest/herb visibility
comes from journey.data.taken. The cache itself is never serialized. Static
geometry stays unchanged, so the same navigation mesh is valid on later
visits. Use the existing navigation-map synchronization checks before path
queries. Changing the diagnostic cedar_cell metadata forces a rebuild on
the next activation. Keep it fixed in gameplay. Changing quality through
cedar_detail and apply_detail does not require rebuilding the cache.

The tradeoff is an up-front build and higher resident memory. See
[the streaming measurements](../tests/world/PROFILING.md#resident-tile-streaming)
for separate startup, travel and rendered frame measurements.

## Persistence and checks

Version 2 snapshots use unique user://kage_world_*.json names. They store quest and item state, currency, health, equipment, clock and shrine IDs. Resume places the walker at the bound checkpoint. Version 1 accepts a stage and supplies defaults. If no snapshots exist F9 can import the original eclipse_progress.txt stage read-only. Future versions are rejected. Snapshot retention is manual.

The test runner isolates XDG_DATA_HOME. It checks the seal sequence, two errands, item use, round-trip and legacy saves, NPC movement, walking across a seam, navigation links, shrine travel, streaming, floor contact and paths to all sanctums, the cave and two vaults. The baseline check-game.sh covers the separate production prototype.

This is a compact exploration prototype. The elevated ruins are scenery above a walkable ground route. Houses are exterior shells. Biomes reuse road and sanctum layouts. The illustrated map uses approximate region pins. Headless checks do not measure rendering performance, validate packaged exports or replace a visual playthrough.

## Scenery handoff

See [the baseline](BASELINE.md) for surveyed coordinates. Grid dressing is
automatic. To opt into the graphics team's terrain, water and foliage wind
materials, set `world.surfaces = gfx.surfaces` before adding the manager.
The dictionary accepts terrain, water, foliage (ground cover) and canopy
(tree crowns, firs and wisteria) independently. A material keyed by the
exact near piece name, e.g. Roof or Bark, overrides both resolutions. Keep
vertex colors enabled to retain grain tint and seasonal colors.
An explicit terrain_material wins. Standalone uses StandardMaterial3D,
vertex colors and local grain. It has static leaves and water. No graphics
manager or shader files are required.

For the campaign, the integration owner can insert this immediately after
the existing batch(root) inside the build loop for each stage.

```gdscript
var dressing = preload("res://world/campaign_art.gd").dress(root, region)
```

Optionally pass gfx.surfaces as a third argument for foliage wind. Call on the
stage's local landscape root before adding unrelated host batches. The adapter
uses the production material palette to retain the paving, floor, petals and
eclipse. It hides the other original scenery batches while mounted. Free the
returned node to restore their visibility. Repeated calls return the same
node. Dressing creates no actor, collision, navigation, lighting, camera,
input, save or quest state. Production world.gd has not been wired here.
The interface was checked against dev/testing d9aaaf7b as a read-only reference.
The runnable adapter tests use this branch's world.tscn.

## Cedar adapter mapping for the integration owner

Read-only reference dev/testing at f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6.
The host still owns integration/cedar/dress.gd, presentation.gd and journey.gd.

| Source on dev/world | Host target | Host action |
| --- | --- | --- |
| assets/world/cedar.glb | integration/cedar/cedar.glb | Ship as raw GLB alongside the new batcher. BarkFar is new. |
| world/scenery.gd | integration/cedar/scenery.gd | Retarget the GLB path to res://integration/cedar/cedar.glb. |
| world/campaign_art.gd | integration/cedar/campaign_art.gd | Existing logic matches. Retain host preload of res://integration/cedar/scenery.gd. |
| world/region.gd | Host dress.tile | Reference only. Use the host's conversion on original grid geometry or native dressing here, never both. |

Continue invoking dress.road(game, region, id) on the eight batched stages
before recoloring shared paving materials. In exploration, pass gfx.surfaces
to dress.tile. The same plant, home, put, regional and flush entry points
are retained. No save or coordinate conversion is required.

SceneTree metadata cedar_detail and group cedar_quality.apply_detail(level)
match the testing account. Levels 0–3 switch at 11, 15, 19 and 25 m and
end at 48, 60, 78 and 90 m. Ridge persists to 90 m. Level 0 always uses
far buildings. Scatter ends at the split. Default level 2 uses 12 m cells
for paired pieces and 26 m for other props. cedar_cell metadata overrides
the paired cell size before creation for profiling. Material overrides are
resolved when batches are emitted.

## Runtime budget and visual checks

The 2,784,472-byte kit has 27 modules and 33,345 source triangles. See the
[1080p measurements and commands](../tests/world/PROFILING.md). The
graphics runs used Mesa llvmpipe. The 16.67 ms budget remains unverified
on hardware. The paired screenshots named cedar-v are comparisons against
492eea5. The other views below document the earlier rollout.

- [Paired views](../tests/world/views) show original on the left, updated on
  the right. File names are region ID and view index. View 0 looks north from
  local (0,1.7,8), Forest view 1 looks toward the falls. campaign.jpg uses
  the same opening camera before and after attaching the adapter. forest.jpg
  shows four frames from a scripted walk, including the HUD.

Use an empty data directory and a graphical display for captures.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --audio-driver Dummy --resolution 800x450 -s tests/world/survey.gd -- --capture
godot --audio-driver Dummy --resolution 800x450 -s tests/world/campaign.gd -- --views
godot --audio-driver Dummy --resolution 800x450 --fixed-fps 10 -s tests/world/forest.gd -- --views
```

The JPEGs go to the isolated Godot user data directory. The survey checks
the original marker and collision fixture. verify.sh also walks from Z 8
to the encounter with simulated W input, binds the shrine, verifies stage
progress and checks all eight campaign roots for unchanged transforms and
120 paving instances each. Run check-game.sh separately for the root game.
