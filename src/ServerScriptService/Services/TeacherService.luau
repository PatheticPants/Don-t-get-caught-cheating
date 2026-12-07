--!nonstrict
-- Teacher AI. The teacher has no physical body on the server: this service decides what she does next and
-- publishes it as a movement segment (see Shared/TeacherMath). Clients draw her from the same data.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local TeacherMath = require(ReplicatedStorage.Shared.TeacherMath)

local TeacherService = {}

local rng = Random.new()
local stateInst: Configuration
local nodes: { [string]: { pos: Vector3, links: { string } } } = {}
local def = Constants.Teachers[1]
local difficulty = 1

local state: TeacherMath.State
local segEnd = 0
local queue: { any } = {}
local atNode = "S_Front"      -- last node reached
local towards: string? = nil  -- node being walked to
local patrolling = false
local nextBoardAt = 0
local busyUntil = 0           -- no new noise reactions before this
local hotspot: (() -> Vector3?)? = nil
local steppedOut = 0          -- times she has left the room this exam
local patrolStart = 0
TeacherService.onBark = nil :: ((string) -> ())?

local function now(): number
	return workspace:GetServerTimeNow()
end

local function link(a: string, b: string)
	if nodes[a] and nodes[b] then
		table.insert(nodes[a].links, b)
		table.insert(nodes[b].links, a)
	end
end

local function buildGraph()
	local nav = workspace:WaitForChild("Classroom"):WaitForChild("Nav")
	local maxI, maxJ = 0, 0
	for _, p in nav:GetChildren() do
		nodes[p.Name] = { pos = Vector3.new(p.Position.X, 0, p.Position.Z), links = {} }
		if p:GetAttribute("I") then
			maxI = math.max(maxI, p:GetAttribute("I")); maxJ = math.max(maxJ, p:GetAttribute("J"))
		end
	end
	for i = 1, maxI do
		for j = 1, maxJ do
			if i < maxI then link(`N_{i}_{j}`, `N_{i + 1}_{j}`) end
			if j < maxJ then link(`N_{i}_{j}`, `N_{i}_{j + 1}`) end
		end
	end
	link("S_Front", "N_3_1"); link("S_Front", "N_4_1"); link("S_Front", "N_5_1")
	link("S_Front", "S_Board"); link("S_Board", "S_Desk")
	link("S_Door", "S_Front"); link("S_Door", "N_7_1")
end

local function path(from: string, to: string): { string }
	if from == to then return {} end
	local prev = { [from] = from }
	local q = { from }
	local head = 1
	while head <= #q do
		local n = q[head]; head += 1
		if n == to then break end
		for _, l in nodes[n].links do
			if not prev[l] then prev[l] = n; table.insert(q, l) end
		end
	end
	if not prev[to] then return {} end
	local out = {}
	local n = to
	while n ~= from do
		table.insert(out, 1, n)
		n = prev[n]
	end
	return out
end

local function nearestNode(pos: Vector3, gridOnly: boolean?): string
	local best, bd = "S_Front", math.huge
	for name, n in nodes do
		if not gridOnly or string.sub(name, 1, 2) == "N_" then
			local d = (n.pos - pos).Magnitude
			if d < bd then best, bd = name, d end
		end
	end
	return best
end

local function current(): (Vector3, number, number)
	local pos, yaw, head = TeacherMath.pose(state, now())
	return pos, yaw, head
end

local function publish(s: TeacherMath.State)
	state = s
	TeacherMath.write(stateInst, s)
	segEnd = s.T0 + s.Dur
end

local function baseState(mode: string): TeacherMath.State
	local pos, yaw = current()
	return {
		From = pos, To = pos, T0 = now(), Dur = 0, Mode = mode,
		YawA = yaw, YawB = yaw, TurnDur = 0.4,
		HeadAmp = 0, HeadPeriod = 2.4, HeadBias = 0,
		Fov = def.fov, Range = def.range * (0.9 + 0.1 * difficulty), Id = def.id, Alert = 0, Scale = def.scale,
	}
end

local function startWalk(to: string, speedMul: number?, alert: number?)
	local s = baseState("Walk")
	local target = nodes[to].pos
	local dist = (target - s.From).Magnitude
	s.To = target
	s.Dur = math.max(0.05, dist / (def.speed * (speedMul or 1) * (0.92 + 0.08 * difficulty)))
	if dist > 0.2 then s.YawB = TeacherMath.yawOf(target - s.From) end
	s.TurnDur = math.min(0.45, s.Dur)
	s.HeadAmp = math.rad(30); s.HeadPeriod = 2.8
	s.Alert = alert or 0
	towards = to
	publish(s)
end

