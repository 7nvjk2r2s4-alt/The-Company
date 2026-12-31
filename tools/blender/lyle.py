"""Builds the Courier: python lyle.py <out.glb> [picture.png] [age 0-4 to show in the picture]
A gangly man with a big nose, ears that stick out, and a mop of hair that goes in that order.
Every part is its own object with its origin at the joint, so the game can pose them."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

NECK = (0, 0, 1.09)
SHOULDER, ELBOW, WRIST = (0.212, 0.0, 0.99), (0.272, 0.01, 0.755), (0.282, -0.03, 0.55)
HIP, KNEE, ANKLE = (0.085, 0.0, 0.60), (0.09, -0.005, 0.33), (0.09, 0.0, 0.07)
clear()


def head(i):
    """One head for each stretch of his life. Noses and ears never stop growing, and the rest slides down."""
    t = i / 4.0
    hollow = 0.016 * t
    z = 1.31
    nose = 0.100 + 0.030 * t
    parts = [ball((0, 0.0, z + 0.045), (0.172, 0.178, 0.172)),                       # skull
             ball((0, -0.030, z - 0.075), (0.128 + 0.012 * t, 0.125, 0.115)),          # jaw
             ball((0, -0.095, z - 0.155), (0.062, 0.048, 0.042)),                      # chin
             ball((0, -0.050 - nose, z - 0.005 - 0.016 * t), (0.043 + 0.011 * t, 0.092 + 0.014 * t, 0.044 + 0.010 * t), (0.46, 0, 0)),
             ball((0, -0.120, z + 0.045), (0.026, 0.045, 0.060))]                      # bridge
    parts += limb((0, 0.02, 1.05), (0, 0.0, z - 0.09), 0.062, 0.070)
    for s in (-1, 1):
        parts += [ball((0.098 * s, -0.090, z - 0.055 - 0.012 * t), (0.050 - hollow, 0.045, 0.046)),       # cheek
                  ball((0.066 * s, -0.128, z + 0.088), (0.052, 0.036, 0.022)),          # brow
                  ball((0.192 * s, 0.018, z - 0.004 - 0.012 * t), (0.022, 0.054 + 0.012 * t, 0.070 + 0.024 * t), (0, 0.24 * s, 0.75 * s)),
                  ball((0.036 * s, -0.052 - nose, z - 0.022 - 0.018 * t), (0.024, 0.030, 0.021))]
        if t > 0.4: parts.append(ball((0.090 * s, -0.050, z - 0.150), (0.044, 0.055, 0.032 + 0.016 * t)))     # jowl
    return fuse("head%d" % i, parts, 0.0085, 4, 0.16, NECK)


def curls(spots, r):
    return [ball(p, r * k) for *p, k in spots]


def hair(i):
    z = 1.31
    if i == 0:      # 22: a mop
        import random
        rnd = random.Random(5)
        parts = [ball((0, 0.040, z + 0.105), (0.188, 0.176, 0.140))]
        for q in range(30):
            a = rnd.uniform(0, math.tau); up = rnd.uniform(0.10, 1.0)
            r = math.sqrt(max(0, 1 - up * up * 0.8))
            x, y = math.cos(a) * r * 0.175, 0.035 + math.sin(a) * r * 0.165
            if y < -0.075 and up < 0.6: continue
            parts.append(ball((x, y, z + 0.105 + up * 0.135), rnd.uniform(0.045, 0.068)))
        for x, y, h in ((-0.085, -0.120, 0.165), (0.000, -0.150, 0.180), (0.075, -0.130, 0.185), (0.030, -0.170, 0.215), (-0.05, -0.130, 0.23)):
            parts.append(ball((x, y, z + h), (0.052, 0.042, 0.038), (0.5, 0.3, 0)))
        return fuse("hair0", parts, 0.010, 2, 0.16, NECK)
    if i == 1:      # 34: a sensible cut
        parts = [ball((0, 0.036, z + 0.082), (0.183, 0.172, 0.150)), ball((0.045, -0.090, z + 0.190), (0.105, 0.062, 0.042), (0, -0.25, 0)),
                 ball((-0.07, -0.075, z + 0.180), (0.070, 0.055, 0.036))]
        for s in (-1, 1): parts.append(ball((0.158 * s, -0.030, z + 0.035), (0.022, 0.030, 0.055)))
    elif i == 2:    # 46: going at the temples
        parts = [ball((0, 0.055, z + 0.072), (0.181, 0.160, 0.146)), ball((0.02, -0.030, z + 0.200), (0.100, 0.115, 0.024), (0.22, 0, 0.3))]
        for s in (-1, 1): parts.append(ball((0.158 * s, -0.020, z + 0.030), (0.022, 0.034, 0.055)))
    else:           # 58 and 70: only the sides
        puff = 0.0 if i == 3 else 0.014
        parts = []
        for s in (-1, 1):
            for q in range(5):
                a = 0.10 + q * 0.36
                parts.append(ball((math.cos(a) * 0.170 * s, math.sin(a) * 0.172 + 0.005, z + 0.035 - q * 0.006), (0.036 + puff, 0.044 + puff, 0.062 + puff)))
    return fuse("hair%d" % i, parts, 0.010, 3, 0.16, NECK)


def moustache(i):
    z = 1.31 - 0.004 * i
    w = [0, 0.8, 1.0, 1.15, 1.35][i]
    parts = []
    for s in (-1, 1):
        parts += tube([(0.004 * s, -0.152, z - 0.066), (0.042 * s * w, -0.148, z - 0.074), (0.078 * s * w, -0.122, z - 0.094 - 0.006 * i)], [0.019 * w, 0.017 * w, 0.006])
    return fuse("tash%d" % i, parts, 0.007, 2, 0.4, NECK)


groups = []
ages = []
for i in range(5):
    g = [head(i), hair(i)]
    if i: g.append(moustache(i))
    ages.append(g); groups.append(g)

# The face: drawn on, like a cartoonist would.
for s, n in ((-1, "R"), (1, "L")):
    join("eye" + n, [ball((0.062 * s, -0.153, 1.350), (0.021, 0.014, 0.031), (0.15, 0, 0))], (0.062 * s, -0.153, 1.350))
    fuse("brow" + n, tube([(0.024 * s, -0.176, 1.412), (0.062 * s, -0.176, 1.424), (0.104 * s, -0.148, 1.412)], [0.010, 0.0125, 0.007]), 0.005, 1, 0.5, (0.062 * s, -0.170, 1.415))
join("mouthFlat", tube([(-0.036, -0.146, 1.212), (0, -0.153, 1.210), (0.036, -0.146, 1.212)], 0.0065), NECK)
join("mouthSmile", tube([(-0.050, -0.138, 1.226), (-0.026, -0.150, 1.209), (0.0, -0.154, 1.204), (0.026, -0.150, 1.209), (0.050, -0.138, 1.226)], 0.0072), NECK)
join("mouthOpen", [ball((0, -0.146, 1.203), (0.027, 0.014, 0.024))], NECK)
rims = []
for s in (-1, 1):
    ring = [(0.066 * s + 0.047 * math.cos(a), -0.180 + 0.012 * abs(math.cos(a)), 1.345 + 0.043 * math.sin(a)) for a in [q * math.tau / 14 for q in range(15)]]
    rims += tube(ring, 0.0058) + tube([(0.112 * s, -0.168, 1.350), (0.182 * s, -0.01, 1.355)], 0.0055)
join("glasses", rims + tube([(-0.02, -0.186, 1.352), (0.02, -0.186, 1.352)], 0.0058), NECK)

# An anorak half a size too big, with the hood down.
body = []
torso = [ball((0, 0.012, 0.93), (0.198, 0.132, 0.150)), ball((0, 0.0, 0.79), (0.176, 0.138, 0.165)), ball((0, 0.0, 0.665), (0.190, 0.150, 0.075)),
         ball((0, 0.012, 1.035), (0.120, 0.100, 0.055))]
for q in range(12):
    a = q * math.tau / 12
    torso.append(ball((math.cos(a) * 0.150, math.sin(a) * 0.112, 0.622), 0.046))           # gathered hem
for q in range(9):
    a = 0.05 + q * (math.pi - 0.1) / 8
    torso.append(ball((math.cos(a) * 0.112, 0.045 + math.sin(a) * 0.100, 1.065 - 0.012 * math.sin(a)), (0.052, 0.050, 0.048)))      # hood
for s in (-1, 1):
    torso += limb((0.075 * s, -0.082, 1.075), (0.032 * s, -0.108, 1.015), 0.030, 0.024)                                               # collar
    torso += limb((0.12 * s, 0.0, 1.0), SHOULDER if s > 0 else (-SHOULDER[0], *SHOULDER[1:]), 0.080, 0.074)
body.append(fuse("torso", torso, 0.013, 5, 0.18, (0, 0, 0.62)))
body.append(join("zip", tube([(0, -0.118, 1.030), (0, -0.132, 0.93), (0, -0.147, 0.79), (0, -0.160, 0.64)], 0.0075), (0, 0, 0.62)))
pockets = []
for s in (-1, 1): pockets += [slab((0.092 * s, -0.128, 0.745), (0.090, 0.030, 0.012), (0, 0.18 * s, 0.32 * s), 0.004)]
body.append(sharp(join("pockets", pockets, (0, 0, 0.62))))
strap = [(-0.13, 0.105, 1.045), (-0.125, 0.0, 1.085), (-0.105, -0.105, 1.02), (-0.03, -0.158, 0.90), (0.07, -0.160, 0.78), (0.165, -0.095, 0.68), (0.195, 0.0, 0.645)]
body.append(join("strap", tube(strap, 0.016), (0, 0, 0.62)))

for s, n in ((-1, "R"), (1, "L")):
    m = lambda p: (p[0] * s, p[1], p[2])
    body.append(fuse("arm" + n, limb(m(SHOULDER), m(ELBOW), 0.070, 0.056), 0.012, 3, 0.17, m(SHOULDER)))
    cuff = [ball((0.282 * s + math.cos(q) * 0.028, -0.026 + math.sin(q) * 0.028, 0.585), 0.030) for q in [k * math.tau / 7 for k in range(7)]]
    body.append(fuse("fore" + n, limb(m(ELBOW), (0.281 * s, -0.024, 0.60), 0.057, 0.048) + cuff, 0.011, 3, 0.17, m(ELBOW)))
    hand = [ball((0.283 * s, -0.035, 0.520), (0.030, 0.040, 0.046))] + limb((0.281 * s, -0.026, 0.60), (0.283 * s, -0.032, 0.53), 0.026)
    for q in range(4):
        y = -0.066 + q * 0.021
        hand += limb((0.285 * s, y, 0.500), (0.279 * s, y - 0.004, 0.452), 0.0125, 0.0105)
    hand += limb((0.273 * s, -0.066, 0.530), (0.257 * s, -0.088, 0.492), 0.014, 0.011)
    body.append(fuse("hand" + n, hand, 0.0068, 2, 0.17, m(ELBOW)))
    body.append(fuse("leg" + n, limb(m(HIP), m(KNEE), 0.074, 0.054) + [ball((0.05 * s, 0, 0.62), (0.075, 0.095, 0.07))], 0.012, 3, 0.17, m(HIP)))
    roll = [ball((0.09 * s + math.cos(q) * 0.034, math.sin(q) * 0.032, 0.155), 0.026) for q in [k * math.tau / 8 for k in range(8)]]
    body.append(fuse("shin" + n, limb(m(KNEE), (0.09 * s, 0.0, 0.17), 0.053, 0.044) + roll, 0.011, 2, 0.17, m(KNEE)))
    body.append(join("sock" + n, limb((0.09 * s, 0.0, 0.17), (0.09 * s, 0.004, 0.08), 0.034), m(KNEE)))
    shoe = [ball((0.092 * s, -0.070, 0.050), (0.056, 0.078, 0.046)), ball((0.09 * s, 0.010, 0.066), (0.050, 0.066, 0.058)), ball((0.091 * s, -0.030, 0.058), (0.052, 0.080, 0.048))]
    body.append(fuse("shoe" + n, shoe, 0.0085, 3, 0.17, m(KNEE)))
    sole = [ball((0.092 * s, -0.070, 0.020), (0.064, 0.088, 0.022)), ball((0.09 * s, 0.016, 0.020), (0.055, 0.070, 0.022)), ball((0.091 * s, -0.030, 0.020), (0.058, 0.080, 0.022))]
    body.append(fuse("sole" + n, sole, 0.0085, 2, 0.17, m(KNEE)))
groups.append(body)

# What he carries: a flat square parcel, brown paper and string. It is the plate for the next note.
P = (0, 0.215, 0.80)
parcel = [sharp(join("parcel", [slab(P, (0.50, 0.075, 0.42), (0, 0, 0), 0.012)], P))]
knots = []
for x in (-0.09, ): knots += [slab((x, P[1], P[2]), (0.012, 0.087, 0.432), bevel=0.003)]
knots += [slab((P[0], P[1], P[2] + 0.06), (0.512, 0.087, 0.012), bevel=0.003)]
for s in (-1, 1): knots += tube([(-0.09, P[1] + 0.05, P[2] + 0.06), (-0.09 + 0.045 * s, P[1] + 0.062, P[2] + 0.095), (-0.09 + 0.06 * s, P[1] + 0.055, P[2] + 0.055), (-0.09, P[1] + 0.05, P[2] + 0.06)], 0.0055)
parcel.append(sharp(join("string", knots, P)))
parcel.append(sharp(join("label", [slab((0.10, P[1] + 0.040, P[2] - 0.07), (0.19, 0.004, 0.115), (0, 0.07, 0), 0.001)], P)))
groups.append(parcel)

bpy.context.view_layer.update()
shade_creases(groups)
export(sys.argv[1])
print("triangles", sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons))

if len(sys.argv) > 2:
    age = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    hide = [n + str(i) for i in range(5) if i != age for n in ("head", "hair", "tash")] + ["mouthOpen", "mouthFlat" if age < 2 else "mouthSmile"] + ([] if age > 2 else ["glasses"])
    paints = {"head": "e6ab84", "hair": ["4a2c1c", "4a2c1c", "6b5a50", "a8a29a", "eeeae0"][age], "tash": ["4a2c1c", "4a2c1c", "6b5a50", "a8a29a", "eeeae0"][age], "brow": "3a2418",
              "eye": "16201f", "mouth": "7a2a22", "glasses": "16201f", "torso": "e2472b", "zip": "f9f3e3", "pockets": "b8351d", "strap": "35506b", "arm": "e2472b", "fore": "e2472b",
              "hand": "e6ab84", "leg": "35506b", "shin": "35506b", "sock": "f9f3e3", "shoe": "f9f3e3", "sole": "16201f", "parcel": "b98a55", "string": "f9f3e3", "label": "f9f3e3"}
    close = len(sys.argv) > 4
    look(sys.argv[2], paints, (0.75, -1.75, 1.55) if close else (1.5, -3.1, 1.75), (0, 0, 1.27) if close else (0, 0, 0.82), (420, 480) if close else (640, 860), hide)
