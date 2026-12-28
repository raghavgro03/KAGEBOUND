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

    normals = view("NORMAL", 3)
    tangent = view("TANGENT", 4)[:, :3]
    tangent -= normals * np.sum(tangent * normals, axis=1, keepdims=True)
    lengths = np.linalg.norm(tangent, axis=1, keepdims=True)
    assert np.min(lengths) > 0.01
    tangent /= lengths
    path.write_bytes(data)
