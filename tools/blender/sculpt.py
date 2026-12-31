"""Helpers for building smooth, clay-like models out of balls and tubes. Used by every model script here.
Z is up and characters face -Y, which becomes +Z in Godot."""
import bpy, bmesh, math
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _mesh(bm, name):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def ball(at, r, turn=(0, 0, 0)):
    r = r if isinstance(r, (tuple, list)) else (r, r, r)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=18, v_segments=11, radius=1.0)
    bm.transform(Matrix.Translation(at) @ Euler(turn).to_matrix().to_4x4() @ Matrix.Diagonal((*r, 1)))
    return _mesh(bm, "ball")


def limb(a, b, ra, rb=None):
    """A tapered tube with round ends."""
    rb = ra if rb is None else rb
    a, b = Vector(a), Vector(b)
    d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=ra, radius2=rb, depth=d.length)
    bm.transform(Matrix.Translation((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4())
    return [_mesh(bm, "limb"), ball(a, ra), ball(b, rb)]


def tube(points, r):
    out = []
    for i in range(len(points) - 1):
        ra = r[i] if isinstance(r, (list, tuple)) else r
        rb = r[i + 1] if isinstance(r, (list, tuple)) else r
        out += limb(points[i], points[i + 1], ra, rb)
    return out


def slab(at, size, turn=(0, 0, 0), bevel=0.01):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.transform(Matrix.Diagonal((*size, 1)))
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect='EDGES', profile=0.6)
    bm.transform(Matrix.Translation(at) @ Euler(turn).to_matrix().to_4x4())
    return _mesh(bm, "slab")


def flat(parts):
    out = []
    for p in parts:
        out += p if isinstance(p, list) else [p]
    return out


def fuse(name, parts, voxel=0.012, smooth=6, keep=0.35, pivot=(0, 0, 0)):
    """Melts parts into one smooth skin, then puts its origin at the pivot."""
    ob = join(name, parts)
    m = ob.modifiers.new("r", 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = voxel
    if smooth:
        s = ob.modifiers.new("s", 'SMOOTH'); s.iterations = smooth; s.factor = 0.5
    if keep < 1:
        d = ob.modifiers.new("d", 'DECIMATE'); d.ratio = keep
    apply(ob)
    ob.data.shade_smooth()
    return set_pivot(ob, pivot)


def join(name, parts, pivot=None):
    parts = flat(parts)
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1: bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name; ob.data.name = name
    if pivot is not None:
        ob.data.shade_smooth()
        set_pivot(ob, pivot)
    return ob


def sharp(ob, angle=35):
    """Smooth shading except across real corners."""
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
    apply(ob)
    return ob


def apply(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    old = ob.data
    ob.data = me; me.name = ob.name
    if old.users == 0: bpy.data.meshes.remove(old)


def set_pivot(ob, pivot):
    ob.data.transform(Matrix.Translation(-Vector(pivot)))
    ob.location = pivot
    return ob


def shade_creases(groups, rays=40, reach=0.35):
    """Darkens the corners and folds into the vertex colors. Objects only shade others in their own group."""
    import random
    rnd = random.Random(1)
    dirs = []
    while len(dirs) < rays:
        v = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
        if 0.05 < v.length < 1: dirs.append(v.normalized())
    for group in groups:
        verts, polys = [], []
        for ob in group:
            base = len(verts)
            verts += [ob.matrix_world @ v.co for v in ob.data.vertices]
            polys += [[base + i for i in p.vertices] for p in ob.data.polygons]
        tree = BVHTree.FromPolygons(verts, polys)
        for ob in group:
            col = ob.data.color_attributes.get("Color") or ob.data.color_attributes.new("Color", 'FLOAT_COLOR', 'POINT')
            for v in ob.data.vertices:
                n = (ob.matrix_world.to_3x3() @ v.normal).normalized()
                at = ob.matrix_world @ v.co + n * 0.006
                hit = tot = 0.0
                for d in dirs:
                    if d.dot(n) < 0: d = -d
                    w = d.dot(n)
                    tot += w
                    h = tree.ray_cast(at, d, reach)
                    if h[0] is not None: hit += w * (1.0 - h[3] / reach)
                k = max(0.0, 1.0 - 1.25 * hit / tot)
                col.data[v.index].color = (k, k, k, 1.0)
            ob.data.color_attributes.active_color = col


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_apply=True, export_vertex_color='ACTIVE',
                              export_materials='NONE', export_yup=True, export_animations=False)


def look(path, paints, eye, at, size=(700, 700), hide=()):
    """A quick clay render, to check a model before it goes in the game."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.device = 'CPU'
    sc.render.resolution_x, sc.render.resolution_y = size
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.9, 0.85, 0.75, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN')); sun.data.energy = 2.6
    sun.rotation_euler = (math.radians(38), math.radians(-28), 0); bpy.context.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); cam.data.lens = 60
    bpy.context.collection.objects.link(cam); sc.camera = cam
    cam.location = eye
    cam.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat('-Z', 'Y').to_euler()
    for ob in bpy.data.objects:
        if ob.type != 'MESH': continue
        ob.hide_render = any(ob.name.startswith(h) for h in hide)
        for key, c in paints.items():
            if ob.name.startswith(key):
                m = bpy.data.materials.new(ob.name); m.use_nodes = True
                r, g, b = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
                m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (r ** 2.2, g ** 2.2, b ** 2.2, 1)
                m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.9
                ob.data.materials.clear(); ob.data.materials.append(m)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
