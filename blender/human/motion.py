"""Hand-authored grip keys in metres. Solve both arms and feet at 30 Hz."""

import bpy
from mathutils import Vector as V, Matrix as M, Quaternion as Q
from math import pi, cos, sin, sqrt, atan2

X, Y, Z = [V(i) for i in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]]
I = Q()


def frame(a, b):
    x = a.normalized()
    z = x.cross(b).normalized()
    return M((x, x.cross(-z), z)).transposed().to_quaternion()


def hinge(a, b, l, r, hint):
    v = b - a
    d = v.length
    v.normalize()
    p = (l * l - r * r + d * d) / (2 * d)
    h = (hint - v * hint.dot(v)).normalized()
    return a + p * v + h * sqrt(max(0, l * l - p * p))


guard = (0.045, 0.421, 1.19, 0, 0.36, 0.04, 0, 0)
wind = (0.22, 0.26, 1.47, 1.37, 1.21, -0.62, -0.065, -0.048)
finish = (-0.215, 0.37, 1.025, -0.89, -0.39, 0.61, 0.093, -0.105)


def mirror(k):
    x, y, z, a, e, r, t, h = k
    return -x, y, z, -a, e, -r, t, h


def keys(*poses):
    return [(0, guard), *poses, (1, guard)]


poses = {
    "Cut1": keys(
        (0.24, wind),
        (0.48, (0.01, 0.535, 1.25, 0.18, 0.15, 0.18, 0.067, -0.076)),
        (0.72, finish),
    ),
    "Cut2": keys(
        (0.19, mirror(finish)),
        (0.42, (0.01, 0.52, 1.14, -0.32, -0.13, 0.2, 0.05, -0.064)),
        (0.74, mirror(wind)),
    ),
    "Cut3": keys(
        (0.29, (0, 0.206, 1.757, 0.02, 2.31, -0.19, -0.05, -0.023)),
        (0.55, (0, 0.545, 1.36, 0.01, 0.31, 0.08, 0.07, -0.09)),
        (0.78, (0.021, 0.4, 0.936, 0, -0.28, 0.2, 0.095, -0.14)),
    ),
    "Parry": keys(
        (0.2, (-0.164, 0.387, 1.385, 0.89, 0.61, 0.29, -0.024, -0.055)),
        (0.56, (-0.114, 0.33, 1.46, 1.25, 0.48, 0.49, -0.067, -0.087)),
    ),
    "Dodge": keys((0.47, (-0.211, 0.32, 1.02, -0.74, 0.19, 0.54, -0.084, -0.21))),
    "Hit": keys(
        (0.24, (0.207, 0.29, 1.08, 0.91, -0.19, -0.5, -0.099, -0.122)),
        (0.61, (0.156, 0.324, 1.02, 0.55, -0.42, -0.31, -0.048, -0.144)),
    ),
    "Recovery": keys((0.38, (-0.04, 0.32, 1.025, -0.23, -0.47, 0.14, -0.031, -0.083))),
}
stride = {"Walk": Y, "Backstep": -Y, "StrafeLeft": -X, "StrafeRight": X}
lengths = {
    "Idle": 72,
    "Walk": 30,
    "Backstep": 30,
    "StrafeLeft": 30,
    "StrafeRight": 30,
    "Cut1": 24,
    "Cut2": 24,
    "Cut3": 33,
    "Parry": 18,
    "Dodge": 24,
    "Hit": 21,
    "Recovery": 21,
}


def sample(clip, t):
    if clip not in poses:
        return guard
    for (a, p), (b, q) in zip(poses[clip], poses[clip][1:]):
        if t <= b:
            u = (t - a) / (b - a)
            u = u * u * (3 - 2 * u)
            return tuple(x + u * (y - x) for x, y in zip(p, q))
    return guard


