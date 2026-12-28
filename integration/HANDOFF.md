# Combined build verification

Base commit 46ad3a628701eeefb169c9c324e8477d7913efe8 on dev/testing. See README.md here for setup and reproducible test commands. The integration changes preserve the launch scene, menus, movement, combat resolver, saves and layout. No subsystem branches were merged.

## Resolved handoffs

| Branch | Source revision | Adaptation |
| --- | --- | --- |
| dev/animations | ab8f686e45380a5cfaca3732abf16d8c772d46d4 | Preserved the host facing conversion, imported all 38 GLBs with 60 Hz settings and restored forest cue crossings. Grip and interrupted-blend tests explicitly compensate for the host rotation. |
| dev/combat | a670ed53b03e61e40be1ba3247043ca6d6c40b79 | Use the assigned animation after alias resolution, including Parry. Preserve the Tip socket and restore playback speed on release. Journey owns elemental bursts. Each confirmed parry uses one graphics spark emitter. |
| dev/graphics | 59f3f5cdd4d76bb7e6db2bc56187cf7ac380ccc3 | Reuse the existing sky and light. Scope shaders to integration/light. Apply wind to water, grass, canopy and particles. Retain the shared procedural grain input. |
| dev/world | 492eea55e17dac261345498b76c604e87d976f4e | Match the revised cedar kit to the hall, seal, falls, cave and regional verge batches. Preserve the local 25 m detail threshold and 78 m distant range and leave physics to the world manager. |

## Scope

Use the playable routes from the title for integration reviews. Standalone tests also run against the original subsystem interfaces. All automated saves and captured frames use isolated user data. Render checks use a virtual X display. Keyboard and mouse, scripted combat, scene transitions and save compatibility are covered. Controller input, exported builds, Forward+ and hardware GPU frame rates remain unverified.

## Combined results

Godot 4.8 stable 6b1d9928d passed the road, restart, controls, eight-duel Journey, scene reload, camera and save compatibility checks. Road campaign output matched the earlier baseline exactly. Journey ended with 92 coins. The nine-area layout survey matched colliders and marker transforms. The standalone combat suite passed 167 checks. Replays recorded 114 contacts in 51 runs with zero mismatches. A live Kuroha parry test checked one camera cue, unchanged health, the Parry alias, frozen animation and restored playback on both actors. Motion checks passed for 19 models at two detail levels and two sampling rates.

Rendered road, Hana and Kuroha frames were inspected at 960 × 540, plus a 60-frame fixed-step combat recording. The separate 1920 × 1080 orbit benchmark timed 30 frames after warm-up on Mesa llvmpipe software OpenGL, AMD EPYC 9V74. Physics was paused during measurement.

| Profile | FPS | Median ms | p95 ms | Worst ms | Peak Godot static allocation |
| --- | ---: | ---: | ---: | ---: | ---: |
| Low, 72% internal scale | 2.03 | 474.5 | 654.0 | 698.8 | 98.8 MiB |
| High, native scale | 1.23 | 743.7 | 1289.2 | 1411.6 | 99.1 MiB |

Every sampled frame exceeded 33 ms. The 60 FPS target was missed on this renderer. The recording uses fixed timesteps, so its playback rate does not measure runtime performance.
