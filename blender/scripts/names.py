import bpy, json
want = WANT
names = [o.name for a in want for o in bpy.data.collections["A_" + a].objects]
print(json.dumps(names))
