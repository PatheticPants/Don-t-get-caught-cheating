--!nonstrict
-- First-person camera at your desk. Each pose has its own view: looking around the room, bent over the
-- paper, holding the phone over the test, hiding it in your lap, or craning over a neighbour's shoulder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local State = require(script.Parent.ClientState)
local World = require(script.Parent.World)

local player = Players.LocalPlayer
local CameraRig = {}

local yaw, pitch = 0, math.rad(-6)
local current: CFrame? = nil
local fov = 70
local rmbDown = false
local shake = 0
CameraRig.lookAtPoint = nil :: Vector3?     -- set to force the view at something (the teacher when caught)
CameraRig.menuOpen = false

local YAW_LIMIT = math.rad(115)
local PITCH_MIN, PITCH_MAX = math.rad(-58), math.rad(32)

local function freeLook(): boolean
	return State.phase == Constants.Phase.Exam and State.active and not State.handedIn and State.pose == "Idle" and not CameraRig.menuOpen
end

function CameraRig.addLook(dx: number, dy: number)
	yaw = math.clamp(yaw - dx, -YAW_LIMIT, YAW_LIMIT)
	pitch = math.clamp(pitch - dy, PITCH_MIN, PITCH_MAX)
end

-- The desks face each other, not the front: start each phase turned most of the way to the chalkboard.
function CameraRig.faceFront()
	local board = State.deskCF:PointToObjectSpace(Vector3.new(0, 6, -32))
	yaw = math.clamp(math.atan2(-board.X, -board.Z) * 0.5, -YAW_LIMIT, YAW_LIMIT)
	pitch = math.rad(-5)
end

function CameraRig.shake(amount: number)
	shake = math.max(shake, amount)
end

local function target(camera: Camera): (CFrame, number)
	local d = State.deskCF
	local pose = State.pose
	local eye = Constants.EYE_OFFSET
	if pose == "Write" then
		local vf = math.rad(55)
		local vp = camera.ViewportSize
		local tv = math.tan(vf / 2)
		local th = tv * vp.X / math.max(1, vp.Y)
		-- the two sheets are about 3.4 x 2.0 studs; fit them between the clock and the action bar
		local _, _, top, bottom = State.layout(vp)
		local free = math.max(vp.Y * 0.5, vp.Y - top - bottom)
		local h = math.max(1.02 / tv * vp.Y / free, 1.78 / th)
		local perPixel = 2 * h * tv / math.max(1, vp.Y)          -- studs per pixel at the desk
		local focus = Vector3.new(-0.23, 3.32, 0.19 - (top - bottom) / 2 * perPixel)
		return d * CFrame.lookAt(focus + Vector3.new(0, h, 0.5), focus, Vector3.new(0, 0, -1)), 55
	elseif pose == "PhoneAim" then
		local focus = Constants.BOOKLET_OFFSET
		return d * CFrame.lookAt(focus + Vector3.new(0, 2.7, 0.8), focus, Vector3.new(0, 0, -1)), 60
	elseif pose == "PhoneLap" then
		return d * CFrame.new(eye + Vector3.new(0, 0.1, 0.45)) * CFrame.Angles(math.rad(-80), 0, 0), 62
	elseif pose == "LeanSide" or pose == "LeanAcross" then
		local side = pose == "LeanSide"
		local model = State.deskModel
		local other = model and World.deskByIndex(model:GetAttribute(if side then "Beside" else "Across"))
		local sheetPart = other and other:FindFirstChild("Sheet")
		if sheetPart then
			-- their answer sheet in my desk's space; the view is top-down with "away from me" up the screen
			local sheet = d:PointToObjectSpace(sheetPart.Position)
			local pos
			if side then
				local dir = model:GetAttribute("Side") or 1
				pos = Vector3.new(sheet.X - dir * 0.9, 6.6, 1.3)       -- craned sideways over their half
			else
				pos = Vector3.new(sheet.X * 0.6, 6.4, sheet.Z + 1.5)   -- half out of the chair, over the table
			end
			return d * CFrame.lookAt(pos, sheet, Vector3.new(0, 0, -1)), 44
		end
	end
	if CameraRig.lookAtPoint then
		local from = d * eye
		local to = CameraRig.lookAtPoint
		return CFrame.lookAt(from, to), 55
	end
	return d * CFrame.new(eye) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0), 72
end

local hidden: { [Instance]: boolean } = {}

local function hideCharacter()
	local char = player.Character
	if not char then return end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			(p :: any).LocalTransparencyModifier = 1
		end
	end
end

function CameraRig.init()
	local camera = workspace.CurrentCamera

	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then rmbDown = true end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then rmbDown = false end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if freeLook() or (rmbDown and State.pose == "Idle") then
				CameraRig.addLook(input.Delta.X * 0.0042, input.Delta.Y * 0.0042)
			end
		elseif input.UserInputType == Enum.UserInputType.Touch and not processed then
			if freeLook() then
				CameraRig.addLook(input.Delta.X * 0.006, input.Delta.Y * 0.006)
			end
		end
	end)

	State.on("pose", function(pose)
		if pose == "Idle" then
			-- come back up looking roughly ahead, not wherever you were staring before
			pitch = math.clamp(pitch, math.rad(-20), math.rad(15))
		end
	end)

	RunService:BindToRenderStep("DgccCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		local goal, goalFov = target(camera)
		if not current then current = goal end
		local k = 1 - math.exp(-10 * dt)
		current = (current :: CFrame):Lerp(goal, k)
		fov += (goalFov - fov) * k
		local t = os.clock()
		-- breathing, plus a nervous tremble as suspicion climbs
		local s = (player:GetAttribute("Suspicion") or 0) / 100
		shake = math.max(0, shake - dt * 1.6)
		local amp = 0.004 + 0.012 * s * s + shake * 0.05
		local sway = CFrame.Angles(math.sin(t * 1.3) * 0.004 + (math.noise(t * 9, 1) * amp), math.cos(t * 0.9) * 0.004 + (math.noise(t * 9, 7) * amp), 0)
		camera.CFrame = (current :: CFrame) * sway
		camera.FieldOfView = fov
		camera.Focus = camera.CFrame * CFrame.new(0, 0, -6)

		if freeLook() then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		elseif rmbDown and State.pose == "Idle" then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			UserInputService.MouseIconEnabled = true
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		hideCharacter()
	end)
end

return CameraRig
