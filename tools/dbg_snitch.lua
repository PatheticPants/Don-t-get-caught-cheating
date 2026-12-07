local p = game.Players:GetPlayers()[1]
game.ServerStorage.DgccServerDebug:Fire("Snitch", p)
return "the classmate beside " .. p.Name .. " now tells"
