--!nonstrict
-- Draws the living parts of the classroom on this client: the teacher (from the shared movement data the
-- server publishes), her vision cone, the computer-controlled classmates and thrown paper balls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local TeacherMath = require(ReplicatedStorage.Shared.TeacherMath)
local CharacterBuilder = require(ReplicatedStorage.Shared.CharacterBuilder)
local State = require(script.Parent.ClientState)
local Audio = require(script.Parent.Audio)
local Ui = require(script.Parent.Ui)

local World = {}

local A = CFrame.Angles
local rad = math.rad
local N = Constants.QUESTIONS_PER_TEST

local folder: Folder
local stateInst: Instance
local teacher: any = { model = nil, id = nil, state = nil, dirty = true, stepSign = 1 }
local cone: BasePart
local mark: TextLabel
local speech: TextLabel
local speechUntil = 0
local npcs: { [Instance]: any } = {}
local frame = 0

-- ---------------------------------------------------------------- teacher
local function buildTeacher(id: string)
	if teacher.model then teacher.model:Destroy() end
	local def = Constants.Teachers[1]
	for _, t in Constants.Teachers do
		if t.id == id then def = t end
	end
	local m = CharacterBuilder.build(def.look, def.scale)
	m.Name = "Teacher"
	local head = m:FindFirstChild("Head") :: BasePart
	local bb = Ui.new("BillboardGui", { Name = "Mark", Size = UDim2.fromScale(3, 3), StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 120, Adornee = head, Parent = m })
	mark = Ui.label({ Size = UDim2.fromScale(1, 1), Text = "", Font = Ui.Title, TextScaled = true, TextColor3 = Ui.Yellow, Parent = bb }, { Ui.textStroke(4) })
	local sb = Ui.new("BillboardGui", { Name = "Speech", Size = UDim2.fromScale(13, 2.6), StudsOffset = Vector3.new(0, 4.6, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 120, Adornee = head, Parent = m })
	speech = Ui.label({ Size = UDim2.fromScale(1, 1), Text = "", Font = Ui.Bold, TextScaled = true, TextColor3 = Ui.Ink, BackgroundTransparency = 0, BackgroundColor3 = Ui.Paper, Visible = false, Parent = sb }, { Ui.corner(0.3, true), Ui.stroke(3), Ui.new("UIPadding", { PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0), PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }) })
	m.Parent = folder
	teacher.model, teacher.id, teacher.def = m, id, def
end

function World.say(text: string, seconds: number?)
	if not speech then return end
	speech.Text = text
	speech.Visible = true
	speechUntil = os.clock() + (seconds or 2.6)
end

-- 0..1: how close the teacher is to having this point in view (1 = she can see it right now).
-- Drives the eye on the HUD so you get a moment of warning as she turns or walks up.
function World.awareness(target: Vector3): number
	local s = teacher.state
	if not s or s.Mode == "Idle" or s.Mode == "Away" then return 0 end
	local pos, yaw, head = TeacherMath.pose(s, State.now())
	local to = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
	local diff = math.abs(TeacherMath.angleDiff(yaw + head, TeacherMath.yawOf(to)))
	local a = 1 - math.clamp((diff - math.rad(s.Fov) / 2) / math.rad(45), 0, 1)
	local d = 1 - math.clamp((to.Magnitude - s.Range) / 12, 0, 1)
	return a * d
end

function World.teacherHead(): Vector3?
	local m = teacher.model
	local head = m and m:FindFirstChild("Head")
	return head and head.Position
end

local CONE_COLORS = { [0] = Color3.fromHex("FFF2B0"), [1] = Color3.fromHex("FFA53A"), [2] = Color3.fromHex("FF4032") }

