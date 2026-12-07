--!nonstrict
-- The phone in your hand: a see-through viewfinder while you aim it at the test, and the answer app once
-- it is hidden in your lap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local State = require(script.Parent.ClientState)
local Actions = require(script.Parent.Actions)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local PhoneView = {}

local model: Model
local screen: Part
local arm: BasePart
local gui: SurfaceGui
local finder, feed, app, appTitle, appBody, bar, barFill, shots
local raise = 0          -- 0 = out of sight below the view, 1 = in position
local PHONE_UP = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0))

local function build()
	model = ReplicatedStorage.Assets.Phone:Clone()
	model.Name = "PhoneViewmodel"
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
			p.CastShadow = false
		end
	end
	local body = model.Body
	screen = Instance.new("Part")
	screen.Name = "Screen"
	screen.Size = Vector3.new(1.12, 0.012, 0.55)
	screen.Material = Enum.Material.SmoothPlastic
	screen.Color = Color3.fromHex("0E1116")
	screen.Anchored = true
	screen.CanCollide = false; screen.CanQuery = false; screen.CanTouch = false
	screen.CastShadow = false
	-- turned a quarter so the interface reads the right way up when the phone is held upright
	screen.CFrame = body.CFrame * CFrame.new(0, body.Size.Y / 2 + 0.004, 0) * CFrame.Angles(0, math.pi / 2, 0)
	screen.Parent = model

	arm = ReplicatedStorage.Assets.Kid.LowerArmR:Clone()
	arm.Name = "Arm"
	arm.Anchored = true
	arm.CanCollide = false; arm.CanQuery = false; arm.CanTouch = false
	arm.CastShadow = false
	arm.Color = Color3.fromHex("E9B48A")
	arm.CFrame = body.CFrame * CFrame.new(0.12, -0.34, -1.0) * CFrame.Angles(math.rad(-90), 0, 0)
	arm.Parent = model
	model.PrimaryPart = body

	gui = Ui.surface(screen, "PhoneScreen", 420, player.PlayerGui)
	gui.Enabled = false
	-- viewfinder
	finder = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("D8D2C0"), Parent = gui })
	-- the "camera feed": a small copy of the page you are pointing at
	feed = Ui.label({
		Size = UDim2.new(1, -44, 1, -120), Position = UDim2.fromOffset(22, 30), BackgroundTransparency = 0, BackgroundColor3 = Ui.Paper, Rotation = -3,
		Font = Ui.Body, TextSize = 11, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = finder,
	}, { Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8) }) })
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local f = Ui.frame({ Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], if c[1] == 0 then 14 else -14, c[2], if c[2] == 0 then 14 else -70), BackgroundTransparency = 1, Parent = finder })
		Ui.frame({ Size = UDim2.new(1, 0, 0, 5), Position = UDim2.fromScale(0, c[2]), AnchorPoint = Vector2.new(0, c[2]), BackgroundColor3 = Color3.new(1, 1, 1), Parent = f })
		Ui.frame({ Size = UDim2.new(0, 5, 1, 0), Position = UDim2.fromScale(c[1], 0), AnchorPoint = Vector2.new(c[1], 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = f })
	end
	Ui.frame({ Size = UDim2.new(1, 0, 0, 58), Position = UDim2.new(0, 0, 1, -58), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25, Parent = finder })
	Ui.frame({ Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0.5, -20, 1, -49), BackgroundColor3 = Color3.new(1, 1, 1), Parent = finder }, { Ui.corner(0.5, true), Ui.stroke(3, Ui.Grey) })
	shots = Ui.label({ Size = UDim2.fromOffset(80, 40), Position = UDim2.new(1, -86, 1, -49), Text = "3", TextColor3 = Color3.new(1, 1, 1), TextSize = 24, Parent = finder })

	-- the answer app
	app = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("10151F"), Parent = gui })
	Ui.frame({ Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Ui.Blue, Parent = app })
	appTitle = Ui.label({ Size = UDim2.new(1, 0, 0, 54), Text = "QuizWiz", Font = Ui.Title, TextSize = 30, TextColor3 = Color3.new(1, 1, 1), Parent = app })
	appBody = Ui.label({
		Size = UDim2.new(1, -24, 1, -150), Position = UDim2.fromOffset(12, 66), Text = "", Font = Ui.Bold, TextSize = 30, TextColor3 = Color3.new(1, 1, 1),
		TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, RichText = true, Parent = app,
	})
	bar = Ui.frame({ Size = UDim2.new(1, -36, 0, 16), Position = UDim2.new(0, 18, 1, -70), BackgroundColor3 = Color3.fromHex("2A3140"), Parent = app }, { Ui.corner(8) })
	barFill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.Green, Parent = bar }, { Ui.corner(8) })
	model.Parent = workspace.CurrentCamera
