exec(open(r"C:\Don't get caught cheating\blender\scripts\lib.py", encoding="utf-8").read())
import random
chrome = mat("chrome", "Metal", 0.3, 0.9); steel = mat("metal", "Metal", 0.4, 0.8)
dark = mat("metal_dark", "Metal", 0.5, 0.6); blackp = mat("black", "SmoothPlastic", 0.5)
wood = mat("wood", "Wood", 0.5); wood_d = mat("wood_dark", "Wood", 0.5)

# ------------------------------------------------------------------ Pencil (lies along Y, tip towards -Y, origin = middle, resting on z=0)
asset_begin("Pencil")
r = 0.05
cyl("Body", r, 0.9, (0, 0.05, r), mat("plastic_yellow", "SmoothPlastic", 0.4), bevel=0, rot=(90, 0, 0), verts=6, smooth_angle=20)
cyl("Ferrule", r * 1.05, 0.1, (0, 0.55, r), steel, bevel=0.005, rot=(90, 0, 0), verts=12)
cyl("Eraser", r, 0.1, (0, 0.65, r), mat("rubber", "SmoothPlastic", 0.8), bevel=0.012, rot=(90, 0, 0), verts=12)
cyl("Wood", r, 0.14, (0, -0.47, r), mat("wood_light", "Wood", 0.7), bevel=0, rot=(90, 0, 0), verts=6, r2=0.018, smooth_angle=20)
cyl("Tip", 0.018, 0.05, (0, -0.565, r), mat("graphite", "SmoothPlastic", 0.4), bevel=0, rot=(90, 0, 0), verts=6, r2=0.003, smooth_angle=20)
pivot("Grip", (0, -0.3, r))
asset_end(slot=(0, -10))

# ------------------------------------------------------------------ PaperBall
asset_begin("PaperBall")
rock("Ball", 0.26, (0, 0, 0.26), mat("paper", "SmoothPlastic", 0.9), subdiv=2, jitter=0.16, seed=3)
asset_end(slot=(2, -10))

# ------------------------------------------------------------------ Backpack (stands on the floor, front pocket towards -Y)
asset_begin("Backpack")
main = mat("plastic_red", "Fabric", 0.8)
box("Main", (1.35, 0.8, 1.7), (0, 0, 0.85), main, bevel=0.3, segs=4, taper=(0.9, 0.85))
box("Pocket", (1.05, 0.3, 0.85), (0, -0.45, 0.55), mat("B33A32", "Fabric", 0.8), bevel=0.12, segs=3)
join("Trim", [box("z", (0.9, 0.03, 0.05), (0, -0.61, 0.82), dark, bevel=0),
              tube("h", arc(0, 1.66, 0.22, 0, 180, 8), 0.045, dark),
              tube("s", [(-0.42, 0.42, 1.5), (-0.45, 0.52, 0.9), (-0.42, 0.42, 0.25)], 0.06, dark),
              tube("s", [(0.42, 0.42, 1.5), (0.45, 0.52, 0.9), (0.42, 0.42, 0.25)], 0.06, dark)])
asset_end(slot=(4, -10))

# ------------------------------------------------------------------ TrashCan
asset_begin("TrashCan")
cyl("Bin", 0.75, 2.0, (0, 0, 1.0), dark, bevel=0.04, verts=20, r2=0.98)
cyl("Rim", 1.03, 0.14, (0, 0, 2.0), steel, bevel=0.04, verts=20)
cyl("Inside", 0.9, 0.02, (0, 0, 2.075), blackp, bevel=0, verts=20)
join("Trash", [rock("b", 0.24, (0.25, 0.1, 2.1), mat("paper", "SmoothPlastic", 0.9), jitter=0.16, seed=5),
               rock("b", 0.2, (-0.3, -0.2, 2.06), mat("paper", "SmoothPlastic", 0.9), jitter=0.16, seed=9)])
asset_end(slot=(8, -10))

