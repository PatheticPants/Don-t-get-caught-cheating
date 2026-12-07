"""House toolkit for the classroom assets. Exec'd at the top of every asset script.

Conventions
- 1 Blender unit = 1 Roblox stud while modelling. Z up, -Y is the asset's front.
- Every asset lives in a collection "A_<Asset>" and is built around the world origin, then parked on a
  display grid so the whole kit can be seen at once in the open Blender.
- Every mesh object is one flat colour and is named "<Asset>.<Part>". The colour, Roblox material and
  bounding box go into blender/export/manifest.json, which the Studio import script reads.
"""
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix, Euler

ROOT = r"C:\Don't get caught cheating\blender"
EXPORT = os.path.join(ROOT, "export")
REG_KEY = "dgcc_assets"   # scene custom property: {asset: {"slot": [x, y]}}

# ---------------------------------------------------------------- colours
PAL = {
    "wood":      "C9935A", "wood_dark": "8A5A34", "wood_light": "E3BD86",
    "metal":     "8C939C", "metal_dark": "4B5159", "chrome": "C9CED4",
    "plastic_blue": "3F7FD9", "plastic_red": "D9483F", "plastic_green": "3FA66B", "plastic_yellow": "F2C230",
    "black":     "1E1F24", "white": "F4F2EC", "paper": "FBF8EE", "cream": "EDE3CC",
    "chalk_green": "2F5D4A", "slate": "39414A", "brick": "B5553C", "glass": "A9D6F2",
    "skin":      "F0C39A", "pink": "F28FB0", "orange": "F08A3C", "purple": "8A63D2", "teal": "2FB3A6",
    "gold":      "E0B040", "leaf": "4FA34A", "terracotta": "C96F4A", "rubber": "E87C8C", "graphite": "55585F",
}

def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def hex_rgb(h):
    h = PAL.get(h, h)
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)), h

def mat(colour, rbx="SmoothPlastic", rough=0.55, metal=0.0, emit=0.0):
    """One material per (colour, roblox material). Returns the material."""
    (r, g, b), hx = hex_rgb(colour)
    name = "M_%s_%s" % (hx, rbx)
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    lin = (_lin(r), _lin(g), _lin(b), 1.0)
    bsdf.inputs["Base Color"].default_value = lin
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = lin
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = lin
    m["hex"] = hx
    m["rbx"] = rbx
    return m

# ---------------------------------------------------------------- collections
def asset_begin(asset):
    """Create (or empty) the asset's collection and make it the build target."""
    name = "A_" + asset
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    for o in list(col.objects):
        me = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if me is not None and me.users == 0 and isinstance(me, bpy.types.Mesh):
            bpy.data.meshes.remove(me)
    for me in list(bpy.data.meshes):
        if me.users == 0:
            bpy.data.meshes.remove(me)
    bpy.context.scene["dgcc_current"] = asset
    bpy.context.scene["dgcc_pivots"] = "{}"
    return col

def pivot(name, loc):
    """Record a named joint/attachment point (asset space) for the Roblox side."""
    pv = json.loads(bpy.context.scene.get("dgcc_pivots", "{}"))
    pv[name] = [round(float(c), 4) for c in loc]
    bpy.context.scene["dgcc_pivots"] = json.dumps(pv)

def _col():
    return bpy.data.collections["A_" + bpy.context.scene["dgcc_current"]]

def _finish(obj, part, material, bevel=0.0, segs=2, smooth=True, angle=40.0):
    asset = bpy.context.scene["dgcc_current"]
    _name(obj, "%s.%s" % (asset, part))
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    _col().objects.link(obj)
    obj.data.materials.clear()
    obj.data.materials.append(material)
    # bake the object transform into the mesh: Roblox then gets mesh axes == asset axes
    obj.data.transform(Matrix.LocRotScale(obj.location, obj.rotation_euler, obj.scale))
    obj.location = (0, 0, 0); obj.rotation_euler = (0, 0, 0); obj.scale = (1, 1, 1)
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = segs
        b.limit_method = "ANGLE"
        b.angle_limit = math.radians(35)
        b.harden_normals = False
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
        try:
            m = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
            m.keep_sharp = True
        except Exception:
            pass
        # sharp edges by angle so flat faces stay flat
        bm = bmesh.new(); bm.from_mesh(obj.data)
        for e in bm.edges:
            if len(e.link_faces) == 2:
                e.smooth = e.calc_face_angle(0.0) < math.radians(angle)
        bm.to_mesh(obj.data); bm.free()
    return obj

