-- Builds Workspace.Classroom from ReplicatedStorage.Assets. Run in Edit mode; safe to re-run.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Assets = RS.Assets

local W, D, H = 64, 64, 16            -- room: x -32..32, z -32..32
-- Desks sit in pods of four: two pairs facing each other across the joined tops.
local POD_X = { -20, 0, 20 }
local POD_Z = { -5, 13 }
local DESK_W, DESK_D = 4.0, 2.6
-- teacher lanes; the grid points that fall inside a pod are skipped
local LANE_X = { -29.5, -20, -10, 0, 10, 20, 29.5 }
local LANE_Z = { -14, -5, 4, 13, 23 }

local old = workspace:FindFirstChild("Classroom")
if old then old:Destroy() end
for _, n in { "Baseplate", "SpawnLocation" } do
	local i = workspace:FindFirstChild(n)
	if i then i:Destroy() end
end
local room = Instance.new("Model"); room.Name = "Classroom"

local function folder(name, parent)
	local f = Instance.new("Folder"); f.Name = name; f.Parent = parent or room
	return f
end
local shell, props, desks, nav = folder("Shell"), folder("Props"), folder("Desks"), folder("Nav")

local function part(name, size, cf, color, material, parent, collide)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Anchored = true
	p.Color = color; p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide == true; p.CanTouch = false; p.CanQuery = collide == true
	p.Parent = parent or shell
	return p
end
local function yaw(deg) return CFrame.Angles(0, math.rad(deg), 0) end
local function place(asset, cf, parent, colors)
	local m = Assets[asset]:Clone()
	m:PivotTo(cf)
	if colors then
		for n, c in colors do
			local p = m:FindFirstChild(n)
			if p then p.Color = c end
		end
	end
	m.Parent = parent or props
	return m
end
local hex = Color3.fromHex

-- ---------------------------------------------------------------- floor (checker tiles), ceiling, walls
local T = 8
local n = 0
for ix = 0, W / T - 1 do
	for iz = 0, D / T - 1 do
		local c = ((ix + iz) % 2 == 0) and hex("D9D2C3") or hex("CFC7B6")
		part("Tile", Vector3.new(T, 1, T), CFrame.new(-W / 2 + T / 2 + ix * T, -0.5, -D / 2 + T / 2 + iz * T), c, Enum.Material.SmoothPlastic, shell, true)
	end
end
part("Ceiling", Vector3.new(W, 1, D), CFrame.new(0, H + 0.5, 0), hex("F3F1EA"), Enum.Material.SmoothPlastic)
local WALL, WAIN = hex("EFE6CF"), hex("7FA9A0")
local function wallX(z, look)   -- wall running along X at given z
	part("Wall", Vector3.new(W + 2, H - 4, 1), CFrame.new(0, 4 + (H - 4) / 2, z), WALL)
	part("Wainscot", Vector3.new(W + 2, 4, 1.1), CFrame.new(0, 2, z), WAIN)
	part("Rail", Vector3.new(W + 2, 0.3, 1.3), CFrame.new(0, 4.1, z), hex("F8F4E8"))
	part("Skirting", Vector3.new(W + 2, 0.6, 1.3), CFrame.new(0, 0.3, z), hex("5E857C"))
end
wallX(-D / 2 - 0.5); wallX(D / 2 + 0.5)
-- right wall (x = +32.5), solid
part("Wall", Vector3.new(1, H - 4, D), CFrame.new(W / 2 + 0.5, 4 + (H - 4) / 2, 0), WALL)
part("Wainscot", Vector3.new(1.1, 4, D), CFrame.new(W / 2 + 0.5, 2, 0), WAIN)
part("Rail", Vector3.new(1.3, 0.3, D), CFrame.new(W / 2 + 0.5, 4.1, 0), hex("F8F4E8"))
part("Skirting", Vector3.new(1.3, 0.6, D), CFrame.new(W / 2 + 0.5, 0.3, 0), hex("5E857C"))
-- left wall (x = -32.5) with three window openings
local WIN_Z, WIN_W, WIN_H, SILL = { -16, 0, 16 }, 7.0, 6.4, 4.6
local lx = -W / 2 - 0.5
part("Wainscot", Vector3.new(1.1, 4, D), CFrame.new(lx, 2, 0), WAIN)
part("Rail", Vector3.new(1.3, 0.3, D), CFrame.new(lx, 4.1, 0), hex("F8F4E8"))
part("Skirting", Vector3.new(1.3, 0.6, D), CFrame.new(lx, 0.3, 0), hex("5E857C"))
part("Wall", Vector3.new(1, SILL - 4, D), CFrame.new(lx, 4 + (SILL - 4) / 2, 0), WALL)
part("Wall", Vector3.new(1, H - SILL - WIN_H, D), CFrame.new(lx, SILL + WIN_H + (H - SILL - WIN_H) / 2, 0), WALL)
local edges = { -D / 2 }
for _, z in WIN_Z do table.insert(edges, z - WIN_W / 2); table.insert(edges, z + WIN_W / 2) end
table.insert(edges, D / 2)
for i = 1, #edges, 2 do
	local a, b = edges[i], edges[i + 1]
	part("Wall", Vector3.new(1, WIN_H, b - a), CFrame.new(lx, SILL + WIN_H / 2, (a + b) / 2), WALL)
