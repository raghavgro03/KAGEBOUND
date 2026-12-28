# Active lighting review

## Reproduction

Godot 4.8 stable 6b1d9928d, Linux, Xvfb 1920×1080, Mesa 25.0.7 OpenGL 4.5 Compatibility on llvmpipe LLVM 19.1.7 (256 bits). There is no exposed hardware GPU. VSync switching was unavailable. Every game run used an isolated user data root and disposable git archive. No game save from the workspace was loaded. The combined reference was f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6. The graphics starting point was 59f3f5cdd4d76bb7e6db2bc56187cf7ac380ccc3.

From a Linux desktop with Godot on PATH, reproduce the combined runs with the following commands. The launcher imports a fresh archive and checks logs in addition to exit codes. It prints where the captures and logs are stored. The measurements used the same imported scratch tree for successive runs. For the candidate only, the runner resolves the integration profile path to the graphics bridge in memory. The host render script, game files and cedar callback contract remain unchanged.

```sh
export KAGEBOUND_REFERENCE=f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6
for mode in shots low high; do BASELINE=1 tests/graphics/review.sh "$mode"; done
for mode in shots low high cycle; do tests/graphics/review.sh "$mode"; done
```

Equivalent direct commands in the corresponding imported scratch directories follow. Set XDG_DATA_HOME to an empty directory first. Use tests/integration/render.gd for the baseline and the staged tests/graphics/combined.gd for the candidate. The latter comes from combined.gd.in because its parent only exists on dev/testing.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --import
godot --audio-driver Dummy --resolution 960x540 --rendering-method gl_compatibility -s tests/graphics/combined.gd
godot --audio-driver Dummy --resolution 960x540 --rendering-method gl_compatibility -s tests/graphics/combined.gd -- cycle
for tier in low high; do
  godot --audio-driver Dummy --resolution 1920x1080 --rendering-method gl_compatibility -s tests/graphics/combined.gd -- bench "$tier"
