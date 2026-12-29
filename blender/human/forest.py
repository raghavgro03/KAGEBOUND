"""Blender 4.3.2. Run at repository root using -- Ren Sentry."""

import bpy, math, sys
from pathlib import Path
from math import pi, sin, cos, atan2, sqrt
from mathutils import Vector as V, Matrix as M, Quaternion as Q

ROOT = Path(__file__).parent
sys.path.insert(0, str(ROOT))
from motion import bake
from tangents import orthogonalize

Z = V((0, 0, 1))


def clamp(t):
    return min(1, max(0, t))


def surface(name, low):
    mat = bpy.data.materials.new(name + " textile and steel")
    mat.use_nodes = True
    mat.use_backface_culling = False
    nodes = mat.node_tree.nodes
    link = mat.node_tree.links.new
    shader = nodes.get("Principled BSDF")

    def image(k):
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(
            str(
                ROOT
                / "maps"
                / (name if k == "albedo" else "shared")
                / (k + ("512" if low else "2048") + ".png")
            )
        )
        if k != "albedo":
            tex.image.colorspace_settings.name = "Non-Color"
        return tex.outputs[0]

    link(image("albedo"), shader.inputs["Base Color"])
    normal = nodes.new("ShaderNodeNormalMap")
    link(image("normal"), normal.inputs["Color"])
    link(normal.outputs[0], shader.inputs["Normal"])
    rgb = nodes.new("ShaderNodeSeparateRGB")
    link(image("orm"), rgb.inputs[0])
    link(rgb.outputs[1], shader.inputs["Roughness"])
    link(rgb.outputs[2], shader.inputs["Metallic"])
    return mat