end

local function knownText(): string
	local lines = {}
	for i = 1, Constants.QUESTIONS_PER_TEST do
		local a = State.known[tostring(i)]
		if a then
			table.insert(lines, `<font color="#8C939C">Q{i}</font>   <font color="#7DE0A2">{Constants.CHOICES[a]}</font>`)
		end
	end
	return table.concat(lines, "\n")
end

local function render()
	local pose = State.pose
	local aiming = pose == "PhoneAim"
	finder.Visible = aiming
	app.Visible = not aiming
	shots.Text = "x" .. Actions.photos()
	if aiming then
		local lines = { `<b>Page {State.page}</b>` }
		for slot = 1, Constants.QUESTIONS_PER_PAGE do
			local qi = (State.page - 1) * Constants.QUESTIONS_PER_PAGE + slot
			local q = State.questions and State.questions[qi]
			if q then
				table.insert(lines, `<b>{qi}. {q.text}</b>`)
				for c, choice in q.choices do
					table.insert(lines, `   {Constants.CHOICES[c]}  {choice}`)
				end
				table.insert(lines, "")
			end
		end
		feed.Text = table.concat(lines, "\n")
		return
	end
	local readyAt = player:GetAttribute("PhoneReadyAt") or 0
	if readyAt > 0 then
		local left = readyAt - State.now()
		local total = player:GetAttribute("PhoneTotal") or Constants.PHONE_PROCESS_TIME
		bar.Visible = true
		barFill.Size = UDim2.fromScale(math.clamp(1 - left / total, 0, 1), 1)
		appBody.Text = if left > 0 then "Solving your photo...\n\n<font size=\"22\">Keep the phone hidden</font>" else "Done!"
	else
		bar.Visible = false
		local k = knownText()
		if k == "" then
			appBody.Text = "<font size=\"24\">No answers yet.\n\nAim at your test and take a photo.</font>"
		else
			appBody.Text = k
		end
	end
end

function PhoneView.init()
	build()
	State.on("phone", render)
	RunService:BindToRenderStep("DgccPhone", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local pose = State.pose
		local out = pose == "PhoneAim" or pose == "PhoneLap"
		raise += ((if out then 1 else 0) - raise) * (1 - math.exp(-12 * dt))
		local visible = raise > 0.02
		gui.Enabled = visible
		if not visible then
			if model.Parent then model.Parent = nil end
			return
		end
		local camera = workspace.CurrentCamera
		if model.Parent ~= camera then model.Parent = camera end
		local t = os.clock()
		local offset
		if pose == "PhoneAim" then
			offset = CFrame.new(0.05, -0.1, -2.0)
		else
			offset = CFrame.new(0, -0.1, -1.9) * CFrame.Angles(math.rad(-8), 0, 0)
		end
		local drop = CFrame.new(0, -(1 - raise) * 1.6, 0)
		local wobble = CFrame.Angles(math.sin(t * 2.1) * 0.012, math.cos(t * 1.7) * 0.012, math.sin(t * 1.3) * 0.01)
		model:PivotTo(camera.CFrame * drop * offset * wobble * PHONE_UP)
		render()
	end)
end

return PhoneView
