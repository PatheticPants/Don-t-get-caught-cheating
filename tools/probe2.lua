local out = {}
local function r(v) return string.format("(%.2f,%.2f,%.2f)", v.X, v.Y, v.Z) end
for _, m in workspace.Classroom:GetDescendants() do
  if m:IsA("Model") and (m.Name == "Chalkboard" or m.Name == "WallClock") then
    table.insert(out, m:GetFullName() .. " pivot " .. tostring(m:GetPivot()))
    for _, p in m:GetChildren() do if p:IsA("BasePart") then
      local x, y, z = p.CFrame:ToOrientation()
      table.insert(out, "  " .. p.Name .. " size " .. r(p.Size) .. " pos " .. r(p.Position) .. string.format(" rotY %.0f", math.deg(y)) .. " " .. p.Color:ToHex())
    end end
  end
end
return table.concat(out, "\n")
