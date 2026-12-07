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

function State.now(): number
	return workspace:GetServerTimeNow()
end

return State
