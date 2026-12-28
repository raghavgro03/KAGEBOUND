"""Run from repository root with blender -b -P blender/forge.py -- Ren"""

import bpy, sys, os, math, random
from math import sin, cos, pi, radians
from mathutils import Vector


def build(name, low=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(72)
    scene = bpy.context.scene
    # coat, lining, silk, hair, gem, height, breadth, train length
    coat, lining, silk, hair, gem, H, W, L = profiles[name]
    boss = name in list(profiles)[8:]
    gold, ink, ivory = "dca458", "201e2e", "ffebc6"
    skin = (
        "bf7652"
        if name in ("Goro", "Daichi", "Rengan")
        else "f2b88e" if not boss else "d7bbba"
    )
    bones = {}
    verts = []
    faces = []
    mats = {}
    colors = []
    weights = []
    uvs = []

    def joint(b, p, x, y, z):
        bones[b] = (p, (x, y, z))

    def tube(b, c, path, n=12, axis=2):
        # Each section contains centre xyz and two radii. Duplicate seam UVs per loop.
        n = max(4, n // 2) if low else n
        if c not in mats:
            m = bpy.data.materials.new(c)
            m.diffuse_color = tuple(
                (int(c[i : i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)
            ) + (1,)
            m.metallic = 0.68 if c == gold else 0.4 if c == gem else 0.03
            m.roughness = 0.28 if c in (gold, gem) else 0.66
            mats[c] = m
        start = len(verts)

        def face(f, uv):
            faces.append(f)
            colors.append(list(mats).index(c))
            uvs.extend(uv)

        for i, (x, y, z, w, d) in enumerate(path):
            for j in range(n):
                a = j * 2 * pi / n
                v = [0, 0, 0]
                v[(axis + 1) % 3] = w * cos(a)
                v[(axis + 2) % 3] = d * sin(a)
                verts.append((x + v[0], y + v[1], z + v[2]))
                weights.append(b[i] if isinstance(b, list) else b)
                if i:
                    k = start + i * n + j
                    l = start + i * n + (j + 1) % n
                    face(
                        (k - n, l - n, l, k),
                        [
                            (u / n, t / (len(path) - 1))
                            for u, t in ((j, i - 1), (j + 1, i - 1), (j + 1, i), (j, i))
                        ],
                    )
        for row, order in ((0, reversed(range(n))), (len(path) - 1, range(n))):
            ids = list(order)
            face(
                [start + row * n + j for j in ids],
                [
                    (0.5 + 0.5 * cos(2 * pi * j / n), 0.5 + 0.5 * sin(2 * pi * j / n))
                    for j in ids
                ],
            )

    def oval(b, c, x, y, z, w, d, h):
        tube(
            b,
            c,
            [
                (x, y, z + h * sin(a), w * cos(a), d * cos(a))
                for a in [-1.53, -1, -0.5, 0, 0.5, 1, 1.53]
            ],
        )

    def band(b, c, x, z, w, d, h, y=0):
        tube(b, c, [(x, y, z - h / 2, w, d), (x, y, z + h / 2, w, d)])

    def cord(b, c, A, B, r, t=None):
        ax = max(range(3), key=lambda i: abs(A[i] - B[i]))
        parts = [(*A, r, r), (*B, t if t != None else r, t if t != None else r)]
        tube(b, c, sorted(parts, key=lambda p: p[ax]), 8, ax)

    joint("Root", None, 0, 0, 0)
    joint("Hips", "Root", 0, 0, 0.9)
    joint("Chest", "Hips", 0, 0, 1.04)
    joint("Head", "Chest", 0, 0, 1.49)
    joint("Eyes", "Head", 0, -0.1, 1.637)
    joint("Brow", "Head", 0, -0.1, 1.67)
    joint("Hair", "Head", 0, 0.09, 1.73)
    joint("Silk", "Chest", 0, 0.09, 1.44)
    joint("Mantle", "Chest", 0, 0.08, 1.34)
    joint("Weapon", "Hand.R", -0.39, -0.15, 0.87)
    tube(
        ["Hips", "Hips", {"Hips": 0.55, "Chest": 0.45}, "Chest", "Chest", "Chest"],
        coat,
        [
            (0, 0, z, w, d)
            for z, w, d in [
                (0.82, 0.2, 0.14),
                (0.94, 0.17, 0.12),
                (1.04, 0.157, 0.116),
                (1.26, 0.214, 0.145),
                (1.38, 0.24, 0.126),
                (1.46, 0.09, 0.08),
            ]
        ],
        20,
    )
    band("Chest", skin, 0, 1.48, 0.068, 0.064, 0.2)
    for s in [-1, 1]:
        for i, c in enumerate([lining, ivory, gold]):
            cord(
                "Chest",
                c,
                (s * (0.112 - i * 0.013), -0.065, 1.444),
                (-s * (0.13 + i * 0.014), -0.138, 1.066),
                [0.042, 0.018, 0.006][i],
            )
    for i, c in enumerate([gold, ink, lining, silk, ink, gold]):
        band("Hips", c, 0, 0.944 + i * 0.022, 0.19, 0.141, 0.024)
    for i in range(13):
        a = (i - 6) * 0.21
        oval("Hips", gold, 0.19 * sin(a), -0.142 * cos(a), 1, 0.008, 0.008, 0.009)
    oval("Hips", gold, 0, -0.15, 1, 0.045, 0.018, 0.045)
    oval("Hips", gem, 0, -0.167, 1, 0.026, 0.009, 0.026)
    for s in (-1, 1):
        for i, c in enumerate((lining, ivory, gold)):
            cord(
                "Chest",
                c,
                (s * (0.128 - i * 0.019), -0.135, 1.418),
                (-s * (0.092 + i * 0.018), -0.155, 1.07),
                (0.034, 0.015, 0.005)[i],
            )
        for i in range(4):
            z = 1.095 + i * 0.054
            oval("Chest", coat, s * 0.119, -0.115, z, 0.068, 0.026, 0.036)
            oval("Chest", gold, s * 0.135, -0.14, z, 0.007, 0.007, 0.007)
        for i in range(1 if name == "Ren" else 3):
            x = s * (0.048 + 0.063 * i)
            z = 0.52 + 0.07 * i + (0.06 if s == 1 else 0) - 0.45 * L
            tube(
                "Hips",
                coat if i != 1 else lining,
                [
                    (x * 1.56, -0.21, z, 0.048, 0.012),
                    (x * 1.25, -0.205, 0.72, 0.055, 0.026),
                    (x, -0.116, 0.96, 0.041, 0.022),
                ],
                8,
            )
            cord("Hips", gold, (x * 1.56, -0.222, z + 0.01), (x, -0.148, 0.94), 0.004)
    # Tapered jaw and swept fringe
    tube(
        "Head",
        skin,
        [
            (0, y, z, w, d)
            for z, y, w, d in [
                (1.5, -0.064, 0.034, 0.041),
                (1.545, -0.03, 0.087, 0.093),
                (1.61, 0, 0.116, 0.129),
                (1.7, 0.004, 0.122, 0.124),
                (1.78, 0, 0.08, 0.08),
            ]
        ],
        24,
    )
    cord("Head", skin, (0, -0.126, 1.64), (0, -0.147, 1.594), 0.007, 0.014)
    oval("Head", "8d4044", 0, -0.124, 1.564, 0.026, 0.004, 0.003)
    oval("Head", hair, 0, 0.023, 1.708, 0.144, 0.144, 0.132)
    for s in [-1, 1]:
        oval("Head", skin, s * 0.115, 0, 1.61, 0.022, 0.022, 0.038)
        oval("Head", gold, s * 0.126, -0.012, 1.574, 0.009, 0.01, 0.017)
        x = s * (0.049 + 0.003 * (list(profiles).index(name) % 4))
        oval("Eyes", ink, x, -0.119, 1.637, 0.037, 0.011, 0.014)
        oval("Eyes", ivory, x, -0.122, 1.634, 0.032, 0.011, 0.01)
        oval("Eyes", gem, x, -0.132, 1.636, 0.011, 0.005, 0.011)
        oval("Eyes", ink, x, -0.136, 1.637, 0.005, 0.003, 0.008)
        cord(
            "Brow",
            hair,
            (s * 0.019, -0.126, 1.655),
            (s * 0.084, -0.104, 1.674 + (0 if boss else 0.018 * (W - 1))),
            0.007,
            0.004,
        )
        for i in range(10):
            a = i * 0.31
            x = s * 0.135 * cos(a)
            y = 0.016 + 0.135 * sin(a)
            tube(
                "Head",
                hair,
                [
                    (x * 1.24, y * 1.21, 1.46 + random.random() * 0.14, 0.001, 0.001),
                    (x, y, 1.68, 0.042, 0.042),
                    (x * 0.46, y * 0.58, 1.805, 0.038, 0.036),
                ],
                8,
            )
    for i in range(-5, 6):
        x = i * 0.023
        tube(
            "Head",
            hair if i % 3 else lining,
            [
                (
                    x - 0.046,
                    -0.139 + abs(x) * 0.29,
                    1.65 + random.random() * 0.055,
                    0.001,
                    0.001,
                ),
                (x, -0.119 + abs(x) * 0.25, 1.742, 0.034, 0.024),
                (x + 0.03, -0.047, 1.804, 0.026, 0.026),
            ],
            8,
        )
    if name in ("Goro", "Daichi", "Sora"):
        oval("Head", hair, 0, 0.06, 1.825, 0.071, 0.069, 0.079)
    oval("Hair", gold, 0, 0.109, 1.79, 0.068, 0.067, 0.064)
    for i in range(0 if name in ("Goro", "Daichi", "Sora") else 12):
        a = i * pi / 6
        tube(
            "Hair",
            hair,
            [
                (0.04 * sin(a), 0.095, 1.79, 0.04, 0.04),
                (0.09 * sin(a), 0.21, 1.79 + 0.097 * cos(a), 0.057, 0.057),
                (0.131 * sin(a), 0.283, 1.69 + 0.08 * cos(a), 0.04, 0.038),
                (
                    0.19 * sin(a) + 0.08,
                    0.31 + random.random() * 0.12,
                    1.52 - L + random.random() * 0.21,
                    0.002,
                    0.002,
                ),
            ],
            8,
            1,
        )
    for i in range(3):
        oval("Chest", silk, 0, 0, 1.421 + i * 0.031, 0.183 - i * 0.01, 0.157, 0.048)
    for s in [-1, 1]:
        tube(
            "Silk",
            silk,
            [
                (
                    0.06 * s + t * (0.24 * s - 0.11),
                    0.09 + t * (0.5 + 0.1 * s),
                    1.45 + 0.068 * sin(7 * t + s) - t * (0.14 + L),
                    0.055 * (1 - 0.55 * t),
                    0.013,
                )
                for t in [i / 12 for i in range(13)]
            ],
            8,
            1,
        )
        side = ".R" if s < 0 else ".L"
        arm, elbow, hand, leg, knee, foot = [
            a + side for a in ("Arm", "Elbow", "Hand", "Leg", "Knee", "Foot")
        ]
        x = s * 0.116
        joint(leg, "Hips", x, 0, 0.9)
        joint(knee, leg, x, -0.025, 0.47)
        joint(foot, knee, x, 0, 0.13)
        joint(arm, "Chest", s * 0.238, 0, 1.36)
        joint(elbow, arm, s * 0.356, 0, 1.1)
        joint(hand, elbow, s * 0.39, -0.15, 0.87)
        tube(
            [knee, knee, {knee: 0.6, leg: 0.4}, leg, leg, leg],
            lining,
            [
                (x, 0, z, w, w * 1.1)
                for z, w in [
                    (0.36, 0.069),
                    (0.43, 0.094),
                    (0.47, 0.11),
                    (0.55, 0.133),
                    (0.76, 0.119),
                    (0.935, 0.103),
                ]
            ],
        )
        if name != "Ren":
            tube(
                leg,
                coat,
                [
                    (x * 1.35, 0, 0.61 - L * 0.48, 0.154, 0.2),
                    (x, 0, 0.88, 0.137, 0.157),
                    (x, 0, 0.98, 0.089, 0.126),
                ],
            )
            for i, c in enumerate([gold, silk]):
                band(leg, c, x * 1.35, 0.62 - L * 0.48 + i * 0.019, 0.156, 0.203, 0.011)
        band(knee, ink, x, 0.279, 0.078, 0.086, 0.33)
        for i in range(7):
            band(
                knee,
                gold if i in (0, 6) else lining,
                x,
                0.15 + 0.044 * i,
                0.081,
                0.089,
                0.018,
            )
        oval(foot, ink, x, -0.055, 0.089, 0.087, 0.154, 0.081)
        band(foot, lining, x, 0.036, 0.09, 0.157, 0.04, -0.055)
        cord(arm, coat, (s * 0.22, 0, 1.36), (s * 0.355, 0, 1.08), 0.105, 0.118)
        oval(arm, coat, s * 0.235, 0, 1.353, 0.116, 0.12, 0.094)
        for i in range(0 if name == "Ren" else 3 if W < 1.13 else 5):
            for dz, c in [(0, gold), (0.013, lining)]:
                band(
                    arm,
                    c,
                    s * (0.265 + i * 0.022),
                    1.369 - i * 0.045 + dz,
                    0.119,
                    0.139,
                    0.029,
                )
            for j in [-1, 1]:
                oval(
                    arm,
                    gold,
                    s * (0.265 + i * 0.022) + 0.048 * j,
                    -0.129,
                    1.38 - i * 0.045,
                    0.009,
                    0.009,
                    0.009,
                )
        A = Vector((s * 0.356, 0, 1.1))
        B = Vector((s * 0.39, -0.15, 0.87))
        cord(elbow, ink, A, B, 0.081, 0.047)
        for i in range(6):
            p = A.lerp(B, 0.2 + i * 0.14)
            band(
                elbow,
                gold if i % 4 == 1 else lining,
                p.x,
                p.z,
                0.081 - i * 0.005,
                0.093 - i * 0.005,
                0.024,
                p.y,
            )
        oval(hand, skin, *B, 0.054, 0.062, 0.063)
        for i in range(4):
            oval(
                hand,
                skin,
                B.x - s * 0.02,
                -0.195,
                0.834 + 0.022 * i,
                0.036,
                0.023,
                0.012,
            )
        oval(hand, skin, B.x - s * 0.04, -0.162, 0.895, 0.023, 0.037, 0.02)
    if name == "Ren":
        linen, leather = "dac19a", "55342b"
        # Crossed linen underlayer and short open haori.
        tube(
            "Chest",
            linen,
            [
                (0, -0.057, 1.057, 0.167, 0.104),
                (0, -0.042, 1.21, 0.183, 0.136),
                (0, -0.018, 1.39, 0.14, 0.132),
            ],
        )
        for s in [-1, 1]:
            tube(
                "Chest",
                coat,
                [
                    (s * 0.202, -0.028, 1.076, 0.096, 0.148),
                    (s * 0.181, -0.048, 1.214, 0.087, 0.144),
                    (s * 0.134, -0.034, 1.386, 0.106, 0.121),
                ],
            )
            for i in range(2):
                cord(
                    "Chest",
                    ink if not i else gold,
                    (s * (0.071 + i * 0.013), -0.164, 1.39),
                    (s * (0.121 + i * 0.015), -0.185, 1.085),
                    0.016 if not i else 0.004,
                )
            for j in range(3):
                a = j * 2 * pi / 3
                oval(
                    "Chest",
                    gold,
                    s * 0.156 + 0.017 * sin(a),
                    -0.189,
                    1.316 + 0.017 * cos(a),
                    0.012,
                    0.008,
                    0.013,
                )
            arm = "Arm.R" if s < 0 else "Arm.L"
            shin = "Knee.R" if s < 0 else "Knee.L"
            leg = "Leg.R" if s < 0 else "Leg.L"
            # Wide sleeves with a wave pattern at the cuff.
            tube(
                arm,
                coat,
                [
                    (s * 0.339, 0, 1.137, 0.171, 0.177),
                    (s * 0.299, 0, 1.232, 0.152, 0.162),
                    (s * 0.245, 0, 1.386, 0.117, 0.127),
                ],
            )
            for i in range(36):
                a = i * pi / 18
                oval(
                    arm,
                    linen,
                    s * 0.333 + 0.162 * cos(a),
                    0.169 * sin(a),
                    1.18 + 0.016 * sin(6 * a),
                    0.018,
                    0.017,
                    0.009,
                )
            band(arm, linen, s * 0.341, 1.13, 0.173, 0.179, 0.016)
            # Pleated trousers and helical gaiter wraps.
            tube(
                leg,
                lining,
                [
                    (s * 0.116, 0, 0.433, 0.089, 0.098),
                    (s * 0.136, 0, 0.513, 0.144, 0.156),
                    (s * 0.141, 0, 0.78, 0.154, 0.177),
                    (s * 0.11, 0, 0.934, 0.123, 0.129),
                ],
            )
            for i in range(64):

                def wrap(j):
                    a = j * pi / 8
                    return (
                        s * 0.116 + 0.09 * cos(a),
                        0.098 * sin(a),
                        0.163 + 0.0043 * j,
                    )

                cord(shin, linen, wrap(i), wrap(i + 1), 0.017)
            for j in range(3):
                band(shin, leather, s * 0.116, 0.163 + 0.021 * j, 0.106, 0.112, 0.014)
            for i in range(7):
                tube(
                    "Hair",
                    hair,
                    [
                        (s * (0.13 + 0.015 * i), 0.27, 1.72 + 0.021 * i, 0.001, 0.001),
                        (s * 0.129, 0.213, 1.879, 0.032, 0.029),
                        (s * 0.065, 0.165, 1.943, 0.024, 0.021),
                        (0, 0.105, 1.799, 0.008, 0.008),
                    ],
                    8,
                    1,
                )
        for i in range(3):
            cord(
                "Chest",
                leather if i == 0 else linen,
                (-0.096, -0.176, 1.382 - i * 0.037),
                (0.094, -0.186, 1.21 - i * 0.037),
                0.008,
            )
        for j in range(4):
            band(
                "Hips",
                linen if j % 2 else leather,
                0,
                0.968 + j * 0.024,
                0.212,
                0.166,
                0.022,
            )
        oval("Hips", leather, -0.201, -0.142, 0.91, 0.074, 0.059, 0.088)
        oval("Hips", "a57746", -0.201, -0.17, 0.921, 0.069, 0.044, 0.06)
        oval("Hips", gold, -0.201, -0.215, 0.92, 0.014, 0.008, 0.014)
    if name in ("Goro", "Daichi", "Rengan"):
        for i in range(-5, 6):
            x = i * 0.015
            cord(
                "Head",
                hair,
                (x, -0.116, 1.558),
                (x * 0.86, -0.136, 1.437 + 0.016 * abs(i)),
                0.022,
                0.002,
            )
        for s in [-1, 1]:
            for j in range(4):
                band(
                    "Chest", lining, 0, 1.08 + j * 0.064, 0.21 + j * 0.009, 0.166, 0.051
                )
                for k in range(4):
                    x = 0.046 * k
                    oval(
                        "Chest",
                        gold,
                        s * x,
                        -0.17 + 0.044 * k * k / 9,
                        1.08 + j * 0.064,
                        0.009,
                        0.008,
                        0.009,
                    )
    if name in ("Sora", "Kuroha"):
        tube(
            "Head",
            lining,
            [
                (0, 0, 1.727, 0.269, 0.252),
                (0, 0, 1.733, 0.284, 0.27),
                (0, 0, 1.889, 0.04, 0.04),
            ],
            32,
        )
        band("Head", gold, 0, 1.728, 0.284, 0.27, 0.009)
    if name in ("Aya", "Yuki", "Hana", "Akio") or boss:
        for s in [-1, 1]:
            for i in range(4):
                x = s * (0.08 + 0.038 * i)
                z = 0.13 + 0.067 * i
                tube(
                    "Hips",
                    coat if i % 2 else silk,
                    [
                        (x * 1.8, 0.12, z, 0.079, 0.132),
                        (x * 1.42, 0.061, 0.56, 0.068, 0.135),
                        (x * 0.76, 0.04, 0.978, 0.063, 0.098),
                    ],
                )
                cord("Hips", gold, (x * 1.8, 0.002, z), (x * 0.76, -0.066, 0.97), 0.005)
        for i in range(7):
            a = pi * i / 6
            cord(
                "Head",
                gold,
                (0.132 * cos(a), 0, 1.73 + 0.075 * sin(a)),
                (0.19 * cos(a), 0, 1.75 + 0.17 * sin(a)),
                0.022,
                0.001,
            )
    if name in ("Hana", "Suzu", "Aya", "Yuki", "Akio"):
        for x, y, z, b in [
            (0.133, -0.073, 1.746, "Head"),
            (-0.141, -0.113, 1.016, "Hips"),
            (0.23, -0.139, 1.35, "Arm.L"),
        ]:
            for i in range(6):
                a = i * pi / 3
                oval(
                    b,
                    gem,
                    x + 0.036 * sin(a),
                    y,
                    z + 0.036 * cos(a),
                    0.021,
                    0.016,
                    0.024,
                )
            oval(b, gold, x, y - 0.013, z, 0.024, 0.014, 0.024)
    if name in ("Goro", "Daichi"):
        if name == "Daichi":
            for j in range(23):
                a = j * pi / 11.5
                oval(
                    "Chest",
                    "502b20",
                    0.215 * sin(a),
                    -0.195 * cos(a),
                    1.4 - 0.126 * cos(a),
                    0.031,
                    0.031,
                    0.032,
                )
        else:
            for j in range(10):
                cord(
                    "Head",
                    "bf4627",
                    (0, 0.012 * j, 1.78),
                    (0.05 * sin(j), 0.09 + 0.02 * j, 1.98 - 0.009 * j),
                    0.052,
                    0.002,
                )
    if name in ("Hana", "Aya"):
        for s in [-1, 1]:
            x = s * 0.14
            if name != "Aya":
                oval("Head", hair, x, 0.04, 1.784, 0.082, 0.084, 0.086)
            for j in range(6):
                a = j * pi / 3
                oval(
                    "Head",
                    silk,
                    x + 0.036 * sin(a),
                    -0.061,
                    1.75 + 0.036 * cos(a),
                    0.025,
                    0.022,
                    0.025,
                )
            oval("Head", gold, x, -0.085, 1.75, 0.018, 0.018, 0.019)
            for j in range(7):
                oval("Head", gold, x, -0.054, 1.715 - j * 0.025, 0.009, 0.009, 0.013)
            if name == "Aya":
                for j in range(5):
                    tube(
                        "Hair",
                        hair,
                        [
                            (
                                s * (0.16 + 0.024 * j + 0.066 * sin(t * 7)),
                                0.13 + t * 0.21,
                                1.72 - t * (1 - 0.06 * j),
                                0.033 * (1 - t),
                                0.029 * (1 - t),
                            )
                            for t in [i / 13 for i in range(12, -1, -1)]
                        ],
                    )
    if name in ("Yuki", "Akio"):
        for s in [-1, 1]:
            for i in range(5):
                cord(
                    "Head",
                    gold if name == "Akio" else gem,
                    (s * 0.108, 0, 1.7),
                    (s * (0.15 + i * 0.018), 0.07, 1.97 - 0.056 * i),
                    0.023,
                    0.001,
                )
            tube(
                "Silk",
                coat,
                [
                    (s * 0.235, 0.26, 0.17, 0.21, 0.022),
                    (s * 0.175, 0.2, 1, 0.172, 0.04),
                    (s * 0.124, 0.07, 1.44, 0.132, 0.065),
                ],
            )
    if name == "Sora":
        for j in range(7):
            cord(
                "Head",
                hair,
                (-0.06, 0, 1.76),
                (0.29, 0.09 + j * 0.023, 1.94 - j * 0.036),
                0.064,
                0.001,
            )
        for j in range(3):
            cord(
                "Chest",
                lining,
                (-0.26, 0.14, 1.17),
                (0.36, 0.15, 1.58 + j * 0.04),
                0.027,
            )
    if name == "Hana":
        for j in range(13):
            a = j * pi / 6.5
            x = 0.248 * sin(a)
            y = 0.2 * cos(a)
            tube(
                "Hips",
                silk,
                [
                    (x * 1.46, y * 1.46, 0.48 + 0.1 * cos(5 * a), 0.005, 0.005),
                    (x * 1.3, y * 1.3, 0.65, 0.079, 0.056),
                    (x * 0.66, y * 0.66, 0.99, 0.04, 0.03),
                ],
            )
    if not boss:
        weapon(name, cord, tube, oval, gold, ink, gem)
    if boss:
        transform(name, joint, cord, tube, oval, gold, coat, silk, gem)
        mantle_details(name, joint, cord, tube, oval, gold, coat, silk, gem)
    # Adjust head contours separately from the overall scale.
    for i, (x, y, z) in enumerate(verts):
        if weights[i] == "Head" and abs(x) < 0.125 and 1.49 < z < 1.615:
            verts[i] = (x * (1 + (W - 1) * (1.615 - z) * 5), y, z)
        if weights[i] == "Hips" and z < 0.9 and y < -0.08:
            mix = min(0.93, (0.9 - z) * 3.2)
            weights[i] = {"Hips": 1 - mix, "Leg.R" if x < 0 else "Leg.L": mix}
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    for m in mats.values():
        mesh.materials.append(m)
    for p, c in zip(mesh.polygons, colors):
        p.material_index = c
        p.use_smooth = len(p.vertices) == 4
    uv = mesh.uv_layers.new()
    for loop, v in zip(uv.data, uvs):
        loop.uv = v
    bpy.ops.object.armature_add(enter_editmode=True)
    rig = bpy.context.object
    rig.name = "Shrine"
    ed = rig.data.edit_bones
    ed.remove(ed[0])
    for b, (parent, pos) in bones.items():
        bone = ed.new(b)
        bone.head = pos
        bone.tail = Vector(pos) + Vector((0, 0, 0.08))
        obj.vertex_groups.new(name=b)
    for b, (parent, pos) in bones.items():
        if parent:
            ed[b].parent = ed[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for i, w in enumerate(weights):
        for b, f in (w if isinstance(w, dict) else {w: 1}).items():
            obj.vertex_groups[b].add([i], f, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Skin", "ARMATURE").object = rig
    rig.scale = (W, W, H)
    animate(rig, name, boss)
    path = os.path.abspath(
        "assets/characters/" + name + ("_low" if low else "") + ".glb"
    )
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_force_sampling=False,
        export_animation_mode="ACTIONS",
    )
    if not low and not os.getenv("SKIP_PREVIEWS"):
        render(scene, name)


def weapon(name, cord, tube, oval, g, k, c):
    if name == "Ren":
        # Match the hand position at the end of Sheathe and follow the blade curve.
        a = radians(16)
        x = -0.238 - 0.152 * cos(a) + 0.49 * sin(a)
        z = 1.36 - 0.152 * sin(a) - 0.49 * cos(a)

        def section(t, r):
            d = 0.16 + 0.92 * t
            rise = 0.115 * t * t
            angle = radians(170)
            return (
                x,
                -0.15 - d * cos(angle) - rise * sin(angle),
                z - d * sin(angle) + rise * cos(angle),
                r,
                r * 0.62,
            )

        tube("Hips", k, [section(i / 20, 0.046) for i in range(21)], 12, 1)
        for t in (0, 0.04, 0.16, 0.94, 0.98):
            tube("Hips", g, [section(t, 0.048), section(t + 0.018, 0.048)], 12, 1)
        cord("Hips", g, (-0.17, 0, 0.98), (x, 0.035, z), 0.019)

    for s in ([-1, 1] if name == "Aya" else [-1]):
        b = "Weapon" if s < 0 else "Hand.L"
        x = s * 0.39

        def line(y, end, r, col):
            cord(b, col, (x, y, 0.87), (x, end, 0.87), r)

        line(0.065, -0.285, 0.02, k)
        for i in range(9):
            line(0.064 - 0.038 * i, 0.057 - 0.038 * i, 0.021, g)
        line(-0.28, -0.303, 0.078, g)
        line(-0.302, -0.309, 0.056, c)
        if name == "Ren":
            for i in range(18):
                t = i / 18
                cord(
                    b,
                    "faf9ed",
                    (x, -0.31 - 0.92 * t, 0.854 + 0.115 * t * t),
                    (x, -0.31 - 0.92 * (t + 1 / 18), 0.854 + 0.115 * (t + 1 / 18) ** 2),
                    0.005,
                )
            for i in range(8):
                a = pi * i / 4
                oval(
                    b,
                    g,
                    x + 0.081 * sin(a),
                    -0.293,
                    0.87 + 0.081 * cos(a),
                    0.017,
                    0.012,
                    0.017,
                )
        if name == "Daichi":
            line(-0.3, -0.9, 0.03, k)
            for z in [0.72, 0.79, 0.87, 0.95, 1.02]:
                oval(b, g if z in (0.79, 0.95) else k, x, -0.86, z, 0.112, 0.128, 0.077)
        elif name == "Sora":
            line(-0.3, -0.78, 0.021, g)
            for i in range(14):

                def pt(t):
                    return (x, -0.78 - 0.17 * sin(t), 0.7 + 0.17 * cos(t))

                cord(b, c, pt(i * 0.24), pt((i + 1) * 0.24), 0.045 - i * 0.0028)
        else:
            length = 0.57 if name == "Aya" else 0.92
            for dz, col, w in [
                (0, c, 0.058 if name == "Goro" else 0.029),
                (0.026, g, 0.006),
            ]:
                tube(
                    b,
                    col,
                    [
                        (
                            x,
                            -0.31 - length * t,
                            0.87 + dz + 0.115 * t * t,
                            w * (1 - 0.99 * t**10),
                            0.01 * (1 - 0.9 * t),
                        )
                        for t in [i / 20 for i in range(20, -1, -1)]
                    ],
                    4,
                    1,
                )
        for i in range(8):
            a = i * pi / 4
            oval(
                b,
                c,
                x + 0.065 * sin(a),
                -0.302,
                0.87 + 0.065 * cos(a),
                0.016,
                0.017,
                0.016,
            )


def animate(rig, name, boss):
    rig.animation_data_create()
    clips = dict(
        Idle=72,
        Walk=28,
        Jog=20,
        Sprint=16,
        Jump=24,
        Land=12,
        TurnLeft=18,
        TurnRight=18,
        StrafeLeft=24,
        StrafeRight=24,
        Backstep=22,
        Draw=24,
        Sheathe=24,
        Light=14,
        Heavy=32,
        Combo=48,
        Block=24,
        PerfectParry=14,
        DodgeLeft=16,
        DodgeRight=16,
        RollForward=24,
        RollBack=24,
        RollLeft=24,
        RollRight=24,
        Hit=14,
        Stagger=28,
        Death=36,
        Revive=36,
        Cast=36,
        Victory=54,
    )
    clips[name + "Ultimate"] = 60
    if boss:
        clips["Transform"] = 60
    for clip, duration in clips.items():
        action = bpy.data.actions.new(clip)
        action.use_fake_user = True
        rig.animation_data.action = action
        for i in range(17):
            t = i / 16
            wave = sin(t * pi * 2)
            pulse = sin(t * pi) ** 2
            angles = {}
            scales = {}
            lift = 0
            offset = 0

            def rot(b, x=0, y=0, z=0):
                angles[b] = (x, y, z)

            rot("Chest", 2 * wave)
            rot("Head", -2 * wave, 3 * wave)
            rot("Hair", 8 * sin(t * 2 * pi + 0.5))
            rot("Silk", 10 * wave, 12 * wave)
            scales["Eyes"] = (1, 0.06 if i == 11 else 1, 1)
            rot("Weapon", 8 if name in ("Daichi", "Goro") else 28)
            if clip in [
                "Walk",
                "Jog",
                "Sprint",
                "StrafeLeft",
                "StrafeRight",
                "Backstep",
            ]:
                power = {"Jog": 42, "Sprint": 59}.get(clip, 27)
                side = 1 if clip == "StrafeLeft" else -1 if clip == "StrafeRight" else 0
                lift = 0.035 * wave**2
                rot("Chest", -power * 0.24, 7 * wave)
                for s, d in [(-1, ".R"), (1, ".L")]:
                    a = s * wave * (-1 if clip == "Backstep" else 1)
                    rot(
                        "Leg" + d,
                        -power * a * (1 - abs(side) * 0.8) - 10,
                        0,
                        side * a * 27,
                    )
                    rot("Knee" + d, 12 + power * max(0, -s * cos(t * pi * 2)))
                    rot("Arm" + d, power * a * 0.7)
                    rot("Elbow" + d, -power * 0.63)
            elif clip in ("Jump", "Land", "DodgeLeft", "DodgeRight"):
                lift = (0.34 if clip == "Jump" else -0.13) * pulse
                offset = (
                    0.44
                    if clip == "DodgeLeft"
                    else -0.44 if clip == "DodgeRight" else 0
                ) * pulse
                for d in [".R", ".L"]:
                    rot("Leg" + d, -47 * pulse)
                    rot("Knee" + d, 76 * pulse)
                    rot("Arm" + d, 34 * pulse)
                rot("Chest", -24 * pulse)
            elif clip.startswith("Turn"):
                rot("Hips", 0, (65 if clip.endswith("Left") else -65) * pulse)
            elif clip.startswith("Roll"):
                rot("Hips", 360 * t * (1 if clip.endswith("Back") else -1))
                if clip in ("RollLeft", "RollRight"):
                    rot("Hips", 0, 0, 360 * t * (1 if clip == "RollLeft" else -1))
                lift = -0.18 * pulse
                for d in [".R", ".L"]:
                    rot("Leg" + d, -94 * pulse)
                    rot("Knee" + d, 120 * pulse)
                rot("Chest", -54 * pulse)
                rot("Weapon", 28 + 65 * pulse)
            elif clip in ("Death", "Revive"):
                f = t if clip == "Death" else 1 - t
                rot("Hips", 88 * f)
                rot("Weapon", 28 - 125 * f)
                lift = -0.76 * f
                scales["Eyes"] = (1, 1 - 0.97 * f, 1)
            elif clip in ("Draw", "Sheathe"):
                f = 1 - t if clip == "Draw" else t
                rot("Arm.R", -36 * pulse, 0, 16 * f)
                rot("Weapon", 28 + 142 * f, 0, -16 * f)
                rot("Chest", 0, 22 * pulse)
            elif clip in ("Hit", "Stagger"):
                rot("Chest", (24 if clip == "Hit" else -49) * pulse, 14 * wave)
                rot("Head", 22 * pulse)
            elif clip != "Idle":
                strike = clip in ("Combo", "Heavy", "Light")
                f = sin(pi * t * (3 if clip == "Combo" else 1)) ** 2
                twist = sin(t * pi * (6 if clip == "Combo" else 2))
                if strike:
                    rot("Chest", -14 * f, twist * (51 if clip == "Heavy" else 34))
                    rot("Arm.R", -f * (138 if clip == "Heavy" else 85), 0, 28 * twist)
                    rot("Weapon", -25 + 56 * twist + 66 * f)
                    rot("Arm.L", 32 * f)
                elif clip in ("Block", "PerfectParry"):
                    u = min(1, pulse * 4) if clip == "Block" else pulse
                    rot("Arm.R", -52 * u, 0, -24 * u)
                    rot("Weapon", -25 + 32 * u, 0, 48 * u)
                    rot("Arm.L", -62 * u)
                else:
                    idx = list(profiles).index(name)
                    ultimate = clip.endswith("Ultimate")
                    rot(
                        "Chest",
                        -12 * wave,
                        (360 * t if ultimate and idx % 2 == 0 else 33 * wave),
                    )
                    rot(
                        "Arm.R",
                        -(146 if clip == "Victory" else 96) * pulse,
                        0,
                        (idx * 11 if ultimate else 25) * pulse,
                    )
                    rot(
                        "Arm.L", -98 * pulse if clip != "Victory" else 0, 0, -47 * pulse
                    )
                    rot("Weapon", -25 + 85 * pulse)
                    if ultimate:
                        lift = 0.06 * idx * pulse
                        if name == "Ren":
                            rot("Arm.R", -128 * f, 0, 43 * wave)
                            rot("Weapon", 28 + 95 * wave)
                            rot("Knee.L", 65 * pulse)
                            lift = 0.28 * pulse
                        elif name == "Aya":
                            rot("Arm.L", -96 * pulse, 0, -86 * wave)
                            rot("Arm.R", -96 * pulse, 0, 86 * wave)
                        elif name in ("Goro", "Daichi"):
                            slam = sin(pi * t**0.65) ** 2
                            rot("Arm.R", -166 * slam)
                            rot("Chest", -36 * pulse, 25 * wave)
                            rot("Knee.R", 48 * pulse)
                        elif name == "Sora":
                            rot("Hips", 0, -360 * t)
                            rot("Leg.R", -75 * pulse)
                        elif name == "Hana":
                            rot("Arm.L", -35 * pulse, 0, -105 * pulse)
                            rot("Arm.R", -35 * pulse, 0, 105 * pulse)
                        elif name == "Yuki":
                            rot("Arm.L", -155 * pulse)
                            rot("Arm.R", -22 * pulse, 0, 55 * pulse)
                        elif name == "Akio":
                            rot("Arm.R", -173 * pulse)
                            rot("Weapon", 70 * pulse)
                            rot("Head", 26 * pulse)
                    if clip == "Transform":
                        bloom = t * t * (3 - 2 * t)
                        scales["Mantle"] = (
                            1 + 1.6 * bloom,
                            1 + 0.68 * bloom,
                            1 + bloom,
                        )
                        rot(
                            "Mantle",
                            10 * wave,
                            0,
                            (360 * t if name in ("Kagami", "Rengan") else 12 * wave),
                        )
                        rot("Arm.R", -35 * pulse, 0, 68 * bloom)
                        rot("Arm.L", -35 * pulse, 0, -68 * bloom)
                        lift = 0.16 * bloom
                rot("Brow", 0, 0, 13 * f)
            for b in rig.pose.bones:
                b.rotation_mode = "XYZ"
                b.rotation_euler = [radians(v) for v in angles.get(b.name, (0, 0, 0))]
                b.scale = scales.get(b.name, (1, 1, 1))
                b.location = (offset, lift, 0) if b.name == "Hips" else (0, 0, 0)
                for prop in ("rotation_euler", "location", "scale"):
                    if prop == "location" and b.name != "Hips":
                        continue
                    if prop == "scale" and b.name not in ("Eyes", "Mantle"):
                        continue
                    b.keyframe_insert(prop, frame=1 + round(duration * t))
    rig.animation_data.action = bpy.data.actions["Idle"]
    bpy.context.scene.frame_set(1)


def render(scene, name):
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 8
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 800
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.color = (0.23, 0.25, 0.34)
    for loc, power in [((-3, -4, 5), 480), ((2, 2, 3), 580)]:
        bpy.ops.object.light_add(type="AREA", location=loc)
        light = bpy.context.object
        light.data.energy = power
        light.data.size = 3
        light.rotation_euler = (
            (Vector((0, 0, 1)) - light.location).to_track_quat("-Z", "Y").to_euler()
        )
    bpy.ops.object.camera_add(location=(-2, -5, 2.25))
    cam = scene.camera = bpy.context.object
    cam.rotation_euler = (
        (Vector((0, 0, 1)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 3.25 if name in list(profiles)[8:] else 2.65
    os.makedirs("characters/previews", exist_ok=True)
    scene.render.filepath = os.path.abspath("characters/previews/" + name + ".png")
    bpy.ops.render.render(write_still=True)


def mantle_details(name, joint, cord, tube, oval, gold, coat, silk, gem):
    b = "Mantle"

    def arc(x, y, z, r, c, w):
        def pt(i):
            a = i * pi / 16
            return (x + r * sin(a), y, z + r * cos(a))

        for i in range(32):
            cord(b, c, pt(i), pt(i + 1), w)

    def eye(x, y, z, r):
        oval(b, gold, x, y, z, r, 0.025, r * 0.64)
        oval(b, gem, x, y - 0.025, z, r * 0.73, 0.016, r * 0.5)
        oval(b, "170d23", x, y - 0.041, z, r * 0.19, 0.009, r * 0.42)

    if name in ("Shion", "Rengan", "Kagami"):
        arc(0, 0.3, 1.55, 0.44, gold, 0.016)
        for i in range(12):
            a = i * pi / 6
            x = 0.45 * sin(a)
            z = 1.55 + 0.45 * cos(a)
            if name == "Kagami":
                tube(
                    b,
                    gem,
                    [
                        (x, 0.23, z - 0.13, 0.002, 0.002),
                        (x, 0.23, z, 0.074, 0.033),
                        (x, 0.23, z + 0.13, 0.002, 0.002),
                    ],
                    4,
                )
            elif name == "Rengan":
                eye(x, 0.24, z, 0.081)
            else:
                cord(
                    b,
                    coat,
                    (x, 0.29, z),
                    (1.55 * x, 0.28, 1.55 + 0.71 * cos(a)),
                    0.061,
                    0.001,
                )
        if name == "Shion":
            oval(b, "150b25", 0, 0.26, 1.95, 0.16, 0.07, 0.16)
            arc(0, 0.2, 1.95, 0.17, gem, 0.011)
    for s in (-1, 1):
        if name == "Kuroha":
            for i in range(15):
                t = i / 14
                tube(
                    b,
                    coat if i % 3 else silk,
                    [
                        (s * (0.36 + 0.44 * t), 0.18, 1.07 + 0.94 * t, 0.001, 0.002),
                        (s * (0.24 + 0.31 * t), 0.2, 1.47 + 0.31 * t, 0.073, 0.042),
                        (s * 0.12, 0.14, 1.38, 0.034, 0.031),
                    ],
                    8,
                )
        elif name == "Sakuya":
            for j in [-1, 1]:
                for i in range(12):
                    a = i * 0.15
                    x = s * (0.17 + 0.43 * sin(a))
                    z = 1.44 + j * (0.045 + 0.46 * cos(a))
                    cord(b, silk, (s * 0.1, 0.17, 1.42), (x, 0.19, z), 0.041, 0.025)
                    oval(b, gem, x, 0.153, z, 0.021, 0.016, 0.022)
                eye(s * 0.36, 0.12, 1.43 + j * 0.23, 0.085)
        elif name == "Nuime":
            for i in range(4):
                a = (s * 0.12, 0.12, 1.38)
                m = (s * (0.37 + 0.095 * i), 0.18, 1.93 - 0.29 * i)
                end = (m[0] + s * 0.15, 0.04, m[2] - 0.48)
                cord(b, coat, a, m, 0.04, 0.031)
                oval(b, gold, *m, 0.044, 0.044, 0.044)
                cord(b, coat, m, end, 0.047, 0.002)
                cord(b, gem, end, (s * 0.19, 0.03, 1.1), 0.003)
        elif name == "Ibara":
            for j in range(5):
                path = []
                for i in range(13):
                    t = i / 12
                    x = s * (0.12 + 0.13 * j * t + 0.074 * sin(7 * t + j))
                    z = 1.36 + t * (0.74 - 0.35 * j)
                    path.append(
                        (x, 0.14, z, 0.046 * (1 - t) + 0.003, 0.04 * (1 - t) + 0.003)
                    )
                    if i % 2:
                        cord(
                            b,
                            silk,
                            (x, 0.14, z),
                            (x + s * 0.088, 0.1, z + 0.11),
                            0.025,
                            0.001,
                        )
                tube(b, coat, path)
        elif name == "Suzu":
            for i in range(5):
                x = s * (0.2 + 0.09 * i)
                z = 1.14 + 0.13 * i
                cord(b, silk, (s * 0.13, 0.11, 1.5), (x, 0.12, z + 0.18), 0.012)
                tube(
                    b,
                    gold,
                    [
                        (x, 0.12, z, 0.092, 0.092),
                        (x, 0.12, z + 0.035, 0.073, 0.074),
                        (x, 0.12, z + 0.135, 0.053, 0.053),
                        (x, 0.12, z + 0.16, 0.009, 0.009),
                    ],
                )
                oval(b, gem, x, 0.12, z, 0.03, 0.03, 0.03)
        elif name == "Shion":
            for i in range(6):
                tube(
                    b,
                    silk if i % 2 else coat,
                    [
                        (
                            s * (0.13 + 0.056 * i + 0.08 * sin(t * 7 + i)),
                            0.12,
                            1.48 - t,
                            0.044 * t + 0.002,
                            0.025,
                        )
                        for t in [k / 16 for k in range(16, -1, -1)]
                    ],
                )


def transform(name, joint, cord, tube, oval, g, c, silk, gem):
    b = "Mantle"
    if name == "Suzu":
        tube(
            b,
            g,
            [
                (0, 0.25, 1.58, 0.166, 0.12),
                (0, 0.25, 1.61, 0.15, 0.11),
                (0, 0.25, 1.82, 0.091, 0.08),
                (0, 0.25, 1.85, 0.04, 0.035),
            ],
            20,
        )
        oval(b, silk, 0, 0.25, 1.88, 0.046, 0.04, 0.046)
    if name == "Shion":
        oval(b, "130d21", 0, 0.22, 1.78, 0.158, 0.08, 0.158)
        for i in range(32):
            a = i * pi / 16
            oval(b, gem, 0.16 * sin(a), 0.21, 1.78 + 0.16 * cos(a), 0.023, 0.024, 0.023)
    if name == "Kagami":
        for i in range(16):
            a = i * pi / 8
            cord(
                b,
                gem,
                (0.28 * sin(a), 0.21, 1.34 + 0.29 * cos(a)),
                (0.52 * sin(a), 0.21, 1.34 + 0.54 * cos(a)),
                0.046,
                0.001,
            )
    if name == "Rengan":
        for i in range(6):
            for s in [-1, 1]:
                z = 1.06 + 0.111 * i
                cord(b, c, (0, 0.21, 1.36), (s * 0.39, 0.14, z), 0.062, 0.047)
                cord(b, c, (s * 0.39, 0.14, z), (s * 0.58, 0.1, z + 0.1), 0.047, 0.025)
                oval(b, g, s * 0.58, 0.1, z + 0.1, 0.038, 0.045, 0.048)
    if name == "Nuime":
        for s in [-1, 1]:
            for i in range(4):
                cord(
                    b,
                    silk,
                    (s * (0.59 - 0.052 * i), 0.19, 1.29 - 0.113 * i),
                    (s * (0.64 - 0.028 * i), 0.13, 0.74),
                    0.011,
                    0.001,
                )
    if name == "Ibara":
        for i in range(11):
            a = 2 * pi * i / 11
            oval(
                b, gem, 0.117 * sin(a), 0.21, 1.75 + 0.114 * cos(a), 0.056, 0.033, 0.057
            )
        oval(b, g, 0, 0.19, 1.75, 0.078, 0.039, 0.078)
    for s in [-1, 1]:

        def p(x, z, y=0.19):
            return (s * x, y, z)

        if name in ("Kuroha", "Sakuya"):
            for i in range(12):
                t = i / 11
                a = 0.22 + 2.29 * t
                X = 0.19 + 0.4 * sin(a)
                Z = 1.33 + 0.39 * cos(a)
                cord(b, c, p(0.06, 1.34), p(X, Z), 0.055, 0.008)
                if name == "Kuroha":
                    cord(
                        b,
                        silk,
                        p(X * 0.69, Z + 0.05),
                        p(X + 0.08, Z - 0.23),
                        0.063,
                        0.002,
                    )
                else:
                    oval(b, silk, *p(X * 0.82, Z, 0.16), 0.082, 0.024, 0.125)
                    oval(b, g, *p(X * 0.82, Z, 0.135), 0.037, 0.015, 0.064)
                    oval(b, gem, *p(X * 0.82, Z, 0.12), 0.024, 0.013, 0.043)
        if name in ("Nuime", "Suzu", "Shion"):
            for i in range(4):
                A = p(0.09, 1.32)
                B = p(0.3 + 0.064 * i, 1.65 - i * 0.135)
                C = p(0.59 - i * 0.052, 1.29 - i * 0.113)
                cord(b, c, A, B, 0.045, 0.029)
                cord(b, g, B, C, 0.027, 0.013)
                oval(b, silk, *B, 0.047, 0.04, 0.046)
                if name == "Suzu":
                    oval(b, g, *C, 0.066, 0.067, 0.078)
                    cord(b, silk, C, p(0.59 - i * 0.052, 0.94 - i * 0.113), 0.009)
                if name == "Nuime":
                    cord(b, silk, C, p(0.12, 0.87), 0.004)
                if name == "Shion":
                    cord(b, gem, B, p(0.59 - i * 0.052, 1.68 - i * 0.1), 0.04, 0.001)
        if name == "Ibara":
            for i in range(6):
                a = p(0.1, 1.31)
                for j in range(7):
                    e = p(
                        0.12 + 0.064 * j + 0.04 * sin(j + i),
                        1.3 + (0.073 - 0.026 * i) * j + 0.068 * cos(i + j),
                    )
                    cord(b, c, a, e, 0.038, 0.031)
                    cord(b, g, e, (e[0] + 0.04 * s, 0.16, e[2] + 0.078), 0.025, 0.001)
                    a = e
                oval(b, gem, *a, 0.05, 0.05, 0.05)
        if name in ("Kagami", "Rengan"):
            for i in range(9):
                a = pi * (i + 0.5) / 9
                x = 0.41 * sin(a)
                z = 1.34 + 0.44 * cos(a)
                if name == "Kagami":
                    tube(
                        b,
                        gem,
                        [
                            (s * x, 0.2, z - 0.086, 0.001, 0.001),
                            (s * x, 0.2, z, 0.056, 0.045),
                            (s * x, 0.2, z + 0.086, 0.001, 0.001),
                        ],
                        4,
                    )
                else:
                    oval(b, c, *p(x, z), 0.069, 0.077, 0.071)
                oval(b, g, *p(x, z, 0.125), 0.016, 0.014, 0.019)
    if name in ("Shion", "Rengan"):
        oval("Head", "110e21", 0, -0.104, 1.655, 0.128, 0.077, 0.146)
        for i in range(27):
            a = 2 * pi * i / 27
            oval(
                "Head",
                gem,
                0.12 * sin(a),
                -0.153,
                1.65 + 0.13 * cos(a),
                0.017,
                0.018,
                0.017,
            )


profiles = {
    "Ren": ("2b3656", "675049", "ed9e23", "181b32", "64dcff", 1, 1, 0),
    "Aya": ("207979", "e3f7e9", "4fdaca", "f6eed6", "50ffff", 0.95, 0.84, 0.57),
    "Goro": ("9d3020", "412524", "ea5526", "4b211e", "ff7627", 1.08, 1.28, 0.1),
    "Sora": ("397562", "393632", "b5dc97", "243233", "9cffae", 0.96, 0.85, 0.03),
    "Yuki": ("c7def7", "384376", "aebdec", "22203f", "8beeff", 0.95, 0.83, 0.67),
    "Daichi": ("744939", "342a28", "de912c", "352324", "ffb946", 1.04, 1.4, 0.2),
    "Hana": ("c94458", "69323e", "ffbac0", "482936", "ff94b7", 0.91, 0.8, 0.48),
    "Akio": ("fff0cc", "304378", "ddb454", "eee2ba", "fff993", 1.06, 0.99, 0.56),
    "Kuroha": ("211b39", "41324e", "54416c", "191729", "e485fc", 1.1, 1, 0.39),
    "Suzu": ("b23d42", "773047", "ef6850", "8b2932", "ffd870", 0.96, 0.88, 0.45),
    "Ibara": ("40532a", "3c3422", "819236", "253827", "d3ed4a", 1.15, 1.05, 0.37),
    "Kagami": ("a6c0e1", "4b5377", "d8e1ff", "dad9f1", "81edff", 1.08, 0.91, 0.54),
    "Nuime": ("7e2930", "34212d", "ff4534", "211728", "ff8054", 1.08, 0.9, 0.56),
    "Sakuya": ("713b89", "332749", "d083fc", "39264c", "faacef", 1.04, 0.94, 0.51),
    "Rengan": ("574839", "282432", "ec9a33", "231e29", "ffac2b", 1.17, 1.4, 0.06),
    "Shion": ("432963", "261732", "945aba", "efe8fe", "c594ff", 1.15, 0.97, 0.64),
}
for name in sys.argv[sys.argv.index("--") + 1 :] or profiles:
    for low in (False, True):
        build(name, low)
