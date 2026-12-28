# Forest duel verification

Baseline dev/animations ab8f686e45380a5cfaca3732abf16d8c772d46d4. Its 38 forest GLBs matched the cast in the dev/testing snapshot pinned in forest_manifest.json. Rebuilt with Blender 4.3.2, uncompressed glTF (optional Draco library absent). Blender reported a shared sampler warning for packed channels. See [source and rights](../blender/human/PROVENANCE.md). All 12 motions use hand-authored keys and analytic IK.

## Reproduction

Use disposable project copies with a fresh XDG_DATA_HOME. Keep the tracked import sidecars. The default optimized 30 Hz import introduced millimetre-scale foot drift in an initial test.

```sh
python tests/animations/check_glb.py
python tests/animations/forest/asset_check.py
OPENBLAS_NUM_THREADS=1 python tests/animations/forest/audit.py
python tests/animations/forest/manifest.py
godot --headless --import
godot --headless -s tests/animations/forest/measure.gd
godot --audio-driver Dummy -s tests/animations/validate.gd
```

Imports and motion tests can also be batched by character name after -- for measure.gd. The final measure run used all characters. The last command needs a display for the 32 legacy skins. Check exit codes and scan logs for engine errors.

In a disposable archive of the pinned testing snapshot, replace integration/cast GLBs only and copy tests/animations/forest/benchmark.gd into the same relative path. Preserve the testing adapter. Run the following with Godot 4.8 stable 6b1d9928d.

```sh
godot --headless --import
bash tests/integration/verify.sh
godot --audio-driver Dummy --disable-vsync --max-fps 0 --resolution 1920x1080 -s tests/animations/forest/benchmark.gd
```

## Results

- 32 legacy skins passed structural and display-backed Walk deformation tests. All 38 forest GLBs passed structural and tangent checks. Largest high/low convex support difference across 216 bind-space samples was 12.305 mm. Each export uses one primitive. This does not measure interior contours or visible seams under every light.
- 19 identities × 2 LODs × 2 rates (30 and 60 Hz) passed. Maximum weight sum error 0.00001529, bone scale error 0.00000084. Matched-speed planted ankle residual, wrist offset error, scabbard drift and loop endpoint error each stayed below 0.001 mm. Maximum sampled grip step during interruption to Idle was 66.17 mm at 30 Hz and 36.14 mm at 60 Hz. These are frame displacements during motion.
- Three midpoints crossed center in the required directions. Zero sampled blade intersections with rigid triangles after trimming Ronin's hat depth. Tests include torso, head and ground proxies. Blended surfaces, individual finger contact, fabric overlap and arbitrary transitions still need visual review.
- Headless testing suite passed camera, title/reload, rigged parry, journey, 51 combat replays with 114 confirmations, layout and 76 motion cases. Final Godot logs showed no engine errors. Fixed-step tests measure logic only.

## Display benchmark

AMD EPYC 9V74 host, Xvfb, Mesa 25.0.7 llvmpipe LLVM 19.1.7, Compatibility OpenGL 4.5, high preset, 1920×1080 at 1.0 scale. VSync control unsupported. Staged Ren Cut1 versus Kuroha Parry in the first encounter with host physics paused. Each run used the same moving camera, ten warmup frames and 30 wall-clock samples ending at frame_post_draw. This measures render-loop time on software, excluding live movement and gameplay simulation.

| Build | Mean FPS | Median ms | p95 ms | Median submitted primitives |
|---|---:|---:|---:|---:|
| Baseline | 2.52 | 373.747 | 607.606 | 547144 |
| First pair | 2.67 | 359.813 | 490.738 | 553000 |
| Pair after hand and tangent corrections | 2.07 | 469.554 | 621.344 | 553000 |
| Final cast | 2.29 | 407.747 | 649.570 | 553000 |

Each run reported 121 median draw calls and 72,665,411 bytes of scene texture memory. All frames missed 16.67 ms. Final median was 34 ms slower than baseline. Single short runs varied substantially. Hardware GPU throughput remains unmeasured.

Inspected the three centered attack poses in Godot including [Cut3](../characters/previews/Forest-Cut3.png). The staged distance places the tip near Kuroha's forearm. Center timing does not guarantee weapon-to-weapon collision. The look remains stylized. Full-speed play, every costume, facial acting and cinematic quality have no visual sign-off.
