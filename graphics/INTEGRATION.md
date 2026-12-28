# KAGEBOUND graphics for Godot 4.8

## Golden-hour forest study

See [measured results and matched gameplay captures](../tests/graphics/RESULTS.md).

The optional profile runs on the existing Godot 4.8 camera and sun. No project settings, inputs, saves or game scenes need edits. Launch from the repository root on a Linux desktop. The script unpacks a snapshot in a new temporary directory and isolates user data, shader caches and imports. It prints the scratch path. Keep captures there or copy them out before removing the scratch directory.

```sh
tests/graphics/study.sh
tests/graphics/study.sh --measure
tests/graphics/study.sh --combined
tests/graphics/study.sh --combined --measure
RENDERER=forward_plus tests/graphics/study.sh --combined --measure
tests/graphics/study.sh --combined --tour
```

Set GODOT to an absolute 4.8 executable if needed. The default playable scene enters the original Forest of Lost Souls road. The combined option uses a locally fetched origin/dev/testing archive with only graphics-owned folders overlaid. Override KAGEBOUND_REFERENCE to pin a commit. The combined player starts in the forest facing north. Walk with W toward the gate and press E by Kuroha. Existing controls and combat remain with the host. Use the isolated launcher for all play including saves and title transitions.

For an already imported isolated project use the following. Replace gl_compatibility with forward_plus for Vulkan. Omit --combined on dev/graphics alone.

```sh
godot --rendering-method gl_compatibility --resolution 640x360 res://tests/graphics/forest.tscn -- --combined --measure
```

### Integration owner

Keep the existing Journey setup including terrain_material before world startup. Reuse its manager. For the legacy scene bind after adding the camera and sun. Call golden_hour after bind and again on actual region changes. Do not select the most recently streamed neighbor. IDs 0–7 follow boss order and 8 is Hana. Region tint is independent of the hero. This profile holds a fixed sun while weather still updates. Omit golden_hour for the normal clock or bind again to return to it.

```gdscript
gfx.bind(camera, sun) # once, if the host has not bound them yet
gfx.set_quality(2) # Low 0, Medium 1, High 2, existing Ultra 3
gfx.golden_hour(0)
gfx.set_wind(Vector2(.86, -.5), .95)
var active = gfx.set_focus(4.0, true)
gfx.set_focus(4.0, false)
```

Focus is off initially. Only Forward+ enables the subtle far blur. The distance in metres starts a 12 m transition. Disable for attacks, menus and warnings. Disabling restores the prior camera attributes. Compatibility returns false and keeps the view sharp. Forward+ High adds SSAO and angular penumbra. Medium and High use filtered shadow maps. Low drops those maps. Journey already attaches soft contact shading. For a flat-ground host lacking it call gfx.ground_contact(actor, .045) once at the actor's feet. Omit on stairs or uneven terrain without ground tracking.

The CC0 [panorama and redistribution record](../assets/graphics/PROVENANCE.md) supplies background and environment reflections. The HDR sky and directional light share azimuth and elevation. The shader compresses vertical angles by mapping the direction through a 3× Y scale before lookup. The source peak maps to about 15.8° above the horizon. A warm directional key, cool ambient fill, height fog, filmic shoulder, mild saturation and contrast and High bloom leave UI and unshaded combat marker materials under host control. Steel uses the existing model's metallic and roughness settings. There are no local reflection probes. The panorama stays fixed across regions, with regional fog colors.

### World and combat

- Use metres, Y up, negative Z forward. set_wind takes a world XZ direction **toward** which motion travels, and dimensionless 0–2 amplitude. A zero vector defaults to east. Pass zero strength for calm. Storms multiply amplitude by up to two, capped at two. Grass, tree crowns, water, falling leaves and rain share this control. Existing particles finish their original trajectories.
- Use gfx.surfaces.terrain for ground and hills. gfx.set_ground(albedo, normal, orm, tile_metres) installs seamless albedo in sRGB, linear OpenGL tangent normals and linear occlusion/roughness/metallic in RGB. Enable mipmaps on all three. Top projection uses world XZ with detail fading from 6 to 30 m and 32 m macro variation. Slopes blend to procedural stone. Pass three nulls to restore procedural detail. Default repeat is 2 m. Keep the shared material for weather.
- Use gfx.tree_material(tint, leaves_texture) once per canopy family. Supply UVs and vertex red weights from 0 at roots to 1 at free tips. White unpainted vertices move as a crown. Keep trunks separate. Use at least .7 m extra culling margin for default sway. The forest test adapts reference canopy meshes only. World owns placement, chunk boundaries and planting. Grass transforms and water setup are described below.
- Combat owns timing. On a confirmed hit or parry call gfx.sparks(world_contact, outward_normal, intensity) once. Intensity defaults to 1 and caps at 2. The returned CPU emitter deletes itself. The test tour demonstrates a temporary damage signal adapter. Prefer actual blade contact coordinates when available. Do not double-connect it with a combat visual_effect handler.


