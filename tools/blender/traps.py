"""Builds the traps and the things that belong to floors: python traps.py <out.glb> [picture.png]
Everything the Company owns looks turned on a lathe or milled out of a block, like the parts of a press.
Names are <thing>_<ink>_<part>. The ink is paper (pale, ruled), dark (nearly solid), plain (bare) or gift (paint)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
clear()
groups = []


def lathe(profile, at=(0, 0, 0), turns=32, lean=(0, 0, 0)):
    """Spins (radius, height) points round the upright axis."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 0.0005: rings.append([bm.verts.new((0, 0, z))])
        else: rings.append([bm.verts.new((r * math.cos(q * math.tau / turns), r * math.sin(q * math.tau / turns), z)) for q in range(turns)])
    for a, b in zip(rings, rings[1:]):
        for q in range(turns):
            n = (q + 1) % turns
            if len(a) == 1 and len(b) == 1: continue
            if len(a) == 1: bm.faces.new((a[0], b[n], b[q]))
            elif len(b) == 1: bm.faces.new((a[q], a[n], b[0]))
            else: bm.faces.new((a[q], a[n], b[n], b[q]))
    if len(rings[0]) > 1: bm.faces.new(list(reversed(rings[0])))
    if len(rings[-1]) > 1: bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.transform(Matrix.Translation(at) @ Euler(lean).to_matrix().to_4x4())
    return [_named(bm)]


def _named(bm):
    from sculpt import _mesh
    return _mesh(bm, "lathe")


def round_off(profile, soft=0.012):
    """Takes the corners off a profile, so light has something to catch."""
    out = [profile[0]]
    for a, b, c in zip(profile, profile[1:], profile[2:]):
        b_, u, v = Vector(b), Vector(a) - Vector(b), Vector(c) - Vector(b)
        k = min(soft, u.length * 0.45, v.length * 0.45)
        if u.length < 1e-5 or v.length < 1e-5: out.append(b); continue
        out += [tuple(b_ + u.normalized() * k), tuple(b_ + v.normalized() * k)]
    return out + [profile[-1]]


def part(name, parts, pivot=(0, 0, 0), angle=50):
    return sharp(join(name, parts, pivot), angle)


# --- Surprise Bill: a rubber stamp with a turned handle ------------------------------------------------
handle = round_off([(0.0, 0.36), (0.36, 0.36), (0.36, 0.41), (0.20, 0.47), (0.115, 0.58), (0.10, 0.70), (0.155, 0.82), (0.165, 0.86), (0.12, 0.90), (0.20, 0.98), (0.275, 1.12), (0.27, 1.24), (0.19, 1.36), (0.07, 1.41), (0.0, 1.415)], 0.02)
groups.append([part("bill_paper_block", [slab((0, 0, 0.20), (1.30, 1.30, 0.32), bevel=0.035)]),
               part("bill_dark_rubber", [slab((0, 0, -0.03), (1.18, 1.18, 0.14), bevel=0.02)]),
               part("bill_dark_handle", lathe(handle)),
               part("bill_plain_band", lathe(round_off([(0.0, 0.855), (0.178, 0.855), (0.178, 0.905), (0.0, 0.905)], 0.008)))])

# --- Subscription: a parking meter that leans in a little, like it's listening --------------------------
pole = round_off([(0.0, 0.0), (0.42, 0.0), (0.42, 0.07), (0.30, 0.11), (0.17, 0.17), (0.095, 0.30), (0.080, 0.95), (0.13, 1.00), (0.13, 1.06), (0.085, 1.10), (0.085, 1.20), (0.0, 1.20)], 0.015)
bm = bmesh.new()
prof = [(-0.30, 1.18), (-0.33, 1.26), (-0.33, 1.62)] + [(-0.33 * math.cos(q * math.pi / 14), 1.62 + 0.35 * math.sin(q * math.pi / 14)) for q in range(1, 14)] + [(0.33, 1.62), (0.33, 1.26), (0.30, 1.18)]
front = [bm.verts.new((x, -0.17, z)) for x, z in prof]; back = [bm.verts.new((x, 0.17, z)) for x, z in prof]
bm.faces.new(front); bm.faces.new(list(reversed(back)))
for q in range(len(prof)): bm.faces.new((front[q], back[q], back[(q + 1) % len(prof)], front[(q + 1) % len(prof)]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 1.2], offset=0.035, segments=3, affect='EDGES', profile=0.6)
case = _named(bm)
rim = lathe([(0.265, 0.0), (0.275, 0.03), (0.26, 0.055), (0.225, 0.055), (0.225, 0.0)], (0, -0.17, 1.64), 36, (math.pi / 2, 0, 0))
groups.append([part("subscription_dark_pole", [lathe(pole)]), part("subscription_paper_case", [case]),
               part("subscription_dark_rim", [rim, slab((0, -0.185, 1.285), (0.30, 0.05, 0.10), bevel=0.012), lathe(round_off([(0.0, 0), (0.05, 0), (0.05, 0.07), (0.0, 0.07)], 0.01), (0.25, -0.17, 1.285), 16, (math.pi / 2, 0, 0))]),
               part("subscription_plain_face", lathe([(0.0, 0.0), (0.23, 0.0), (0.23, 0.018), (0.0, 0.018)], (0, -0.17, 1.64), 36, (math.pi / 2, 0, 0))),
               part("subscription_ink_slot", [slab((0, -0.212, 1.285), (0.14, 0.02, 0.022), bevel=0.0)]
                    + [slab((0.185 * math.sin(a), -0.192, 1.64 + 0.185 * math.cos(a)), (0.014, 0.012, 0.045), (0, a, 0), 0.0) for a in [q * math.pi / 5 - math.pi * 0.7 for q in range(8)]]),
               part("subscription_ink_needle", [slab((0, -0.20, 1.70), (0.022, 0.014, 0.15), bevel=0.0), ball((0, -0.20, 1.64), (0.030, 0.014, 0.030))], (0, -0.20, 1.64))])

