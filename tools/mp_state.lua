-- Server: who sits where
local out = {}
for _, p in game.Players:GetPlayers() do
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	table.insert(out, string.format("%s desk=%s pose=%s seated=%s", p.Name, tostring(p:GetAttribute("Desk")), tostring(p:GetAttribute("Pose")), tostring(hum and hum.SeatPart and hum.SeatPart.Parent.Name)))
end
local npc, occ = 0, 0
for _, d in workspace.Classroom.Desks:GetChildren() do
	if d:GetAttribute("Npc") then npc += 1 end
	if d:GetAttribute("Occupant") then occ += 1 end
end
table.insert(out, string.format("desks with NPC=%d, with player=%d", npc, occ))
return table.concat(out, "\n")
