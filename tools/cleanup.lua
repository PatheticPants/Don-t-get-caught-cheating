local out = {}
for _, path in { {workspace, "RigTest"}, {game.ServerStorage, "RigTest"} } do
  local x = path[1]:FindFirstChild(path[2])
  if x then x:Destroy(); table.insert(out, "removed " .. path[2]) end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Remove rig tests")
return table.concat(out, ", ")