def _name(obj, name):
    old_o = bpy.data.objects.get(name)
    if old_o is not None and old_o != obj:
        old_o.name = name + ".stale"
    old_m = bpy.data.meshes.get(name)
    if old_m is not None and old_m != obj.data:
        if old_m.users == 0:
            bpy.data.meshes.remove(old_m)
        else:
            old_m.name = name + ".stale"
    obj.name = name
    obj.data.name = name

def _new_obj(bm, name="tmp"):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob

# ---------------------------------------------------------------- primitives
def box(part, size, loc, material, bevel=0.03, rot=(0, 0, 0), segs=2, taper=None):
    """Axis box. size = full (x, y, z), loc = centre. taper=(tx, ty) scales the top face."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]; v.co.y *= size[1]; v.co.z *= size[2]
        if taper and v.co.z > 0:
            v.co.x *= taper[0]; v.co.y *= taper[1]
    ob = _new_obj(bm)
    ob.location = loc
    ob.rotation_euler = Euler([math.radians(a) for a in rot])
    return _finish(ob, part, material, bevel, segs)

def cyl(part, radius, depth, loc, material, bevel=0.02, rot=(0, 0, 0), verts=20, r2=None, segs=2, smooth_angle=40.0):
    """Cylinder/cone along local Z. r2 = top radius (defaults to radius)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=verts,
                          radius1=radius, radius2=radius if r2 is None else r2, depth=depth)
    ob = _new_obj(bm)
    ob.location = loc
    ob.rotation_euler = Euler([math.radians(a) for a in rot])
    return _finish(ob, part, material, bevel, segs, angle=smooth_angle)

def sphere(part, radius, loc, material, scale=(1, 1, 1), u=20, v=12):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=radius)
    for vert in bm.verts:
        vert.co.x *= scale[0]; vert.co.y *= scale[1]; vert.co.z *= scale[2]
    ob = _new_obj(bm)
    ob.location = loc
    return _finish(ob, part, material, 0, angle=180.0)

def rock(part, radius, loc, material, subdiv=2, jitter=0.25, seed=1, scale=(1, 1, 1)):
    """Faceted lumpy ball (crumpled paper)."""
    import random
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-jitter, jitter)
        v.co.x *= scale[0]; v.co.y *= scale[1]; v.co.z *= scale[2]
    ob = _new_obj(bm)
    ob.location = loc
    return _finish(ob, part, material, 0, smooth=False)

def fan(part, radius, half_angle, thickness, loc, material, steps=16):
    """Flat circular sector lying in XY, apex at loc, opening towards +Y."""
    pts = [(0.0, 0.0)]
    for i in range(steps + 1):
        a = math.radians(90 - half_angle + 2 * half_angle * i / steps)
        pts.append((radius * math.cos(a), radius * math.sin(a)))
    return poly_extrude(part, pts[::-1], thickness, loc, material, bevel=0)

def arc(cx, cz, r, a0, a1, n=12, y=0.0, plane="xz"):
    """Points on an arc (degrees). plane xz -> (x, y, z); plane yz -> (y const x)."""
    out = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        if plane == "xz":
            out.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
        else:
            out.append((y, cx + r * math.cos(a), cz + r * math.sin(a)))
    return out

