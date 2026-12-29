"""Re-project rounded exporter tangents onto their per-corner normal planes."""

import json
import struct
import numpy as np


def orthogonalize(path):
    data = bytearray(path.read_bytes())
    n = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20 : 20 + n])
    attrs = doc["meshes"][0]["primitives"][0]["attributes"]

    def view(key, width):
        acc = doc["accessors"][attrs[key]]
        buf = doc["bufferViews"][acc["bufferView"]]
        assert (
            acc["componentType"] == 5126
            and buf.get("byteStride", width * 4) == width * 4
        )
        return np.ndarray(
            (acc["count"], width),
            dtype="<f4",
            buffer=data,
            offset=28 + n + buf.get("byteOffset", 0) + acc.get("byteOffset", 0),
        )

    # Leave clearance between the fitted lining and the two pleated leg panels.
    # Both share the hakama atlas cell, but only the outer panels have grid UVs.
    uv = view("TEXCOORD_0", 2)
    xyz = view("POSITION", 3)
    tile = np.column_stack((uv[:, 0], 1 - uv[:, 1])) * 4
    fabric = np.all(np.floor(tile) == [2, 3], axis=1)
    steps = [56, 6] if path.stem.endswith("_low") else [84, 12]
    grid = (tile - [2.02, 3.02]) * steps / .96
    pleats = fabric & np.all(abs(grid - np.round(grid)) < .0001, axis=1)
    assert pleats.sum() == 2 * (steps[0] + 1) * (steps[1] + 1)
    hem, belt = np.min(xyz[pleats, 1]), np.max(xyz[pleats, 1])
    # Feather both ends so vertices duplicated along the waist and cuff stay put.
    t = (xyz[:, 1] - hem) / (belt - hem)
    ease = np.clip(np.minimum((t - .08) / .19, (.91 - t) / .11), 0, 1)
    ease *= fabric & ~pleats
    xyz[:, 2] -= .42 * ease * (xyz[:, 2] + .02)
    xyz[:, 0] -= .29 * ease * (xyz[:, 0] - .115 * np.sign(xyz[:, 0]))
    normals = view("NORMAL", 3)
    tangent = view("TANGENT", 4)[:, :3]
    tangent -= normals * np.sum(tangent * normals, axis=1, keepdims=True)
    lengths = np.linalg.norm(tangent, axis=1, keepdims=True)
    assert np.min(lengths) > 0.01
    tangent /= lengths
    path.write_bytes(data)
