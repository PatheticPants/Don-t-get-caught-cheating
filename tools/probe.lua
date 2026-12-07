local A = game.ReplicatedStorage.Assets
local out = {}
local function r(v) return string.format("(%.2f,%.2f,%.2f)", v.X, v.Y, v.Z) end
for _, n in {"Phone","Pencil","PaperBall","VisionCone","Clipboard"} do
  local m = A[n]
  table.insert(out, n .. " extents " .. r(m:GetExtentsSize()))
  for _, p in m:GetChildren() do
    if p:IsA("BasePart") then table.insert(out, "  " .. p.Name .. " size " .. r(p.Size) .. " pos " .. r(p.Position) .. " col " .. p.Color:ToHex() .. " mat " .. p.Material.Name) end
  end
end
for _, n in {"LowerArmR","LowerArmL","UpperArmR"} do local p = A.Kid[n]; table.insert(out, n .. " size " .. r(p.Size) .. " pos " .. r(p.Position)) end
local d = workspace.Classroom.Desks:GetChildren()[1]
table.insert(out, d.Name .. " pivot " .. tostring(d:GetPivot()))
for _, p in d:GetChildren() do table.insert(out, "  " .. p.Name .. " " .. p.ClassName .. (p:IsA("BasePart") and (" size " .. r(p.Size) .. " rel " .. r(d:GetPivot():PointToObjectSpace(p.Position))) or "")) end
local dm = d:FindFirstChild("DeskMesh")
if dm then for _, p in dm:GetChildren() do if p:IsA("BasePart") then table.insert(out, "    " .. p.Name .. " size " .. r(p.Size) .. " rel " .. r(d:GetPivot():PointToObjectSpace(p.Position))) end end end
table.insert(out, "attrs " .. game:GetService("HttpService"):JSONEncode(d:GetAttributes()))
table.insert(out, "Players.MaxPlayers n/a; CharacterAutoLoads " .. tostring(game.Players.CharacterAutoLoads))
return table.concat(out, "\n")
