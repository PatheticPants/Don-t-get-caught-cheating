exec(open(r"C:\Don't get caught cheating\blender\scripts\lib.py", encoding="utf-8").read())

# Fresh scene: Edward opened an empty Blender for this build. Keep nothing from the default file.
if not bpy.data.filepath:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "classroom_kit.blend"))

sc = bpy.context.scene
sc.unit_settings.system = "METRIC"
# soft daylight so the kit reads well in Material Preview / renders
if "KitSun" not in bpy.data.objects:
    sun = bpy.data.lights.new("KitSun", "SUN"); sun.energy = 3.0
    so = bpy.data.objects.new("KitSun", sun); sc.collection.objects.link(so)
    so.rotation_euler = Euler((math.radians(50), 0, math.radians(30)))
w = sc.world or bpy.data.worlds.new("World"); sc.world = w
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.75, 0.82, 0.9, 1); bg.inputs[1].default_value = 0.9
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces[0].shading.type = "MATERIAL"
bpy.ops.wm.save_mainfile()
print("saved", bpy.data.filepath)
