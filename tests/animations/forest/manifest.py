"""Emit the adapter handoff from exported GLBs. Run from repository root."""

import hashlib
import json
from pathlib import Path
import struct

root = Path("assets/characters/forest")
actions = {
    "Light": "Cut1",
    "Combo": "Cut2",
    "Heavy": "Cut3",
    "PerfectParry": "Parry",
    "Block": "Parry",
    "RollForward": "Dodge",
    "RollBack": "Dodge",
    "DodgeLeft": "Dodge",
    "DodgeRight": "Dodge",
    "Stagger": "Hit",
    "Jog": "Walk",
    "Sprint": "Walk",
    "Draw": "Recovery",
    "Victory": "Recovery",
    "Revive": "Recovery",
    "Death": "Hit",
    "Cast": "Cut2",
    "Transform": "Recovery",
    "*Ultimate": "Cut3",
}
trails = {"Cut1": [0.25, 0.73], "Cut2": [0.20, 0.75], "Cut3": [0.31, 0.79]}
directional = ["Walk", "Backstep", "StrafeLeft", "StrafeRight"]
out = {
    "version": 2,
    "adapter_base": "f75396b7d44ff3fe3ad61bb020c0fbf0cdfc91d6",
    "host": "res://integration/cast/actor.gd",
    "root_motion": False,
    "axes": "metres, +Y up, -Z forward; host applies PI yaw once",
    "joints": 57,
    "bake_hz": 60,
    "optimizer": False,
    "motion": "hand keyed and analytic IK",
    "sockets": {
        "primary": "Weapon",
        "off_hand": "Support",
        "blade_end": "Tip",
        "Scabbard": {
            "parent": "Hips",
            "bind_m": [-0.249, 1.032, -0.09],
            "tangent": [-0.102, -0.32, 0.812],
            "resolver": "forest_sockets.gd::scabbard_world",
        },
    },
    "adapter_motions": actions,
    "light_chain": ["Light", "Combo", "Heavy"],
    "combat_phase": "startup maps to 0.5; combat owns hit timing",
    "clips": {},
    "assets": [],
}
for path in sorted(root.glob("*.glb")):
    raw = path.read_bytes()
    n = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20 : 20 + n])
    clips = {}
    for anim in doc["animations"]:
        key = anim["name"]
        duration = max(doc["accessors"][s["input"]]["max"][0] for s in anim["samplers"])
        spec = {"seconds": round(duration, 5), "loop": key in directional + ["Idle"]}
        if key in directional:
            spec.update(stride_m=0.46, step_m=0.23)
        if key in trails:
            spec.update(contact=0.5, trail=trails[key])
        if key == "Parry":
            spec.update(guard_raise=0.21)
        if key == "Recovery":
            spec.update(settle=0.88)
        clips[key] = spec
    assert len(clips) == 12 and all(k in clips for k in actions.values())
    assert not out["clips"] or out["clips"] == clips
    out["clips"] = clips
    (primitive,) = doc["meshes"][0]["primitives"]
    low = path.stem.endswith("_low")
    settings = path.with_suffix(".glb.import").read_text()
    assert "animation/fps=60" in settings and '"optimizer/enabled": false' in settings
    out["assets"].append(
        dict(
            name=path.stem.removesuffix("_low"),
            lod="low" if low else "high",
            source=str(path),
            destination="integration/cast/" + path.name,
            sha256=hashlib.sha256(raw).hexdigest(),
            atlas_px=512 if low else 1024,
            vertices=doc["accessors"][primitive["attributes"]["POSITION"]]["count"],
            triangles=doc["accessors"][primitive["indices"]]["count"] // 3,
        )
    )
assert len(out["assets"]) == 38
Path("animations/forest_manifest.json").write_text(
    json.dumps(out, indent=2, ensure_ascii=False) + "\n"
)