local function startStand(o: any)
	local s = baseState(o.mode or "Scan")
	s.Dur = o.dur
	if o.lookAt then
		local d = o.lookAt - s.From
		if d.Magnitude > 0.2 then s.YawB = TeacherMath.yawOf(d) end
	elseif o.yaw then
		s.YawB = o.yaw
	end
	s.TurnDur = o.turn or 0.45
	s.HeadAmp = math.rad(o.headAmp or 0); s.HeadPeriod = o.headPeriod or 2.4
	s.Alert = o.alert or 0
	if o.fov then s.Fov = o.fov end
	if o.rangeMul then s.Range *= o.rangeMul end
	publish(s)
end

local function clearQueue()
	table.clear(queue)
end

-- after an interruption she may be standing between two nodes: walk on to the nearer end first
local function rejoin(): string
	local pos = current()
	if towards and nodes[towards] then
		if (nodes[towards].pos - pos).Magnitude <= (nodes[atNode].pos - pos).Magnitude then
			return towards
		end
	end
	return atNode
end

local function queuePathTo(target: string, speedMul: number?, alert: number?)
	local start = rejoin()
	if (nodes[start].pos - current()).Magnitude > 0.3 then
		table.insert(queue, { kind = "walk", to = start, speed = speedMul, alert = alert })
	end
	for _, n in path(start, target) do
		table.insert(queue, { kind = "walk", to = n, speed = speedMul, alert = alert })
	end
end

local CLASS_CENTRE = Vector3.new(0, 0, 4)

-- someone knocks: she steps out of the door, and sometimes pops straight back in
local function queueStepOut()
	steppedOut += 1
	queuePathTo("S_Door")
	table.insert(queue, { kind = "bark", line = "StepOut" })
	local away = if rng:NextNumber() < def.fakeOut then rng:NextNumber(2.5, 4) else rng:NextNumber(7, 11)
	table.insert(queue, { kind = "stand", mode = "Away", dur = away, yaw = -math.pi / 2, headAmp = 0, turn = 0.5 })
	table.insert(queue, { kind = "stand", mode = "Scan", dur = 2.6, yaw = math.pi / 2, headAmp = 55, headPeriod = 1.7, turn = 0.25, alert = 1 })
end