local function updateTeacher()
	if teacher.dirty then
		teacher.dirty = false
		teacher.state = TeacherMath.read(stateInst)
		local s = teacher.state
		if s and s.Id ~= teacher.id then buildTeacher(s.Id) end
	end
	local s = teacher.state
	local m = teacher.model
	if not (s and m) then return end
	local now = State.now()
	local pos, yaw, head, a = TeacherMath.pose(s, now)
	local walking = s.Mode == "Walk" and a < 1
	local dist = (s.To - s.From).Magnitude * a
	local sw = if walking then math.sin(dist * 1.45) else 0
	local bob = if walking then math.abs(math.cos(dist * 1.45)) * 0.07 else 0
	local t = os.clock()
	m.PrimaryPart.CFrame = CFrame.new(pos.X, 2.4 * s.Scale + bob, pos.Z) * A(0, yaw, 0)

	local pose
	if walking then
		pose = {
			Waist = A(rad(-3), 0, 0), Neck = A(rad(-6), head, 0),
			HipL = A(sw * rad(34), 0, 0), HipR = A(-sw * rad(34), 0, 0),
			KneeL = A(-math.max(0, -sw) * rad(42), 0, 0), KneeR = A(-math.max(0, sw) * rad(42), 0, 0),
			ShoulderL = A(-sw * rad(26), 0, rad(-4)), ShoulderR = A(sw * rad(26), 0, rad(4)),
			ElbowL = A(rad(14), 0, 0), ElbowR = A(rad(14), 0, 0),
		}
		local sign = if sw >= 0 then 1 else -1
		if sign ~= teacher.stepSign then
			teacher.stepSign = sign
			Audio.play("Step", m.PrimaryPart, 0.92 + math.random() * 0.16)
		end
	elseif s.Mode == "Board" then
		pose = {
			Waist = A(0, 0, 0), Neck = A(rad(6), head, 0), HipL = A(0, 0, 0), HipR = A(0, 0, 0), KneeL = A(0, 0, 0), KneeR = A(0, 0, 0),
			ShoulderL = A(0, 0, rad(-4)), ElbowL = A(rad(10), 0, 0),
			ShoulderR = A(rad(118) + math.sin(t * 7) * rad(5), 0, rad(8) + math.sin(t * 3.1) * rad(10)), ElbowR = A(rad(28) + math.sin(t * 9) * rad(8), 0, 0),
		}
	elseif s.Mode == "Bust" then
		pose = {
			Waist = A(rad(-10), 0, 0), Neck = A(rad(-18), head, 0), HipL = A(0, 0, 0), HipR = A(0, 0, 0), KneeL = A(0, 0, 0), KneeR = A(0, 0, 0),
			ShoulderL = A(rad(20), 0, rad(-22)), ElbowL = A(rad(100), 0, 0),
			ShoulderR = A(rad(72), 0, 0), ElbowR = A(rad(4), 0, 0),
		}
	elseif s.Mode == "Desk" or s.Mode == "Inspect" then
		pose = {
			Waist = A(rad(-14), 0, 0), Neck = A(rad(-26), head, 0), HipL = A(0, 0, 0), HipR = A(0, 0, 0), KneeL = A(0, 0, 0), KneeR = A(0, 0, 0),
			ShoulderL = A(rad(-10), 0, rad(-6)), ElbowL = A(rad(20), 0, 0), ShoulderR = A(rad(-10), 0, rad(6)), ElbowR = A(rad(20), 0, 0),
		}
	else
		-- Scan / Alert / Idle: hands behind the back, leaning in when something caught her ear
		local lean = if s.Alert > 0 then rad(-9) else rad(-2) + math.sin(t * 1.2) * rad(1)
		pose = {
			Waist = A(lean, 0, 0), Neck = A(rad(-8), head, 0), HipL = A(0, 0, 0), HipR = A(0, 0, 0), KneeL = A(0, 0, 0), KneeR = A(0, 0, 0),
			ShoulderL = A(rad(-22), 0, rad(-10)), ElbowL = A(rad(-8), 0, 0), ShoulderR = A(rad(-22), 0, rad(10)), ElbowR = A(rad(-8), 0, 0),
		}
	end
	CharacterBuilder.setPose(m, pose)

	-- vision cone on the floor
	local show = s.Mode ~= "Idle" and s.Mode ~= "Away" and State.phase == Constants.Phase.Exam
	if show then
		local h = math.min(rad(s.Fov) / 2, rad(80))
		local sz = s.Range * (1 + math.cos(h) / 0.819) / 2
		cone.Size = Vector3.new(1.638 * sz * math.tan(h), 0.05, sz)
		cone.CFrame = CFrame.new(pos.X, 0.14, pos.Z) * A(0, yaw + head, 0) * CFrame.new(0, 0, -sz / 2)
		cone.Color = CONE_COLORS[math.clamp(s.Alert, 0, 2)]
		cone.Transparency = if s.Alert == 0 then 0.86 else 0.74
		if cone.Parent ~= folder then cone.Parent = folder end
	elseif cone.Parent then
		cone.Parent = nil
	end

	if mark then
		mark.Text = if s.Alert >= 2 then "!" elseif s.Alert == 1 then "?" else ""
		mark.TextColor3 = if s.Alert >= 2 then Ui.Red else Ui.Yellow
	end
	if speech and speech.Visible and os.clock() > speechUntil then
		speech.Visible = false
	end
end

-- ---------------------------------------------------------------- classmates
local function removeNpc(desk: Instance)
	local n = npcs[desk]
	if n then
		n.model:Destroy()
		npcs[desk] = nil
	end
end

