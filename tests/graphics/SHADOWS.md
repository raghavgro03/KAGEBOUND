# Compatibility shadow and Low preset review

The road gate run used Godot 4.8 stable 6b1d9928d on Linux Xvfb, Mesa 25.0.7 llvmpipe LLVM 19.1.7 (software, four CPU quota). The driver rejected VSync changes. No GPU device was available. All measured frames exceeded the 16.67 ms target. These results cannot predict Intel HD 5500 performance. Forward+ was outside this comparison.

Both builds used the same dev/testing archive f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6. Before used graphics f7eeb61eed7390b81a6ddabfb5a3ff4d11440370. After used the graphics files accompanying this report. Output was 1920×1080 with unchanged host 3D scale (Low 0.72, High 1.0). Each launch warmed up for eight frames and captured the road, then timed 30 frame_post_draw intervals by wall clock with physics frozen and camera yaw sweeping by 0.24 sin(0.1 i) radians.

|Profile|Run 1 median / p95 ms|Run 2 median / p95 ms|FPS by run|Draws|Primitives|
|---|---:|---:|---:|---:|---:|
|Low before|206.191 / 286.176|178.617 / 210.894|4.64 / 5.52|95|247612|
|Low after|155.092 / 217.872|146.001 / 190.970|6.08 / 6.47|95|203612|
|High before|468.592 / 543.807|536.392 / 805.206|2.09 / 1.76|219|953858|
|High after|371.773 / 431.942|372.770 / 439.529|2.65 / 2.62|192|672740|

Mean of the two run medians fell 21.8% on Low and 25.9% on High. These are short shared-machine runs of the combined changes. They do not isolate individual shader or shadow costs. Low already had directional shadows off. Its savings come from simpler geometry and shading.

## Matched visual checks

|View|Before|After|
|---|---|---|
|Low road|[PNG](captures/shadow-review/low-before.png)|[PNG](captures/shadow-review/low-after.png)|
|High road|[PNG](captures/shadow-review/high-before.png)|[PNG](captures/shadow-review/high-after.png)|
|Hana route|[PNG](captures/shadow-review/hana-before.png)|[PNG](captures/shadow-review/hana-after.png)|
|Forest duel|[PNG](captures/shadow-review/forest-before.png)|[PNG](captures/shadow-review/forest-after.png)|

The scripted 960×540 route frames are visual checks only. Low paving has sharper grain and less sheen. The duel floor darkens while the orange markings and hero remain distinct. High simplifies distant silhouettes in the shadow map and changes gate shadows. Check moving shadow transitions on target hardware before shipping. No new third-party assets were added.

## Reproduction

Use the launcher from each graphics revision with its own temporary imports and user data. Leave BASELINE unset so both runs install the graphics adapter.

```sh
export GODOT=/tmp/bin48/godot
export KAGEBOUND_REFERENCE=f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6
for run in 1 2; do
  tests/graphics/review.sh low
  tests/graphics/review.sh high
done
tests/graphics/review.sh shots
tests/graphics/review.sh cycle
```

The timed command inside each prepared disposable combined tree was

```sh
for q in low high; do
  /tmp/bin48/godot --audio-driver Dummy --resolution 1920x1080 --rendering-method gl_compatibility -s tests/graphics/combined.gd -- bench "$q"
done
```

The cycle check passed four F2 switches with 49 shadow batches each, restored materials and passed both rainy duel entry/release checks. In the isolated graphics tree, `godot --headless -s tests/graphics/contracts.gd --quit-after 90` passed logic checks. Successful benchmark, capture, cycle and contract logs showed no engine errors or leak reports.
