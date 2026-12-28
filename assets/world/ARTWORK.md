# Scenery provenance and rebuilding

cedar.py and its output cedar.glb are original KAGEBOUND work prepared for
this repository. Meshes, color values and UVs are constructed in the script.
The fallback surface grain is generated at runtime by Godot FastNoiseLite.
There are no downloaded meshes, photos, fonts, texture maps or game assets.
The project can modify and redistribute the generated scenery with KAGEBOUND
without third-party asset fees or attribution requirements. No separate
public license is granted here. Rights to the existing pavilion, concept
art and other project assets remain with their respective owners.

The 32 project sheets were visual references. In particular, 00 informed the
cedar town and falls, 07 the lantern streets, hanging flowers and suspended
shrines, 16 the sanctum, 26 the sightlines to shrine markers, 27 the four
regional plant and stone palettes, and 28 the relationship of the regions.
The screenshots under tests/world/views show the project itself, including
existing assets rendered by the game. They are intended for project review.

From the repository root, use Blender 4.3.2 with

```sh
blender -b -t 3 --python-exit-code 1 -P assets/world/cedar.py
```

The seed is fixed. Export names are runtime keys. Keep object transforms at
identity and vertex colors enabled. Blender converts its Z-up space to glTF
Y-up, with the house frontage facing Godot +Z. One Blender unit is one meter.
The existing pavilion.py and pavilion.glb are unchanged.

The optimized kit uses continuous tile sheets, faceted branch collars,
recessed shoji strips, exposed tie ends, trailing moss and low verge clusters.
All are authored here and covered by the same redistribution terms above.
LOD pairs use identical local origins and equal fitted bounding boxes.
Rebuild both halves together. Triangle counts are for exported indexed meshes.

| Near | Triangles | Far | Triangles |
| --- | ---: | --- | ---: |
| Roof | 3536 | RoofFar | 464 |
| Cedar | 1724 | CedarFar | 612 |
| Bark | 624 | BarkFar | 336 |
| Spray | 912 | Distant | 240 |
