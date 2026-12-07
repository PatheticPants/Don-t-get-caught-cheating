"""Push src/ into the open Studio place (like a one-way Rojo).  python tools/sync.py [path-filter]"""
import json, os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); SRC = os.path.join(ROOT, "src")
MOUNT = {"ReplicatedStorage": 'game:GetService("ReplicatedStorage")', "ServerScriptService": 'game:GetService("ServerScriptService")',
         "ServerStorage": 'game:GetService("ServerStorage")', "StarterPlayerScripts": 'game:GetService("StarterPlayer").StarterPlayerScripts',
         "ReplicatedFirst": 'game:GetService("ReplicatedFirst")'}
flt = sys.argv[1] if len(sys.argv) > 1 else ""
files = []
for dp, dn, fn in os.walk(SRC):
    for f in fn:
        if f.endswith(".luau"):
            rel = os.path.relpath(os.path.join(dp, f), SRC).replace("\\", "/")
            if flt in rel:
                files.append(rel)
files.sort()

def rbx(code):
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump({"code": code, "datamodel_type": "Edit"}, f); tmp = f.name
    r = subprocess.run([sys.executable, os.path.join(HERE, "mcp_call.py"), "roblox", "execute_luau", "--json-file", tmp, "--timeout", "120"], capture_output=True)
    os.unlink(tmp)
    return (r.stdout.decode("utf-8", "replace") + r.stderr.decode("utf-8", "replace")).strip()

HEAD = '''
local function ensure(root, segs, className, name)
	local cur = root
	for _, s in segs do
		local nxt = cur:FindFirstChild(s)
		if not nxt then nxt = Instance.new("Folder"); nxt.Name = s; nxt.Parent = cur end
		cur = nxt
	end
	local inst = cur:FindFirstChild(name)
	if inst and inst.ClassName ~= className then inst:Destroy(); inst = nil end
	if not inst then inst = Instance.new(className); inst.Name = name; inst.Parent = cur end
	return inst
end
local n = 0
'''
chunks, cur, size = [], HEAD, 0
for rel in files:
    segs = rel.split("/")
    root, dirs, fname = segs[0], segs[1:-1], segs[-1]
    if fname.endswith(".server.luau"): cls, name = "Script", fname[:-12]
    elif fname.endswith(".client.luau"): cls, name = "LocalScript", fname[:-12]
    else: cls, name = "ModuleScript", fname[:-5]
    src = open(os.path.join(SRC, rel), encoding="utf-8").read()
    lvl = "=" * 12
    assert "]" + lvl + "]" not in src
    piece = 'do local s = ensure(%s, {%s}, "%s", "%s"); s.Source = [%s[\n%s]%s]; n += 1 end\n' % (
        MOUNT[root], ", ".join('"%s"' % d for d in dirs), cls, name, lvl, src, lvl)
    if size + len(piece) > 90000 and size > 0:
        chunks.append(cur + 'return n .. " scripts synced"'); cur, size = HEAD, 0
    cur += piece; size += len(piece)
chunks.append(cur + 'return n .. " scripts synced"')
for c in chunks:
    print(rbx(c))
