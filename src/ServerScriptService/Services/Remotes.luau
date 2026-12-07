--!nonstrict
-- Creates every RemoteEvent and funnels client requests through one validated, rate-limited entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Remotes = {}

local TO_SERVER = { "Ready", "SetPose", "SetAnswer", "SnapPhoto", "ThrowBall", "BuyUpgrade", "HandIn", "TurnPage" }
local TO_CLIENT = { "RoundState", "PhoneResult", "PeekData", "GameEvent", "Profile" }

local folder: Folder
local events: { [string]: RemoteEvent } = {}
local buckets: { [Player]: { [string]: { tokens: number, t: number } } } = {}

function Remotes.init()
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, list in { TO_SERVER, TO_CLIENT } do
		for _, name in list do
			local e = Instance.new("RemoteEvent")
			e.Name = name
			e.Parent = folder
			events[name] = e
		end
	end
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end

-- rate: allowed calls per second (token bucket with a burst of 2x)
function Remotes.on(name: string, rate: number, handler: (Player, ...any) -> ())
	events[name].OnServerEvent:Connect(function(player, ...)
		local pb = buckets[player]
		if not pb then pb = {}; buckets[player] = pb end
		local b = pb[name]
		local now = os.clock()
		if not b then b = { tokens = rate * 2, t = now }; pb[name] = b end
		b.tokens = math.min(rate * 2, b.tokens + (now - b.t) * rate)
		b.t = now
		if b.tokens < 1 then return end
		b.tokens -= 1
		local n = select("#", ...)
		if n > 4 then return end
		handler(player, ...)
	end)
end

function Remotes.fire(name: string, player: Player, ...)
	events[name]:FireClient(player, ...)
end

function Remotes.fireAll(name: string, ...)
	events[name]:FireAllClients(...)
end

return Remotes