# ------------------------------------------------------------------ Globe
asset_begin("Globe")
cyl("Base", 0.55, 0.14, (0, 0, 0.07), wood_d, bevel=0.04, verts=20)
cyl("Stem", 0.07, 0.4, (0, 0, 0.3), steel, bevel=0.01, verts=10)
C = (0, 0, 1.3)
sphere("Ocean", 0.72, C, mat("3A86D8", "SmoothPlastic", 0.4))
rnd = random.Random(11)
land = []
for i in range(9):
    th = rnd.uniform(0, 2 * math.pi); ph = rnd.uniform(-1.0, 1.0)
    d = Vector((math.cos(th) * math.cos(ph), math.sin(th) * math.cos(ph), math.sin(ph)))
    s = rnd.uniform(0.16, 0.34)
    land.append(sphere("l", s, (C[0] + d.x * 0.6, C[1] + d.y * 0.6, C[2] + d.z * 0.6), mat("leaf", "SmoothPlastic", 0.6), scale=(1, 1, 1), u=10, v=6))
join("Land", land)
tube("Arc", arc(0, 1.3, 0.82, -70, 110, 14), 0.035, steel)
asset_end(slot=(12, -10))

# ------------------------------------------------------------------ Mug
asset_begin("Mug")
cyl("Cup", 0.24, 0.5, (0, 0, 0.25), mat("white", "SmoothPlastic", 0.3), bevel=0.03, verts=18)
cyl("Coffee", 0.2, 0.02, (0, 0, 0.5), mat("4A2E1B", "SmoothPlastic", 0.2), bevel=0, verts=18)
tube("Handle", arc(0.24, 0.26, 0.15, -90, 90, 8), 0.035, mat("white", "SmoothPlastic", 0.3))
asset_end(slot=(15, -10))

# ------------------------------------------------------------------ Apple
asset_begin("Apple")
sphere("Fruit", 0.26, (0, 0, 0.24), mat("D9483F", "SmoothPlastic", 0.3), scale=(1, 1, 0.9), u=14, v=10)
cyl("Stem", 0.02, 0.14, (0, 0, 0.5), wood_d, bevel=0, verts=6, rot=(0, 12, 0))
sphere("Leaf", 0.1, (0.09, 0, 0.52), mat("leaf", "SmoothPlastic", 0.5), scale=(1.2, 0.5, 0.25), u=8, v=6)
asset_end(slot=(17, -10))

# ------------------------------------------------------------------ BookStack
asset_begin("BookStack")
z = 0
for i, (c, w, d, h, a, ox) in enumerate((("plastic_green", 1.5, 1.1, 0.26, 4, 0), ("plastic_red", 1.35, 1.0, 0.22, -7, 0.05), ("purple", 1.2, 0.9, 0.2, 10, -0.03))):
    m = mat(c, "SmoothPlastic", 0.5)
    join("Cover%d" % i, [box("c", (w, d, 0.04), (ox, 0, z + 0.02), m, bevel=0.01, rot=(0, 0, a)),
                         box("c", (w, d, 0.04), (ox, 0, z + h - 0.02), m, bevel=0.01, rot=(0, 0, a)),
                         box("c", (0.05, d, h), (ox - (w / 2 - 0.025) * math.cos(math.radians(a)), -(w / 2 - 0.025) * math.sin(math.radians(a)), z + h / 2), m, bevel=0.01, rot=(0, 0, a))])
    box("Pages%d" % i, (w - 0.08, d - 0.08, h - 0.08), (ox + 0.02 * math.cos(math.radians(a)), 0.02 * math.sin(math.radians(a)), z + h / 2), mat("cream", "SmoothPlastic", 0.9), bevel=0, rot=(0, 0, a))
    z += h
asset_end(slot=(20, -10))

# ------------------------------------------------------------------ Plant
asset_begin("Plant")
cyl("Pot", 0.5, 0.9, (0, 0, 0.45), mat("terracotta", "SmoothPlastic", 0.8), bevel=0.04, verts=16, r2=0.68)
cyl("PotRim", 0.74, 0.16, (0, 0, 0.9), mat("terracotta", "SmoothPlastic", 0.8), bevel=0.04, verts=16)
cyl("Soil", 0.62, 0.02, (0, 0, 0.985), mat("4A3424", "SmoothPlastic", 0.9), bevel=0, verts=16)
leaves = []
rnd = random.Random(4)
for i in range(11):
    a = i * 137.5; tilt = rnd.uniform(20, 65); L = rnd.uniform(0.9, 1.5)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=1.0)
    for v in bm.verts:
        v.co.x *= 0.24; v.co.y *= 0.05; v.co.z = v.co.z * L / 2 + L / 2
    ob = _new_obj(bm)
    ob.location = (0, 0, 0.95); ob.rotation_euler = Euler((0, math.radians(tilt), math.radians(a)), "XYZ")
    leaves.append(_finish(ob, "lf", mat("leaf", "SmoothPlastic", 0.5), 0, angle=180))
