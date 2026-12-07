exec(open(r"C:\Don't get caught cheating\blender\scripts\lib.py", encoding="utf-8").read())
import random
# Roblox mapping (measured): roblox (x, y, z) = (-bx, bz, by). An asset's front is Blender -Y.
# Students face -Y, so they sit on the +Y side of their desk.

chrome = mat("chrome", "Metal", 0.3, 0.9)
steel = mat("metal", "Metal", 0.4, 0.8)
dark = mat("metal_dark", "Metal", 0.5, 0.6)
blackp = mat("black", "SmoothPlastic", 0.5)

# ------------------------------------------------------------------ StudentDesk
asset_begin("StudentDesk")
TOP = 3.3
box("Top", (4.0, 2.6, 0.16), (0, 0, TOP - 0.08), mat("wood_light", "Wood", 0.5), bevel=0.06, segs=3)
box("Groove", (2.2, 0.12, 0.012), (0, -1.05, TOP + 0.004), mat("wood_dark", "Wood"), bevel=0)
# book cubby, open towards the student (+Y)
cub = [box("c1", (3.5, 2.2, 0.06), (0, 0, TOP - 0.16 - 0.45), dark, bevel=0.015),
       box("c2", (0.06, 2.2, 0.45), (-1.72, 0, TOP - 0.16 - 0.225), dark, bevel=0.015),
       box("c3", (0.06, 2.2, 0.45), (1.72, 0, TOP - 0.16 - 0.225), dark, bevel=0.015),
       box("c4", (3.5, 0.06, 0.45), (0, -1.07, TOP - 0.16 - 0.225), dark, bevel=0.015)]
join("Cubby", cub)
legs = []
for sx in (-1, 1):
    x = sx * 1.78
    legs.append(tube("l", [(x, 0.95, 0.04), (x, 0.95, TOP - 0.3), (x, -0.95, TOP - 0.3), (x, -0.95, 0.04)], 0.07, chrome))
    legs.append(tube("l", [(x, 0.95, 0.55), (x, -0.95, 0.55)], 0.05, chrome))
legs.append(tube("l", [(-1.78, -0.95, 0.55), (1.78, -0.95, 0.55)], 0.05, chrome))
join("Legs", legs)
feet = [cyl("f", 0.1, 0.08, (sx * 1.78, sy * 0.95, 0.04), blackp, bevel=0.02, verts=12) for sx in (-1, 1) for sy in (-1, 1)]
join("Feet", feet)
# a couple of books peeking out of the cubby
join("BookA", [box("b", (1.1, 1.5, 0.14), (-0.8, 0.2, TOP - 0.16 - 0.45 + 0.1), mat("plastic_red", "SmoothPlastic"), bevel=0.02)])
join("BookB", [box("b", (1.0, 1.4, 0.12), (-0.75, 0.25, TOP - 0.16 - 0.45 + 0.23), mat("teal", "SmoothPlastic"), bevel=0.02)])
asset_end(slot=(8, 0))

# ------------------------------------------------------------------ StudentChair (faces -Y, origin under the seat centre)
asset_begin("StudentChair")
SEAT = 1.7
shell = mat("plastic_blue", "SmoothPlastic", 0.45)
box("Seat", (1.9, 1.8, 0.16), (0, 0, SEAT - 0.08), shell, bevel=0.07, segs=3)
box("Back", (1.9, 0.16, 1.15), (0, 0.98, SEAT + 1.35), shell, bevel=0.07, segs=3, rot=(8, 0, 0))
fr = []
for sx in (-1, 1):
    x = sx * 0.82
    fr.append(tube("t", [(x, -0.78, 0.04), (x, -0.72, SEAT - 0.2), (x, 0.8, SEAT - 0.2), (x, 1.02, SEAT + 1.75)], 0.065, chrome))
    fr.append(tube("t", [(x, 0.95, 0.04), (x, 0.8, SEAT - 0.2)], 0.065, chrome))
fr.append(tube("t", [(-0.82, -0.75, 0.7), (0.82, -0.75, 0.7)], 0.045, chrome))
fr.append(tube("t", [(-0.82, 0.9, 0.7), (0.82, 0.9, 0.7)], 0.045, chrome))
join("Frame", fr)
join("Feet", [cyl("f", 0.09, 0.07, (sx * 0.82, y, 0.035), blackp, bevel=0.02, verts=12) for sx in (-1, 1) for y in (-0.78, 0.95)])
asset_end(slot=(14, 0))

