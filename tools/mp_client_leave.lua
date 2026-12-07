local n = game.Players.LocalPlayer.Name task.delay(0.3, function() pcall(function() game:GetService("StudioTestService"):LeaveTest() end) end) return n .. " leaving"
