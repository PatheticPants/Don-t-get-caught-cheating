local sg = game:GetService("StarterGui")
local n = 0
for _, d in workspace.Classroom:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "Booklet" or d.Name == "Sheet") and d.CanQuery then n += 1 end
end
return string.format("orientation=%s papersQueryable=%d forceTouch=%s noCatch=%s", tostring(sg.ScreenOrientation), n, tostring(workspace:GetAttribute("DgccForceTouch")), tostring(workspace:GetAttribute("DgccNoCatch")))
