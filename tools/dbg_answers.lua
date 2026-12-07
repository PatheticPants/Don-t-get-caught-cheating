local d = game.ReplicatedStorage.DgccDebug
d:Fire("setPose", "Write")
task.wait(0.3)
for i = 1, 8 do d:Fire("answer", i, ((i * 7) % 4) + 1) task.wait(0.05) end
return "answered"