done
```

## Road gate orbit

The host script freezes player physics, warms eight draws, takes a screenshot, then moves yaw through the same 30 positions and times completed frame intervals using Time.get_ticks_usec. Median and p95 are wall-clock milliseconds. Calls are the last frame's engine counter. Output was 1920×1080, Low at the host's 72% 3D scale and High native. No fixed step was used to estimate FPS. All runs missed the 16.67 ms budget. A software renderer cannot establish the result on Intel HD 5500 or a discrete GPU.

| Build | Low median / p95 | High median / p95 | Calls Low / High |
| --- | ---: | ---: | ---: |
| Active reference | 251.31 / 404.98 | 548.83 / 975.74 | 95 / 224 |
| HDR, fill and grading | 235.02 / 443.98 | 692.97 / 1026.92 | 95 / 224 |
| Wind, water and tier budgets | 254.93 / 387.10 | 552.74 / 674.84 | 95 / 219 |
| Scene environment reuse | 204.38 / 311.55 | 519.30 / 766.65 | 95 / 219 |
| Stable sky allocation | 201.02 / 242.04 | 476.04 / 566.67 | 95 / 219 |

Final mean throughput was 4.88 FPS Low and 2.05 FPS High. These short software runs are noisy. The large differences even with the same draw count preclude attributing a speedup to one uniform. High still submits 953,858 primitives on the final view.

## Matched captures

| Route | Reference | Revised |
| --- | --- | --- |
| Road gate | [Before](captures/review/road_before.png) | [After](captures/review/road_after.png) |
| Hana | [Before](captures/review/hana_before.png) | [After](captures/review/hana_after.png) |
| Forest duel | [Before](captures/review/forest_before.png) | [After](captures/review/forest_after.png) |

The same host capture routine at 960 × 540 uses the fixed golden sun, road opening, Hana spawn and 16 scripted duel ticks. These ticks select the pose only. Wind shader TIME and particle phases run freely. The road uses the host's Quality mode. Journey starts on its default Low. I visually inspected all six frames. The road gate and sentry silhouettes read more distinctly through the reduced glare, the hero's blue and gold remain distinct, and the duel marker remains visible. In the complete road PNG, pixels with all three channels at least 254 decreased from 119 to zero. There were zero such pixels in both Hana and both duel frames. Individual saturated channels still occur, including UI. This check uses display-space values. HDR calibration remains unverified.

## Standalone measurements

In disposable imports of the starting and updated graphics branch, with fresh user data, run the following.

```sh
godot --headless -s tests/graphics/contracts.gd --quit-after 90
godot --audio-driver Dummy --resolution 960x540 --rendering-method gl_compatibility res://tests/graphics/demo.tscn -- --bench
godot --audio-driver Dummy --resolution 1920x1080 --rendering-method gl_compatibility res://tests/graphics/demo.tscn -- --costs
```

The original clock-sky benchmark waits 10 frames and samples 30 per tier. The same 960 × 540 shoreline measured 17.10 / 8.40 / 6.22 / 3.65 FPS before and 21.63 / 10.33 / 7.34 / 4.87 after in Low through Ultra order. Weather, all eight bursts and transformation cleanup passed. The separate costs flag on the updated scene switches to the rainy HDR profile. It removes one feature at a time, warms five frames and takes the median of eleven completed frames. Water and terrain keep their geometry with a plain material. Rain visibility tests drawing only. Hiding grass removes its geometry and wind work together. Sky reflections switch off across the scene. Removing shadows or bloom at Low changes nothing by design. The final full sample gives a noise check.

| Omitted | Low ms | Low delta | High ms | High delta | Draws Low / High |
| --- | ---: | ---: | ---: | ---: | ---: |
| None | 83.19 | — | 310.41 | — | 201 / 435 |
| Grass | 76.58 | +6.61 | 353.97 | -43.56 | 198 / 432 |
| Rain | 83.87 | -0.68 | 336.91 | -26.50 | 200 / 434 |
| Shadows | 93.91 | — | 186.82 | +123.59 | 201 / 201 |
| Bloom | 89.96 | — | 211.12 | +99.28 | 201 / 435 |
| Water | 102.61 | -19.41 | 250.29 | +60.11 | 201 / 435 |
| Terrain | 67.65 | +15.55 | 229.94 | +80.47 | 201 / 435 |
| Fog | 80.50 | +2.69 | 242.24 | +68.17 | 201 / 435 |
| Reflections | 78.05 | +5.15 | 230.52 | +79.89 | 201 / 435 |
| None, repeated | 101.16 | — | 252.54 | — | 201 / 435 |

Delta is the initial full median minus the median with that feature removed, in milliseconds. Negative results indicate a slower sample after removal. Low drifted by 17.96 ms and High by 57.87 ms across unchanged full samples. The strongest repeatable signal was High shadow work. Disabling it removed 234 calls and reduced the median by 123.59 ms in the final run and 135.28 ms in the preceding run. Smaller changes and results that reverse sign need longer hardware profiling. This shoreline does not isolate tree wind, individual character effects or Forward+ passes.

## Lifecycle and rendering checks

The cycle driver enters the real Journey forest encounter twice and sends the F2 event through its input handler during rain. It checks every cedar group's detail, the stored detail for later batches, shared environment, one sun, unchanged camera attributes during combat and material release via weak references. A previous trial returned successfully despite four GL texture leaks on exit. Keeping the reflection cubemap at 128 per face for every tier resolved that error in the repeated Compatibility test. The 4.8 importer ignores optional GAMMA and PRIMARIES headers on the CC0 HDR. Xvfb reports unavailable VSync switching.

The headless contract runner requests shader RIDs and checks independent material copies, wind propagation, weather, budgets, grass patch release and rebind. Rendered passes provide the actual shader and visual checks. See [asset provenance](../../assets/graphics/PROVENANCE.md) for the CC0 sky and original procedural materials. The review frames contain existing KAGEBOUND game art.

Both Compatibility cycle visits passed at 960 × 540, including a fresh review.sh cycle launch. Vulkan 1.4.305 Forward+ on software llvmpipe also passed both visits at 480 × 270. Forward+ was used for functional checks only. Camera attributes remained unchanged during the duel and switched to the requested optics after combat at High. Compatibility remained sharp. The forest wrapper exercised all eight palettes and walked 2.00 m. The separate headless restart, campaign and road suites passed. Final logs were scanned for engine, script and shader errors including shutdown. No hardware frame rate, independent tree cost, export or real GPU memory usage was measured.

```sh
godot --audio-driver Dummy --resolution 480x270 --rendering-method forward_plus -s tests/graphics/combined.gd -- cycle
godot --audio-driver Dummy --resolution 640x360 res://tests/graphics/forest.tscn -- --combined --measure
# In the isolated graphics archive with the 4.8 executable on PATH
bash check-game.sh
```