end
for _, z in WIN_Z do
	place("Window", CFrame.new(lx + 0.5, SILL, z) * yaw(-90))
end
-- outdoor backdrop seen through the windows: grass and a hedge
part("Grass", Vector3.new(60, 1, 120), CFrame.new(lx - 31, -1.5, 0), hex("7DB85A"), Enum.Material.Grass, shell)
part("Hedge", Vector3.new(6, 9, 110), CFrame.new(lx - 26, 3, 0), hex("4E8F45"), Enum.Material.LeafyGrass, shell)

-- ---------------------------------------------------------------- wall pieces
place("Chalkboard", CFrame.new(0, 3.4, -D / 2) * yaw(180))
place("WallClock", CFrame.new(0, 14.0, -D / 2) * yaw(180))
place("Door", CFrame.new(W / 2, 0, -24) * yaw(90))
place("Bell", CFrame.new(W / 2, 12.2, -24) * yaw(90))
place("CorkBoard", CFrame.new(W / 2, 8.5, 4) * yaw(90))
place("CorkBoard", CFrame.new(-12, 8.5, D / 2))
place("Bookshelf", CFrame.new(-23, 0, D / 2 - 0.75))
place("Lockers", CFrame.new(8, 0, D / 2 - 0.8))
place("Lockers", CFrame.new(13.3, 0, D / 2 - 0.8), nil, { Body = hex("A8573B"), Doors = hex("C96F4A") })
place("Lockers", CFrame.new(18.6, 0, D / 2 - 0.8))
place("Globe", CFrame.new(-25, 7.2, D / 2 - 0.8))
place("BookStack", CFrame.new(-21.4, 7.2, D / 2 - 0.9) * yaw(20))
place("Plant", CFrame.new(-29, 0, 29))
place("Plant", CFrame.new(29, 0, 29) * yaw(70))
place("TrashCan", CFrame.new(28.5, 0, -18.5))
-- teacher corner
local TD = CFrame.new(-17, 0, -24) * yaw(180)
place("TeacherDesk", TD)
place("Mug", TD * CFrame.new(-2.6, 3.5, 0.4) * yaw(40))
place("Apple", TD * CFrame.new(3.2, 3.5, -0.6))
place("BookStack", TD * CFrame.new(2.4, 3.5, 0.7) * yaw(-15))
place("Clipboard", TD * CFrame.new(-0.4, 3.5, 0.5) * yaw(12))

-- ---------------------------------------------------------------- lights
for _, x in { -18, 0, 18 } do
	for _, z in { -16, 0, 16 } do
		local l = place("CeilingLight", CFrame.new(x, H, z))
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Bottom; sl.Brightness = 0.55; sl.Range = 30; sl.Angle = 140
		sl.Color = hex("FFF3DA"); sl.Shadows = false
		sl.Parent = l.Diffuser
	end
end

