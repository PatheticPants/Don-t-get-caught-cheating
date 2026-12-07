--!strict
-- The teacher is not a physical object on the server. The server publishes the current "segment" of her
-- behaviour as attributes on ReplicatedStorage.TeacherState; both sides turn it into a position and a
-- view direction with the same function, so what the client draws is exactly what the server judges.
local TeacherMath = {}

export type State = {
	From: Vector3, To: Vector3, T0: number, Dur: number, Mode: string,
	YawA: number, YawB: number, TurnDur: number,
	HeadAmp: number, HeadPeriod: number, HeadBias: number,
	Fov: number, Range: number, Id: string, Alert: number, Scale: number,
}

local KEYS = { "From", "To", "T0", "Dur", "Mode", "YawA", "YawB", "TurnDur", "HeadAmp", "HeadPeriod", "HeadBias", "Fov", "Range", "Id", "Alert", "Scale" }
TeacherMath.KEYS = KEYS

function TeacherMath.read(inst: Instance): State?
	local s = {}
	for _, k in KEYS do
		local v = inst:GetAttribute(k)
		if v == nil then return nil end
		s[k] = v
	end
	return (s :: any) :: State
end

function TeacherMath.write(inst: Instance, s: State)
	for _, k in KEYS do
		inst:SetAttribute(k, (s :: any)[k])
	end
end

-- yaw 0 looks down -Z; positive yaw turns left (towards -X), same as CFrame.Angles(0, yaw, 0).LookVector
function TeacherMath.yawOf(dir: Vector3): number
	return math.atan2(-dir.X, -dir.Z)
end

function TeacherMath.dirOf(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

function TeacherMath.angleDiff(a: number, b: number): number
	local d = (b - a) % (2 * math.pi)
	if d > math.pi then d -= 2 * math.pi end
	return d
end

-- position on the floor, body yaw, head yaw (relative to body), 0..1 progress along the segment
function TeacherMath.pose(s: State, now: number): (Vector3, number, number, number)
	local t = math.max(0, now - s.T0)
	local a = if s.Dur > 0 then math.clamp(t / s.Dur, 0, 1) else 1
	local pos = s.From:Lerp(s.To, a)
	local k = if s.TurnDur > 0 then math.clamp(t / s.TurnDur, 0, 1) else 1
	k = k * k * (3 - 2 * k)
	local yaw = s.YawA + TeacherMath.angleDiff(s.YawA, s.YawB) * k
	local head = s.HeadBias + s.HeadAmp * math.sin(2 * math.pi * t / math.max(0.1, s.HeadPeriod))
	return pos, yaw, head, a
end

-- Does she see a point (a student's head)? rangeScale shrinks her range for hard-to-spot poses.
-- Returns seen, distance.
function TeacherMath.sees(s: State, now: number, target: Vector3, rangeScale: number, closeRange: number): (boolean, number)
	local pos, yaw, head = TeacherMath.pose(s, now)
	if s.Mode == "Away" then
		-- out in the corridor: sees nobody
		return false, (Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)).Magnitude
	end
	local to = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
	local dist = to.Magnitude
	if dist < 0.05 then return true, dist end
	local look = yaw + head
	local diff = math.abs(TeacherMath.angleDiff(look, TeacherMath.yawOf(to)))
	if dist <= closeRange and diff <= math.rad(100) then
		return true, dist
	end
	if dist <= s.Range * rangeScale and diff <= math.rad(s.Fov) / 2 then
		return true, dist
	end
	return false, dist
end

return TeacherMath
