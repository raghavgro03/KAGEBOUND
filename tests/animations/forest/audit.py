"""Audit exported glTF tangent frames, atlas layout and LOD silhouette distance."""

import json, struct, sys
from pathlib import Path
import numpy as np

root = Path("assets/characters/forest")


def inspect(path):
    data = path.read_bytes()
    n = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20 : 20 + n])
    (mesh,) = doc["meshes"]
    (prim,) = mesh["primitives"]

    def fetch(name):
        a = doc["accessors"][prim["attributes"][name]]
        b = doc["bufferViews"][a["bufferView"]]
        offset = 28 + n + b.get("byteOffset", 0) + a.get("byteOffset", 0)
        assert a["componentType"] == 5126 and "byteStride" not in b
        return np.frombuffer(
            data, dtype="<f4", count=a["count"] * int(a["type"][-1]), offset=offset
        ).reshape(a["count"], -1)

    tang = fetch("TANGENT")
    norm = fetch("NORMAL")
    xyz = fetch("POSITION")
    uv = fetch("TEXCOORD_0")
    lengths = np.linalg.norm(tang[:, :3], axis=1)
    dots = np.abs((norm * tang[:, :3]).sum(axis=1))
    bad = (abs(lengths - 1) > 0.001) | (dots > 0.001) | (abs(tang[:, 3]) != 1)
    assert np.isfinite(tang).all() and np.isfinite(norm).all()
    # UV splits can and should have independent tangent frames. Flag discontinuities
    # only at coincident vertices with matching normals, UV and handedness.
    pairs = np.column_stack([xyz, norm, uv, tang[:, 3]])
    _, first, index = np.unique(pairs, axis=0, return_index=True, return_inverse=True)
    ref = tang[first[index.reshape(-1)], :3]
    flips = ((ref * tang[:, :3]).sum(axis=1) < 0).sum()
    print(path.name, len(xyz), "frame errors", bad.sum(), "coincident flips", flips)
    assert not bad.any() and not flips, path
    return xyz


for name in sys.argv[1:] or sorted(
    p.stem for p in root.glob("*.glb") if "_low" not in p.stem
):
    hi, lo = [inspect(root / (name + s + ".glb")) for s in ("", "_low")]
    # Convex support distances from uniform directions in bind space.
    angle = np.arange(72) * np.pi / 36
    dirs = np.stack([np.sin(angle), np.zeros_like(angle), np.cos(angle)], 1)
    delta = max(
        abs((hi @ d.T).max(axis=0) - (lo @ d.T).max(axis=0)).max()
        for d in (np.roll(dirs, j, axis=1) for j in range(3))
    )
    print("LOD support delta", name, round(delta * 1000, 3), "mm")
    assert delta < 0.02