join("Leaves", leaves)
asset_end(slot=(23, -10))

# ------------------------------------------------------------------ Bell (wall mounted, faces -Y, origin on the wall plane)
asset_begin("Bell")
cyl("Plate", 0.75, 0.08, (0, -0.04, 0), dark, bevel=0.02, rot=(90, 0, 0), verts=20)
bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=0.62)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.01], context="VERTS")
bmesh.ops.holes_fill(bm, edges=bm.edges)
ob = _new_obj(bm); ob.rotation_euler = Euler((math.radians(90), 0, 0)); ob.location = (0, -0.1, 0)
_finish(ob, "Dome", mat("plastic_red", "Metal", 0.3, 0.7), 0, angle=60)
cyl("Cap", 0.1, 0.1, (0, -0.72, 0), chrome, bevel=0.02, rot=(90, 0, 0), verts=12)
box("Striker", (0.16, 0.2, 0.3), (0, -0.2, -0.75), dark, bevel=0.03)
asset_end(slot=(26, -10))

# ------------------------------------------------------------------ VisionCone (flat fan, apex at origin, opens towards -Y; radius 1, half angle 35)
asset_begin("VisionCone")
fan("Fan", 1.0, 35, 0.02, (0, 0, 0.01), mat("FFF2B0", "Neon", 0.5, 0, 0.5))
o = bpy.data.objects["VisionCone.Fan"]
o.data.transform(Matrix.Rotation(math.radians(180), 4, "Z"))
asset_end(slot=(29, -10))

# ------------------------------------------------------------------ CorkBoard (wall, faces -Y, origin wall plane centre)
asset_begin("CorkBoard")
box("Cork", (6.0, 0.12, 4.0), (0, -0.06, 0), mat("C69A5E", "Fabric", 0.9), bevel=0)
join("Frame", [box("f", (6.5, 0.24, 0.28), (0, -0.12, z), wood_d, bevel=0.04) for z in (-2.12, 2.12)] +
              [box("f", (0.28, 0.24, 4.0), (x, -0.12, 0), wood_d, bevel=0.04) for x in (-3.11, 3.11)])
rnd = random.Random(2)
notes = {"plastic_yellow": [], "pink": [], "white": [], "8FD3F4": []}
pins = []
for i, (x, z, w, h) in enumerate(((-2.1, 1.0, 1.1, 1.3), (-0.6, 1.1, 0.9, 0.9), (0.9, 0.9, 1.3, 1.6), (2.2, 1.2, 0.8, 0.8), (-2.0, -0.9, 1.0, 1.0), (-0.5, -0.8, 1.4, 1.1), (1.2, -1.1, 0.9, 0.9), (2.2, -0.7, 0.9, 1.2))):
    c = list(notes.keys())[i % 4]
    a = rnd.uniform(-8, 8)
    notes[c].append(box("n", (w, 0.02, h), (x, -0.135, z), mat(c, "SmoothPlastic", 0.9), bevel=0, rot=(0, a, 0)))
    pins.append(sphere("p", 0.07, (x, -0.17, z + h / 2 - 0.12), mat("plastic_red", "SmoothPlastic", 0.3), u=8, v=6))
for c, lst in notes.items():
    join("Notes_" + c, lst)
join("Pins", pins)
asset_end(slot=(34, -10))

# ------------------------------------------------------------------ Clipboard (lies flat, clip towards +Y)
asset_begin("Clipboard")
box("Board", (0.9, 1.25, 0.05), (0, 0, 0.025), wood_d, bevel=0.015)
box("Sheet", (0.78, 1.05, 0.012), (0, -0.05, 0.056), mat("paper", "SmoothPlastic", 0.9), bevel=0)
box("Clip", (0.42, 0.16, 0.06), (0, 0.52, 0.08), chrome, bevel=0.02)
asset_end(slot=(40, -10))

bpy.ops.wm.save_mainfile()
