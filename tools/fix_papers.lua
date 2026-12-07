-- Edit mode: the booklet and answer sheet on every desk must be hit by ray casts, or taps never reach their SurfaceGuis.
local n = 0
for _, d in workspace.Classroom:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "Booklet" or d.Name == "Sheet") then d.CanQuery = true; n += 1 end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Papers take taps")
return n .. " papers fixed"
