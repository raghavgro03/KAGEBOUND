# Release QA and subsystem handoff

The tested runtime is e2ab827c9bd248e80a0f03815759844f0741227e on dev/testing. The starting tree was d9aaaf7be688eed99536b4311e06e64f1b2cfaa2. See README.md here for launch, commands and the integrated revisions.

## Follow-up patches

The following follow-up revisions are outside this build. Reconcile these interfaces before applying them. No owner branch was modified.

- **Animation owner, b9e6dcb**. The updated measure.gd patch conflicts at the integration harness's facing adapter. The host wraps the forest rigs in a PI rotation and uses equip(). The available forest assets at 0039293 are Ren and Sentry. Please expose a roster of available forest variants and specify the cue contract for Cut1. The additional distal-finger and interrupted-cut checks are pending.
- **Combat owner, a670ed5**. The feedback.gd patch conflicts at the clip assignment. The adapter stores the actual assigned animation name, since Light resolves to Cut1 and PerfectParry resolves to Parry. Please resolve aliases before seeking the parry midpoint. Preserve the Tip socket trail endpoint and Journey's single elemental burst. The new freeze and thaw changes were held with the conflicting patch.
- **World owner, 492eea5**. The scenery.gd patch conflicts with the local visibility distances at the batch emission block. The integration build uses 25 m near detail and 78 m distant batches. Please expose the distances as parameters. Keep the new cedar kit and matching regional placements together. The revised sanctum and verges are pending.
- **Graphics owner, 3c254c7**. The follow-up targets the shared graphics manager and shaders outside this account's writable paths. Our light/profile.gd extends the existing manager. Please supply an opt-in wind and canopy interface that can be applied without replacing shared shader files. Reuse the sky created by bind() to prevent two leaked GLES textures at shutdown. The later wind, contact shader and lighting adjustments remain pending as a set.

## Verification scope

The campaign replay matched the baseline log exactly. Road Trials finished the regions with 72, 72, 72, 86, 86, 86, 86 and 68 HP. Journey finished with 50, 100, 100, 98, 100, 100, 100 and 100 HP and 92 coins. The initial version 2 test save matched byte for byte. The test suite also covered read-only legacy stage migration, automatic scene reload, title navigation, settings and camera collision.

There were 51 deterministic combat runs across 17 cases and 114 confirmed contacts, with zero mismatches. The standalone combat suite passed 167 checks. The layout survey matched every marker and collider in nine areas. The standalone world tests traversed the western road and verified navigation, quests, item state and snapshots. The original roster passed 32 skin checks. Ren and Sentry passed the 30 and 60 Hz clip tests at both detail levels. Clip-space measurements do not guarantee planted feet at every gameplay speed.

The graphical review covered matched road, Hana and Kuroha frames and a two-second fixed-step combat sequence. Low and High measurements used a CPU renderer. Hardware GPU performance, gamepad controls, packaged exports, Forward+ effects and a full manual playthrough remain unverified. Keyboard and mouse are the tested input paths.

## Road orbit performance

Godot 4.8 stable 6b1d9928d, OpenGL Compatibility, Mesa 25.0.7 llvmpipe LLVM 19.1.7, AMD EPYC 9V74 with four CPU equivalents and a 16 GiB container limit. No hardware GPU was exposed. The display driver reported that V-Sync control was unsupported.

| 1920 × 1080 output | Mean FPS | p50 ms | p95 ms | Worst ms | Frames over 33.33 ms | Peak static MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Low, 72% 3D scale | 2.85 | 331.8 | 534.8 | 545.5 | 30/30 | 95.25 |
| High, native scale | 1.51 | 602.2 | 1033.2 | 1186.9 | 30/30 | 95.56 |

These are completed-frame wall times from the fixed road viewpoint test in tests/integration/render.gd. The static memory metric is not total resident memory. The 16.67 ms target was missed in both runs. Headless center-to-center stream calls took 14.1 to 29.3 ms excluding the already loaded start tile and asynchronous navigation completion. Captured footage uses a fixed timestep and cannot be used to estimate FPS.