# --- Loan Offer: an easel with an offer on it, and the pen on a chain ------------------------------------
leg = [(0.0, 0.0), (0.055, 0.0), (0.045, 0.04), (0.028, 0.10), (0.045, 0.30), (0.052, 0.42), (0.034, 0.52), (0.05, 0.56), (0.034, 0.60), (0.04, 0.88), (0.0, 0.88)]
legs = []
for s in (-1, 1): legs += lathe(round_off(leg, 0.008), (0.50 * s, -0.04, 0.0), 18, (0, -0.10 * s, 0))
legs += lathe(round_off(leg, 0.008), (0, 0.42, 0.0), 18, (0.34, 0, 0))
frame = [slab((0, 0, 0.86), (1.58, 0.13, 0.11), bevel=0.03), slab((0, 0, 1.86), (1.58, 0.13, 0.11), bevel=0.03)]
for s in (-1, 1): frame.append(slab((0.735 * s, 0, 1.36), (0.11, 0.13, 1.08), bevel=0.03))
crest = tube([(-0.36, 0, 1.92), (-0.24, 0, 2.02), (-0.10, 0, 2.00), (0, 0, 2.09), (0.10, 0, 2.00), (0.24, 0, 2.02), (0.36, 0, 1.92)], 0.042) + [ball((0, -0.02, 2.02), 0.085)]
crest += [ball((0.36 * s, 0, 1.94), 0.062) for s in (-1, 1)]
chain = [ball((0.80 - 0.02 * q, -0.10, 1.20 - 0.35 * math.sin(q * math.pi / 14)), 0.017) for q in range(12)]
groups.append([part("loan_dark_legs", legs), part("loan_dark_frame", frame), part("loan_dark_crest", crest), part("loan_plain_board", [slab((0, 0.0, 1.36), (1.40, 0.06, 0.94), bevel=0.0)]),
               part("loan_ink_chain", chain + limb((0.57, -0.13, 1.18), (0.50, -0.16, 0.98), 0.022, 0.012))])

# --- Paperwork: three cabinets that gave up closing --------------------------------------------------------
import random
rnd = random.Random(4)
boxes, pulls, sheets, dark = [], [], [], []
for i in range(3):
    h, x = 1.42 - i * 0.31, -0.55 + i * 0.55
    boxes.append(slab((x, 0.0, h / 2), (0.51, 0.56, h), (0, 0, [0.03, -0.02, 0.05][i]), 0.02))
    rows = int(h / 0.33)
    for d in range(rows):
        out = [0.02, 0.30, 0.10, 0.02][(d + i * 2) % 4]
        z = 0.18 + d * 0.335
        boxes.append(slab((x, -0.28 - out / 2, z), (0.43, 0.04 + out, 0.27), bevel=0.012))
        pulls += [slab((x, -0.315 - out, z + 0.02), (0.17, 0.035, 0.045), bevel=0.01)]
        if out > 0.2:
            for q in range(7): sheets.append(slab((x + rnd.uniform(-0.03, 0.03), -0.16 - out * 0.85 * q / 7 - 0.12, z + 0.15 + rnd.uniform(0, 0.09)), (0.36, 0.008, 0.20), (rnd.uniform(-0.25, 0.10), rnd.uniform(-0.12, 0.12), 0), 0.0))
    lean = 0.0
    for q in range([9, 13, 7][i]):
        lean += rnd.uniform(-0.004, 0.012)
        sheets.append(slab((x + lean * (1 if i % 2 else -1), 0.02 + rnd.uniform(-0.02, 0.02), h + 0.016 + q * 0.030), (0.36, 0.30, 0.024), (0, 0, rnd.uniform(-0.35, 0.35)), 0.0))
groups.append([part("paperwork_paper_cabinets", boxes, angle=40), part("paperwork_dark_pulls", pulls), part("paperwork_plain_sheets", sheets, angle=20)])

