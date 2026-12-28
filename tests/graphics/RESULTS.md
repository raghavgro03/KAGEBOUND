# Forest study verification

The combined host was a read-only archive of dev/testing at fc60af2b77ed55a1fc926e874bc877778504a4d6. Its existing Journey code supplied player, camera, grass placement, world streaming and equipment. The graphics branch started at edcc7877513c9faddce9d040f38a1b4de8ef8557. All runs used isolated user data. See the [launcher](../../graphics/INTEGRATION.md) to reproduce them.

## Rendered measurements

Godot 4.8 stable 6b1d9928d, 640 × 360 output under Xvfb on Linux. OpenGL 4.5 Compatibility and Vulkan 1.4.305 Forward+ used Mesa 25.0.7 CPU software rendering, llvmpipe LLVM 19.1.7, 256 bits. VSync control was unavailable. No Intel or discrete GPU timing is inferred.

The test freezes gameplay at a single forest pose, leaves graphics processing on, waits six rendered frames per tier and measures 15 frame_post_draw intervals with the monotonic clock. The second number is mean engine-reported total draw calls per frame including additional passes. Readback, traversal, loading, initial shader compilation and character switching are outside this timing. Short samples include driver variability. Low and Medium render 3D at 70% and 85% of the output dimensions.

| Backend | Low ms / calls | Medium ms / calls | High ms / calls |
| --- | ---: | ---: | ---: |
| Compatibility | 24.33 / 212.0 | 84.34 / 392.5 | 104.35 / 468.0 |
| Forward+ | 86.26 / 212.0 | 109.26 / 392.8 | 296.86 / 468.0 |

The Journey pair holds the same camera, pose and High setting. Before uses the host's normal clock sky with the shared surface code. After enables the HDR profile and canopy adapter. The road comparison uses the original camera environment before binding. Its red ring is a controlled sample drawn with the game's effect API. The palette pass switches all eight heroes through host APIs and cycles through the eight regional fog tints independently of normal gameplay. The walk injects W for 24 physics ticks and checks forward travel. These are automated in-engine sequences with visually inspected frames.

## Headless checks

Run after import with a separate XDG_DATA_HOME per suite.

```sh
godot --headless -s tests/graphics/contracts.gd --quit-after 90
bash check-game.sh
godot --headless --quit-after 400 res://journey.tscn -- --journey-test
```

The contract assertions cover all nine region IDs, profile binding and reset, the ground texture switch, wind normalization and storm cap, and grass visibility and removal. The road restart, campaign and road suites passed. Journey's headless integration suite on the combined archive passed all eight encounters. These gameplay suites test unchanged host logic separately from rendering.

## Visual review

[Captured frames](captures/forest) include the High before and after pairs, palettes in roster order, and post-walk frames. The Forward+ focus frame uses 4 m. Compatibility leaves the camera sharp. Both combined runs moved 2.00 m forward. The Compatibility tour streamed all eight boss regions and Hana in isolation, then used E to trigger the existing Kuroha duel and captured a live telegraph. The region sheet is ordered from ID 0 through 8. It checks visibility during transitions, before five-second weather blends have necessarily settled. Warning lines remained visible across the road and purple platform, although the host's one-pixel strokes are thin at 640 × 360.

The available meshes remain stylized. Saturated cloth and pale hair remain distinguishable in the palette frames. The existing camera faces the characters' backs, so these captures cannot establish color accuracy for skin or close-up blade reflections. Ground maps were exercised through the contract test. The screenshots use procedural ground with the host's existing separate road material. Actual hardware frame pacing, export packaging and display calibration remain unverified. HDR import ignores the optional GAMMA and PRIMARIES header fields. This setup has no audio device.

The timing runs preceded the final sky lifetime fix. Reusing the bound Sky resource eliminated two 5,460-byte GL shutdown leak reports in the repeated Compatibility road and tour runs. Forward+ was measured before that cleanup and the final wind uniform cache change. No post-cleanup Forward+ performance claim is made.