The Godot kit runs independently of the Three.js study in this folder. Run from the repository root after importing assets. The OBJ import builds the rock mesh and its automatic LODs.

```sh
godot --headless --import
godot --rendering-method gl_compatibility res://tests/graphics/demo.tscn
```

F1–F4 switch quality. T advances four hours. R toggles rain. Press 1–8 for the heroes in roster order or B for a transformation. The demo starts on Low. Use a graphical display for captures.

```sh
godot --rendering-method gl_compatibility --resolution 800x450 res://tests/graphics/demo.tscn -- --bench
```

The debug run warms up for 10 frames per tier, times 30 completed frames with a monotonic clock and writes four dawn PNGs, a cloud shot and a storm shot to user data. Watch for printed paths, FPS and PASS. The test exercises all eight bursts together, checks storm transitions and verifies temporary nodes are released. Startup, capture and particle stress are outside the timing window.

## Attach to the game

Only the integration owner needs to wire this in. Keep one manager per active viewport at identity transform. After build has added both camera and directional light, use the existing cam and sun.

```gdscript
const Graphics = preload("res://graphics/graphics_manager.gd")
var gfx := Graphics.new()

func install_graphics():
    add_child(gfx)
    gfx.bind(cam, sun)
    gfx.set_quality(Graphics.Quality.LOW)
    gfx.hour = 7.0
    gfx.day_seconds = 900.0
    gfx.set_weather(0.35)
```

Binding replaces the camera environment and controls the existing light, viewport scaling and mesh LOD threshold. It leaves project settings untouched. Keep the manager alive with the camera. Save prior settings before binding if switching back. The manager writes fog color each frame, so the existing enter_region fog assignment will be overwritten. Route regional weather through set_weather or add a region tint input before enabling both systems. Set day_seconds to zero for a fixed hour. Weather interpolates from clear (0) to rain (1) over five seconds at full range. The host chooses when to change it.

| Tier | 3D scale | Sun shadow range | Grass density / cutoff | Cloud octaves |
|---|---:|---:|---:|---:|
| Low | 70% | off | 25% / 16 m | 2 |
| Medium | 85% | 28 m | 50% / 26 m | 3 |
| High | 100% | 55 m | 80% / 42 m | 4 |
| Ultra | 100% | 90 m | 100% / 65 m | 5 |

Start Intel HD 5500 with Compatibility and Low. Profile on hardware before choosing a resolution. High and Ultra enable glow. Mesh LOD requires meshes with generated LODs. Group grass into small spatial patches so the renderer can cull each batch independently.

## Surfaces and effects

Assign gfx.surfaces.terrain to opaque rocks or ground and gfx.surfaces.water to a subdivided horizontal plane with tangents. The water uses wave normals, direct highlights and Fresnel sky tint. It does not sample actual scene reflections or depth. For shrubs and leaves use gfx.surfaces.foliage with UV.y increasing from anchored base to free tip. The matching assets/graphics material files can also be used independently with fixed uniforms.

```gdscript
func plant_chunk(chunk: Node3D, points: Array[Transform3D]):
    chunk.add_child(gfx.grass_patch(points))

func show_effects(origin: Vector3):
    gfx.burst(origin, Graphics.Element.TIDE)
    gfx.transform_boss(origin, Color("bd65ff"))
```

Pass randomized local transforms at ground level for each grass patch. The caller owns the returned node. Effects take world positions and free themselves. The burst accepts an optional third Color argument. Element IDs match the zero-based roster.

| ID | Hero | Element |
|---|---|---|
| 0 | Ren | STORM |
| 1 | Aya | TIDE |
| 2 | Goro | EMBER |
| 3 | Sora | WIND |
| 4 | Yuki | FROST |
| 5 | Daichi | STONE |
| 6 | Hana | BLOOM |
| 7 | Akio | LIGHT |

Cloud depth comes from layered noise and directional shading. Fog uses the standard environment model. Precipitation follows the camera and passes through roofs. The demo uses simplified geometry and procedural textures. Production art, indoor weather masking and device-specific tuning remain integration work.

## Earlier shoreline demo reference run

Godot 4.8 stable 6b1d9928d, Xvfb at 800×450 output, OpenGL Compatibility, Mesa 25.0.7 llvmpipe CPU rendering. VSync control was unavailable. One short run measured 21.70 FPS on Low, 13.09 on Medium, 9.85 on High and 8.18 on Ultra. These figures describe only the standalone scene on this software renderer. Intel HD 5500 and discrete GPU performance remain unmeasured.

See [captures](../tests/graphics/captures) for dawn0 through dawn3 in ascending quality order, the midday sky and the storm effects test. The graphics checks and the separate restart, campaign and road suites passed. The game suites exercise the unchanged game without manager wiring.