def tube(part, points, radius, material, verts=10, closed=False):
    """Round tube swept along a polyline of (x, y, z) points; corners are filleted by the curve."""
    cu = bpy.data.curves.new("tmpcurve", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = max(1, verts // 4 - 1)
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(points) - 1)
    for p, co in zip(sp.points, points):
        p.co = (co[0], co[1], co[2], 1)
    sp.use_cyclic_u = closed
    tmp = bpy.data.objects.new("tmpcurve", cu)
    bpy.context.scene.collection.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp, do_unlink=True)
    bpy.data.curves.remove(cu)
    ob = bpy.data.objects.new("tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    return _finish(ob, part, material, 0, angle=60.0)

def poly_extrude(part, outline, depth, loc, material, bevel=0.02, rot=(0, 0, 0), segs=2):
    """Extrude a 2D outline [(x, y), ...] (counter-clockwise) by depth along +Z, centred on Z."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, -depth / 2)) for x, y in outline]
    f = bm.faces.new(vs)
    res = bmesh.ops.extrude_face_region(bm, geom=[f])
    for el in res["geom"]:
        if isinstance(el, bmesh.types.BMVert):
            el.co.z += depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _new_obj(bm)
    ob.location = loc
    ob.rotation_euler = Euler([math.radians(a) for a in rot])
    return _finish(ob, part, material, bevel, segs)

def join(part, objs, material=None):
    """Join several built objects (same colour) into one part. Modifiers are applied first."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for o in objs:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    m = material or objs[0].data.materials[0]
    for o in objs:
        me = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.meshes.remove(me)
    ob = _new_obj(bm)
    asset = bpy.context.scene["dgcc_current"]
    _name(ob, "%s.%s" % (asset, part))
    for c in list(ob.users_collection):
        c.objects.unlink(ob)
    _col().objects.link(ob)
    ob.data.materials.append(m)
    for p in ob.data.polygons:
        p.use_smooth = True
    bm2 = bmesh.new(); bm2.from_mesh(ob.data)
    for e in bm2.edges:
        if len(e.link_faces) == 2:
            e.smooth = e.calc_face_angle(0.0) < math.radians(40)
    bm2.to_mesh(ob.data); bm2.free()
    return ob

# ---------------------------------------------------------------- display grid
def _reg():
    v = bpy.context.scene.get(REG_KEY, "{}")
    return json.loads(v) if isinstance(v, str) else {}

def asset_end(slot=None):
    """Park the finished asset on the display grid. slot = (x, y) in studs."""
    asset = bpy.context.scene["dgcc_current"]
    reg = _reg()
    if slot is None:
        slot = reg.get(asset, {}).get("slot", [0, 0])
    reg[asset] = {"slot": [float(slot[0]), float(slot[1])], "pivots": json.loads(bpy.context.scene.get("dgcc_pivots", "{}"))}
    bpy.context.scene[REG_KEY] = json.dumps(reg)
    for o in _col().objects:
        o.location.x += slot[0]; o.location.y += slot[1]
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in _col().objects:
        me = o.evaluated_get(dg).to_mesh()
        tris += sum(len(p.vertices) - 2 for p in me.polygons)
    print("%s: %d parts, %d tris" % (asset, len(_col().objects), tris))

def asset_names():
    return sorted(_reg().keys())

# ---------------------------------------------------------------- export
def export_batch(batch, assets=None):
    """Write blender/export/<batch>.glb with the named assets laid out on their grid slots, and merge
    their part data (colour, material, asset-space bounds) into manifest.json."""
    reg = _reg()
    assets = assets or sorted(reg.keys())
    os.makedirs(EXPORT, exist_ok=True)
    man_path = os.path.join(EXPORT, "manifest.json")
    man = json.load(open(man_path)) if os.path.exists(man_path) else {"assets": {}}
    dg = bpy.context.evaluated_depsgraph_get()
    bpy.ops.object.select_all(action="DESELECT")
    total = 0
    for a in assets:
        slot = reg[a]["slot"]
        parts = {}
        for o in bpy.data.collections["A_" + a].objects:
            ev = o.evaluated_get(dg)
            me = ev.to_mesh()
            mw = o.matrix_world
            xs = [mw @ v.co for v in me.vertices]
            lo = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
            hi = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
            tris = sum(len(p.vertices) - 2 for p in me.polygons)
            total += tris
            _name(o, o.name)
            m = o.data.materials[0]
            c = (lo + hi) / 2
            parts[o.name.split(".", 1)[1]] = {
                "hex": m["hex"], "rbx": m["rbx"], "tris": tris,
                # asset space (slot removed), Blender axes
                "center": [round(c.x - slot[0], 4), round(c.y - slot[1], 4), round(c.z, 4)],
                "size": [round(hi.x - lo.x, 4), round(hi.y - lo.y, 4), round(hi.z - lo.z, 4)],
            }
            o.select_set(True)
        man["assets"][a] = {"slot": slot, "batch": batch, "parts": parts, "pivots": reg[a].get("pivots", {})}
    path = os.path.join(EXPORT, batch + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_materials="EXPORT", export_cameras=False,
                              export_lights=False, export_animations=False)
    bpy.ops.object.select_all(action="DESELECT")
    json.dump(man, open(man_path, "w"), indent=1)
    print("exported %s: %d assets, %d tris, %.0f KB" % (path, len(assets), total, os.path.getsize(path) / 1024))
