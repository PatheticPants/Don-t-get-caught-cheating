local out = {}
table.insert(out, "StreamingEnabled=" .. tostring(workspace.StreamingEnabled))
local ok, err = pcall(function() workspace.StreamingEnabled = false end)
table.insert(out, "set: " .. tostring(ok) .. " " .. tostring(err))
table.insert(out, "now=" .. tostring(workspace.StreamingEnabled))
table.insert(out, "props children=" .. #workspace.Classroom.Props:GetChildren())
pcall(function() game:GetService("StarterPlayer").EnableMouseLockOption = false end)
return table.concat(out, "; ")
