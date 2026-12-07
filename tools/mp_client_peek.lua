-- Client (multiplayer test): this player peeks at the two real players in its pod and reports what arrived
local lp = game.Players.LocalPlayer
local dbg = game.ReplicatedStorage.DgccDebug
local ts = game.ReplicatedStorage.TeacherState
local out = {}
local function guis()
	local names = {}
	for _, g in lp.PlayerGui.DeskGuis:GetChildren() do
		local label = ""
		if g.Name == "Peek" then
			for _, d in g:GetDescendants() do
				if d:IsA("TextLabel") and string.sub(d.Text, 1, 5) == "Name:" then label = " [" .. d.Text .. "]" end
			end
		end
		table.insert(names, g.Name .. "@" .. tostring(g.Adornee and g.Adornee.Parent.Name) .. label)
	end
	return table.concat(names, ", ")
end
table.insert(out, "teacher mode " .. tostring(ts:GetAttribute("Mode")) .. ", my photos " .. tostring(lp:GetAttribute("Photos")))
dbg:Fire("lean", "Side", true); task.wait(1.2)
table.insert(out, "side peek: pose=" .. tostring(lp:GetAttribute("Pose")) .. " | " .. guis())
dbg:Fire("lean", "Side", false); task.wait(0.4)
dbg:Fire("lean", "Across", true); task.wait(1.2)
table.insert(out, "across peek: pose=" .. tostring(lp:GetAttribute("Pose")) .. " | " .. guis())
dbg:Fire("lean", "Across", false); task.wait(0.3)
dbg:Fire("setPose", "Write"); task.wait(0.3)
dbg:Fire("answer", 1, 2); dbg:Fire("answer", 2, 1); task.wait(0.5)
table.insert(out, "my desk filled=" .. tostring(workspace.Classroom.Desks.Desk05:GetAttribute("Filled")) .. " suspicion=" .. tostring(lp:GetAttribute("Suspicion")))
return table.concat(out, "\n")