# ------------------------------------------------------------------ TeacherDesk (front/modesty panel faces -Y towards the class)
asset_begin("TeacherDesk")
wood = mat("wood", "Wood", 0.5); wood_d = mat("wood_dark", "Wood", 0.5)
TT = 3.5
box("Top", (9.4, 4.2, 0.28), (0, 0, TT - 0.14), wood_d, bevel=0.07, segs=3)
body = [box("p", (2.6, 3.6, TT - 0.28 - 0.25), (sx * 3.2, 0, 0.25 + (TT - 0.53) / 2), wood, bevel=0.05) for sx in (-1, 1)]
body.append(box("p", (3.9, 0.2, 2.2), (0, -1.6, TT - 0.28 - 1.1), wood, bevel=0.03))
join("Body", body)
join("Plinth", [box("p", (2.4, 3.4, 0.25), (sx * 3.2, 0, 0.125), wood_d, bevel=0.02) for sx in (-1, 1)])
dr, hd = [], []
for sx in (-1, 1):
    for i, (z, h) in enumerate(((2.75, 0.7), (1.95, 0.7), (0.95, 1.1))):
        dr.append(box("d", (2.2, 0.1, h), (sx * 3.2, 1.82, z), wood_d, bevel=0.03))
        hd.append(box("h", (0.8, 0.12, 0.1), (sx * 3.2, 1.92, z + h * 0.18), steel, bevel=0.03))
join("Drawers", dr); join("Handles", hd)
# name plate on the class side
box("Plate", (1.8, 0.12, 0.42), (0, -1.9, TT + 0.2), mat("gold", "Metal", 0.3, 0.9), bevel=0.03, rot=(-20, 0, 0))
asset_end(slot=(24, 0))

# ------------------------------------------------------------------ Chalkboard (wall mounted, faces -Y, origin = wall plane, bottom centre of frame)
asset_begin("Chalkboard")
BW, BH = 26.0, 8.0
box("Board", (BW, 0.16, BH), (0, -0.1, BH / 2 + 0.4), mat("chalk_green", "Slate", 0.9), bevel=0)
fw = 0.45
join("Frame", [box("f", (BW + 2 * fw, 0.34, fw), (0, -0.17, 0.4 - fw / 2), wood_d, bevel=0.05),
               box("f", (BW + 2 * fw, 0.34, fw), (0, -0.17, 0.4 + BH + fw / 2), wood_d, bevel=0.05),
               box("f", (fw, 0.34, BH), (-(BW + fw) / 2, -0.17, BH / 2 + 0.4), wood_d, bevel=0.05),
               box("f", (fw, 0.34, BH), ((BW + fw) / 2, -0.17, BH / 2 + 0.4), wood_d, bevel=0.05)])
box("Tray", (BW * 0.8, 0.55, 0.14), (0, -0.55, 0.36), wood, bevel=0.04)
join("ChalkWhite", [cyl("c", 0.045, 0.42, (x, -0.6, 0.48), mat("white", "SmoothPlastic", 0.9), bevel=0.01, rot=(0, 90, a), verts=10) for x, a in ((-6.0, 10), (-5.2, -25), (4.0, 5))])
join("ChalkPink", [cyl("c", 0.045, 0.36, (-3.6, -0.62, 0.48), mat("pink", "SmoothPlastic", 0.9), bevel=0.01, rot=(0, 90, 30), verts=10)])
box("EraserFelt", (1.0, 0.36, 0.14), (7.0, -0.58, 0.5), mat("slate", "Fabric", 0.9), bevel=0.03)
box("EraserTop", (1.0, 0.36, 0.1), (7.0, -0.58, 0.62), wood_d, bevel=0.03)
asset_end(slot=(8, 14))

