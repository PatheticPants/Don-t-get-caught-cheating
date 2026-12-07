exec(open(r"C:\Don't get caught cheating\blender\scripts\lib.py", encoding="utf-8").read())
# One original toy-style character, standing, facing -Y, feet on z=0. Hair and accessories are extra
# parts in the same space, so the Roblox side just keeps the ones a character wears.
# Roblox x = -Blender x, so the character's RIGHT side is Blender -X.
asset_begin("Kid")
skin = mat("skin", "SmoothPlastic", 0.6); shirt = mat("plastic_blue", "SmoothPlastic", 0.7)
pants = mat("39414A", "SmoothPlastic", 0.7); shoe = mat("white", "SmoothPlastic", 0.5)
hair = mat("5A3A22", "SmoothPlastic", 0.7); blk = mat("black", "SmoothPlastic", 0.3)
HZ = 5.03   # head centre

box("Head", (1.3, 1.2, 1.15), (0, 0, HZ), skin, bevel=0.3, segs=4)
join("Eyes", [sphere("e", 0.1, (sx * 0.27, -0.6, HZ + 0.06), blk, scale=(0.9, 0.35, 1.35), u=10, v=8) for sx in (-1, 1)])
tube("Mouth", arc(0, HZ - 0.16, 0.17, 215, 325, 8, y=-0.61), 0.028, mat("7A3B2E", "SmoothPlastic", 0.5))
box("Torso", (1.7, 0.9, 1.75), (0, 0, 3.555), shirt, bevel=0.2, segs=3)
box("Hips", (1.62, 0.88, 0.5), (0, 0, 2.5), pants, bevel=0.14, segs=3)
for sx, side in ((1, "L"), (-1, "R")):
    x = sx * 1.12
    box("UpperArm" + side, (0.52, 0.56, 1.0), (x, 0, 3.86), shirt, bevel=0.14, segs=3)
    join("LowerArm" + side, [box("a", (0.44, 0.48, 0.82), (x, 0, 2.98), skin, bevel=0.12, segs=3),
                             box("a", (0.52, 0.56, 0.5), (x, -0.02, 2.4), skin, bevel=0.2, segs=3),
                             box("a", (0.16, 0.3, 0.26), (x - sx * 0.3, -0.12, 2.48), skin, bevel=0.07, segs=2)])
    lx = sx * 0.42
    box("UpperLeg" + side, (0.7, 0.72, 1.12), (lx, 0, 1.85), pants, bevel=0.14, segs=3)
    box("LowerLeg" + side, (0.62, 0.64, 1.0), (lx, 0, 0.8), pants, bevel=0.12, segs=3)
    box("Shoe" + side, (0.68, 1.02, 0.36), (lx, -0.15, 0.18), shoe, bevel=0.13, segs=3)
    pivot("Shoulder" + side, (x, 0, 4.2)); pivot("Elbow" + side, (x, 0, 3.38)); pivot("Grip" + side, (x, -0.05, 2.36))
    pivot("Hip" + side, (lx, 0, 2.4)); pivot("Knee" + side, (lx, 0, 1.3)); pivot("Ankle" + side, (lx, 0, 0.36))
pivot("Neck", (0, 0, 4.43)); pivot("Waist", (0, 0, 2.72)); pivot("Root", (0, 0, 2.4)); pivot("HeadCentre", (0, 0, HZ)); pivot("Eyes", (0, -0.6, HZ + 0.06))

def cap_base(name=None, grow=0.0):
    parts = [box("h", (1.42 + grow, 1.3 + grow, 0.62), (0, 0.04, HZ + 0.4), hair, bevel=0.27, segs=4),
             box("h", (1.42 + grow, 0.5, 0.95), (0, 0.44, HZ + 0.08), hair, bevel=0.2, segs=3)]
    return parts

# --- hair styles
join("Hair_Short", cap_base() + [box("h", (1.25, 0.22, 0.26), (0.05, -0.56, HZ + 0.5), hair, bevel=0.1, rot=(0, 6, 0))])
spikes = cap_base()
import random
rnd = random.Random(5)
for (x, y) in ((-0.42, -0.35), (0.0, -0.45), (0.42, -0.35), (-0.3, 0.05), (0.3, 0.05), (0, 0.3), (-0.45, 0.3), (0.45, 0.3)):
    spikes.append(cyl("s", 0.24, 0.6, (x, y, HZ + 0.86), hair, bevel=0, verts=7, r2=0.02, rot=(rnd.uniform(-30, 5) + (-25 if y < 0 else 15), x * 40, 0)))
