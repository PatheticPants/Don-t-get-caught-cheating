"""Preview assets from the open Blender.  python tools/look.py <size> '<views json>' Asset [Asset...]"""
import json, os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
def call(tool, args, extra=()):
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump(args, f); tmp = f.name
    r = subprocess.run([sys.executable, os.path.join(HERE, "mcp_call.py"), "blender", tool, "--json-file", tmp, "--timeout", "300", *extra], capture_output=True)
    os.unlink(tmp)
    return r.stdout.decode("utf-8", "replace")
size, views, groups = int(sys.argv[1]), json.loads(sys.argv[2]), " ".join(sys.argv[3:]).split("/")
shading = os.environ.get("SHADING", "material")
files = []
for g in groups:
    assets = g.split()
    code = "import bpy, json; print('NAMES' + json.dumps([o.name for a in %r for o in bpy.data.collections['A_' + a].objects]))" % (assets,)
    out = call("execute_blender_code", {"code": code, "user_prompt": "Use blender mcp for modeling."})
    names = json.loads(out[out.index("NAMES") + 5:].splitlines()[0])
    out = call("look", {"mode": "angles", "shading": shading, "views": views, "max_size": size, "target": names,
                        "user_prompt": "Use blender mcp for modeling."}, ("--save-images", os.path.join(ROOT, "blender", "preview")))
    files.append(out.strip().splitlines()[-1].replace("[image saved] ", ""))
if len(files) == 1:
    print(files[0])
else:
    from PIL import Image
    ims = [Image.open(f) for f in files]
    cols = int(os.environ.get("COLS", "2"))
    w = max(i.width for i in ims); h = max(i.height for i in ims)
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (w * cols, h * rows), (40, 40, 40))
    for k, im in enumerate(ims):
        sheet.paste(im, ((k % cols) * w, (k // cols) * h))
    outp = os.path.join(ROOT, "blender", "preview", "sheet_%s.png" % "_".join(g.split()[0] for g in groups)[:60])
    sheet.save(outp); print(outp)
