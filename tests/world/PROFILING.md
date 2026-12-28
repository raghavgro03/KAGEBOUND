# Cedar route and streaming measurements

Baseline `492eea55e17dac261345498b76c604e87d976f4e`. The comparison runs
used Godot 4.8 stable 6b1d9928d, Linux AMD EPYC 9V74 with a four-CPU quota,
Mesa 25.0.7 llvmpipe LLVM 19.1.7, GL Compatibility, a 1920×1080 X display
and a verified native 1920×1080 render target. Uncapped editor binary,
VSync disabled, audio dummy, isolated imports and data. The virtual display
reported that changing VSync is unsupported. No hardware GPU or release
export was available. The measured frame budget of 16.67 ms was missed.

## Reproduction

Use `GODOT=/absolute/path/to/godot tests/world/profile.sh` on a graphical
host. The runner archives HEAD into an ignored scratch directory, imports it,
checks exit codes, scans logs and keeps measurements and JPEGs for review.
For a historical comparison, place only profile.gd and bursts.gd from this
revision in an isolated archive of the baseline under tests/world. Run

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --import
flags=(--audio-driver Dummy --rendering-method gl_compatibility --disable-vsync --max-fps 0 --resolution 1920x1080)
godot "${flags[@]}" -s tests/world/profile.gd -- 0
godot "${flags[@]}" -s tests/world/bursts.gd
```

The profile uses the standalone exploration scene, no avatar input or day
advance. It waits for navigation and dressing, then moves north at ten
fixed camera positions per tile in Hana and Lost Souls. Each view looks 14 m
ahead. One warmup lap and three measured laps per tile. FRAME fields are
tile, lap, local Z, elapsed microseconds, visible calls and visible
primitives. These are wall-clock intervals between completed draws, including
CPU and renderer scheduling. The visible pass counts submitted primitives
(triangles for the scenery), including non-kit scene objects. These numbers
exclude shadow passes and do not count pixels surviving occlusion. Compare
within this run, not with earlier all-pass counters at 800×450.

| Change | Median ms | p95 ms | Worst ms | Mean draws | Mean visible primitives | Peak visible primitives |
|---|---:|---:|---:|---:|---:|---:|
| Original | 322.9 | 427.1 | 533.9 | 195.4 | 216343 | 275680 |
| Blender mesh replacement alone | 246.0 | 322.4 | 374.9 | 195.2 | 145294 | 185954 |
| New dressing and LOD, 26 m | 204.7 | 300.4 | 347.2 | 179.4 | 117140 | 149952 |
| New dressing and LOD, 12 m | 208.6 | 300.3 | 352.3 | 197.6 | 113647 | 149620 |
| New dressing and LOD, 18 m | 211.8 | 279.8 | 302.2 | 185.1 | 116168 | 155176 |

Nearest-rank p95 across 60 samples. The three baseline lap medians were
320.6, 330.2 and 317.0 ms. At 12 m they were 211.0, 210.5 and 203.1 ms.
The small differences in median between cells overlap run variation.
Only paired pieces change cell size. Scatter and landmarks stay at 26 m.

## LOD transitions

The headless model follows the same sightline every 25 cm, computing group
bounds directly from the submitted transforms. The dummy renderer does
not supply reliable MultiMesh bounds. The graphical pop test toggles
the pairs in Hana's largest modeled switch at a **stationary** camera
and counts pixels with at least 16/255 change in any RGB channel. It
includes shadow differences. Each cell size has its own switch distance.
This is a stress comparison, not a human perceptual threshold.

| Cell | Paired groups across both tiles | Peak instances per switching group | Largest triangle change | Hana Z | Changed pixels / 2073600 |
|---|---:|---:|---:|---:|---:|
| 12 m | 101 | 3 | 9040 | 22.5 | 11648 |
| 18 m | 75 | 3 | 16736 | 27 | 14262 |
| 26 m | 71 | 5 | 16736 | 27 | 16232 |

12 m trades more draws for smaller jumps. Hard switches are still visible.

## Streaming and gameplay checks

Four graphical laps each visited four grid corners then the southeast
perimeter. Each stop included two rendered frames. Worst synchronous
stream call fell from 57.30 to 25.35 ms. Worst wall frame fell from
483.40 to 260.00 ms. End-of-lap Godot static memory in bytes was

| Build | 1 | 2 | 3 | 4 |
|---|---:|---:|---:|---:|
| Original | 67062450 | 67374682 | 67246422 | 67263026 |
| New default | 67965184 | 68111348 | 68112620 | 68240880 |

Higher group count costs memory. This short run cannot rule out gradual
growth. Static memory excludes driver allocations and is not process RSS.
The separate headless test checks for retained nodes and links. It uses
fixed-step simulation only for correctness. Each of 12 seams is walked
both ways with the real capsule and a navigation path query. The player
is repositioned 4 m before each crossing after queued bodies drain.
The existing suite covers vaults, cave, shrine, NPC schedules, saves,
legacy migration, progression, collision fixtures and campaign paving.

The generic 3D skill checker reports four centers behind the spawn camera
on both versions. They are the 80×56 floor, 5×56 road and two rear ridges.
Moving them would change the level. The camera, lighting and ambient checks
were otherwise clean. The project structure checker found no errors.

## Resident tile streaming

Compared ae1e1e2 (before) and 9543fac (after) with the same profile.sh
archive/import runner, Godot 4.8, 1920×1080 GL Compatibility and Mesa
llvmpipe on the four-CPU host described above. No hardware GPU result.
Each burst lap still makes five calls with two rendered frames per stop.

| Lap | Before max stream ms | After max stream ms | Before worst frame ms | After worst frame ms | After static bytes |
|---|---:|---:|---:|---:|---:|
| 1 | 19.675 | 6.661 | 279.883 | 242.716 | 87838778 |
| 2 | 18.301 | 1.797 | 290.497 | 264.535 | 87638090 |
| 3 | 25.039 | 1.966 | 251.696 | 312.589 | 87734366 |
| 4 | 21.993 | 2.725 | 239.141 | 271.173 | 87847246 |

Three additional independent 1080p launches of bursts.gd on the same
implementation peaked at 4.653, 3.371 and 6.737 ms for stream() across
another 60 calls. All 80 sampled calls met 16.67 ms. This is a measured
maximum, not a hard time guarantee. The worst complete burst frame across
these launches was 474.955 ms. The 60 FPS rendering goal is still open.
Normal travel uses a constant cell size. Changing the diagnostic cell
override forces a rebuild and falls outside this travel measurement.

End-of-lap-four static allocation rose from 68116269 to 87847246 bytes.
Median headless scene setup over three unpaced survey.gd launches rose
from 171.040 to 185.324 ms. This includes GLB loading but excludes pending
navigation and fine scenery work. Streaming keeps all nine tile trees
resident and activates only selected tiles. The fixed-step seam test
retained 2668 descendants on each of four laps. The separate cache.gd
checks real floor ray hits, disabled tiles, group membership, reactivation
paths, NPC and pickup state, save restoration and teardown.

| Cell m | Median ms before / after | p95 ms before / after | Worst ms before / after | Mean calls | Peak visible primitives |
|---|---|---|---|---:|---:|
| 26 | 215.43 / 206.70 | 274.94 / 263.07 | 302.97 / 296.27 | 179.45 | 149952 |
| 12 | 229.14 / 222.76 | 294.47 / 271.11 | 346.96 / 286.58 | 197.55 | 149620 |
| 18 | 213.66 / 224.22 | 269.38 / 310.34 | 304.95 / 360.01 | 185.10 | 155176 |

Draw and visible primitive counters matched sample by sample across the
180 route frames. All three pop comparisons matched the earlier table.
The three Forest JPEGs matched byte for byte. The three Hana JPEGs had
34–51 differing decoded pixels each out of 2,073,600.
