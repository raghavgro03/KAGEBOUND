# Sunset duel preview

The integration base is b471ed9050d4f05bd0004cc375768aee640abcf1. Runtime changes are in 2e101e89437e2d5621e9c9a82fa38e5f9a4ea711 on dev/testing. The other four branches retain their own assets and gameplay code.

## Play

Extract the Linux x86-64 archive with its PCK alongside the executable. Run the following from the extracted folder for a separate save location.

```sh
chmod +x KAGEBOUND.x86_64
XDG_DATA_HOME="$(mktemp -d)" ./KAGEBOUND.x86_64
```

Press J at the title. From Hana take the west road and turn north at the next crossroads. Cross the bridge and press E at the Forest seal. F2 changes quality, F6 reduces motion and skips the ink effect, F8 switches ink finish on or off, V recenters, L unlocks the target for manual orbit. A button press dismisses the ink overlay. Enter at the title still launches Road Trials.

## Integration

- Journey owns the duel lifetime. The Forest encounter borrows the existing cedar torii, masks the hall and adds a regional sunset, mountain layers, a rear rim spot and a front fill. Other duels retain their regional scenery. Collision, campaign layout, quests, damage decisions and saves use their original implementations.
- The main camera remains in control. A reflection-only SubViewport sees layer 18, including the two skeletons, ribbon mesh, gate and sky panel. Its camera mirrors position and orientation across the water plane. The surface samples vertically inverted viewport UVs. Its render scale is 33, 45, 60 or 80 percent according to quality. The water never enters the reflection layer. Off-axis views can reveal the limits of this stage. HUD, most particle effects and scenery outside the stage are excluded.
- Shared forest rigs use the existing authored tracks. A temporary SkeletonModifier3D adds bounded spring offsets on Hair and Silk within 18 metres. A grounded CharacterBody3D uses two ankle probes and an analytic two-link correction on Idle and Walk. Other actors keep their authored legs. Pelvis compensation, horizontal world-space locks and a measured 2 cm gameplay drift guarantee remain open.
- Journey feedback accelerates into the existing contact time and eases out. A two-band ribbon uses Weapon and Tip history, with a 250 ms lifetime bounded by action interruption and pool size. Confirmed guards can refine their impact position from the closest points of both blades. The resolver still determines hits. Continuous swept hit detection would require the combat owner's work and balance validation.
- Coherent camera noise and the short arm contraction follow the existing collision sweep. The entry orbit affects framing only. The winning strike captures the previous rendered frame once and animates a grainy ink wash and tapered stroke. There is no alternating white flash. A faint HUD imprint can remain. The overlay releases after 720 ms or on input.
- The original shaders and scripts use the existing project rights. The cedar kit was authored for KAGEBOUND. See cast/PROVENANCE.md and light/PROVENANCE.md for the CC0 mesh base and panorama. The archive includes the Godot license and third-party notices. This pass adds no external animation data, music or sound assets.

## Reproduce

Use Godot 4.8 stable on PATH in an isolated copy of this revision. All captures go into the isolated application data directory. Run display tests serially to avoid mouse capture contention.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --import
bash check-game.sh
bash tests/world/verify.sh
godot --headless -s tests/combat/run.gd
python3 tests/animations/check_glb.py
godot --audio-driver Dummy -s tests/animations/validate.gd
godot --audio-driver Dummy -s tests/animations/capture.gd
godot --audio-driver Dummy --resolution 640x360 tests/graphics/demo.tscn -- --bench
bash tests/integration/verify.sh
godot --audio-driver Dummy --fixed-fps 30 --resolution 960x540 -s tests/integration/render.gd -- shot
godot --audio-driver Dummy --fixed-fps 30 --resolution 960x540 -s tests/integration/sunset.gd -- record
for quality in low high; do
  godot --audio-driver Dummy --disable-vsync --resolution 1920x1080 -s tests/integration/render.gd -- bench "$quality"
done
for route in road journey; do
  godot --audio-driver Dummy --disable-vsync --resolution 1920x1080 -s tests/integration/moving.gd -- "$route" strafe
