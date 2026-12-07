--!nonstrict
-- Builds the game's own toy characters (students and teachers) from ReplicatedStorage.Assets.Kid and
-- gives them simple joints that scripts pose directly. No Humanoid, no physics.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterBuilder = {}

export type Look = {
	Skin: string?, Shirt: string?, Pants: string?, Shoes: string?,
	Hair: string?, HairColor: string?, Acc: { string }?, CapColor: string?,
}

local BODY = {
	"Head", "Eyes", "Mouth", "Torso", "Hips",
	"UpperArmL", "UpperArmR", "LowerArmL", "LowerArmR",
	"UpperLegL", "UpperLegR", "LowerLegL", "LowerLegR", "ShoeL", "ShoeR",
}
-- joint name -> { parent part, child part, pivot attribute }
local JOINTS = {
	{ "Root", "Root", "Hips", "Root" },
	{ "Waist", "Hips", "Torso", "Waist" },
	{ "Neck", "Torso", "Head", "Neck" },
	{ "ShoulderL", "Torso", "UpperArmL", "ShoulderL" },
	{ "ShoulderR", "Torso", "UpperArmR", "ShoulderR" },
	{ "ElbowL", "UpperArmL", "LowerArmL", "ElbowL" },
	{ "ElbowR", "UpperArmR", "LowerArmR", "ElbowR" },
	{ "HipL", "Hips", "UpperLegL", "HipL" },
	{ "HipR", "Hips", "UpperLegR", "HipR" },
	{ "KneeL", "UpperLegL", "LowerLegL", "KneeL" },
	{ "KneeR", "UpperLegR", "LowerLegR", "KneeR" },
}
local HEAD_ACC = { Eyes = true, Mouth = true, HairTie = true, Cap = true, Glasses = true, Lenses = true, BrowsAngry = true, Mustache = true }
local TORSO_ACC = { Tie = true, Collar = true }
local HIP_ACC = { Skirt = true }

local function hex(h: string?, fallback: string): Color3
	return Color3.fromHex(h or fallback)
end

function CharacterBuilder.build(look: Look, scale: number?): Model
	local src = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Kid")
	local model = Instance.new("Model")
	model.Name = "Character"

	local keep = {}
	for _, n in BODY do keep[n] = true end
	if look.Hair then
		keep[look.Hair] = true
		if look.Hair == "Hair_Pony" then keep.HairTie = true end
	end
	for _, n in look.Acc or {} do keep[n] = true end

	local parts: { [string]: BasePart } = {}
	for name in keep do
		local p = src:FindFirstChild(name)
		if p then
			local c = p:Clone()
			c.Anchored = false
			c.Massless = true
			c.CanCollide = false; c.CanTouch = false; c.CanQuery = false
			c.Parent = model
			parts[name] = c
		end
	end

	local skin = hex(look.Skin, "F0C39A")
	parts.Head.Color = skin; parts.LowerArmL.Color = skin; parts.LowerArmR.Color = skin
	local shirt = hex(look.Shirt, "3F7FD9")
	parts.Torso.Color = shirt; parts.UpperArmL.Color = shirt; parts.UpperArmR.Color = shirt
	local pants = hex(look.Pants, "39414A")
	parts.Hips.Color = pants
	for _, n in { "UpperLegL", "UpperLegR", "LowerLegL", "LowerLegR" } do parts[n].Color = pants end
	if parts.Skirt then
		parts.Skirt.Color = pants
		-- bare legs under a skirt
		parts.LowerLegL.Color = skin; parts.LowerLegR.Color = skin
	end
	parts.ShoeL.Color = hex(look.Shoes, "F4F2EC"); parts.ShoeR.Color = parts.ShoeL.Color
	local hairColor = hex(look.HairColor, "5A3A22")
	if look.Hair and parts[look.Hair] then parts[look.Hair].Color = hairColor end
	if parts.Mustache then parts.Mustache.Color = hairColor end
	if parts.Cap then parts.Cap.Color = hex(look.CapColor, "D9483F") end

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false; root.CanTouch = false; root.CanQuery = false
	root.CFrame = CFrame.new(src:GetAttribute("P_Root"))
	root.Parent = model
	parts.Root = root
	model.PrimaryPart = root

	local jointFolder = Instance.new("Folder")
	jointFolder.Name = "Joints"
	jointFolder.Parent = model
	for _, j in JOINTS do
		local p0, p1 = parts[j[2]], parts[j[3]]
		local pivot = CFrame.new(src:GetAttribute("P_" .. j[4]))
		local m = Instance.new("Motor6D")
		m.Name = j[1]
		m.Part0 = p0; m.Part1 = p1
		m.C0 = p0.CFrame:ToObjectSpace(pivot)
		m.C1 = p1.CFrame:ToObjectSpace(pivot)
		m.Parent = jointFolder
	end
	local function weld(child: BasePart, parent: BasePart)
		local w = Instance.new("WeldConstraint")
		w.Part0 = parent; w.Part1 = child
		w.Parent = child
	end
	weld(parts.ShoeL, parts.LowerLegL); weld(parts.ShoeR, parts.LowerLegR)
	for name, p in parts do
		if HEAD_ACC[name] or string.sub(name, 1, 5) == "Hair_" then
			weld(p, parts.Head)
		elseif TORSO_ACC[name] then
			weld(p, parts.Torso)
		elseif HIP_ACC[name] then
			weld(p, parts.Hips)
		end
	end

	-- grip points for held props (pencil, clipboard), as attachments on the forearms
	for _, side in { "L", "R" } do
		local a = Instance.new("Attachment")
		a.Name = "Grip"
		a.WorldCFrame = CFrame.new(src:GetAttribute("P_Grip" .. side))
		a.Parent = parts["LowerArm" .. side]
	end

	if scale and scale ~= 1 then
		model:ScaleTo(scale)
	end
	-- remember rest C0s so poses are always applied on top of the rest pose
	for _, m in jointFolder:GetChildren() do
		m:SetAttribute("Rest", m.C0)
	end
	return model
