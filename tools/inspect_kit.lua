local m = game.ServerStorage:FindFirstChild("KitTest")
local out = {}
local function walk(i, d)
	local line = string.rep("  ", d) .. i.ClassName .. " " .. i.Name
	if i:IsA("BasePart") then
		local p, s = i.Position, i.Size
		local rx, ry, rz = i.CFrame:ToOrientation()
		line ..= string.format(" pos(%.3f,%.3f,%.3f) size(%.3f,%.3f,%.3f) rot(%.0f,%.0f,%.0f) col %s mat %s tex[%s]", p.X, p.Y, p.Z, s.X, s.Y, s.Z, math.deg(rx), math.deg(ry), math.deg(rz), i.Color:ToHex(), i.Material.Name, i:IsA("MeshPart") and i.TextureID or "")
	elseif i:IsA("Model") then
		local cf, s = i:GetBoundingBox()
		line ..= string.format(" bbox c(%.3f,%.3f,%.3f) s(%.3f,%.3f,%.3f)", cf.X, cf.Y, cf.Z, s.X, s.Y, s.Z)
	end
	table.insert(out, line)
	for _, c in i:GetChildren() do walk(c, d + 1) end
end
walk(m, 0)
return table.concat(out, "\n")
