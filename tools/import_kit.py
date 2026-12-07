"""Insert an uploaded kit batch into Studio and rebuild each asset as a clean Model in ReplicatedStorage.Assets.
usage: python tools/import_kit.py <batch> <assetId>"""
import json, os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
batch, asset_id = sys.argv[1], sys.argv[2]
man = json.load(open(os.path.join(ROOT, "blender", "export", "manifest.json")))
man = {"assets": {k: v for k, v in man["assets"].items() if v["batch"] == batch}}

def rbx(tool, args, timeout=300):
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump(args, f); tmp = f.name
    r = subprocess.run([sys.executable, os.path.join(HERE, "mcp_call.py"), "roblox", tool, "--json-file", tmp, "--timeout", str(timeout)], capture_output=True)
    os.unlink(tmp)
    return r.stdout.decode("utf-8", "replace") + r.stderr.decode("utf-8", "replace")

print(rbx("insert_asset", {"assetId": asset_id, "assetType": "Model", "assetName": "KitImport_" + batch, "parentPath": "game.ServerStorage"})[:200])
lua = r'''
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local manifest = HttpService:JSONDecode([==[%s]==])
local src = game.ServerStorage:FindFirstChild("KitImport_%s")
local folder = RS:FindFirstChild("Assets") or Instance.new("Folder")
folder.Name = "Assets"; folder.Parent = RS
local byName = {}
for _, d in src:GetDescendants() do
	if d:IsA("MeshPart") then byName[d.Name] = d end
end
local report, n, bad = {}, 0, 0
for assetName, a in manifest.assets do
	local old = folder:FindFirstChild(assetName)
	if old then old:Destroy() end
	local model = Instance.new("Model")
	model.Name = assetName
	for partName, p in a.parts do
		local s = byName[assetName .. "." .. partName]
		if not s then
			bad += 1; table.insert(report, "MISSING " .. assetName .. "." .. partName)
		else
			local mp = s:Clone()
			mp.Name = partName
			local want = Vector3.new(p.size[1], p.size[3], p.size[2])
			local err = (mp.Size - want).Magnitude / math.max(want.Magnitude, 0.01)
			if err > 0.03 then
				bad += 1
				table.insert(report, string.format("SIZE %%s.%%s got (%%.2f,%%.2f,%%.2f) want (%%.2f,%%.2f,%%.2f)", assetName, partName, mp.Size.X, mp.Size.Y, mp.Size.Z, want.X, want.Y, want.Z))
			end
			mp.CFrame = CFrame.new(-p.center[1], p.center[3], p.center[2])
			mp.Color = Color3.fromHex(p.hex)
			mp.Material = Enum.Material[p.rbx]
			if p.rbx == "Glass" then mp.Transparency = 0.55 end
			mp.Anchored = true; mp.CanCollide = false; mp.CanTouch = false; mp.CanQuery = false
			mp.Parent = model
			n += 1
		end
	end
	model.WorldPivot = CFrame.new()
	for name, v in a.pivots do
		model:SetAttribute("P_" .. name, Vector3.new(-v[1], v[3], v[2]))
	end
	model.Parent = folder
	task.wait()
end
src:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Import kit %s")
table.insert(report, string.format("%%d parts imported, %%d problems", n, bad))
return table.concat(report, "\n")
''' % (json.dumps(man), batch, batch)
print(rbx("execute_luau", {"code": lua, "datamodel_type": "Edit"}))
