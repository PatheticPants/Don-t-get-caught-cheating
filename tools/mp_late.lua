-- Server (multiplayer test): add two players while a test is running and report how they start
local ts = game.ReplicatedStorage.TeacherState
local t0 = os.clock()
while os.clock() - t0 < 30 and ts:GetAttribute("Mode") == "Idle" do task.wait(0.5) end
task.wait(6)
local ok, err = pcall(function() game:GetService("StudioTestService"):AddPlayers(2) end)
local out = { "exam running=" .. tostring(ts:GetAttribute("Mode") ~= "Idle") .. " AddPlayers ok=" .. tostring(ok) .. " " .. tostring(err or "") }
local t1 = os.clock()
while os.clock() - t1 < 40 do
	local ready = 0
	for _, p in game.Players:GetPlayers() do if p:GetAttribute("Photos") ~= nil then ready += 1 end end
	if ready >= 2 then break end
	task.wait(1)
end
for _, p in game.Players:GetPlayers() do
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	table.insert(out, string.format("%s desk=%s seated=%s photos=%s pose=%s", p.Name, tostring(p:GetAttribute("Desk")), tostring(hum and hum.SeatPart and hum.SeatPart.Parent.Name), tostring(p:GetAttribute("Photos")), tostring(p:GetAttribute("Pose"))))
end
return table.concat(out, "\n")