join("Hair_Spiky", spikes)
join("Hair_Bob", cap_base() + [box("h", (0.2, 1.1, 1.15), (sx * 0.68, 0.1, HZ - 0.12), hair, bevel=0.09, segs=2) for sx in (-1, 1)] +
     [box("h", (1.42, 0.24, 1.3), (0, 0.6, HZ - 0.18), hair, bevel=0.1, segs=2),
      box("h", (1.3, 0.2, 0.3), (0, -0.57, HZ + 0.47), hair, bevel=0.09)])
join("Hair_Pony", cap_base() + [sphere("h", 0.3, (0, 0.92, HZ + 0.1), hair, scale=(0.8, 0.9, 1.9), u=12, v=8),
                                box("h", (1.3, 0.2, 0.22), (0, -0.57, HZ + 0.52), hair, bevel=0.09)])
box("HairTie", (0.3, 0.2, 0.14), (0, 0.72, HZ + 0.42), mat("pink", "SmoothPlastic", 0.5), bevel=0.05)
curl = []
for (x, y, z, r) in ((0, 0, 0.62, 0.52), (-0.5, -0.1, 0.5, 0.4), (0.5, -0.1, 0.5, 0.4), (-0.55, 0.35, 0.3, 0.42), (0.55, 0.35, 0.3, 0.42),
                     (0, 0.55, 0.35, 0.48), (0, -0.4, 0.58, 0.36), (-0.3, 0.55, -0.1, 0.36), (0.3, 0.55, -0.1, 0.36), (-0.62, 0.2, -0.05, 0.3), (0.62, 0.2, -0.05, 0.3)):
    curl.append(sphere("c", r, (x, y, HZ + z), hair, u=10, v=7))
join("Hair_Curly", curl)
join("Hair_Bun", cap_base() + [sphere("h", 0.36, (0, 0.28, HZ + 0.92), hair, u=12, v=8),
                               box("h", (1.36, 0.2, 0.2), (0, -0.57, HZ + 0.55), hair, bevel=0.08)])
# --- cap (recolourable)
capc = mat("plastic_red", "SmoothPlastic", 0.6)
join("Cap", [box("c", (1.44, 1.34, 0.6), (0, 0.02, HZ + 0.42), capc, bevel=0.28, segs=4),
             box("c", (1.1, 0.7, 0.1), (0, -0.85, HZ + 0.3), capc, bevel=0.045, segs=2)])
# --- glasses
gl = mat("black", "SmoothPlastic", 0.3)
rings = []
for sx in (-1, 1):
    rings.append(tube("g", arc(sx * 0.3, HZ + 0.06, 0.2, 0, 360, 14, y=-0.64)[:-1], 0.03, gl, closed=True))
    rings.append(box("g", (0.04, 0.7, 0.05), (sx * 0.66, -0.3, HZ + 0.1), gl, bevel=0))
    rings.append(box("g", (0.18, 0.04, 0.05), (sx * 0.58, -0.64, HZ + 0.1), gl, bevel=0))
rings.append(box("g", (0.2, 0.04, 0.05), (0, -0.64, HZ + 0.1), gl, bevel=0))
join("Glasses", rings)
join("Lenses", [cyl("l", 0.19, 0.012, (sx * 0.3, -0.64, HZ + 0.06), mat("glass", "Glass", 0.1), bevel=0, rot=(90, 0, 0), verts=14) for sx in (-1, 1)])
# --- teacher bits
join("BrowsAngry", [box("b", (0.34, 0.06, 0.09), (sx * 0.28, -0.6, HZ + 0.3), blk, bevel=0.02, rot=(0, sx * -18, 0)) for sx in (-1, 1)])
join("Mustache", [sphere("m", 0.2, (sx * 0.16, -0.62, HZ - 0.14), hair, scale=(1.1, 0.4, 0.5), u=10, v=6) for sx in (-1, 1)])
tie = mat("plastic_red", "Fabric", 0.6)
join("Tie", [box("t", (0.26, 0.1, 0.24), (0, -0.47, 4.22), tie, bevel=0.04),
             poly_extrude("t", [(-0.12, 0), (-0.2, -0.95), (0, -1.2), (0.2, -0.95), (0.12, 0)], 0.06, (0, -0.48, 4.12), tie, bevel=0.01, rot=(90, 0, 0))])
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=18, radius1=1.12, radius2=0.86, depth=1.55)
for v in bm.verts:
    v.co.y *= 0.62
ob = _new_obj(bm); ob.location = (0, 0, 1.95)
_finish(ob, "Skirt", mat("39414A", "Fabric", 0.8), 0.04, 2)
join("Collar", [box("c", (0.5, 0.12, 0.2), (sx * 0.28, -0.42, 4.38), mat("white", "SmoothPlastic", 0.6), bevel=0.04, rot=(0, sx * 25, 0)) for sx in (-1, 1)])
asset_end(slot=(0, -22))
bpy.ops.wm.save_mainfile()
