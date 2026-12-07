--!nonstrict
-- Everything the player can do. Keys, on-screen buttons and clicks on the paper all come through here,
-- and every action is only a request: the server decides what really happens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local State = require(script.Parent.ClientState)

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Actions = {}
local poseAt = 0

function Actions.canAct(): boolean
	return State.phase == Constants.Phase.Exam and State.active and not State.handedIn
end

function Actions.setPose(pose: string)
	if not Actions.canAct() then pose = "Idle" end
	if State.pose == pose then return end
	State.pose = pose
	poseAt = os.clock()
	Remotes.SetPose:FireServer(pose)
	State.emit("pose", pose)
end

function Actions.pending(): boolean
	return (player:GetAttribute("PhoneReadyAt") or 0) > 0
end

function Actions.photos(): number
	return player:GetAttribute("Photos") or 0
end

function Actions.balls(): number
	return player:GetAttribute("Balls") or 0
end

-- F: take the phone out, switch between aiming it and hiding it, or put it away
function Actions.phone()
	if not Actions.canAct() then return end
	local canShoot = Actions.photos() > 0 and not Actions.pending()
	if State.pose == "PhoneAim" then
		Actions.setPose("PhoneLap")
	elseif State.pose == "PhoneLap" then
		Actions.setPose(if canShoot then "PhoneAim" else "Idle")
	else
		Actions.setPose(if canShoot then "PhoneAim" else "PhoneLap")
	end
end

function Actions.snap()
	if State.pose ~= "PhoneAim" or os.clock() - poseAt < 0.35 then return end
	if Actions.photos() <= 0 or Actions.pending() then return end
	Remotes.SnapPhoto:FireServer(State.page)
	State.emit("snap")
	task.delay(0.45, function()
		if State.pose == "PhoneAim" then Actions.setPose("PhoneLap") end
	end)
end

function Actions.lean(dir: number, down: boolean)
	local pose = if dir < 0 then "LeanL" else "LeanR"
	if down then
		if not Actions.canAct() or not State.deskModel then return end
		local col = (State.deskModel:GetAttribute("Col") or 1) + dir
		if col < 1 or col > Constants.COLS then
			State.emit("hint", "There is only a wall on that side.")
			return
		end
		State.peek = nil
		Actions.setPose(pose)
	elseif State.pose == pose then
		Actions.setPose("Idle")
	end
end

function Actions.throw()
	if not Actions.canAct() then return end
	if Actions.balls() <= 0 then
		State.emit("hint", "No paper balls left.")
		return
	end
	if State.pose ~= "Idle" then
		State.emit("hint", "Look up first, then look where you want to throw.")
		return
	end
	local cam = workspace.CurrentCamera
	local origin, dir = cam.CFrame.Position, cam.CFrame.LookVector
	local target
	if dir.Y < -0.05 then
		target = origin + dir * ((0.3 - origin.Y) / dir.Y)
	else
		target = origin + Vector3.new(dir.X, 0, dir.Z).Unit * 26
	end
	target = Vector3.new(math.clamp(target.X, -29, 29), 0.3, math.clamp(target.Z, -29, 29))
	local me = State.deskCF.Position
	if (Vector3.new(target.X, 0, target.Z) - Vector3.new(me.X, 0, me.Z + 2.4)).Magnitude < 9 then
		State.emit("hint", "Too close. Look further away to throw.")
		return
	end
	Remotes.ThrowBall:FireServer(target)
end

function Actions.turnPage(delta: number)
	if State.phase ~= Constants.Phase.Exam or not State.questions then return end
	local page = math.clamp(State.page + delta, 1, State.pages)
	if page ~= State.page then
		State.page = page
		State.emit("page", page)
	end
end

function Actions.answer(q: number, choice: number)
	if not Actions.canAct() or State.pose ~= "Write" then return end
	if State.answers[q] == choice then choice = 0 end
	State.answers[q] = choice
	Remotes.SetAnswer:FireServer(q, choice)
	State.emit("answers", q)
end

function Actions.answered(): number
	local n = 0
	for i = 1, Constants.QUESTIONS_PER_TEST do
		if (State.answers[i] or 0) ~= 0 then n += 1 end
	end
	return n
end

function Actions.handIn()
	if not Actions.canAct() then return end
	State.handedIn = true
	Remotes.HandIn:FireServer()
	State.pose = "Idle"
	State.emit("pose", "Idle")
	State.emit("handedIn")
end

function Actions.buy(id: string)
	Remotes.BuyUpgrade:FireServer(id)
end

return Actions