local function buildNpc(desk: Model)
	removeNpc(desk)
	local raw = desk:GetAttribute("Npc")
	if not raw then return end
	local ok, info = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(info) ~= "table" then return end
	local m = CharacterBuilder.build(info.look, 1)
	m.Name = "Classmate"
	m:PivotTo(desk:GetPivot() * CFrame.new(Constants.SEAT_OFFSET) * CFrame.new(0, 0.36, 0.1))
	m.Parent = folder
	npcs[desk] = { model = m, desk = desk, arch = info.arch, seed = math.random() * 100, coverYaw = -1, slot = math.random(0, 2) }
end

local function updateNpc(n, t: number)
	local desk = n.desk
	local exam = State.phase == Constants.Phase.Exam
	local filled = desk:GetAttribute("Filled") or 0
	local s = n.seed
	local pose
	if desk:GetAttribute("Cover") then
		pose = table.clone(CharacterBuilder.Poses.SitCover)
		pose.Neck = A(rad(-8), n.coverYaw * rad(55), 0)
	elseif not exam or filled >= N then
		pose = table.clone(CharacterBuilder.Poses.SitIdle)
		pose.Neck = A(rad(8) + math.sin(t * 0.5 + s) * rad(5), math.sin(t * 0.31 + s) * rad(28), 0)
	elseif n.arch == "Sleeper" and math.sin(t * 0.17 + s) > 0.1 then
		-- nodding off over the paper
		pose = table.clone(CharacterBuilder.Poses.SitWrite)
		pose.Waist = A(rad(-30) + math.sin(t * 1.1 + s) * rad(2), 0, 0)
		pose.Neck = A(rad(-34), rad(14), 0)
	else
		pose = table.clone(CharacterBuilder.Poses.SitWrite)
		local busy = math.sin(t * 0.43 + s) > -0.35
		if busy then
			pose.ElbowR = A(rad(52) + math.sin(t * 13 + s) * rad(3), math.sin(t * 9 + s) * rad(6), 0)
			pose.Neck = A(rad(-24), math.sin(t * 0.8 + s) * rad(5), 0)
		else
			-- thinking: looks up, taps the pencil
			pose.Neck = A(rad(4), math.sin(t * 0.6 + s) * rad(20), 0)
			pose.ElbowR = A(rad(64) + math.sin(t * 6 + s) * rad(5), 0, 0)
		end
	end
	CharacterBuilder.setPose(n.model, pose)
end

-- ---------------------------------------------------------------- paper balls
local function throwBall(data)
	local ball = ReplicatedStorage.Assets.PaperBall:Clone()
	local part = ball:FindFirstChildWhichIsA("BasePart") :: BasePart
	part.Anchored = true
	ball.Parent = folder
	Audio.play("Whoosh", part)
	local from, to = data.from, data.to
	local t0, dur = data.t0, data.dur
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a = math.clamp((State.now() - t0) / dur, 0, 1)
		local p = from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 3.2, 0)
		part.CFrame = CFrame.new(p) * A(a * 14, a * 9, 0)
		if a >= 1 then
			conn:Disconnect()
			Audio.play("Thud", part)
			task.delay(9, function()
				TweenService:Create(part, TweenInfo.new(0.6), { Transparency = 1 }):Play()
				task.wait(0.7)
				ball:Destroy()
			end)
		end
	end)
end

-- ---------------------------------------------------------------- chalkboard and wall clock
local boardLabel: TextLabel? = nil
local clockParts: any = nil

local function buildBoard()
	local props = workspace.Classroom:WaitForChild("Props", 15)
	local board = props and props:WaitForChild("Chalkboard", 15)
	local slate = board and board:WaitForChild("Board", 15)
	if slate then
		local gui = Ui.new("SurfaceGui", {
			Name = "Chalk", Adornee = slate, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40,
			LightInfluence = 0.6, ResetOnSpawn = false, Parent = game:GetService("Players").LocalPlayer.PlayerGui,
		})
		boardLabel = Ui.label({
			Size = UDim2.new(1, -80, 1, -50), Position = UDim2.fromOffset(40, 25), Font = Enum.Font.PermanentMarker, TextSize = 46, RichText = true,
			TextColor3 = Color3.fromHex("F4F2EC"), TextTransparency = 0.08, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = gui,
		})
	end
	local clock = props and props:WaitForChild("WallClock", 15)
	if clock and clock:WaitForChild("HandMinute", 15) and clock:WaitForChild("HandSecond", 15) then
		local face = clock:WaitForChild("Face", 15)
		clockParts = { minute = clock.HandMinute, second = clock.HandSecond, centre = face.Position }
	end
end

