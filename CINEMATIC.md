# Cinematic Wind release checks

The desktop builds use Godot 4.7.2 and gameplay commit `f3a3e29` on `cinematic-wind`. The preceding local build was Golden Rain at `1594150`. Start with High on a modern PC. The OpenGL compatibility launchers are included in both ZIPs.

![In-engine captures of golden rain, lantern night, a dash and monochrome film](docs/wind/gameplay.jpg)

## Scope

All eight heroes, eight bosses and three regular enemy types have new GLBs in two resolutions. The 57-joint rig carries 28 clips, including eight directions of travel for a dash. Ren is 1.94 m tall. The heroes span 1.82–2.02 m. Check [the manifest](integration/cast/forest_manifest.json) for heights, geometry counts, clip lengths and file hashes.

| Cast | High triangles per character |
| --- | ---: |
| Heroes | 62,676–67,588 |
| Bosses | 67,988–74,020 |
| Regular enemies | 61,484–63,884 |

These are measured export counts. Bosses came in under the proposed budget and regular enemies slightly over it. The game uses two authored meshes with Godot's generated distance LODs. High detail uses 2K suit maps with a shared 4K weave normal texture. Low detail uses 512 px maps. The rig, armour and motion are procedural Blender work on the [CC0 human base](blender/human/PROVENANCE.md). The mantle deforms in a shader. Hair follows the rig and sleeves follow the arms. There is no full cloth collision simulation. Some intersecting layers are possible in extreme poses.

All eight campaign settings and Hana Village use the expanded scenery kit, with different foliage, landmarks and lighting. The existing campaign layout and collision boundaries remain in place. Weather, airborne leaves, local grass displacement, mantle motion and the four-second guidance gust respond to play. See [PLAY.txt](PLAY.txt) for controls.

## Verification

- The campaign, restart, road and control checks passed. The integration suite passed 24 directed crossings and 51 combat replays with 114 confirmations and zero failures. It also checked both routes, camera behaviour, controls, layout, weather and rig measurements.
- The wind test exercised every dash direction for each hero, switching quality mid-dash, road distance and spirit cost, duel duration and stamina, exploration cooldown and panel suppression.
- The world suite passed its nine routes, walking and save tests including legacy progress and rejection of unsupported data.
- Both desktop packages exported and passed ZIP integrity checks. The extracted Linux release passed restart and eight duels, and produced nine OpenGL captures. Windows execution and physical controller feel remain untested.
- Software Vulkan rendered golden rain, moonlight, dawn, Performance and a separate Hana Village night shot. The combined graphical weather run timed out before the village frame, so that view was checked separately. OpenGL captured all regions, hero portraits, a side-view dash, film mode and all 16 combinations of the four presets and four weather modes.

## Rendering cost

The cloud machine used Mesa llvmpipe software rendering. A 30-frame High road orbit at 800×450 in OpenGL after eight warm-up frames averaged 2.99 fps. Median frame time was 295.5 ms and the 95th percentile was 446.0 ms. This measures CPU rasterization. **1080p at 60 fps on an RTX 3060 remains an unverified target.**

One 1280×720 OpenGL golden-rain view with the HUD hidden and guiding wind active produced the following Godot frame counters. They include shadow and effect passes.

| Preset | Draw calls | Primitives |
| --- | ---: | ---: |
| Performance | 116 | 172,636 |
| Balanced | 211 | 478,172 |
| High | 254 | 791,308 |
| Ultra | 439 | 1,461,600 |

For GPU validation, use an isolated user-data directory, record the GPU, driver and renderer, and repeat the orbit after shader compilation. Check traversal, peak frame time and combat separately. The fixed step used in screenshot tests does not measure performance.

```sh
godot --headless --import
bash check-game.sh
bash tests/integration/verify.sh
bash tests/world/verify.sh
godot --resolution 1920x1080 -s tests/integration/render.gd -- bench
godot --fixed-fps 30 -s tests/integration/showcase.gd -- catalog
```

The other showcase modes are `portrait`, `motion` and `overview`. Captures are saved in the game's user-data directory.