end

-- pose = { JointName = CFrame rotation }
function CharacterBuilder.setPose(model: Model, pose: { [string]: CFrame })
	local joints = model:FindFirstChild("Joints")
	if not joints then return end
	for name, cf in pose do
		local m = joints:FindFirstChild(name)
		if m then
			m.C0 = (m:GetAttribute("Rest") :: CFrame) * cf
		end
	end
end

function CharacterBuilder.joint(model: Model, name: string): Motor6D?
	local joints = model:FindFirstChild("Joints")
	return joints and joints:FindFirstChild(name) :: Motor6D?
end

local A = CFrame.Angles
local rad = math.rad

CharacterBuilder.Poses = {
	Stand = {
		Waist = A(0, 0, 0), Neck = A(0, 0, 0),
		ShoulderL = A(0, 0, rad(-4)), ShoulderR = A(0, 0, rad(4)), ElbowL = A(0, 0, 0), ElbowR = A(0, 0, 0),
		HipL = A(0, 0, 0), HipR = A(0, 0, 0), KneeL = A(0, 0, 0), KneeR = A(0, 0, 0),
	},
	-- seated at a desk, forearms on the desk, looking down at the paper
	SitWrite = {
		Waist = A(rad(-10), 0, 0), Neck = A(rad(-22), 0, 0),
		ShoulderL = A(rad(42), 0, rad(8)), ShoulderR = A(rad(48), 0, rad(-10)),
		ElbowL = A(rad(58), 0, 0), ElbowR = A(rad(52), 0, 0),
		HipL = A(rad(90), 0, 0), HipR = A(rad(90), 0, 0), KneeL = A(rad(-88), 0, 0), KneeR = A(rad(-88), 0, 0),
	},
	-- hunched over the paper, hiding it with an arm
	SitCover = {
		Waist = A(rad(-26), 0, 0), Neck = A(rad(-8), rad(-50), 0),
		ShoulderL = A(rad(60), 0, rad(30)), ShoulderR = A(rad(62), 0, rad(-34)),
		ElbowL = A(rad(40), rad(-40), 0), ElbowR = A(rad(38), rad(44), 0),
		HipL = A(rad(90), 0, 0), HipR = A(rad(90), 0, 0), KneeL = A(rad(-88), 0, 0), KneeR = A(rad(-88), 0, 0),
	},
	-- slumped back, daydreaming
	SitIdle = {
		Waist = A(rad(6), 0, 0), Neck = A(rad(10), 0, 0),
		ShoulderL = A(rad(18), 0, rad(4)), ShoulderR = A(rad(18), 0, rad(-4)),
		ElbowL = A(rad(75), 0, 0), ElbowR = A(rad(75), 0, 0),
		HipL = A(rad(90), 0, 0), HipR = A(rad(90), 0, 0), KneeL = A(rad(-80), 0, 0), KneeR = A(rad(-80), 0, 0),
	},
}

return CharacterBuilder
