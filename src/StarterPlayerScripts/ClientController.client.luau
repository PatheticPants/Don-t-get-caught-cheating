--!nonstrict
-- Client bootstrap: start the modules, listen to the server, and turn keys into actions.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
ReplicatedStorage:WaitForChild("Assets")
ReplicatedStorage:WaitForChild("TeacherState")
workspace:WaitForChild("Classroom")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Client = script.Parent:WaitForChild("Client")
local State = require(Client.ClientState)
local Actions = require(Client.Actions)
local Audio = require(Client.Audio)
local CameraRig = require(Client.CameraRig)
local World = require(Client.World)
local DeskView = require(Client.DeskView)
local PhoneView = require(Client.PhoneView)
local Hud = require(Client.Hud)

-- no walking, no backpack: you are sat at a desk
task.spawn(function()
	local ok, controls = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)):GetControls()
	end)
	if ok and controls then controls:Disable() end
end)
pcall(function() GuiService.TouchControlsEnabled = false end)
for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health } do
	pcall(function() StarterGui:SetCoreGuiEnabled(t, false) end)
end
task.spawn(function()
	-- resetting would only stand you up from your desk
	for _ = 1, 20 do
		if pcall(function() StarterGui:SetCore("ResetButtonCallback", false) end) then break end
		task.wait(0.5)
	end
end)
local function lockCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
end
player.CharacterAdded:Connect(lockCharacter)
if player.Character then task.spawn(lockCharacter, player.Character) end

World.init()
DeskView.init()
Hud.init()
PhoneView.init()
CameraRig.init()

-- ---------------------------------------------------------------- server -> client
local lastPhase = ""
Remotes.RoundState.OnClientEvent:Connect(function(s)
	local newRound = s.round ~= State.round or s.phase ~= lastPhase
	State.phase, State.endsAt, State.round, State.subject = s.phase, s.endsAt, s.round, s.subject
	State.teacher, State.desk, State.active, State.form, State.pages = s.teacher, s.desk, s.active, s.form, s.pages or 4
	State.results, State.mine = s.results, s.mine
	if s.questions then
		State.questions = s.questions
		State.answers = s.answers or {}
		State.known = s.known or {}
	elseif s.phase == Constants.Phase.Intermission then
		State.questions = nil
		State.answers = {}
		State.known = {}
	end
	if s.desk then
		State.deskModel = World.deskByIndex(s.desk)
		if State.deskModel then State.deskCF = State.deskModel:GetPivot() end
	end
	if newRound then
		State.page = 1
		State.peek = nil
		State.handedIn = false
		CameraRig.lookAtPoint = nil
		CameraRig.faceFront()
		if State.pose ~= "Idle" then
			State.pose = "Idle"
			State.emit("pose", "Idle")
		end
		if s.phase == Constants.Phase.Exam then
			Audio.play("Bell")
			if s.active then
				Hud.banner("BEGIN!", nil, 1.6)
				Hud.hint("Press W to look at your paper.", 5)
			end
		elseif s.phase == Constants.Phase.Results then
			Audio.play("Bell")
		end
	end
	lastPhase = s.phase
	State.emit("state")
end)

Remotes.Profile.OnClientEvent:Connect(function(p)
	State.profile = p
	State.emit("profile")
end)

Remotes.PhoneResult.OnClientEvent:Connect(function(r)
	for k, v in r.answers do
		State.known[k] = v
	end
	Audio.play("Ding")
	Hud.hint("Answers are on your phone. Remember them!", 4)
	State.emit("phone")
end)

Remotes.PeekData.OnClientEvent:Connect(function(data)
	State.peek = data
	State.emit("peek", data)
end)

local BARKS = {
	Begin = { "You may begin.", "Eyes down. Begin.", "Start writing!" },
	EyesOnPaper = { "Eyes on your own paper!", "I am watching you.", "Something funny over there?" },
	PencilsDown = { "Pencils down!", "Time is up.", "Stop writing!" },
}