done
```

The scripted duel uses normal combat actions and scripted approach movement. It checks the reward stage, overlay expiry, camera count and grading restoration. It produced 193 frames at a fixed timestep. This video is silent. The separate headless solver fixture checks a 9.5 cm raised target on each side, bone lengths and a finite result. Headless regression coverage includes 24 seam directions, layout snapshots, legacy saves, controller event injection, all eight duels, 167 combat checks, 51 replays with 114 confirmations and 76 rig sampling cases. The graphics demo covers weather, eight elements and transformation cleanup. No physical controller was connected.

## Remaining production work

Full roster mocap and dedicated authored attacks and transformations, rebuilt character meshes and PBR textures, collision-aware garment chains, reactive surface particles, smoke, complete elemental and audio redesigns, other regions' cinematics, additional accessibility sliders and hardware performance certification are outstanding. These changes are an integration preview. They do not establish full-game release readiness.

## Software profiles

Godot 4.8 stable 6b1d9928d, OpenGL Compatibility, Mesa 25.0.7 llvmpipe, virtual X display, 1920 × 1080 output. The X driver warned that it could not change VSync. No physical GPU was exposed. Each row is one run. The orbit tests measure 30 completed frames with physics paused. The two live strafe runs use normal physics for at least 60 seconds. A free movement baseline left gameplay and was excluded. The strafe option keeps both tests near spawn. Neither route measures the full duel or reflection cost. Background work and VM scheduling can affect results. The 1% low uses the mean of the slowest 1% of frames rounded up to a whole sample. Static allocation excludes driver memory.

| Test | Scale | Frames | FPS | 1% low FPS | p50 ms | p95 ms | p99 ms | Worst ms | Static peak MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| low before | 0.72 | 30 | 6.71 | 4.84 | 140.0 | 204.6 | 206.7 | 206.7 | 99.9 |
| low after | 0.72 | 30 | 4.13 | 1.63 | 181.8 | 504.2 | 612.1 | 612.1 | 100.0 |
| high before | 1.00 | 30 | 2.45 | 1.60 | 382.8 | 565.8 | 623.5 | 623.5 | 100.0 |
| high after | 1.00 | 30 | 2.47 | 2.08 | 394.6 | 469.0 | 479.9 | 479.9 | 100.1 |
| road before | 0.72 | 327 | 5.44 | 2.29 | 173.5 | 263.8 | 371.0 | 541.6 | 83.5 |
| road after | 0.72 | 288 | 4.78 | 1.84 | 190.9 | 342.0 | 444.8 | 678.1 | 83.6 |
| journey before | 0.70 | 375 | 6.24 | 2.43 | 143.6 | 281.3 | 380.0 | 491.6 | 85.7 |
| journey after | 0.70 | 430 | 7.15 | 3.16 | 126.1 | 231.7 | 269.3 | 352.5 | 86.4 |

Every measured frame exceeded both 16.67 and 33.33 ms. Low orbit slowed materially in this sample. The final road orbit frame retained 95 calls and 159,388 primitives on Low and 206 calls and 563,392 primitives on High. No hardware GPU timings, VRAM data or Forward+ results are available. The integration layout survey saw first visits up to 37.884 ms during concurrent testing. Budget these separately from steady play.

## Linux archive checks

KAGEBOUND-Cinematic-Edition-Linux-x86_64.zip contains the 2e101e8 runtime, official Godot 4.8 Linux x86-64 template, PCK, controls, provenance and licenses. The pack includes raw gallery and title JPEGs, wanderer, pavilion and cedar GLBs for runtime file reads. SHA-256 is `7099647db4c58da48d4216926798d4c0ef740632694f72ed3afe6462f69d934a`.

After extraction, run from the KAGEBOUND folder with isolated XDG_DATA_HOME.

```sh
for mode in controls road journey-test; do
  ./KAGEBOUND.x86_64 --headless --fixed-fps 60 -- "--$mode"
done
./KAGEBOUND.x86_64 --audio-driver Dummy --resolution 960x540 --fixed-fps 30 -- --journey-capture
```

Archive integrity, controls, road, Journey and the rendered duel passed. Godot warned about an invalid Journey script UID in the export and successfully resolved res://journey.gd by path. It also ignored unsupported HDR metadata on import. A simultaneous screenshot run failed to grab the X mouse. Its serial rerun passed. Final test logs had no engine errors.