def bake(rig, P, parent, name):
    rig.animation_data_create()
    bpy.context.scene.render.fps = 60
    ref = {b: rig.data.bones[b].matrix_local.to_quaternion() for b in P}
    for clip, n in lengths.items():
        n *= 2
        act = bpy.data.actions.new(clip)
        act.use_fake_user = True
        rig.animation_data.action = act
        previous = {}
        for i in range(n + 1):
            t = i / n
            beat = sin(t * 2 * pi)
            pos = {}
            rot = {}

            def put(k, q=I, at=None):
                par = parent[k]
                pos[k] = at if at is not None else pos[par] + rot[par] @ (P[k] - P[par])
                rot[k] = q

            x, y, z, az, el, yaw, shift, dip = sample(clip, t)
            if clip == "Idle":
                z += beat * 0.012
                el += 0.025 * beat
                dip += 0.005 * beat
            if clip in stride:
                dip = 0.018 * beat**2
                yaw += beat * 0.122
            side = -0.16 * sin(pi * t) ** 2 if clip == "Dodge" else 0
            put("Root", I, V())
            put("Hips", Q(Z, yaw * 0.57), P["Hips"] + V((side, shift, dip - 0.066)))
            put("Spine", Q(Z, yaw * 0.8) @ Q(X, -0.072))
            put("Chest", Q(Z, yaw) @ Q(X, -0.108))
            put("Neck", Q(Z, yaw * 0.52))
            put("Head", Q(Z, yaw * 0.19) @ Q(X, -0.052))
            put("Hair", rot["Head"] @ Q(X, 0.14 * beat))
            put("Silk", rot["Chest"] @ Q(Z, 0.17 * beat))
            tip = V((sin(az) * cos(el), cos(az) * cos(el), sin(el)))
            right = V((cos(az), -sin(az), 0))
            up = right.cross(tip)
            sword = M((right, tip, up)).transposed().to_quaternion()
            grip = V((x + side, y, z))
            for s, d in [(1, ".R"), (-1, ".L")]:

                def limb(a, b, c, target, h):
                    base = pos[parent[a + d]] + rot[parent[a + d]] @ (
                        P[a + d] - P[parent[a + d]]
                    )
                    ab = P[b + d] - P[a + d]
                    bc = P[c + d] - P[b + d]
                    pivot = hinge(base, target, ab.length, bc.length, h)
                    put(a + d, ab.rotation_difference(pivot - base), base)
                    put(b + d, bc.rotation_difference(target - pivot), pivot)

                foot = P["Foot" + d] + Y * (0.103 * s)
                if clip in stride:
                    u = (t + (0 if s == 1 else 0.5)) % 1
                    travel = 0.115 - 0.46 * u if u < 0.5 else -0.115 + 0.46 * (u - 0.5)
                    foot += stride[clip] * travel + Z * (
                        0.076 * max(0, -sin(u * pi * 2)) ** 2
                    )
                limb("Leg", "Knee", "Foot", foot, Y + 0.22 * s * X)
                put("Foot" + d, I, foot)
                put("Toe" + d)
                put("Shoulder" + d, rot["Chest"] @ Q(Z, 0.18 * s))
                palm = grip - (0 if s == 1 else 0.123) * tip
                wrist = palm + s * right * 0.061 - up * 0.067
                limb("Arm", "Elbow", "Hand", wrist, V((s * 0.86, -0.39, -1)))

                def knuckle(f):
                    return P[f"Finger{f}_1" + d]

                rest = frame(knuckle(2) - knuckle(5), knuckle(3) - P["Hand" + d])
                hand = frame(tip, up - s * 0.46 * right) @ rest.inverted()
                put("Hand" + d, hand, wrist)
                for f in range(1, 6):
                    v = palm + (0.072 if f == 1 else (3.5 - f) * 0.019) * tip
                    for j in range(1, 4):
                        k = f"Finger{f}_{j}" + d
                        start = pos[parent[k]] + rot[parent[k]] @ (P[k] - P[parent[k]])
                        vec = (
                            P[f"Finger{f}_{min(3,j+1)}" + d] - P[k]
                            if j < 3
                            else P[k] - P[f"Finger{f}_2" + d]
                        )
                        target = (
                            v
                            + s * right * [0.013, -0.014, -0.022][j - 1]
                            + up * [0.028, 0.018, -0.012][j - 1]
                        )
                        if f == 1:
                            target = v + up * 0.016 - s * right * 0.018
                        put(k, vec.rotation_difference(target - start), start)
            put("Weapon", sword, grip)
            put("Support", sword)
            put("Tip", sword)
            for k, p in P.items():
                b = rig.pose.bones[k]
                par = parent[k]
                local = rot[par].inverted() if par else I
                q = ref[k].inverted() @ local @ rot[k] @ ref[k]
                if k in previous and previous[k].dot(q) < 0:
                    q.negate()
                previous[k] = q.copy()
                b.rotation_quaternion = q
                b.location = (
                    ref[k].inverted() @ (local @ (pos[k] - pos[par]) - (p - P[par]))
                    if par
                    else V()
                )
                b.keyframe_insert("rotation_quaternion", frame=i)
                if k.split(".")[0] in [
                    "Hips",
                    "Hand",
                    "Foot",
                    "Weapon",
                    "Elbow",
                    "Knee",
                ]:
                    b.keyframe_insert("location", frame=i)
    rig.animation_data.action = bpy.data.actions["Idle"]
    bpy.context.scene.frame_set(0)