# ------------------------------------------------------------------ WallClock (faces -Y, origin = centre on the wall plane)
asset_begin("WallClock")
R = 1.25
cyl("Rim", R, 0.3, (0, -0.15, 0), mat("black", "SmoothPlastic", 0.4), bevel=0.06, rot=(90, 0, 0), verts=32, segs=3)
cyl("Face", R - 0.14, 0.04, (0, -0.31, 0), mat("white", "SmoothPlastic", 0.6), bevel=0, rot=(90, 0, 0), verts=32)
ticks = []
for i in range(12):
    a = math.radians(i * 30)
    big = (i % 3 == 0)
    r = R - 0.32
    ticks.append(box("t", (0.07 if big else 0.04, 0.02, 0.22 if big else 0.13), (r * math.sin(a), -0.335, r * math.cos(a)), blackp, bevel=0, rot=(0, math.degrees(a), 0)))
join("Ticks", ticks)
box("HandHour", (0.09, 0.02, 0.6), (0, -0.35, 0.25), blackp, bevel=0)
box("HandMinute", (0.06, 0.02, 0.92), (0, -0.365, 0.4), blackp, bevel=0)
box("HandSecond", (0.025, 0.02, 1.0), (0, -0.38, 0.4), mat("plastic_red", "SmoothPlastic"), bevel=0)
cyl("Hub", 0.07, 0.06, (0, -0.37, 0), mat("plastic_red", "SmoothPlastic"), bevel=0.01, rot=(90, 0, 0), verts=12)
asset_end(slot=(40, 14))

# ------------------------------------------------------------------ Door (faces -Y into the room, origin = floor centre on the wall plane)
asset_begin("Door")
DW, DH = 4.4, 8.2
join("Frame", [box("f", (0.45, 0.7, DH + 0.45), (sx * (DW / 2 + 0.225), 0, (DH + 0.45) / 2), wood_d, bevel=0.05) for sx in (-1, 1)] +
              [box("f", (DW + 0.9, 0.7, 0.45), (0, 0, DH + 0.225), wood_d, bevel=0.05)])
slab = mat("teal", "SmoothPlastic", 0.5)
join("Slab", [box("s", (DW, 0.26, 4.4), (0, -0.1, 2.2), slab, bevel=0.03),
              box("s", (DW, 0.26, 0.9), (0, -0.1, DH - 0.45), slab, bevel=0.03),
              box("s", (1.2, 0.26, DH - 5.3), (-(DW / 2 - 0.6), -0.1, 4.4 + (DH - 5.3) / 2), slab, bevel=0.03),
              box("s", (1.2, 0.26, DH - 5.3), ((DW / 2 - 0.6), -0.1, 4.4 + (DH - 5.3) / 2), slab, bevel=0.03)])
box("Glass", (DW - 2.4, 0.06, DH - 5.3), (0, -0.1, 4.4 + (DH - 5.3) / 2), mat("glass", "Glass", 0.1), bevel=0)
box("KickPlate", (DW - 0.3, 0.04, 0.9), (0, -0.25, 0.6), steel, bevel=0.01)
join("Handle", [box("h", (0.3, 0.06, 0.9), (DW / 2 - 0.5, -0.26, 3.9), steel, bevel=0.02),
                cyl("h", 0.07, 0.3, (DW / 2 - 0.5, -0.4, 3.9), steel, bevel=0.015, rot=(90, 0, 0), verts=12),
                box("h", (0.75, 0.12, 0.14), (DW / 2 - 0.8, -0.55, 3.9), steel, bevel=0.04)])
asset_end(slot=(48, 14))

# ------------------------------------------------------------------ Window (faces -Y, origin = centre bottom on the wall plane)
asset_begin("Window")
WW, WH = 7.0, 6.4
whitep = mat("white", "SmoothPlastic", 0.5)
join("Frame", [box("f", (0.4, 0.6, WH), (sx * (WW / 2 - 0.2), 0, WH / 2), whitep, bevel=0.05) for sx in (-1, 1)] +
              [box("f", (WW, 0.6, 0.4), (0, 0, z), whitep, bevel=0.05) for z in (0.2, WH - 0.2)] +
              [box("f", (0.22, 0.36, WH - 0.6), (0, 0, WH / 2), whitep, bevel=0.03),
               box("f", (WW - 0.6, 0.36, 0.22), (0, 0, WH * 0.58), whitep, bevel=0.03)])
box("Sill", (WW + 0.6, 1.0, 0.22), (0, -0.4, -0.05), whitep, bevel=0.06, segs=3)
box("Glass", (WW - 0.6, 0.06, WH - 0.6), (0, 0.05, WH / 2), mat("glass", "Glass", 0.1), bevel=0)
asset_end(slot=(56, 14))

