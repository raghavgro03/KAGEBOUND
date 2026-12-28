# KAGEBOUND graphics for Godot 4.8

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

## Reference run

Godot 4.8 stable 6b1d9928d, Xvfb at 800×450 output, OpenGL Compatibility, Mesa 25.0.7 llvmpipe CPU rendering. VSync control was unavailable. One short run measured 21.70 FPS on Low, 13.09 on Medium, 9.85 on High and 8.18 on Ultra. These figures describe only the standalone scene on this software renderer. Intel HD 5500 and discrete GPU performance remain unmeasured.

See [captures](../tests/graphics/captures) for dawn0 through dawn3 in ascending quality order, the midday sky and the storm effects test. The graphics checks and the separate restart, campaign and road suites passed. The game suites exercise the unchanged game without manager wiring.