# --- Debt Collector: a coat, a collar, one eye, and a hat. Turned like a chess piece --------------------------
coat = round_off([(0.0, 0.0), (0.44, 0.0), (0.45, 0.05), (0.40, 0.10), (0.36, 0.30), (0.27, 0.62), (0.235, 0.84), (0.265, 0.98), (0.245, 1.08), (0.12, 1.12), (0.0, 1.12)], 0.02)
collar = round_off([(0.0, 1.06), (0.15, 1.06), (0.27, 1.20), (0.285, 1.24), (0.25, 1.23), (0.13, 1.12), (0.0, 1.12)], 0.008)
arms = []
for s in (-1, 1): arms += tube([(0.23 * s, 0.02, 0.98), (0.335 * s, 0.07, 0.74), (0.20 * s, 0.30, 0.58)], [0.085, 0.075, 0.062])
buttons = [ball((0, -(0.268 + k), z), (0.028, 0.018, 0.028)) for z, k in ((0.93, 0.0), (0.76, -0.01), (0.59, 0.022), (0.42, 0.065))]
watch = [ball((-0.03 - 0.028 * q, -0.275 - 0.003 * q, 0.72 - 0.05 * math.sin(q * math.pi / 7)), 0.013) for q in range(8)]
groups.append([part("collector_dark_coat", [lathe(coat), arms]), part("collector_plain_collar", lathe(collar)), part("collector_plain_buttons", buttons + watch)])
E = (0, 0, 1.44)
hat = round_off([(0.0, 1.60), (0.47, 1.585), (0.52, 1.625), (0.50, 1.645), (0.335, 1.635), (0.335, 1.78), (0.315, 1.90), (0.23, 1.99), (0.10, 2.025), (0.0, 2.03)], 0.02)
groups.append([part("collector_paper_eye", [ball(E, 0.275)], E), part("collector_ink_pupil", [ball((0, -0.225, 1.45), (0.115, 0.066, 0.125))], E), part("collector_plain_glint", [ball((0.045, -0.288, 1.50), (0.026, 0.012, 0.030))], E),
               part("collector_dark_hat", lathe(hat, (0, 0.05, 0.02), 36, (-0.16, 0, 0)), E),
               part("collector_dark_lid", [ball((0, -0.012, 1.475), (0.290, 0.290, 0.262))], E), part("collector_plain_ribbon", lathe([(0.342, 1.645), (0.342, 1.72), (0.33, 1.72), (0.33, 1.645)], (0, 0.05, 0.02), 36, (-0.16, 0, 0)), E)])
# the eyelid only covers the top third of the eye, which is what makes him look like that
lid = bpy.data.objects["collector_dark_lid"]
bm = bmesh.new(); bm.from_mesh(lid.data)
bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0.115), plane_no=(0, -0.15, -1), clear_outer=True)
bm.to_mesh(lid.data); bm.free()

# --- Floors: the badge reader by a door, and the free gift ------------------------------------------------
groups.append([part("badge_dark_post", [lathe(round_off([(0, 0), (0.17, 0), (0.17, 0.04), (0.05, 0.09), (0.045, 0.80), (0.0, 0.80)], 0.01))]), part("badge_paper_head", [slab((0, -0.02, 0.92), (0.26, 0.12, 0.34), (-0.35, 0, 0), 0.03)]),
               part("badge_ink_lamp", [slab((0, -0.105, 0.885), (0.16, 0.02, 0.028), (-0.35, 0, 0), 0.0)])])
loops = []
for s in (-1, 1): loops += tube([(0, 0, 0.60), (0.12 * s, 0, 0.76), (0.27 * s, 0.02, 0.77), (0.24 * s, 0.03, 0.65), (0, 0, 0.60)], [0.03, 0.05, 0.055, 0.05, 0.03])
groups.append([part("gift_gift_box", [slab((0, 0, 0.25), (0.62, 0.62, 0.50), bevel=0.015), slab((0, 0, 0.53), (0.68, 0.68, 0.12), bevel=0.015)]),
               part("gift_plain_ribbon", [slab((0, 0, 0.297), (0.13, 0.695, 0.600), bevel=0.0), slab((0, 0, 0.297), (0.695, 0.13, 0.600), bevel=0.0)] + loops)])

bpy.context.view_layer.update()
shade_creases(groups, 28, 0.4)
export(sys.argv[1])
print("triangles", sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons))

if len(sys.argv) > 2:
    spots = {"bill": -3.4, "subscription": -1.9, "loan": -0.45, "paperwork": 1.35, "collector": 2.9, "badge": 3.8, "gift": 4.5}
    for ob in list(bpy.data.objects):
        if ob.type == 'MESH': ob.location.x += spots[ob.name.split("_")[0]]
    paints = {}
    for ob in bpy.data.objects:
        if ob.type == 'MESH': paints[ob.name] = {"paper": "d8cfb8", "dark": "2a3230", "plain": "f6f0de", "ink": "0c1212", "gift": "d98a2b"}[ob.name.split("_")[1]]
    look(sys.argv[2], paints, (0.5, -11.5, 8.2), (0.5, 0, 0.75), (1400, 560))
