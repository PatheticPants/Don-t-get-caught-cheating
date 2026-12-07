local Players = game:GetService("Players")
local old = game.ServerStorage:FindFirstChild("RigTest"); if old then old:Destroy() end
local kt = game.ServerStorage:FindFirstChild("KitTest"); if kt then kt:Destroy() end
local desc = Instance.new("HumanoidDescription")
local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
rig.Name = "RigTest"
rig.Parent = game.ServerStorage
local out = {}
local hrp = rig.HumanoidRootPart
for _, p in rig:GetDescendants() do
	if p:IsA("BasePart") then
		local rel = hrp.CFrame:ToObjectSpace(p.CFrame)
		table.insert(out, string.format("%s %s size(%.2f,%.2f,%.2f) rel(%.2f,%.2f,%.2f) %s", p.ClassName, p.Name, p.Size.X, p.Size.Y, p.Size.Z, rel.X, rel.Y, rel.Z, p:IsA("MeshPart") and p.MeshId or ""))
	elseif p:IsA("Motor6D") then
		table.insert(out, string.format("  M6D %s %s->%s C0(%.2f,%.2f,%.2f) C1(%.2f,%.2f,%.2f)", p.Name, p.Part0 and p.Part0.Name or "?", p.Part1 and p.Part1.Name or "?", p.C0.X, p.C0.Y, p.C0.Z, p.C1.X, p.C1.Y, p.C1.Z))
	elseif not p:IsA("Attachment") and not p:IsA("Vector3Value") and not p:IsA("NumberValue") then
		table.insert(out, p.ClassName .. " " .. p.Name)
	end
end
table.insert(out, "HipHeight " .. rig.Humanoid.HipHeight)
return table.concat(out, "\n")