# ------------------------------------------------------------------ CeilingLight (origin = ceiling plane centre, hangs down)
asset_begin("CeilingLight")
box("Housing", (7.0, 2.2, 0.3), (0, 0, -0.15), mat("white", "Metal", 0.5, 0.3), bevel=0.05)
box("Diffuser", (6.5, 1.7, 0.1), (0, 0, -0.33), mat("FFF6DC", "Neon", 0.3, 0, 1.5), bevel=0.03)
asset_end(slot=(40, 0))

# ------------------------------------------------------------------ Bookshelf (faces -Y, origin floor centre, back on the wall plane y=+0.75)
asset_begin("Bookshelf")
SW, SD, SH = 6.5, 1.5, 7.2
fr = [box("s", (0.2, SD, SH), (sx * (SW / 2 - 0.1), 0, SH / 2), wood, bevel=0.04) for sx in (-1, 1)]
fr += [box("s", (SW, SD, 0.2), (0, 0, z), wood, bevel=0.04) for z in (0.3, SH - 0.1)]
shelf_z = [0.4, 2.1, 3.8, 5.5]
fr += [box("s", (SW - 0.4, SD - 0.1, 0.14), (0, 0, z + 1.63), wood, bevel=0.02) for z in shelf_z[:-1]]
fr.append(box("s", (SW - 0.2, 0.08, SH - 0.2), (0, SD / 2 - 0.04, SH / 2), wood_d, bevel=0))
fr.append(box("s", (SW, SD, 0.3), (0, 0, 0.15), wood_d, bevel=0.02))
join("Frame", fr)
rnd = random.Random(7)
cols = ["plastic_red", "plastic_blue", "plastic_green", "plastic_yellow", "purple", "cream"]
books = {c: [] for c in cols}
for z in shelf_z:
    x = -SW / 2 + 0.3
    while x < SW / 2 - 0.6:
        w = rnd.uniform(0.18, 0.4); h = rnd.uniform(1.05, 1.5); d = rnd.uniform(0.9, 1.2)
        c = rnd.choice(cols)
        if rnd.random() < 0.12:           # gap / leaning book
            x += rnd.uniform(0.2, 0.6); continue
        books[c].append(box("b", (w, d, h), (x + w / 2, -0.1 + (1.2 - d) / 2, z + h / 2 + 0.02), mat(c, "SmoothPlastic"), bevel=0.02))
        x += w + 0.015
for c, lst in books.items():
    if lst:
        join("Books_" + c, lst)
asset_end(slot=(8, 28))

# ------------------------------------------------------------------ Lockers (bank of 3, faces -Y, origin floor centre)
asset_begin("Lockers")
LW, LD, LH = 1.7, 1.6, 7.6
lcol = mat("3B7EA8", "Metal", 0.5, 0.4); ldoor = mat("4C96C4", "Metal", 0.5, 0.4)
box("Body", (LW * 3 + 0.16, LD, LH), (0, 0, LH / 2 + 0.3), lcol, bevel=0.04)
box("Base", (LW * 3 + 0.16, LD - 0.1, 0.3), (0, 0, 0.15), dark, bevel=0.02)
doors, vents, hw = [], [], []
for i in (-1, 0, 1):
    x = i * LW
    doors.append(box("d", (LW - 0.14, 0.08, LH - 0.3), (x, -LD / 2 - 0.02, LH / 2 + 0.3), ldoor, bevel=0.03))
    for k in range(5):
        vents.append(box("v", (LW - 0.7, 0.03, 0.07), (x, -LD / 2 - 0.07, LH - 0.6 - k * 0.2), dark, bevel=0))
        vents.append(box("v", (LW - 0.7, 0.03, 0.07), (x, -LD / 2 - 0.07, 1.6 - k * 0.2), dark, bevel=0))
    hw.append(box("h", (0.16, 0.14, 0.55), (x + LW / 2 - 0.3, -LD / 2 - 0.1, LH / 2 + 0.2), steel, bevel=0.03))
    hw.append(box("h", (0.6, 0.03, 0.26), (x, -LD / 2 - 0.07, LH - 1.9), steel, bevel=0.01))
join("Doors", doors); join("Vents", vents); join("Hardware", hw)
asset_end(slot=(18, 28))

bpy.ops.wm.save_mainfile()
