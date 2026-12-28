"""Run from repository root. Verify glTF data before Godot import."""

import json
import math
from pathlib import Path
import struct


def inspect(path):
    data = path.read_bytes()
    magic, version, size, length, kind = struct.unpack_from("<4sIII4s", data)
    assert magic == b"glTF" and version == 2 and size == len(data) < 100_000_000
    assert kind == b"JSON"
    doc = json.loads(data[20 : 20 + length])
    start = 28 + length

    def rows(index):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        offset = start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        fmt = struct.Struct(
            "<4" + {5121: "B", 5123: "H", 5126: "f"}[accessor["componentType"]]
        )
        for _ in range(accessor["count"]):
            yield fmt.unpack_from(data, offset)
            offset += view.get("byteStride", fmt.size)

    joints = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]
    assert len(joints) == len(set(joints)) == 22
    used = set()
    for primitive in doc["meshes"][0]["primitives"]:
        attr = primitive["attributes"]
        assert "TEXCOORD_0" in attr and "NORMAL" in attr
        for weights, indices in zip(
            rows(attr["WEIGHTS_0"]), rows(attr["JOINTS_0"]), strict=True
        ):
            assert math.isclose(sum(weights), 1, abs_tol=1e-5) and min(weights) >= 0
            used.update(joints[i] for i, w in zip(indices, weights) if w)
    clips = {a["name"] for a in doc["animations"]}
    assert {"Eyes", "Brow", "Silk", "Chest", "Head", "Leg.R", "Hand.L"} <= used
    assert ("Mantle" if "Transform" in clips else "Weapon") in used
    return joints, clips


files = sorted(Path("assets/characters").glob("*.glb"))
assert len(files) == 32
base, common = inspect(Path("assets/characters/Ren.glb"))
common.remove("RenUltimate")
assert len(common) == 30
for file in files:
    bones, clips = inspect(file)
    assert bones == base and common <= clips, file
    assert file.stem.removesuffix("_low") + "Ultimate" in clips
print("Validated", len(files), "skins, UV attributes, clip sets and joint weights")
