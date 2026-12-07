-- Edit mode: start a multiplayer test with N simulated clients (change the number below)
local STS = game:GetService("StudioTestService")
task.spawn(function()
	local ok, r = pcall(function() return STS:ExecuteMultiplayerTestAsync(1, "dgcc") end)
	print("[MPTEST] ended", ok, r)
end)
return "multiplayer test starting"
