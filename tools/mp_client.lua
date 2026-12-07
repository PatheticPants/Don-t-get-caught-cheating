-- Client: what this player sees
local lp = game.Players.LocalPlayer
local out = { "I am " .. lp.Name .. " desk " .. tostring(lp:GetAttribute("Desk")) .. " pose " .. tostring(lp:GetAttribute("Pose")) }
for _, p in game.Players:GetPlayers() do
	if p ~= lp then
		local c = p.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local desk
		for _, d in workspace.Classroom.Desks:GetChildren() do
			if d:GetAttribute("Occupant") == p.UserId then desk = d end
		end
		local dist = hrp and desk and (hrp.Position - desk.Seat.Position).Magnitude
		table.insert(out, string.format("see %s at %s, %.1f studs from their seat", p.Name, tostring(desk and desk.Name), dist or -1))
	end
end
local lw = workspace:FindFirstChild("LocalWorld")
local kids = 0
if lw then for _, m in lw:GetChildren() do if m:IsA("Model") then kids += 1 end end end
table.insert(out, "LocalWorld models: " .. kids)
local dg = lp.PlayerGui:FindFirstChild("DeskGuis")
if dg then
	local names = {}
	for _, g in dg:GetChildren() do table.insert(names, g.Name .. "@" .. tostring(g.Adornee and g.Adornee.Parent.Name)) end
	table.insert(out, "DeskGuis: " .. table.concat(names, ", "))
end
return table.concat(out, "\n")
