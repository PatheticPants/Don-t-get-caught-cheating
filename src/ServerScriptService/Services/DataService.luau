--!nonstrict
-- Player data: coins, upgrades and stats. One DataStore key per player, written only through UpdateAsync
-- with a session lock, retried with backoff, autosaved, and flushed on leave and on server close.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)

local DataService = {}

local STORE_NAME = "PlayerData_v1"
local SCHEMA = 1
local AUTOSAVE = 90
local LOCK_TIMEOUT = 15 * 60       -- a lock older than this belongs to a dead server
local SESSION_ID = game.JobId ~= "" and game.JobId or ("studio-" .. tostring(os.time()))

local DEFAULT = {
	schema = SCHEMA,
	coins = 0,
	upgrades = {},          -- [id] = true
	stats = { tests = 0, aGrades = 0, caught = 0, streak = 0, bestStreak = 0, honest = 0, bestScore = 0 },
}

local store = nil
local okStore = pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local profiles: { [Player]: any } = {}     -- { data, loaded, canSave, dirty }
local changed = Instance.new("BindableEvent")
DataService.Changed = changed.Event        -- (player, data)

local function deepCopy(t)
	local c = {}
	for k, v in t do c[k] = if type(v) == "table" then deepCopy(v) else v end
	return c
end

local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = if type(v) == "table" then deepCopy(v) else v
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

local function retry(fn)
	local delayTime = 1
	local attempts = if RunService:IsStudio() then 1 else 4
	for attempt = 1, attempts do
		local ok, a, b = pcall(fn)
		if ok then return true, a, b end
		warn("[Data] attempt " .. attempt .. " failed: " .. tostring(a))
		if attempt == attempts then break end
		task.wait(delayTime)
		delayTime *= 2
	end
	return false
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

function DataService.load(player: Player)
	local profile = { data = deepCopy(DEFAULT), loaded = false, canSave = false, dirty = false }
	profiles[player] = profile
	if not (okStore and store) then
		profile.loaded = true
		return profile.data
	end
	local lockedElsewhere = false
	local ok, result = retry(function()
		return store:UpdateAsync(key(player), function(old)
			old = old or { data = nil, lock = nil }
			local lock = old.lock
			if lock and lock.id ~= SESSION_ID and os.time() - (lock.t or 0) < LOCK_TIMEOUT then
				lockedElsewhere = true
				return nil          -- leave the record alone
			end
			lockedElsewhere = false
			old.lock = { id = SESSION_ID, t = os.time() }
			return old
		end)
	end)
	if not player.Parent then
		profiles[player] = nil
		return nil
	end
	if ok and not lockedElsewhere then
		local saved = result and result.data
		if type(saved) == "table" then
			profile.data = saved
		end
		reconcile(profile.data, DEFAULT)
		profile.data.schema = SCHEMA
		profile.canSave = true
	elseif RunService:IsStudio() then
		warn("[Data] DataStore unavailable in Studio; using temporary data for " .. player.Name)
	else
		-- Never play on data we could not load or lock: saving it later could wipe real progress.
		player:Kick("Could not load your saved data. Please rejoin in a minute.")
		profiles[player] = nil
		return nil
	end
	profile.loaded = true
	return profile.data
end

function DataService.get(player: Player)
	local p = profiles[player]
	return if p and p.loaded then p.data else nil
end

function DataService.markDirty(player: Player)
	local p = profiles[player]
	if p then
		p.dirty = true
		changed:Fire(player, p.data)
	end
end

local function save(player: Player, release: boolean)
	local p = profiles[player]
	if not (p and p.loaded and p.canSave and store) then return end
	if not (p.dirty or release) then return end
	p.dirty = false
	local snapshot = deepCopy(p.data)
	local ok = retry(function()
		return store:UpdateAsync(key(player), function(old)
			old = old or {}
			if old.lock and old.lock.id ~= SESSION_ID then
				return nil      -- another server owns this player now; do not overwrite it
			end
			old.data = snapshot
			old.lock = if release then nil else { id = SESSION_ID, t = os.time() }
			return old
		end)
	end)
	if not ok then p.dirty = true end
end

function DataService.release(player: Player)
	save(player, true)
	profiles[player] = nil
end

function DataService.addCoins(player: Player, amount: number)
	local d = DataService.get(player)
	if not d then return end
	d.coins = math.max(0, d.coins + math.floor(amount))
	DataService.markDirty(player)
end

function DataService.hasUpgrade(player: Player, id: string): boolean
	local d = DataService.get(player)
	return d ~= nil and d.upgrades[id] == true
end

-- returns ok, reason
function DataService.buyUpgrade(player: Player, id: string): (boolean, string?)
	local d = DataService.get(player)
	if not d then return false, "Data not loaded" end
	local def
	for _, u in Constants.Upgrades do
		if u.id == id then def = u end
	end
	if not def then return false, "Unknown item" end
	if d.upgrades[id] then return false, "Already owned" end
	if d.coins < def.price then return false, "Not enough coins" end
	d.coins -= def.price
	d.upgrades[id] = true
	DataService.markDirty(player)
	return true, nil
end

function DataService.init()
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in profiles do
				task.spawn(save, player, false)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		DataService.release(player)
	end)
	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local t0 = os.clock()
		while pending > 0 and os.clock() - t0 < 25 do
			task.wait(0.1)
		end
	end)
end

return DataService