local function updateBoard()
	if boardLabel then
		local teacherName = State.teacher and State.teacher.name or ""
		local text
		if State.phase == Constants.Phase.Exam then
			local subject = if State.subject == "Random" then "POP QUIZ" else string.upper(State.subject) .. " TEST"
			text = table.concat({ `<font size="70">{subject}</font>`, teacherName, "", "1.  No talking", "2.  No phones", "3.  Eyes on your OWN paper" }, "\n")
		elseif State.phase == Constants.Phase.Results then
			text = table.concat({ `<font size="70">PENCILS DOWN</font>`, "", "Papers are being marked..." }, "\n")
		else
			text = table.concat({ `<font size="70">NEXT TEST SOON</font>`, `{teacherName} is on the way`, "", "Sit down. Sharpen your pencil." }, "\n")
		end
		if boardLabel.Text ~= text then boardLabel.Text = text end
	end
	if clockParts then
		-- the minute hand goes once round per test, so the wall clock is a real timer
		local now = State.now()
		local left = math.max(0, State.endsAt - now)
		local frac = if State.phase == Constants.Phase.Exam then 1 - math.clamp(left / Constants.EXAM_TIME, 0, 1) else 0
		local c = clockParts.centre
		local function place(part: BasePart, turns: number, z: number)
			part.CFrame = CFrame.new(c.X, c.Y, c.Z + z) * A(0, 0, -turns * 2 * math.pi) * CFrame.new(0, part.Size.Y / 2 - 0.06, 0)
		end
		place(clockParts.minute, frac, 0.05)
		place(clockParts.second, math.floor(now % 60) / 60, 0.07)
	end
end

-- ---------------------------------------------------------------- wiring
function World.deskByIndex(index: number): Model?
	for _, d in workspace.Classroom.Desks:GetChildren() do
		if d:GetAttribute("Index") == index then return d end
	end
	return nil
end

-- While you peek, the classmate you are leaning over turns see-through so an arm never hides the answers.
local ghosted: Model? = nil
local function setGhost(desk: Model?)
	local n = desk and npcs[desk]
	local model = n and n.model
	if model == ghosted then return end
	for _, m in { ghosted, model } do
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then p.LocalTransparencyModifier = if m == model then 0.72 else 0 end
		end
	end
	ghosted = model
end

function World.init()
	State.on("pose", function(pose)
		local key = if pose == "LeanSide" then "Beside" elseif pose == "LeanAcross" then "Across" else nil
		local mine = State.deskModel
		setGhost(if key and mine then World.deskByIndex(mine:GetAttribute(key)) else nil)
	end)
	folder = Instance.new("Folder")
	folder.Name = "LocalWorld"
	folder.Parent = workspace

	cone = ReplicatedStorage.Assets.VisionCone:FindFirstChildWhichIsA("BasePart"):Clone()
	cone.Name = "VisionCone"
	cone.Anchored = true
	cone.CanCollide = false; cone.CanQuery = false; cone.CanTouch = false
	cone.CastShadow = false
	cone.Material = Enum.Material.Neon

	stateInst = ReplicatedStorage:WaitForChild("TeacherState")
	stateInst.AttributeChanged:Connect(function()
		teacher.dirty = true
	end)

	local desks = workspace:WaitForChild("Classroom"):WaitForChild("Desks")
	task.spawn(function()
		for i, d in desks:GetChildren() do
			d:GetAttributeChangedSignal("Npc"):Connect(function() buildNpc(d) end)
			buildNpc(d)
			if i % 4 == 0 then task.wait() end
		end
	end)

	State.on("state", updateBoard)
	task.spawn(function()
		buildBoard()
		while true do
			updateBoard()
			task.wait(0.25)
		end
	end)

	State.on("event", function(name, data)
		if name == "Ball" then
			throwBall(data)
		elseif name == "NeighbourNoticed" then
			local desk = World.deskByIndex(data.desk)
			local n = desk and npcs[desk]
			if n then
				-- turn towards whoever was staring
				local theirs = 0
				for _, p in game:GetService("Players"):GetPlayers() do
					if p.UserId == data.by then theirs = p:GetAttribute("Desk") or 0 end
				end
				n.coverYaw = if theirs > data.desk then -1 else 1
				Audio.play("Hey", n.model.PrimaryPart)
			end
		elseif name == "Shutter" then
			local desk = World.deskByIndex(data.desk)
			if desk and desk ~= State.deskModel and not data.quiet then
				Audio.play("Shutter", desk:FindFirstChild("Sheet"), 1, 0.7)
			end
		end
	end)

	RunService:BindToRenderStep("DgccWorld", Enum.RenderPriority.Camera.Value - 1, function()
		frame += 1
		updateTeacher()
		local t = os.clock()
		for _, n in npcs do
			if (frame + n.slot) % 3 == 0 then updateNpc(n, t) end
		end
	end)
end

return World
