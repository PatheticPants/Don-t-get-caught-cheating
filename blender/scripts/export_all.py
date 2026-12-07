exec(open(r"C:\Don't get caught cheating\blender\scripts\lib.py", encoding="utf-8").read())
for o in bpy.data.objects:
    o.hide_viewport = False; o.hide_render = False
import io, contextlib
buf = io.StringIO()
with contextlib.redirect_stdout(buf):
    export_batch("kit_v1")
print(buf.getvalue().strip().splitlines()[-1])
bpy.ops.wm.save_mainfile()
