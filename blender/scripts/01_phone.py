exec(open(r"C:\Don't get caught cheating\blender\scripts\lib.py", encoding="utf-8").read())

# ---- Phone: lies flat, screen up (+Z), top of the phone towards +Y. 0.62 x 1.24 x 0.09 studs.
asset_begin("Phone")
W, H, T = 0.62, 1.24, 0.09
# rounded-rectangle body from an outline so the corners are properly round
def rrect(w, h, r, n=6):
    pts = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts
poly_extrude("Body", rrect(W, H, 0.11), T, (0, 0, T / 2), mat("black", "SmoothPlastic", 0.35), bevel=0.018, segs=3)
poly_extrude("Case", rrect(W + 0.05, H + 0.05, 0.13), T * 0.8, (0, 0, T * 0.4), mat("plastic_blue", "SmoothPlastic", 0.5), bevel=0.02, segs=3)
# camera bump on the back (-Z side) at the top left, plus lens
poly_extrude("CamBump", rrect(0.22, 0.22, 0.06, 4), 0.03, (-0.15, 0.42, -0.012), mat("metal_dark", "Metal", 0.3, 0.8), bevel=0.008)
cyl("Lens", 0.055, 0.02, (-0.15, 0.42, -0.03), mat("glass", "Glass", 0.1), bevel=0.004, verts=16)
# side buttons
box("Buttons", (0.02, 0.2, 0.03), (W / 2 + 0.03, 0.2, T * 0.5), mat("metal", "Metal", 0.3, 0.8), bevel=0.006)
asset_end(slot=(0, 0))

bpy.ops.wm.save_mainfile()