Remotes.GameEvent.OnClientEvent:Connect(function(name, data)
	data = data or {}
	if name == "Bark" then
		local lines = BARKS[data.line]
		if lines then World.say(lines[math.random(1, #lines)], 2.8) end
		if data.line == "EyesOnPaper" then
			Audio.play("Warn")
			if data.desk == State.desk then
				Hud.banner("SHE IS ONTO YOU", Color3.fromHex("F2C230"), 1.8)
				CameraRig.shake(0.6)
			end
		end
	elseif name == "Caught" then
		World.say("CHEATING! See me after class!", 4)
		Audio.play("Caught")
		if data.userId == player.UserId then
			State.active = false
			State.pose = "Idle"
			State.emit("pose", "Idle")
			State.emit("state")
			Hud.showCaught()
			CameraRig.shake(1)
			task.spawn(function()
				local untilT = os.clock() + 6
				while os.clock() < untilT and State.phase == Constants.Phase.Exam do
					CameraRig.lookAtPoint = World.teacherHead()
					task.wait()
				end
				CameraRig.lookAtPoint = nil
			end)
		else
			Hud.banner(`{data.name} got caught!`, Color3.fromHex("FF8A7A"), 2.4)
		end
	elseif name == "CloseCall" then
		Hud.banner(`CLOSE CALL  +{data.bonus}`, Color3.fromHex("7DE0A2"), 2)
		Audio.play("Coin")
	elseif name == "NeighbourNoticed" then
		if data.by == player.UserId then
			Hud.banner("THEY NOTICED!", Color3.fromHex("F2C230"), 1.6)
			CameraRig.shake(0.5)
		end
	elseif name == "Purchase" then
		if data.ok then
			Hud.banner("BOUGHT!", Color3.fromHex("7DE0A2"), 1.2)
			Audio.play("Coin")
		else
			Hud.hint(data.reason or "Could not buy that.", 2.5)
		end
	end
	State.emit("event", name, data)
end)

for _, attr in { "Photos", "Balls", "PhoneReadyAt" } do
	player:GetAttributeChangedSignal(attr):Connect(function() State.emit("phone") end)
end
player:GetAttributeChangedSignal("HandedIn"):Connect(function()
	if player:GetAttribute("HandedIn") and not State.handedIn then
		State.handedIn = true
		State.emit("handedIn")
	end
end)

-- ---------------------------------------------------------------- keys
local KEYS = Enum.KeyCode
UserInputService.InputBegan:Connect(function(input, processed)
	if processed and input.UserInputType == Enum.UserInputType.Keyboard then return end
	local key = input.KeyCode
	if key == KEYS.W or key == KEYS.Up then
		Actions.setPose("Write")
	elseif key == KEYS.S or key == KEYS.Down then
		Actions.setPose("Idle")
	elseif key == KEYS.F then
		Actions.phone()
	elseif key == KEYS.Q then
		Actions.lean("Side", true)
	elseif key == KEYS.E then
		Actions.lean("Across", true)
	elseif key == KEYS.G then
		Actions.throw()
	elseif key == KEYS.A or key == KEYS.Left then
		Actions.turnPage(-1)
	elseif key == KEYS.D or key == KEYS.Right then
		Actions.turnPage(1)
	elseif key == KEYS.Space then
		Actions.snap()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if State.pose == "PhoneAim" and not processed then Actions.snap() end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == KEYS.Q then
		Actions.lean("Side", false)
	elseif input.KeyCode == KEYS.E then
		Actions.lean("Across", false)
	end
end)

-- Studio only: lets a test script drive this client's actions (a BindableEvent never leaves this machine)
if game:GetService("RunService"):IsStudio() then
	local debug = Instance.new("BindableEvent")
	debug.Name = "DgccDebug"
	debug.Event:Connect(function(name, ...)
		if name == "lookTeacher" then
			local untilT = os.clock() + ((...) or 4)
			while os.clock() < untilT do
				CameraRig.lookAtPoint = World.teacherHead()
				task.wait()
			end
			CameraRig.lookAtPoint = nil
		elseif type(Actions[name]) == "function" then
			Actions[name](...)
		end
	end)
	debug.Parent = ReplicatedStorage
end

Remotes.Ready:FireServer()
-- ask again shortly in case the first state was sent before the desk was assigned
task.delay(2, function()
	if not State.desk then -- Studio only: lets a test script drive this client's actions (a BindableEvent never leaves this machine)
if game:GetService("RunService"):IsStudio() then
	local debug = Instance.new("BindableEvent")
	debug.Name = "DgccDebug"
	debug.Event:Connect(function(name, ...)
		if name == "lookTeacher" then
			local untilT = os.clock() + ((...) or 4)
			while os.clock() < untilT do
				CameraRig.lookAtPoint = World.teacherHead()
				task.wait()
			end
			CameraRig.lookAtPoint = nil
		elseif type(Actions[name]) == "function" then
			Actions[name](...)
		end
	end)
	debug.Parent = ReplicatedStorage
end

Remotes.Ready:FireServer() end
end)
print("[DGCC] client ready")