-- ---------------------------------------------------------------- desks
local SHELLS = { hex("3F7FD9"), hex("D9483F"), hex("3FA66B"), hex("F2A63A"), hex("8A63D2"), hex("2FB3A6") }
local PACKS = { hex("D9483F"), hex("3F7FD9"), hex("3FA66B"), hex("F2C230"), hex("8A63D2"), hex("F08A3C"), hex("39414A") }
local rng = Random.new(20261206)
local idx = 0
local pod = 0
for _, pz in POD_Z do
	for _, px in POD_X do
		pod += 1
		local base = idx
		for n, s in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			local sx, sz = s[1], s[2]
			idx += 1
			local d = Instance.new("Model"); d.Name = string.format("Desk%02d", idx)
			-- the student sits on the outside (desk +Z) and faces the pod centre
			local origin = CFrame.new(px + sx * DESK_D / 2, 0, pz + sz * DESK_W / 2) * yaw(sx * 90)
			local side = sx * sz      -- which way (desk X) the pod-mate beside you sits
			place("StudentDesk", origin, d).Name = "DeskMesh"
			place("StudentChair", origin * CFrame.new(0, 0, 2.45), d, { Seat = SHELLS[(idx % #SHELLS) + 1], Back = SHELLS[(idx % #SHELLS) + 1] }).Name = "ChairMesh"
			local seat = Instance.new("Seat")
			seat.Name = "Seat"; seat.Size = Vector3.new(1.8, 0.2, 1.6); seat.Anchored = true
			seat.CFrame = origin * CFrame.new(0, 1.7, 2.45); seat.Transparency = 1
			seat.CanCollide = false; seat.CanTouch = false; seat.CanQuery = false
			seat.TopSurface = Enum.SurfaceType.Smooth
			seat.Parent = d
			-- papers are turned a quarter so a SurfaceGui on the top face reads upright from the chair
			local booklet = part("Booklet", Vector3.new(2.1, 0.04, 1.7), origin * CFrame.new(-0.95, 3.32, 0.12) * CFrame.Angles(0, -math.pi / 2, 0), hex("FBF8EE"), Enum.Material.SmoothPlastic, d)
			local sheet = part("Sheet", Vector3.new(2.0, 0.03, 1.3), origin * CFrame.new(0.72, 3.315, 0.15) * CFrame.Angles(0, -math.pi / 2, 0), hex("F4F8F4"), Enum.Material.SmoothPlastic, d)
			booklet.CanQuery = true; sheet.CanQuery = true     -- so taps reach the SurfaceGuis on them
			booklet.CastShadow = false; sheet.CastShadow = false
			local pencil = place("Pencil", origin * CFrame.new(1.7, 3.3, 0.2) * yaw(rng:NextNumber(-12, 12)), d)
			pencil.Name = "Pencil"
			if rng:NextNumber() < 0.7 then
				-- bags go on the aisle side so they never sit between pod-mates
				place("Backpack", origin * CFrame.new(-side * 2.3, 0, 2.7) * yaw(rng:NextNumber(-25, 25)), d, { Main = PACKS[rng:NextInteger(1, #PACKS)], Pocket = PACKS[rng:NextInteger(1, #PACKS)] }).Name = "Backpack"
			end
			d.WorldPivot = origin
			d:SetAttribute("Index", idx); d:SetAttribute("Pod", pod); d:SetAttribute("Side", side)
			d:SetAttribute("Beside", base + (if n % 2 == 1 then n + 1 else n - 1))
			d:SetAttribute("Across", base + (if n <= 2 then n + 2 else n - 2))
			d.Parent = desks
		end
	end
	task.wait()
end

-- ---------------------------------------------------------------- teacher navigation nodes
local function inPod(x, z)
	return table.find(POD_X, x) ~= nil and table.find(POD_Z, z) ~= nil
end
for i, x in LANE_X do
	for j, z in LANE_Z do
		if inPod(x, z) then continue end
		local p = part(string.format("N_%d_%d", i, j), Vector3.new(1, 0.2, 1), CFrame.new(x, 0.1, z), hex("FF00FF"), nil, nav)
		p.Transparency = 1; p:SetAttribute("I", i); p:SetAttribute("J", j)
	end
end
for name, pos in { Board = Vector3.new(4, 0.1, -27.5), Desk = Vector3.new(-17, 0.1, -27.5), Front = Vector3.new(0, 0.1, -20), Door = Vector3.new(27, 0.1, -24) } do
	local p = part("S_" .. name, Vector3.new(1, 0.2, 1), CFrame.new(pos), hex("00FFFF"), nil, nav)
	p.Transparency = 1
end

local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"; spawn.Size = Vector3.new(6, 1, 6); spawn.CFrame = CFrame.new(0, -0.45, 27)
spawn.Anchored = true; spawn.Transparency = 1; spawn.CanCollide = true; spawn.Duration = 0
spawn.TopSurface = Enum.SurfaceType.Smooth
for _, dcl in spawn:GetChildren() do dcl:Destroy() end
spawn.Parent = room

room.Parent = workspace

-- ---------------------------------------------------------------- lighting
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect"); if dof then dof.Enabled = false end
local bloom = Lighting:FindFirstChildOfClass("BloomEffect"); if bloom then bloom.Intensity = 0.25; bloom.Size = 18; bloom.Threshold = 2 end
local atm = Lighting:FindFirstChildOfClass("Atmosphere"); if atm then atm.Density = 0.25; atm.Haze = 0.6 end
Lighting.Ambient = hex("6E6C6A"); Lighting.OutdoorAmbient = hex("8A9098"); Lighting.Brightness = 2
Lighting.ClockTime = 9.2; Lighting.GeographicLatitude = 20; Lighting.EnvironmentDiffuseScale = 0.35; Lighting.EnvironmentSpecularScale = 0.3
Lighting.ExposureCompensation = -0.35; Lighting.GlobalShadows = true
local cc = Lighting:FindFirstChild("Grade") or Instance.new("ColorCorrectionEffect")
cc.Name = "Grade"; cc.Saturation = 0.12; cc.Contrast = 0.08; cc.Brightness = 0; cc.TintColor = hex("FFF8EE"); cc.Parent = Lighting

game:GetService("ChangeHistoryService"):SetWaypoint("Build classroom")
return string.format("classroom built: %d desks, %d instances", idx, #room:GetDescendants())
