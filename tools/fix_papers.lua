local n = 0
for _, d in workspace.Classroom.Desks:GetChildren() do
  local origin = d:GetPivot()
  local b, s = d.Booklet, d.Sheet
  b.Size = Vector3.new(2.1, 0.04, 1.7); b.CFrame = origin * CFrame.new(-0.95, 3.32, 0.12) * CFrame.Angles(0, -math.pi / 2, 0)
  s.Size = Vector3.new(2.0, 0.03, 1.3); s.CFrame = origin * CFrame.new(0.72, 3.315, 0.15) * CFrame.Angles(0, -math.pi / 2, 0)
  n += 1
end
game:GetService("ChangeHistoryService"):SetWaypoint("Turn desk papers")
return n .. " desks"
