# Combined build verification

The integration base was `f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6` on dev/testing. [Launch instructions and exact commands](README.md) cover both playable routes. All four reviewed bases are ancestors of their respective fetched tips. Only the named adapters consume these revisions.

| Owner | Reviewed base | Applied source tip |
| --- | --- | --- |
| dev/animations | ab8f686e45380a5cfaca3732abf16d8c772d46d4 | 0caecd1a049a9e5aa5d5bb44d22c706d4973abb9 |
| dev/combat | a670ed53b03e61e40be1ba3247043ca6d6c40b79 | 1dd1e2e0ecc73ab893558ae567a791d21ad42858 |
| dev/graphics | 59f3f5cdd4d76bb7e6db2bc56187cf7ac380ccc3 | ed337cd54d5c02e31c961fd38eca7920bb35f923 |
| dev/world | 492eea55e17dac261345498b76c604e87d976f4e | 23a462b2443a6dd7d98e8753bda9b746a621544f |

## Runtime contracts

- Keep the 60 Hz import settings, actor facing conversion, travel-driven gait and action aliases. The [manifest](cast/forest_manifest.json) maps 38 upstream sources to their checked destinations. Weapon, Support and Tip come from the rig. Scabbard follows the hip bind frame.
- Journey retains one combat resolver. Feedback samples Cut1 through Cut3, releases held players on teardown and sends one confirmed impact to the shoulder camera. The host emits cast effects. Graphics owns parry sparks.
- The profile shares the existing light and environment. It keeps grain on duplicated materials and updates cedar_detail and the cedar_quality group. F2 changes paired mesh ranges. Combat disables optical focus. F7 still changes camera framing.
- CampaignArt dresses the original corridors. Journey retains the region builder and 72/82 m thresholds. The stream adapter caches visited tiles on demand, up to nine, so first visits can still hitch. Index active content through loaded. Parked regions use an inactive navigation map and disable physics and processing. The adapter restores marker groups, NPC homes and collected items on entry. No cache enters saves. Keep the separate navigation map. Simply toggling enabled produced intermittent partial paths after quick reactivation.
- The pad translates locally into existing controls. No project input settings changed.

## Evidence

[Before](../tests/integration/evidence/before.jpg) and [after](../tests/integration/evidence/after.jpg) show Road Trials, Hana and Kuroha above frames 10, 25 and 45 of the duel. These are selected frames from 960 × 540 software captures. The warning rings remain visible, though the two silhouettes overlap at close range. The scripted 30 Hz clip is for visual review only.

## Software measurements

Godot 4.8 stable 6b1d9928d, Compatibility OpenGL, Mesa 25.0.7 llvmpipe on AMD EPYC 9V74, virtual X display, 1920 × 1080 output. The driver warned that changing VSync was unsupported. Both revisions used the same test harness. Orbit timings use 30 completed frames after warmup with paused physics. Live timings cover at least 60 seconds after 12 warmup frames with normal physics and repeated one-second W, D, S, A input through the title routes. Movement distances vary with simulation throughput and event delivery. These are short loops around spawn. The runs include scheduler noise and some concurrent headless work. Small differences are inconclusive.

| Run | Scale | Frames | FPS | 1% low FPS | p50 ms | p95 ms | p99 ms | Max ms | >33.33 ms | Static peak MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| low base | 0.72 | 30 | 5.67 | 4.20 | 167.9 | 237.3 | 238.2 | 238.2 | 30 | 99.0 |
| low final | 0.72 | 30 | 7.32 | 4.67 | 131.7 | 203.4 | 214.1 | 214.1 | 30 | 99.9 |
| high base | 1.00 | 30 | 2.12 | 1.65 | 462.5 | 573.5 | 607.2 | 607.2 | 30 | 99.3 |
| high final | 1.00 | 30 | 2.91 | 2.67 | 342.9 | 368.7 | 373.9 | 373.9 | 30 | 100.0 |
| road base | 1.00 | 125 | 2.08 | 1.19 | 459.9 | 568.2 | 826.8 | 857.0 | 125 | 82.8 |
| road final | 1.00 | 144 | 2.39 | 1.42 | 399.7 | 537.6 | 688.5 | 723.6 | 144 | 83.5 |
| journey base | 0.70 | 607 | 10.10 | 5.00 | 93.4 | 139.7 | 172.4 | 246.4 | 607 | 83.8 |
| journey final | 0.70 | 609 | 10.15 | 5.12 | 93.4 | 130.6 | 173.8 | 255.5 | 609 | 85.6 |

Every frame exceeded 16.67 ms. The 1% low is the reciprocal of the slowest 1% mean duration, rounded up to whole samples. For the short orbit that is a single frame. Static allocation excludes driver memory and is not process RSS. Hardware GPU performance, VRAM, Forward+, physical controllers and packaged builds remain unverified. Repeat both live runs on target hardware before release.

## QA results for 281e229

The final orbit frame changed from 247,620 to 164,468 primitives on Low (95 to 99 draw calls) and from 953,614 to 563,392 on High (224 to 206 calls). Live road travel covered 83.3 and 71.3 m, Journey 294.1 and 296.7 m. No hardware GPU was exposed.

Headless checks passed for restart, campaign, road controls, all eight duels, nine layout snapshots, 24 directed navigation seams with floor and marker checks, reload, controller event injection, shoulder sweep, horizon, reduced motion, focus and recenter. The standalone world suite passed quest, shrine, hidden route, legacy stage file, round-trip and invalid version checks on isolated data. The headless combined survey took 498 ms for Hana setup and up to 26.913 ms per first region stream. These timings exclude rendering.

Combat passed 167 checks plus 51 combined replays with 114 confirmations and zero failures. The Kuroha test observed one parry cue, freeze and release, then Cut1 through Cut3. Combined checks covered 38 GLB hashes and 76 motion samples across actors, LODs and sampling rates. Standalone validation covered 32 skins. The graphics demo passed weather, all eight elements and cleanup. Final logs were scanned for engine and script errors. No player data was used.

## Five-branch follow-up

The combined starting point for this pass was f87a7ea976a05a8b837f7d62c3def8136163f2b4. Keep the controller event mapping in pad.gd. Look sensitivity applies to mouse and stick input. Use the optional strafe mode in tests/integration/moving.gd for a controlled 60-second Low measurement.

| Source revision | Adapter | Contract |
| --- | --- | --- |
| dev/animations 0ef7c7addfe28e86ce77492e98f54d110247b173 | integration/cast/actor.gd | Call update_walk_speed only for measured travel during Walk. Preserve phase, one-shot actions and visual holds. The clipped speed range is a presentation compromise for the single walk cycle. |
| dev/graphics be3ef65b74d62b9c0269817a92020e1117b04506 | integration/light/grass.gd | One immutable blade mesh, independent patch transforms, density and materials. |
| dev/world 0d3b932b079583095275f37b135ea97129c27bd8 | integration/cedar/scenery.gd | Apply hysteresis only to outer culling. Leave both sides of the paired transition at zero margin. |
| dev/combat 5547c0953634c753be7b5a59b7b2ee4cc94c3e4c | integration/combat/feedback.gd | Scale each block duration before retaining the strongest outstanding hold. No simulation or damage changes. |

No new assets were imported in this follow-up. In the standalone Compatibility graphics contract test, replacing the sky twice before a frame rendered produced two texture leak errors at shutdown. The rendered lifecycle test now lets each profile draw before rebinding. Immediate rebinding remains an open issue.
