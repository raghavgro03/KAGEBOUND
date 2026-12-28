"""Check the embedded GLB data independently of the Godot importer."""

import hashlib, json, struct, sys
from pathlib import Path
from math import isfinite

base = Path("assets/characters/forest")
assert (
    hashlib.sha256(Path("blender/human/hm08.obj").read_bytes()).hexdigest()
    == "8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c"
)
for name in sys.argv[1:] or [
    p.stem for p in sorted(base.glob("*.glb")) if "_low" not in p.stem
]:
    for suffix in ["", "_low"]:
        path = base / (name + suffix + ".glb")
        raw = path.read_bytes()
        magic, version, size, n, kind = struct.unpack_from("<4sIII4s", raw)
        assert magic == b"glTF" and version == 2 and size == len(raw) < 100000000
        d = json.loads(raw[20 : 20 + n])
        start = 28 + n
        assert len(d["meshes"]) == len(d["skins"]) == 1
        assert len(d["skins"][0]["joints"]) == 57
        attrs = d["meshes"][0]["primitives"][0]["attributes"]
        assert {
            "POSITION",
            "NORMAL",
            "TEXCOORD_0",
            "WEIGHTS_0",
            "JOINTS_0",
        } <= attrs.keys()
        m = d["materials"][0]
        assert "normalTexture" in m
        assert {"baseColorTexture", "metallicRoughnessTexture"} <= m[
            "pbrMetallicRoughness"
        ].keys()
        for im in d["images"]:
            view = d["bufferViews"][im["bufferView"]]
            pos = start + view.get("byteOffset", 0)
            dim = 512 if suffix else 1024
            assert struct.unpack_from(">II", raw, pos + 16) == (dim, dim)
        for idx in ["TEXCOORD_0", "WEIGHTS_0"]:
            acc = d["accessors"][attrs[idx]]
            view = d["bufferViews"][acc["bufferView"]]
            offset = start + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
            fmt = struct.Struct("<4f" if idx == "WEIGHTS_0" else "<2f")
            for i in range(acc["count"]):
                row = fmt.unpack_from(raw, offset)
                assert all(isfinite(v) and -1e-6 <= v <= 1.000001 for v in row)
                if idx == "WEIGHTS_0":
                    assert abs(sum(row) - 1) < 1e-5
                offset += view.get("byteStride", fmt.size)
        assert len(d["animations"]) == 12
        print(path, size, "bytes", acc["count"], "vertices")