def build(name, low):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    raw = []
    uv = []
    groups = {}
    for line in (ROOT / "hm08.obj").read_text().splitlines():
        a = line.split()
        if not a:
            continue
        if a[0] == "v":
            raw.append(V((float(a[1]), float(a[3]), float(a[2]))))
        if a[0] == "vt":
            uv.append(tuple(map(float, a[1:3])))
        if a[0] == "g":
            group = groups.setdefault(a[1], [])
        if a[0] == "f":
            group.append([tuple(int(k) - 1 for k in p.split("/")[:2]) for p in a[1:]])

    def ids(g):
        return set(i for f in groups[g] for i, j in f)

    height = [raw[i].z for i in ids("body")]
    factor = 1.8 / (max(height) - min(height))
    broad = name in ("Daichi", "Goro", "Rengan", "Sentry", "Warden")
    slim = name in ("Aya", "Sora", "Hana", "Yuki", "Suzu", "Sakuya", "Kagami", "Nuime")
    for p in raw:
        p.z -= min(height)
        p *= factor
        p.x *= 1.085 if broad else 0.94 if slim else 1

    from functools import lru_cache

    @lru_cache(None)
    def joint(g):
        ix = ids("joint-" + g)
        return sum((raw[i] for i in ix), V()) / len(ix)

    points = {
        "Root": V(),
        "Hips": joint("pelvis"),
        "Spine": joint("spine-3"),
        "Chest": joint("spine-2"),
        "Neck": joint("neck"),
        "Head": joint("head"),
    }
    parents = dict(zip(points, [None, "Root", "Hips", "Spine", "Chest", "Neck"]))

    def bone(key, p, at):
        points[key] = V(at)
        parents[key] = p

    bone("Hair", "Head", (0, -0.035, 1.77))
    bone("Silk", "Chest", (0, -0.05, 1.48))
    bone("Weapon", "Root", joint("l-hand") + V((0, 0.09, -0.044)))
    sides = [(1, ".R", "l-"), (-1, ".L", "r-")]
    for s, d, p in sides:
        for k, parent, j in [
            ("Shoulder", "Chest", "clavicle"),
            ("Arm", "Shoulder", "shoulder"),
            ("Elbow", "Arm", "elbow"),
            ("Hand", "Elbow", "hand"),
            ("Leg", "Hips", "upper-leg"),
            ("Knee", "Leg", "knee"),
            ("Foot", "Knee", "ankle"),
            ("Toe", "Foot", "foot-1"),
        ]:
            bone(
                k + d,
                parent if parent in ["Chest", "Hips"] else parent + d,
                joint(p + j),
            )
        for finger in range(1, 6):
            prev = "Hand" + d
            for i in range(1, 4):
                key = f"Finger{finger}_{i}" + d
                bone(key, prev, joint(p + f"finger-{finger}-{i}"))
                prev = key
    parents["Hand.R"] = parents["Hand.L"] = "Weapon"
    bone("Support", "Weapon", points["Weapon"] - V((0, 0.123, 0)))
    bone("Tip", "Weapon", points["Weapon"] + V((0, 0.92, 0.061)))
    verts = []
    weights = []
    faces = []
    loops = []

    def vertex(p, w):
        verts.append(tuple(p))
        weights.append({w: 1} if isinstance(w, str) else w)
        return len(verts) - 1

    def face(indices, coords, c):
        faces.append(indices)
        loops.extend(
            [
                ((c % 4 + 0.02 + 0.96 * u) / 4, (c // 4 + 0.02 + 0.96 * v) / 4)
                for u, v in coords
            ]
        )

    def blend(a, b, t):
        t = clamp(t)
        return {a: 1 - t, b: t}

    # Anatomical regions are classified before tailoring, so seams share weights.
    def tailor(q):
        x, y, z = q
        s = 1 if x > 0 else -1
        d = ".R" if s > 0 else ".L"
        a = abs(x)
        if z > 1.525:
            if slim and z < 1.65:
                q.x *= 1 - 0.09 * clamp((1.65 - z) * 12)

            # Contour the brow, nasal bridge, jaw and cheeks without moving the skull.
            def bump(cx, cz, sx, sz):
                return math.exp(-(((a - cx) / sx) ** 2) - ((z - cz) / sz) ** 2) * clamp(
                    (y - 0.073) * 20
                )

            q.y += 0.006 * bump(0.04, 1.687, 0.033, 0.012) + 0.007 * bump(
                0.0, 1.637, 0.012, 0.036
            )
            q.y += 0.005 * bump(0.046, 1.633, 0.026, 0.019) - 0.003 * bump(
                0.032, 1.67, 0.022, 0.012
            )
            q.x += s * (0.005 if broad else -0.003) * bump(0.061, 1.582, 0.028, 0.028)
            col = 0
            return blend("Neck", "Head", (z - 1.525) / 0.055), col
        if z > 0.99 and a > max(0.176, 0.17 + (1.37 - z) * 0.38):
            e = points["Elbow" + d]
            w = points["Hand" + d]
            if a > 0.39 and y > 0.14:
                if y > 0.207:
                    dist = []
                    for f in range(1, 6):
                        for i in range(1, 4):
                            k = f"Finger{f}_{i}" + d
                            end = (
                                points[f"Finger{f}_{i+1}" + d]
                                if i < 3
                                else joint(("l-" if s > 0 else "r-") + f"finger-{f}-4")
                            )
                            seg = end - points[k]
                            t = clamp((q - points[k]).dot(seg) / seg.length_squared)
                            dist.append(((q - points[k] - t * seg).length, k, t, f, i))
                    r, k, t, f, i = min(dist)
                    if r < 0.023:
                        # Smooth the two sides of each knuckle with the same weights.
                        if t > 0.64 and i < 3:
                            return (
                                blend(
                                    k,
                                    f"Finger{f}_{i+1}" + d,
                                    0.5 * clamp((t - 0.64) / 0.36),
                                ),
                                10,
                            )
                        if i == 1 and (q - points[k]).dot(seg) < 0:
                            return blend("Hand" + d, k, 0.5 * clamp(1 - r / 0.022)), 10
                        return blend(parents[k], k, 0.5 + 0.5 * clamp(t / 0.36)), 10
                return blend("Elbow" + d, "Hand" + d, (y - 0.148) / 0.057), 10
            t = (q - e).dot((w - e).normalized())
            axis = (w - e) if t > 0 else (e - points["Arm" + d])
            center = e + axis * axis.dot(q - e) / axis.length_squared
            q += (q - center) * (0.155 if t > 0 else 0.225)
            if t > 0.10:
                # Ease the cuff into the wrist without a sharp influence boundary.
                return (
                    blend("Elbow" + d, "Hand" + d, clamp((t - 0.125) / 0.095) * 0.43),
                    11,
                )
            if t < -0.14:
                return blend("Shoulder" + d, "Arm" + d, (t + 0.255) / 0.086), 3
            return blend("Arm" + d, "Elbow" + d, (t + 0.067) / 0.119), (
                11 if t > 0.04 else 3
            )
        if z < 0.99:
            if z < 0.16:
                if y > 0.065:
                    q.z *= 0.72
                    q.y = 0.065 + (y - 0.065) * 0.92
                q.x += s * 0.003 * sin(32 * y)
                q.z = max(0.001, q.z - 0.003)
                if y > 0.153:
                    q.x += 0.004 * (1 if x > points["Foot" + d].x else -1)
                return blend("Foot" + d, "Toe" + d, (y - 0.094) / 0.067), (
                    11 if z > 0.026 else 10
                )
            ax = points["Knee" + d].lerp(
                points["Leg" + d] if z > 0.483 else points["Foot" + d],
                clamp(abs(z - 0.483) / 0.44),
            )
            p = q - ax
            p.z = 0
            fold = cos(12 * atan2(p.x, p.y) + z * 3)
            q += p * (
                0.1
                + clamp((z - 0.36) / 0.21)
                * clamp((0.96 - z) / 0.14)
                * (0.44 + 0.1 * fold)
            )
            if z > 0.79:
                return blend("Leg" + d, "Hips", (z - 0.79) / 0.166), 14
            return blend("Knee" + d, "Leg" + d, (z - 0.405) / 0.14), (
                14 if z > 0.398 else 11
            )
        q.x *= 1.055 + 0.071 * clamp((z - 1.09) / 0.3)
        q.y *= 1.053
        if z > 1.42:
            return blend("Chest", "Neck", (z - 1.435) / 0.08), 3 if z < 1.5 else 0
        if z > 1.1:
            return blend("Spine", "Chest", (z - 1.1) / 0.15), 3
        return blend("Hips", "Spine", (z - 0.985) / 0.115), 3

    for g in ["body", "helper-l-eye", "helper-r-eye"]:
        lookup = {}
        cols = {}
        for i in sorted(ids(g)):
            q = raw[i].copy()
            if g == "body":
                w, c = tailor(q)
            else:
                w = "Head"
                c = 1 if q.y < 0.147 else 2
            lookup[i] = vertex(q, w)
            cols[i] = c
        for f in groups[g]:
            c = max([cols[i] for i, j in f], key=[cols[i] for i, j in f].count)
            pts = [lookup[i] for i, j in reversed(f)]
            coords = [uv[j] for i, j in reversed(f)]
            if (
                c == 0
                and min(verts[i][2] for i in pts) > 1.515
                and min(verts[i][1] for i in pts) > 0.075
            ):
                coords = [
                    (0.5 + verts[i][0] / 0.24, clamp((verts[i][2] - 1.514) / 0.284))
                    for i in pts
                ]
            face(pts, coords, c)

    # Parametric pattern pieces, sampled in warp and weft directions.
    def panel(b, c, n, m, fn):
        if low:
            n = max(1, n // 2) if n < 40 else max(32, n * 2 // 3)
            m = max(1, m // 2)
        for j in range(m + 1):
            for i in range(n + 1):
                u = i / n
                v = j / m
                k = vertex(fn(u, v), b(u, v) if callable(b) else b)
                if i * j:
                    face(
                        [k - n - 2, k - n - 1, k, k - 1],
                        [
                            (u - 1 / n, v - 1 / m),
                            (u, v - 1 / m),
                            (u, v),
                            (u - 1 / n, v),
                        ],
                        c,
                    )

    def ribbon(b, c, path, width, axis=(0, 0, 1), n=10):
        def sample(u, v):
            p = V(path(u))
            delta = V(path(min(1, u + 0.01))) - V(path(max(0, u - 0.01)))
            side = delta.cross(V(axis)).normalized()
            return p + side * (v - 0.5) * width + V(axis) * (0.001 * sin(v * pi))

        panel(b, c, n, 2, sample)

    def seam(b, c, a, end, width, axis=(0, 1, 0)):
        ribbon(b, c, lambda u: V(a).lerp(V(end), u), width, axis, 1)

    def torso(u, z, extra=0):
        a = (u - 0.5) * 2 * pi
        r = 0.184 + 0.035 * sin((z - 1.05) * 7) + extra + 0.006 * cos(9 * a + z * 7)
        return V((r * sin(a), 0.047 + (0.14 + extra) * cos(a), z + 0.009 * cos(3 * a)))

    panel("Spine", 10, 52, 5, lambda u, v: torso(u, 1.004 + 0.105 * v, 0.018))
    for j in range(4):
        ribbon(
            "Spine",
            6 if j == 0 else 12,
            lambda u: torso(u, 1.017 + j * 0.022, 0.021),
            0.012,
            (0, 1, 0),
            48,
        )
    for s, d, p in sides:
        # Pleated split hakama with a bias-cut lower hem.
        def pleat(u, v):
            a = (u - 0.5) * 2 * pi
            r = 0.132 - 0.038 * v + 0.011 * sin(14 * a + 0.8 * v) + 0.008 * cos(6 * a)
            return (
                s * (0.149 - 0.052 * v) + sin(a) * r,
                0.02 + cos(a) * (r + 0.048),
                0.446 + 0.574 * v + 0.028 * (1 - v) * cos(4 * a),
            )

        panel(lambda u, v: blend("Leg" + d, "Hips", (v - 0.62) * 3), 14, 84, 12, pleat)
        panel(
            "Leg" + d,
            3,
            84,
            2,
            lambda u, v: V(pleat(u, 0.023 * v))
            + V((0.003 * sin(2 * pi * (u - 0.5)), 0.003 * cos(2 * pi * (u - 0.5)), 0)),
        )
        for j in range(3):
            seam(
                "Chest",
                [3, 4, 12][j],
                (s * (0.067 + 0.015 * j), 0.088, 1.51),
                (-s * (0.134 - 0.017 * j), 0.199, 1.108),
                [0.074, 0.018, 0.007][j],
            )
        # Overlapping articulated shoulder lames, gilt edges, crossed silk lacing.
        for j in range(5):

            def plate(u, v):
                a = (u - 0.5) * 2.86
                return (
                    s * (0.201 + 0.024 * j + 0.125 * cos(a) + 0.023 * (1 - v)),
                    0.022 + 0.137 * sin(a),
                    1.44 - 0.039 * j + 0.066 * v - 0.044 * (2 * u - 1) ** 2,
                )

            b = lambda u, v: blend("Shoulder" + d, "Arm" + d, 0.36 + 0.125 * j)
            panel(b, 5, 18, 4, plate)
            panel(
                b, 6, 18, 1, lambda u, v: V(plate(u, v * 0.092)) + V((s * 0.002, 0, 0))
            )
            for i in range(4):
                for sign in [-1, 1]:
                    seam(
                        b(0, 0),
                        12,
                        V(plate(0.6 + 0.094 * i, 0.18)) + V((0.003 * s, 0.004, 0)),
                        V(plate(0.6 + 0.094 * i + 0.042 * sign, 0.82))
                        + V((0.003 * s, 0.004, 0)),
                        0.006,
                        (s, 1, 0),
                    )
        for i in range(8):

            def strap(u, v):
                t = (i + u + 0.55 * v) / 9
                a = 2 * pi * u
                center = points["Foot" + d].lerp(points["Knee" + d], 0.15 + 0.65 * t)
                r = 0.053 + 0.018 * sin(pi * t)
                return center + V((r * cos(a), 1.09 * r * sin(a), 0))

            panel("Knee" + d, 4 if i not in (0, 7) else 10, 22, 2, strap)
        # Last-shaped split tabi upper. Each side meets its own rounded toe seam.
        foot = points["Foot" + d]

        def shoe(u, v):
            x = 2 * u - 1
            heel = 0.038 + 0.024 * sin(pi * v * 0.82)
            split = math.exp(-(((x + 0.43) * 13) ** 2))
            y = -0.064 + 0.293 * v - v**5 * (0.014 * x * x + 0.028 * split)
            height = 0.079 + 0.059 * math.exp(-(((v - 0.25) * 4.9) ** 2)) - 0.034 * v**3
            z = 0.005 + (height - 0.005) * max(0, 1 - x * x) ** 0.32 * (
                1 - 0.46 * split * v**5
            )
            return V((foot.x + s * x * heel, y, z))

        def fw(u, v):
            return blend("Foot" + d, "Toe" + d, (shoe(u, v).y - 0.094) / 0.067)

        panel(fw, 11, 32, 18, shoe)
        for v in [0, 1]:
            panel(
                "Toe" + d if v else "Foot" + d,
                11,
                32,
                3,
                lambda u, t: shoe(u, v).lerp(V((shoe(u, v).x, shoe(u, v).y, 0.002)), t),
            )
        for edge in [0, 1]:
            panel(
                lambda u, v: fw(edge, u),
                10,
                24,
                2,
                lambda u, v: shoe(edge, u) + V((0, 0, 0.017 * v)),
            )
        for i in range(4):

            def strap_point(u, v):
                t = 0.21 + i * 0.052 + 0.075 * (u if i % 2 else 1 - u) + 0.031 * v
                return shoe(u, t) + Z * 0.003

            panel("Foot" + d, 10 if i != 2 else 6, 22, 2, strap_point)
        for j in range(2):
            panel(
                "Head",
                15,
                14,
                2,
                lambda u, v: (
                    s * (0.013 + 0.048 * u),
                    0.151 - 0.017 * u * u,
                    1.684 + 0.007 * sin(u * 2.7) + 0.005 * v * (1 - 0.66 * u),
                ),
            )
    for j in range(5):

        def lame(u, v):
            a = (u - 0.5) * 2.48
            return (
                0.205 * sin(a),
                0.047 + 0.146 * cos(a) + 0.01 * (1 - v),
                1.11 + j * 0.045 + 0.059 * v - 0.026 * cos(a),
            )

        panel("Chest", 5, 32, 4, lame)
        panel("Chest", 6, 32, 1, lambda u, v: V(lame(u, v * 0.10)) + V((0, 0.002, 0)))
        for s in [-1, 1]:
            for i in range(4):
                u = 0.5 + s * (0.073 + i * 0.055)
                seam(
                    "Chest",
                    9,
                    V(lame(u, 0.14)) + V((0, 0.004, 0)),
                    V(lame(u + 0.022 * s, 0.85)) + V((0, 0.004, 0)),
                    0.007,
                )

    # Bias-bound surcoat bridging the belt and rib plates during trunk rotation.
    def waist(u, v):
        a = (u - 0.5) * 2 * pi
        return (
            (0.206 + 0.012 * cos(8 * a)) * sin(a),
            0.041 + (0.147 + 0.006 * sin(9 * a)) * cos(a),
            1.064 + 0.099 * v,
        )

    panel(lambda u, v: blend("Spine", "Chest", v), 3, 44, 5, waist)
    for s in (-1, 1):

        def lid(u, v):
            return (
                s * (0.017 + 0.033 * u),
                0.149 - 0.010 * u * u + 0.002 * sin(pi * u),
                1.667 + 0.006 * sin(pi * u) + 0.0028 * v,
            )

        panel("Head", 15, 12, 2, lid)

    # Scabbard mouth on the left hip, curving back along the belt.
    def saya(u, v):
        a = 2 * pi * u
        r = 0.023 - 0.006 * v
        return (
            -0.249 - 0.102 * v + r * 0.68 * cos(a),
            0.090 - 0.812 * v + 0.011 * sin(a),
            1.032 - 0.32 * v + 0.071 * v * v + r * sin(a),
        )

    panel("Hips", 5, 20, 24, saya)
    for t in [0, 0.036, 0.119, 0.164, 0.925, 0.962]:
        panel(
            "Hips",
            6,
            20,
            2,
            lambda u, v: V(saya(u, t + 0.018 * v))
            + V((0.002 * cos(2 * pi * u), 0, 0.002 * sin(2 * pi * u))),
        )
    for t in [0.047, 0.123]:
        seam("Hips", 10, saya(0.25, t), (-0.155, 0.106, 1.087), 0.022)

    # Combed scalp and asymmetric pointed locks.
    def scalp(u, v):
        a = u * 2 * pi
        h = (1 - v) * (1.87 - 0.59 * cos(a))
        return (
            0.103 * sin(a) * sin(h),
            0.061 + 0.122 * cos(a) * sin(h),
            1.682 + 0.139 * cos(h),
        )

    panel("Head", 2, 48, 14, scalp)
    for i in range(34):

        def strand(u, v):
            a = i * pi / 17 + 0.22 * v + 0.17 * (u - 0.5) * (1 - v)
            h = 0.28 + v * (1.48 - 0.55 * cos(a) + 0.17 * sin(i * 8))
            return (
                0.114 * sin(a) * sin(h) + 0.018 * v * v,
                0.062 + 0.131 * cos(a) * sin(h),
                1.687 + 0.148 * cos(h) - v**5 * 0.054,
            )

        panel("Head", 2, 4, 9, strand)
    if name in ["Warden", "Sentry", "Kuroha", "Nuime", "Rengan", "Shion"]:

        def mask(u, v):
            a = (u - 0.5) * 2.92
            return (
                (0.087 + 0.012 * v) * sin(a),
                0.075 + (0.093 + 0.024 * v) * cos(a) + 0.017 * cos(6 * a),
                1.516 + 0.119 * v + 0.025 * abs(sin(a)) + 0.016 * cos(4 * a) * v,
            )

        panel("Head", 13, 42, 9, mask)
        for j in range(3):
            panel("Head", 6, 42, 1, lambda u, v: mask(u, 0.21 * j + 0.16 + 0.023 * v))
    else:
        for i in range(24):
            a = i * pi / 12

            def tail(u, v):
                r = 0.015 + 0.047 * sin(pi * v)
                return (
                    r * cos(a) + 0.077 * v * v + (u - 0.5) * 0.028 * (1 - v),
                    -0.025 - 0.193 * v + 0.024 * sin(a),
                    1.772
                    + 0.092 * sin(v * 4)
                    + r * sin(a)
                    - v * v * (0.44 if slim else 0.09),
                )

            panel("Hair", 2, 3, 10, tail)
    for j in range(4):

        def collar(u, v):
            a = 2 * pi * u
            return (
                0.119 * sin(a),
                0.032 + 0.105 * cos(a),
                1.444 + 0.016 * j + 0.033 * v + 0.015 * sin(a + j),
            )

        panel("Chest", 12, 36, 4, collar)
    for s in [-1, 1]:
        panel(
            "Silk",
            12,
            24,
            5,
            lambda u, v: (
                s * (0.048 + 0.136 * u) + 0.046 * sin(9 * u),
                -0.04 - u * (0.5 + s * 0.075),
                1.47
                - 0.21 * u
                + 0.068 * sin(8 * u + s)
                + 0.087 * (v - 0.5) * (1 - 0.57 * u),
            ),
        )
    # Personal heraldry for the shared sword drill.
    if name in ("Sora", "Ronin", "Kuroha"):

        def reed(u, v):
            a = 2 * pi * u
            radius = 0.015 + v * (0.29 if name == "Ronin" else 0.225)
            return (
                radius * sin(a),
                0.036 + radius * cos(a) * (0.775 if name == "Ronin" else 1.0),
                1.91 - 0.179 * v + 0.014 * cos(3 * a) * v,
            )

        panel("Head", 10 if name == "Ronin" else 3, 64, 8, reed)
        panel("Head", 6, 64, 2, lambda u, v: reed(u, 0.965 + 0.036 * v))
        for j in range(16):
            panel(
                "Head",
                4,
                2,
                7,
                lambda u, v: V(reed((j + 0.02 * u) / 16, v)) + Z * 0.001,
            )
    if name in ("Hana", "Aya", "Suzu", "Sakuya"):
        for s in [-1, 1]:
            for j in range(7):

                def petal(u, v):
                    a = j * 2 * pi / 7 + (u - 0.5) * sin(pi * v) * 1.16
                    r = 0.009 + 0.052 * v
                    return (
                        0.099 * s + r * cos(a),
                        0.115 + 0.014 * sin(v * pi) + 0.013 * u,
                        1.735 + r * sin(a),
                    )

                panel("Head", 12 if j % 2 else 4, 5, 8, petal)
            for j in range(4):
                ribbon(
                    "Hair",
                    6,
                    lambda t: (
                        s * (0.103 + j * 0.009 + 0.016 * sin(5 * t)),
                        0.078,
                        1.72 - t * (0.15 + 0.028 * j),
                    ),
                    0.004,
                    (0, 1, 0),
                )
    if name in ("Warden", "Goro", "Akio", "Shion", "Rengan"):
        for s in [-1, 1]:
            for j in range(3 if name in ("Akio", "Shion") else 1):

                def horn(u, v):
                    return (
                        s
                        * (
                            0.069
                            + 0.149 * v
                            + 0.051 * j * v
                            + 0.026 * (2 * u - 1) * (1 - v)
                        ),
                        0.08 + 0.071 * sin(pi * v),
                        1.733 + (0.188 - j * 0.049) * v * v + 0.041 * u * (1 - v),
                    )

                panel("Head", 6 if name != "Shion" else 12, 6, 9, horn)
        panel(
            "Head",
            5,
            42,
            6,
            lambda u, v: (
                0.12 * sin(6.283 * u),
                0.059 + 0.132 * cos(6.283 * u),
                1.7 + 0.079 * v + 0.013 * cos(12.566 * u),
            ),
        )
    if name in ("Daichi", "Warden", "Rengan", "Goro"):
        for s, d, _ in sides:
            for j in range(6):

                def skirt(u, v):
                    a = u * 1.64 + 0.12
                    r = 0.24 + 0.016 * j - 0.01 * v
                    return (
                        s * r * sin(a),
                        0.016 + 0.81 * r * cos(a),
                        0.965 - 0.046 * j + 0.059 * v + 0.023 * cos(2 * a),
                    )

                panel("Leg" + d, 5 if j % 2 else 3, 14, 4, skirt)
                panel("Leg" + d, 6, 14, 1, lambda u, v: skirt(u, 0.084 * v))
    if name in ("Aya", "Hana", "Yuki", "Nuime", "Suzu", "Sakuya", "Shion", "Ibara"):
        for s, d, _ in sides:

            def coat_tail(u, v):
                a = u * 2.32 + 0.92
                r = 0.2 + v * (0.163 + 0.03 * cos(12 * a))
                return (
                    s * r * sin(a),
                    0.026 + r * cos(a) - 0.072 * v,
                    1.05 - v * (0.78 + 0.092 * cos((4+sum(map(ord,name))%6) * a)),
                )

            panel("Leg" + d, 3, 40, 16, coat_tail)
            panel("Leg" + d, 12, 40, 3, lambda u, v: coat_tail(u, 0.951 + 0.046 * v))
    if name in ("Yuki", "Kagami", "Kuroha", "Sakuya", "Nuime", "Ibara", "Shion"):
        for s in [-1, 1]:
            for j in range(11):

                def plume(u, v):
                    a = 0.33 + 1.91 * j / 10
                    l = 0.24 + 0.29 * sin(a * 2 + 0.2) ** 2
                    if name == "Yuki":
                        l *= 0.53
                    radius = (0.003 + 0.06 * sin(pi * v)) * (u - 0.5)
                    x = 0.115 + v * l * sin(a) + radius * cos(a)
                    z = 1.335 + v * l * cos(a) - radius * sin(a)
                    if name == "Ibara":
                        x += 0.059 * sin(11 * v + j)
                    if name == "Nuime":
                        z -= v * v * 0.37
                    if name == "Shion":
                        z += 0.24 * v
                    return (s * x, -0.082 - 0.194 * v - 0.03 * sin(pi * u) * (.1+.9*sin(pi*v)), z)

                panel(
                    "Chest", 12 if (j % 3 == 0 or name == "Kagami") else 3, 4, 14, plume
                )
                panel(
                    "Chest",
                    6,
                    2,
                    12,
                    lambda u, v: V(plume(0.46 + 0.07 * u, v)) - V((0, 0.002, 0)),
                )
    # Grip origin, tang, paired bevels, hamon and cutting edge.
    grip = points["Weapon"]

    def blade(t, w, h):
        return grip + V((h, 0.102 + 0.818 * t, 0.061 * t * t + w * (1 - 0.97 * t**18)))

    for s in [-1, 1]:
        for a, b, h, r, c in [
            (-0.019, -0.013, 0, 0.003, 8),
            (-0.013, -0.002, 0.003, 0.005, 7),
            (-0.002, 0.013, 0.005, 0.0025, 7),
        ]:
            panel(
                "Weapon",
                c,
                48,
                2,
                lambda u, v: blade(u, a + (b - a) * v, s * (h + (r - h) * v)),
            )
        panel(
            "Weapon",
            8,
            60,
            1,
            lambda u, v: blade(
                u, -0.012 + 0.0016 * sin(69 * u) + 0.001 * v, 0.0036 * s
            ),
        )
        panel("Weapon", 7, 48, 1, lambda u, v: blade(u, 0.013, 0.0025 * (2 * v - 1)))
    for i in range(2):

        def guard(u, v):
            a = 2 * pi * u
            r = 0.013 + v * (0.051 + 0.007 * cos((4+sum(map(ord,name))%6) * a))
            return grip + V((r * cos(a), 0.091 + i * 0.006, r * sin(a)))

        panel("Weapon", 6 if i else 5, 50, 4, guard)

    def wrap(u, v):
        a = 2 * pi * u
        return grip + V((0.016 * cos(a), -0.205 + 0.298 * v, 0.021 * sin(a)))

    panel("Weapon", 4, 16, 8, wrap)
    for i in range(14):
        for s in [-1, 1]:
            panel(
                "Weapon",
                11,
                18,
                2,
                lambda u, v: grip
                + V(
                    (
                        0.018 * cos(2 * pi * u),
                        -0.198 + 0.02 * i + 0.015 * s * (u - 0.5) + 0.01 * v,
                        0.022 * sin(2 * pi * u),
                    )
                ),
            )
    heights = dict(Ren=1.94,Aya=1.84,Sora=1.89,Goro=2.02,Daichi=1.98,
                   Hana=1.82,Yuki=1.87,Akio=1.96,Sentry=1.79,Warden=1.98,Ronin=1.87,
                   Kuroha=1.98,Suzu=1.9,Ibara=1.93,Kagami=1.96,Nuime=1.91,Sakuya=1.92,Rengan=2.04,Shion=2.02)
    rank = list(heights).index(name)
    elite = rank>=11
    # Lamellar cuirass: curved, staggered overlapping scales with a rolled lip.
    courses = 7 if elite else 5
    columns = 12 if elite else (8 if rank<8 else 6)
    for row in range(courses):
        for i in range(columns):
            def scale(u,v):
                a = ((i+.98*u+.01)/columns-.5)*2.72
                h = (row+1.19*v)/courses
                radius = .206+.029*h+.015*(1-v)+.007*sin(pi*u)
                return V((radius*sin(a),.044+(.171+.015*(1-v))*cos(a),
                          1.1+h*.305+.022*(1-cos(a))+.004*cos(2*pi*u)))
            material = 5 if (row+rank)%4 else 11
            panel("Chest",material,6,4,scale)
            panel("Chest",6 if row%3==0 else 12,6,1,lambda u,v:scale(u,.081*v)+V((0,.002,0)))
            for x0 in [.21,.78]:
                panel("Chest",12,2,2,lambda u,v:scale(x0+.09*u,.42+.34*v)+V((0,.004,0)))
    # Sculpted lower face guard with projecting cheek plates, nostrils and ribs.
    if name not in ("Hana","Aya","Suzu","Yuki"):
        def mask(u,v):
            a=(u-.5)*2.94
            return V((.097*sin(a),.062+(.109+.017*v)*cos(a)+.02*math.exp(-25*a*a)*v,
                      1.552+.084*v+.024*abs(sin(a))+.023*math.exp(-33*a*a)*v))
        panel("Head",11,42,12,mask)
        for j in range(4):
            panel("Head",6 if j==3 else 5,40,2,
                  lambda u,v:mask(u,.12+j*.24+.043*v)+V((0,.003,0)))
    # Bound short sword and fittings at the right side of the obi.
    def dagger(u,v):
        a=u*2*pi
        rad=.022 if v<.73 else .016
        return (.218+.06*v+rad*cos(a),-.27+.49*v,.926+.148*v+rad*sin(a))
    panel("Hips",11,18,12,dagger)
    for j in range(9):
        panel("Hips",6 if j in [0,2,8] else 12,16,2,
              lambda u,v:V(dagger(u,[.01,.65,.72,.76,.8,.84,.88,.92,.98][j]+.016*v))+
              V((cos(2*pi*u),0,sin(2*pi*u)))*(.025 if j==2 else .003))
    # Each crest uses a different number of enamel rays with a raised centre.
    rays=rank%7+4
    def crest(u,v):
        a=2*pi*u
        radius=.013+(.059+.009*cos(rays*a))*v
        return (.074+radius*cos(a),.246+.009*(1-v),1.33+radius*sin(a))
    panel("Chest",6,56,5,crest)
    panel("Chest",12,48,2,lambda u,v:V(crest(u,.39+.39*v))+V((0,.003,0)))
    # Change long bone lengths and robe cuts while preserving fingers, sword and skull.
    elevation = heights[name]-1.8
    def rise(z):
        return elevation*(.76*clamp((z-.11)/.87)+.24*clamp((z-.98)/.44))
    def offset(w,z):
        if "Weapon" in w or any(k.startswith(("Finger","Hand","Elbow","Arm")) for k in w):
            return elevation
        return rise(z)
    verts=[(x,y,z+offset(w,z)) for (x,y,z),w in zip(verts,weights)]
    for k,p in points.items():
        p.z+=elevation if k in ["Weapon","Tip","Support"] else offset({k},p.z)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(surface(name, low))
    for poly in mesh.polygons:
        poly.use_smooth = True
    layer = mesh.uv_layers.new()
    for item, coord in zip(layer.data, loops):
        item.uv = coord
    body = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(body)
    bpy.ops.object.armature_add(enter_editmode=True)
    rig = bpy.context.object
    rig.name = "ForestRig"
    edit = rig.data.edit_bones
    edit.remove(edit[0])
    for b, pos in points.items():
        k = edit.new(b)
        k.head = pos
        k.tail = pos + Z * 0.05
        if parents[b]:
            k.parent = edit[parents[b]]
        body.vertex_groups.new(name=b)
    bpy.ops.object.mode_set(mode="OBJECT")
    for i, w in enumerate(weights):
        for b, weight in w.items():
            if weight > 0:
                body.vertex_groups[b].add([i], weight, "REPLACE")
    body.parent = rig
    body.modifiers.new("Skin", "ARMATURE").object = rig
    bake(rig, points, parents, name, elevation)
    path = (
        Path.cwd()
        / "integration/cast"
        / (name + ("_low" if low else "") + ".glb")
    )
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        export_tangents=True,
        export_force_sampling=False,
        export_animation_mode="ACTIONS",
        export_image_format="AUTO",
    )
    orthogonalize(path)


for name in sys.argv[sys.argv.index("--") + 1 :]:
    for low in [False, True]:
        build(name, low)