local function plan()
	local t = now()
	if t >= nextBoardAt then
		nextBoardAt = t + def.boardEvery * rng:NextNumber(0.8, 1.25)
		if rng:NextNumber() < 0.6 then
			-- write on the board with her back to the class
			queuePathTo("S_Board")
			if rng:NextNumber() < def.fakeOut * difficulty then
				table.insert(queue, { kind = "stand", mode = "Board", dur = rng:NextNumber(1.8, 3.5), yaw = 0, headAmp = 4 })
				table.insert(queue, { kind = "stand", mode = "Scan", dur = 2.2, yaw = math.pi, headAmp = 55, headPeriod = 1.8, turn = 0.28, alert = 1 })
				table.insert(queue, { kind = "stand", mode = "Board", dur = rng:NextNumber(2, 3.5), yaw = 0, headAmp = 4 })
			else
				table.insert(queue, { kind = "stand", mode = "Board", dur = rng:NextNumber(5.5, 8), yaw = 0, headAmp = 4 })
			end
		else
			-- check her desk: looking down, sees less
			queuePathTo("S_Desk")
			table.insert(queue, { kind = "stand", mode = "Desk", dur = rng:NextNumber(5, 7.5), yaw = math.pi, headAmp = 10, rangeMul = 0.5 })
		end
		return
	end
	if steppedOut < 1 and t - patrolStart > 20 and rng:NextNumber() < (def.stepOut or 0) then
		queueStepOut()
		return
	end
	local target: string
	local hot = hotspot and hotspot()
	if hot and rng:NextNumber() < 0.55 then
		target = nearestNode(hot, true)
	else
		local names = {}
		for name in nodes do
			if string.sub(name, 1, 2) == "N_" then table.insert(names, name) end
		end
		target = names[rng:NextInteger(1, #names)]
	end
	queuePathTo(target)
	if rng:NextNumber() < def.scanChance then
		local lookAt = hot or (CLASS_CENTRE + Vector3.new(rng:NextNumber(-16, 16), 0, rng:NextNumber(-10, 10)))
		table.insert(queue, { kind = "stand", mode = "Scan", dur = rng:NextNumber(2.2, 3.8), lookAt = lookAt, headAmp = 60, headPeriod = 2.2 })
	end
end

local function step()
	if not patrolling then return end
	if now() < segEnd then return end
	if towards and state.Mode == "Walk" and (state.To - nodes[towards].pos).Magnitude < 0.1 then
		atNode = towards
		towards = nil
	end
	if #queue == 0 then plan() end
	local a = table.remove(queue, 1)
	if not a then return end
	if a.kind == "bark" then
		if TeacherService.onBark then TeacherService.onBark(a.line) end
	elseif a.kind == "walk" then
		startWalk(a.to, a.speed, a.alert)
	else
		startStand(a)
	end
end

-- ---------------------------------------------------------------- public API
function TeacherService.init()
	buildGraph()
	stateInst = Instance.new("Configuration")
	stateInst.Name = "TeacherState"
	state = {
		From = nodes.S_Front.pos, To = nodes.S_Front.pos, T0 = now(), Dur = 0, Mode = "Idle",
		YawA = math.pi, YawB = math.pi, TurnDur = 0, HeadAmp = 0, HeadPeriod = 2.4, HeadBias = 0,
		Fov = def.fov, Range = def.range, Id = def.id, Alert = 0, Scale = def.scale,
	}
	TeacherMath.write(stateInst, state)
	stateInst.Parent = ReplicatedStorage
	RunService.Heartbeat:Connect(step)
end

function TeacherService.setTeacher(d: any, diff: number)
	def = d
	difficulty = diff
	local s = baseState(state.Mode)
	publish(s)
end

function TeacherService.setHotspot(fn: () -> Vector3?)
	hotspot = fn
end

function TeacherService.startPatrol()
	clearQueue()
	patrolling = true
	segEnd = 0
	nextBoardAt = now() + def.boardEvery * rng:NextNumber(0.5, 1.0)
	busyUntil = 0
	steppedOut = 0
	patrolStart = now()
end

-- end of exam: walk back to the front and face the class
function TeacherService.stopPatrol()
	clearQueue()
	queuePathTo("S_Front", 1.3)
	table.insert(queue, { kind = "stand", mode = "Idle", dur = 3600, yaw = math.pi, headAmp = 12, headPeriod = 5 })
	segEnd = 0
	patrolling = true   -- keeps stepping through the queue; the long Idle stand parks her
end

function TeacherService.sees(target: Vector3, rangeScale: number): (boolean, number)
	if state.Mode == "Idle" or state.Mode == "Away" then return false, 999 end
	return TeacherMath.sees(state, now(), target, rangeScale, Constants.CLOSE_RANGE)
end

function TeacherService.range(): number
	return state.Range
end

function TeacherService.position(): Vector3
	return (current())
end

-- A sound at pos. She turns to stare at it if it is close enough, after her reaction time.
function TeacherService.noise(pos: Vector3, radiusMul: number, stare: number?): boolean
	local t = now()
	if state.Mode == "Bust" or state.Mode == "Idle" or state.Mode == "Away" or t < busyUntil then return false end
	local tp = current()
	if (tp - Vector3.new(pos.X, 0, pos.Z)).Magnitude > def.hearing * radiusMul then return false end
	local dur = stare or def.stare
	busyUntil = t + def.reaction + dur
	task.delay(def.reaction, function()
		if state.Mode == "Bust" or state.Mode == "Idle" then return end
		clearQueue()
		startStand({ mode = "Alert", dur = dur, lookAt = pos, headAmp = 7, headPeriod = 1.4, turn = 0.25, alert = 1, fov = math.min(def.fov, 60), rangeMul = 1.25 })
	end)
	return true
end

-- A paper ball landed at pos: she always goes to look, leaving the rest of the room alone for a while.
function TeacherService.distract(pos: Vector3)
	if state.Mode == "Bust" or state.Mode == "Idle" then return end
	clearQueue()
	local flat = Vector3.new(pos.X, 0, pos.Z)
	queuePathTo(nearestNode(flat, true), 1.25, 1)
	table.insert(queue, { kind = "stand", mode = "Inspect", dur = Constants.BALL_DISTRACT_TIME, lookAt = flat, headAmp = 25, headPeriod = 2, alert = 1, fov = 60, rangeMul = 0.6 })
	busyUntil = now() + Constants.BALL_DISTRACT_TIME
	segEnd = 0
end

-- Studio tests only: make her step out now.
function TeacherService.stepOutNow()
	if state.Mode == "Bust" or state.Mode == "Idle" then return end
	clearQueue()
	queueStepOut()
	segEnd = 0
end

-- A classmate told on somebody: come over and stand watching that table for a while.
function TeacherService.investigate(pos: Vector3, stare: number)
	if state.Mode == "Bust" or state.Mode == "Idle" then return end
	clearQueue()
	local flat = Vector3.new(pos.X, 0, pos.Z)
	queuePathTo(nearestNode(flat, true), 1.5, 1)
	table.insert(queue, { kind = "stand", mode = "Alert", dur = stare, lookAt = flat, headAmp = 6, headPeriod = 1.4, turn = 0.25, alert = 1, fov = math.min(def.fov, 60), rangeMul = 1.25 })
	busyUntil = now() + stare + 3
	segEnd = 0
end

-- Somebody was caught: march to their desk and loom over it.
function TeacherService.bust(deskPos: Vector3)
	clearQueue()
	local flat = Vector3.new(deskPos.X, 0, deskPos.Z)
	queuePathTo(nearestNode(flat, true), 1.8, 2)
	table.insert(queue, { kind = "stand", mode = "Bust", dur = 3.2, lookAt = flat, headAmp = 0, alert = 2, turn = 0.2 })
	busyUntil = now() + 6
	segEnd = 0
end

return TeacherService
