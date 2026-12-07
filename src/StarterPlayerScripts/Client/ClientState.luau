--!nonstrict
-- What this client currently knows about the round, plus a tiny event bus between client modules.
local State = {
	phase = "Intermission", endsAt = 0, round = 0, subject = "", teacher = nil, desk = nil, active = false,
	form = "A", pages = 4, questions = nil, answers = {}, known = {}, results = nil, mine = nil,
	pose = "Idle", page = 1, peek = nil, handedIn = false, caughtAt = 0,
	profile = { coins = 0, upgrades = {}, stats = {} },
	deskModel = nil, deskCF = CFrame.new(0, 0, 8),
}

local listeners = {}

function State.on(name: string, fn)
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], fn)
end

function State.emit(name: string, ...)
	for _, fn in listeners[name] or {} do
		task.spawn(fn, ...)
	end
end

-- True on a phone or tablet with no keyboard attached (the HUD then drops key names and grows its buttons).
function State.touchOnly(): boolean
	local uis = game:GetService("UserInputService")
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("DgccForceTouch") then return true end
	return uis.TouchEnabled and not uis.KeyboardEnabled
end

-- HUD scale, action-bar scale, and the screen bands (pixels) the clock and the action bar cover.
-- Shared by the HUD and the paper camera so the test always sits between the two.
function State.layout(vp: Vector2): (number, number, number, number)
	local k = math.clamp(math.min(vp.X / 1500, vp.Y / 860), 0.45, 1.6)
	local bar = if State.touchOnly() then 1.25 else 1
	return k, bar, 112 * k, (30 + 84 * bar + 6) * k
end

function State.now(): number
	return workspace:GetServerTimeNow()
end

return State
