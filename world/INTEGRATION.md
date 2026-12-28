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

Sheets 00, 07, 16 and 27 guide the village, cave and biome palette. Sheets 08, 23 and 26 inform residents, quest names and navigation. The architecture is a modular Blender export. Rebuild it with `blender -b --factory-startup -P assets/world/pavilion.py`. Keep the raw GLB and map JPEG available to FileAccess when packaging. Test exports separately.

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

- Use current(local_position) and center(id) for lookup. A tile loads within 72 m of its center on both axes and unloads beyond 82 m on either axis. Construction runs on the main thread. Navigation bakes asynchronously. Wait for the navigation map to synchronize before querying paths. Road links connect adjacent tiles.
- Each Marker3D carries kind, title and region metadata and belongs to the corresponding kage_ group. NPCs have role and home metadata. Attach models as children so they inherit schedule movement. Remove the placeholder meshes when integrating models. Release host actors when the tile unloads.
- Spawn enemies at enemy and boss points. Hana's boss point is for training. On confirmed victory call `world.journey.act("boss", id)` once. The host should gate this call on combat completion. Use `world.journey.act(role, id, option)` for services and dialogue and pass the marker kind for chests, herbs or shrines. The return value is display text. Read journey.data for UI, equipped state, unlocked shrines and quest progress. Integrate equipment effects and HP with the combat owner. Standalone poison and checkpoint movement live in the sample controller.
- A day lasts six real minutes. Residents offset from home at noon and at night. Their movement uses simple local waypoints.

## Persistence and checks

Version 2 snapshots use unique user://kage_world_*.json names. They store quest and item state, currency, health, equipment, clock and shrine IDs. Resume places the walker at the bound checkpoint. Version 1 accepts a stage and supplies defaults. If no snapshots exist F9 can import the original eclipse_progress.txt stage read-only. Future versions are rejected. Snapshot retention is manual.

The test runner isolates XDG_DATA_HOME. It checks the seal sequence, two errands, item use, round-trip and legacy saves, NPC movement, walking across a seam, navigation links, shrine travel, streaming, floor contact and paths to all sanctums, the cave and two vaults. The baseline check-game.sh covers the separate production prototype.

This is a compact exploration prototype. The elevated ruins are scenery above a walkable ground route. Houses are exterior shells. Biomes reuse road and sanctum layouts. The illustrated map uses approximate region pins. Headless checks do not measure rendering performance, validate packaged exports or replace a visual playthrough.
