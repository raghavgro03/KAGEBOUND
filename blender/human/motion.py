"""Hand-authored grip keys in metres. Solve both arms and feet at 60 Hz."""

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
finish = (-0.162, 0.417, 1.084, -0.89, -0.39, 0.61, 0.093, -0.105)


def keys(*poses):
    return [(0, guard), *poses, (1, guard)]


# x, forward reach, grip height, azimuth, elevation, trunk yaw, travel, squat.
# Keep exact contact keys. Hermite tangents carry the edge through the target.
poses = {
    "Cut1": keys(
        (0.23, wind),
        (0.38, (0.14, 0.422, 1.36, 0.89, 0.73, -0.35, -0.02, -0.05)),
        (0.5, (0, 0.523, 1.215, 0, 0.05, 0.12, 0.056, -0.077)),
        (0.66, finish),
        (0.78, (-0.188, 0.371, 1.032, -0.98, -0.32, 0.62, 0.086, -0.106)),
    ),
    "Cut2": keys(
        (0.2, (-0.204, 0.315, 1.02, -1.12, -0.57, 0.49, -0.052, -0.119)),
        (0.38, (-0.14, 0.428, 1.123, -0.82, -0.28, 0.35, -0.02, -0.092)),
        (0.5, (0, 0.52, 1.226, 0, 0.05, -0.1, 0.047, -0.058)),
        (0.66, (0.153, 0.408, 1.372, 0.95, 0.61, -0.52, 0.066, -0.03)),
        (0.76, (0.211, 0.301, 1.46, 1.13, 0.8, -0.55, 0.049, -0.016)),
    ),
    "Cut3": keys(
        (0.23, (0.028, 0.234, 1.698, 0.025, 2.1, -0.21, -0.063, -0.027)),
        (0.323, (0.012, 0.261, 1.704, 0, 2.17, -0.22, -0.07, -0.01)),
        (0.5, (0, 0.538, 1.283, 0, 0.035, 0.074, 0.062, -0.094)),
        (0.64, (0.005, 0.483, 1.057, 0, -0.59, 0.17, 0.119, -0.166)),
        (0.735, (0.017, 0.428, 0.947, 0, -0.51, 0.185, 0.113, -0.183)),
        (0.85, (0.031, 0.394, 1.032, 0, -0.226, 0.132, 0.046, -0.11)),
    ),
    "Parry": keys(
        (0.13, (0.088, 0.353, 1.115, 0.19, 0.12, -0.14, -0.037, -0.068)),
        (0.38, (-0.106, 0.44, 1.328, 0.88, 0.74, 0.24, 0.012, -0.074)),
        (0.50, (-0.135, 0.477, 1.357, 0.965, 0.61, 0.31, 0.029, -0.092)),
        (0.61, (-0.141, 0.395, 1.356, 1.127, 0.567, 0.44, -0.022, -0.107)),
        (0.76, (-0.073, 0.37, 1.343, 1.27, 0.48, 0.38, -0.047, -0.072)),
    ),
    "Dodge": keys(
        (0.15, (0.089, 0.393, 1.161, 0.15, 0.18, -0.13, 0, -0.081)),
        (0.42, (-0.093, 0.418, 1.03, -0.57, 0.235, 0.46, -0.064, -0.182)),
        (0.62, (-0.115, 0.366, 1.045, -0.816, 0.245, 0.58, -0.082, -0.191)),
        (0.84, (-0.019, 0.412, 1.17, -0.26, 0.25, 0.19, -0.035, -0.082)),
    ),
    "Hit": keys(
        (0.14, (0.157, 0.322, 1.32, 0.862, 0.15, -0.47, -0.088, -0.043)),
        (0.31, (0.185, 0.328, 1.218, 1.14, -0.116, -0.61, -0.118, -0.108)),
        (0.55, (0.099, 0.337, 1.015, 0.54, -0.34, -0.27, -0.062, -0.158)),
        (0.81, (0.036, 0.393, 1.091, 0.16, 0.19, 0.092, -0.027, -0.061)),
    ),
    "Recovery": keys(
        (0.19, (-0.13, 0.365, 1.067, -0.65, -0.36, 0.28, 0.034, -0.098)),
        (0.37, (-0.102, 0.369, 1.006, -0.403, -0.338, 0.15, 0.051, -0.126)),
        (0.68, (0.025, 0.333, 1.162, 0.092, 0.367, -0.084, -0.021, -0.034)),
        (0.86, (0.051, 0.418, 1.211, 0.039, 0.421, 0.032, -0.004, 0.009)),
    ),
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


# In-place clips. Heading 0 is forward, then clockwise at 45 degree intervals.
dashes = {f"Dash{i}": X*sin(i*pi/4)+Y*cos(i*pi/4) for i in range(8)}
lengths.update({k:12 for k in dashes})
lengths.update(Jog=18, Sprint=15, Brake=10, Draw=24, Sheathe=26, Finish=36, Fall=33, Rise=30)
poses["Draw"]=keys(
    (.08,(-.249,.09,1.03,.12,.26,.55,0,-.05)),
    (.45,(-.125,.34,1.16,.45,.16,.19,.02,-.08)),
    (.76,(.19,.36,1.38,1.18,.39,-.46,.03,-.07)))
poses["Sheathe"]=[(1-t,p) for t,p in reversed(poses["Draw"])]
poses["Finish"]=keys((.21,wind),(.38,(.07,.41,1.56,.29,1.37,-.48,-.06,-.11)),
    (.5,(0,.54,1.21,0,.05,.1,.12,-.13)),(.68,finish),(.83,(-.21,.31,1.04,-1.27,-.63,.9,.08,-.16)))
poses["Brake"]=keys((.32,(.09,.32,1.06,.58,.08,-.32,.06,-.16)),(.68,guard))
poses["Rise"]=keys((.25,(-.07,.34,.98,-.37,-.75,.27,-.07,-.22)),(.72,wind))
poses["Fall"]=[(0,guard),(.3,wind),(.65,(.08,.31,.89,.56,-.14,.45,.05,-.31)),(1,(.12,.36,.56,.86,-.45,.58,.14,-.62))]


def sample(clip, t):
    if clip not in poses:
        return guard
    curve = poses[clip]
    for i, ((a, p), (b, q)) in enumerate(zip(curve, curve[1:])):
        if t <= b:
            u = (t - a) / (b - a)

            def slope(j, k):
                if j <= 0 or j >= len(curve) - 1:
                    return 0
                left, mid, right = curve[j - 1 : j + 2]
                l = (mid[1][k] - left[1][k]) / (mid[0] - left[0])
                r = (right[1][k] - mid[1][k]) / (right[0] - mid[0])
                return 0 if l * r <= 0 else 2 * l * r / (l + r)

            return tuple(
                x
                + (y - x) * u * u * (3 - 2 * u)
                + (b - a) * u * (1 - u) * ((1 - u) * slope(i, k) - u * slope(i + 1, k))
                for k, (x, y) in enumerate(zip(p, q))
            )
    return guard


# Each hero's weapon remains in its own saya until combat starts.
adventure = dict(RoamIdle=96, RoamWalk=30, RoamJog=20, RoamSprint=16)
adventure.update({"Roam"+key:12 for key in dashes})


def wander(key, t, n, P, pos, rot, put, elevation, manner):
    """In-place free locomotion. Legs solve toward planted soles. Arm swing is FK."""
    wave = 2*pi*t
    speed, stance, lean, power = {
        "Idle":(0.,.5,.018,0.), "Walk":(1.6,.53,.043,.25),
        "Jog":(5.,.21,.16,.67), "Sprint":(9.,.15,.29,1.),
    }.get(key,(0.,.5,.03,0.))
    swing = cos(wave-.18)
    breath = sin(wave+.1*manner)
    burst = dashes.get(key)
    push = sin(pi*t)**2 if burst is not None else 0.
    arc = sin(wave)*push
    side = .014*breath
    drive = .006*cos(wave)
    rise = -.033+.006*breath
    twist = .035*cos(wave+.24*manner)
    hips = .021*breath
    roll = .015*breath
    gaze = .08*sin(wave)+.04*sin(2*wave+.72*manner)
    if speed:
        # Weight passes across the standing leg, opposite shoulder leads.
        side = (.044-.019*power)*sin(wave+.24*power)
        drive = .016*power*sin(2*wave+.42)
        rise = -.056-.044*power+(.017+.046*power)*cos(2*wave-3.9)
        hips = (.055+.09*power)*cos(wave+.15)
        twist = -(.066+.16*power)*swing
        roll = (.034+.022*power)*sin(wave-.22)
        gaze = .031*sin(wave-.48)
        lean += .025*power*sin(2*wave+.2)
    if burst is not None:
        lean += push*(.45+.23*burst.y)
        twist += .53*burst.x*push-.23*arc
        roll += .26*burst.x*push
        side += .112*burst.x*push
        drive += .127*burst.y*push
        rise -= .236*push+.052*arc
        hips += .21*burst.x*push
    put("Root",I,V())
    put("Hips",Q(Z,hips)@Q(Y,-roll*.43),P["Hips"]+V((side,drive,rise)))
    put("Spine",Q(Z,.38*twist)@Q(X,-.04-.46*lean)@Q(Y,.32*roll))
    put("Chest",Q(Z,twist)@Q(X,-lean-.012*breath)@Q(Y,roll))
    put("Neck",Q(Z,.35*twist+.4*gaze)@Q(X,-lean*.34))
    put("Head",Q(Z,gaze)@Q(X,-.029-lean*.16+.012*cos(wave*2))@Q(Y,-roll*.24))
    put("Hair",rot["Head"]@Q(X,(.09+.26*power)*sin(wave-.74)-push*.47))
    put("Silk",rot["Chest"]@Q(Z,(.12+.13*power)*sin(wave-.54))@Q(X,.15*power+.27*push))
    # Same mouth and tangent as the curved sheath in forest.py.
    tangent=V((-.102,-.812,-.32)).normalized()
    cross=V((tangent.y,-tangent.x,0.)).normalized()
    axis=rot["Hips"]@M((cross,tangent,cross.cross(tangent))).transposed().to_quaternion()
    mouth=V((-.249,.090,1.032+elevation*(.76+.24*.052/.44)))
    grip=pos["Hips"]+rot["Hips"]@(mouth-P["Hips"]-.101*tangent)
    put("Weapon",axis,grip)
    put("Support",axis)
    put("Tip",axis)
    for s,d in [(1,".R"),(-1,".L")]:
        foot=P["Foot"+d].copy()
        foot.x=s*(.143-.041*power)
        foot.y+=.058*s if not speed else 0
        pitch=0.
        if speed:
            u=(t+(0 if s==1 else .5))%1
            f=max(0.,(u-stance)/(1.-stance))
            dist=speed*n*stance/60
            # Linear planted interval at the nominal movement velocity.
            travel=dist*(.5-u/stance) if u<stance else dist*(f*f*(3-2*f)-.5)
            lift=sin(pi*f)**2
            foot.y+=travel-(.08+.22*power)*sin(2*pi*f)*sin(pi*f)
            foot.z+=(.049+.33*power)*lift*(1+.49*sin(2*pi*f))
            pitch=(.18+.91*power)*lift*(1+.54*sin(2*pi*f))-.093*sin(pi*f)**2
        if burst is not None:
            lead=s if burst.x+.4*burst.y>0 else -s
            foot+=burst*(lead*.32*push-.12*arc)+Z*(.11*push*(1-lead*sin(wave)))
            pitch=.39*push
        hip=pos["Hips"]+rot["Hips"]@(P["Leg"+d]-P["Hips"])
        thigh=P["Knee"+d]-P["Leg"+d]
        calf=P["Foot"+d]-P["Knee"+d]
        knee=hinge(hip,foot,thigh.length,calf.length,Y+.145*s*X)
        put("Leg"+d,thigh.rotation_difference(knee-hip),hip)
        put("Knee"+d,calf.rotation_difference(foot-knee),knee)
        put("Foot"+d,Q(Z,-.067*s)@Q(X,-pitch),foot)
        put("Toe"+d,Q(Z,-.067*s)@Q(X,-pitch*.49))
        # Independently driven collarbone, elbow and wrist. The blade hand
        # retains a little extra clearance past the hilt during arm swing.
        push_arm=0 if burst is None else (-.8*s*burst.y-.43*burst.x)*push
        swing_arm=-s*cos(wave-.36)*power
        swing_arm+=push_arm+(.054*sin(wave-.56) if not speed else 0.)
        put("Shoulder"+d,rot["Chest"]@Q(Z,.087*s*swing_arm))
        upper=P["Elbow"+d]-P["Arm"+d]
        lower=P["Hand"+d]-P["Elbow"+d]
        angle=-.152-.29*power+.91*swing_arm+.025*manner
        bend=.31+.92*power+.11*swing_arm+.63*push
        widen=.287 if s<0 else .215
        vector=(Q(X,angle)@V((s*widen,0,-1))).normalized()
        put("Arm"+d,upper.rotation_difference(vector))
        elbow=pos["Arm"+d]+vector*upper.length
        forward=(Q(X,angle+bend)@V((s*(.16-.23*power),0,-1))).normalized()
        put("Elbow"+d,lower.rotation_difference(forward),elbow)
        wrist=elbow+forward*lower.length
        index=P["Finger2_1"+d]-P["Finger5_1"+d]
        rest=frame(index,P["Finger3_1"+d]-P["Hand"+d])
        thumb=Q(X,angle+bend-.16)@Y
        hand=frame(thumb,forward)@rest.inverted()
        put("Hand"+d,hand,wrist)
        for digit in range(1,6):
            curl=.21+.10*digit+.56*power+.11*push
            if digit==1: curl*=.33
            for j in range(1,4):
                put(f"Finger{digit}_{j}"+d,Q(thumb,s*curl*j*.65)@hand)


def bake(rig, P, parent, name, elevation):
    rig.animation_data_create()
    bpy.context.scene.render.fps = 60
    ref = {b: rig.data.bones[b].matrix_local.to_quaternion() for b in P}
    hero = name in ("Ren","Aya","Goro","Sora","Yuki","Daichi","Hana","Akio")
    manner=(sum(map(ord,name))%11-5)/5
    clips={**lengths, **adventure} if hero else lengths
    for clip, n in clips.items():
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

            if clip in adventure:
                wander(clip[4:],t,n,P,pos,rot,put,elevation,manner)
            else:
                x, y, z, az, el, yaw, shift, dip = sample(clip, t)
                if clip == "Idle":
                    z += beat * 0.012
                    el += 0.025 * beat
                    dip += 0.005 * beat
                if clip in stride:
                    dip = 0.024 * beat**2
                    x += 0.022 * beat
                    z += 0.016 * beat**2
                    el += 0.044 * beat
                    yaw += beat * 0.122
                side = (
                    -0.196 * sin(pi * t) ** 3
                    if clip == "Dodge"
                    else 0.031 * cos(2 * pi * (t - 0.25)) if clip in stride else 0
                )
                recoil = sin(pi * t) ** 2
                lean = (
                    0.158 * recoil
                    if clip == "Cut3"
                    else (
                        -0.18 * sin(2 * pi * t) * recoil
                        if clip == "Hit"
                        else 0.041 * recoil if clip == "Recovery" else 0.0
                    )
                )
                run = clip in ("Jog","Sprint")
                burst = dashes.get(clip)
                if run:
                    intensity = 1.0 if clip=="Sprint" else .62
                    dip = intensity*(.083*beat**2-.052)
                    side = .037*beat
                    yaw = .23*beat
                    lean = .26*intensity
                    x,y,z = .14+.055*beat,.347,1.105+dip
                    az,el = .89+.26*beat,.25+.12*beat
                if burst is not None:
                    # Load the trailing leg, launch, then brake on the lead leg.
                    push = sin(pi*t)**2
                    arc = sin(2*pi*t)*push
                    lean = push*(.34+.24*burst.y)
                    yaw += .51*burst.x*push-.18*arc
                    side = .125*burst.x*push
                    shift = .15*burst.y*push
                    dip = -.23*push-.045*arc
                    z += dip-.08*push
                    x -= .16*burst.x*push
                    y += shift-.074*push
                    az -= .9*burst.x*push
                    el -= .28*push
                if clip=="Fall":
                    lean = .98*t*t
                if clip=="Finish":
                    lean=.31*recoil
                z += elevation
                put("Root", I, V())
                put("Hips", Q(Z, yaw * 0.57), P["Hips"] + V((side, shift, dip - 0.066)))
                put("Spine", Q(Z, yaw * 0.8) @ Q(X, -0.072))
                put("Chest", Q(Z, yaw) @ Q(X, -0.108 - lean))
                put("Neck", Q(Z, yaw * 0.52))
                put("Head", Q(Z, yaw * 0.19) @ Q(X, -0.052 - 0.22 * lean))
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
                        swing = 2 * u - 1
                        # Match stance velocity at toe-off and heel strike.
                        travel = (
                            0.115 - 0.46 * u
                            if u < 0.5
                            else -0.115
                            + 0.23 * (2 * swing * swing * (3 - 2 * swing) - swing)
                        )
                        foot += stride[clip] * travel + Z * (
                            0.066 * max(0, -sin(u * pi * 2)) ** 2
                        )
                    if run:
                        u = (t + (0 if s==1 else .5)) % 1
                        speed = 8.6 if clip=="Sprint" else 5.
                        stance = .16 if clip=="Sprint" else .22
                        f = max(0., (u-stance)/(1-stance))
                        distance = speed*n/60*stance
                        travel = distance*(.5-u/stance) if u<stance else distance*(-.5+f*f*(3-2*f))
                        foot += Y*(travel-.103*s-.22*sin(2*pi*f)*sin(pi*f))+Z*(.32*intensity*sin(pi*f)**2)
                    if burst is not None:
                        lead = s if burst.x+.4*burst.y>0 else -s
                        foot += burst*(lead*.29*push-.12*arc) + Z*(.12*push*(1-lead*sin(2*pi*t)))
                    limb("Leg", "Knee", "Foot", foot, Y + 0.22 * s * X)
                    pitch = (
                        0.26 * sin(2 * pi * swing) * sin(pi * swing) ** 2
                        if clip in stride and u > 0.5
                        else 0
                    )
                    if run:
                        pitch = intensity*.9*sin(pi*f)**2
                    if burst is not None:
                        pitch = .39*push
                    put("Foot" + d, Q(X, -pitch), foot)
                    put("Toe" + d, Q(X, -pitch * 0.57))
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
                                target = v + up * 0.027 - s * right * 0.012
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
