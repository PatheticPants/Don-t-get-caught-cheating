local RS = game:GetService("ReplicatedStorage")
local CB = require(RS.Shared.CharacterBuilder)
local Constants = require(RS.Shared.Constants)
local old = workspace:FindFirstChild("RigTest"); if old then old:Destroy() end
local f = Instance.new("Folder"); f.Name = "RigTest"; f.Parent = workspace
local desks = workspace.Classroom.Desks
local looks = {
	{ Hair = "Hair_Spiky", Acc = { "Glasses", "Lenses" }, Shirt = "3FA66B" },
	{ Hair = "Hair_Bob", Shirt = "F28FB0", HairColor = "2A2118", Skin = "C68E63" },
	{ Hair = "Hair_Curly", Shirt = "F2C230", HairColor = "8A3B1E" },
}
for i, look in looks do
	local desk = desks["Desk" .. string.format("%02d", 14 + i)]
	local m = CB.build(look)
	local seat = desk:GetPivot() * CFrame.new(Constants.SEAT_OFFSET)
	-- root pivot is the hip joint: sit it a thigh-half above the seat
	m:PivotTo(seat * CFrame.new(0, 0.36, 0.1))
	CB.setPose(m, i == 2 and CB.Poses.SitCover or (i == 3 and CB.Poses.SitIdle or CB.Poses.SitWrite))
	m.Parent = f
end
for k, t in Constants.Teachers do
	local m = CB.build(t.look, t.scale)
	m:PivotTo(CFrame.new(-4 + k * 4, 2.4 * t.scale, -5) * CFrame.Angles(0, math.rad(180), 0))
	CB.setPose(m, CB.Poses.Stand)
	m.Parent = f
end
return "ok"
