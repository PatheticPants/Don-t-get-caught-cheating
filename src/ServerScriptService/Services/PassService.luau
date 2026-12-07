--!strict
-- Game passes (Robux purchases). Ownership is checked on the server and cached for the session;
-- the client only ever asks Roblox to show the purchase prompt.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)

local PassService = {}

local owned: { [Player]: { [string]: boolean } } = {}
local changed: ((Player) -> ())? = nil

local function keyOf(passId: number): string?
	for key, def in Constants.GamePasses do
		if def.id == passId then return key end
	end
	return nil
end

local function check(player: Player)
	local mine = {}
	owned[player] = mine
	for key, def in Constants.GamePasses do
		if def.id > 0 and player.UserId > 0 then
			for attempt = 1, 3 do
				local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, def.id)
				if ok then
					mine[key] = has == true
					break
				end
				task.wait(attempt)
			end
		end
	end
	if owned[player] == mine and changed then changed(player) end
end

function PassService.owns(player: Player, key: string): boolean
	local mine = owned[player]
	return mine ~= nil and mine[key] == true
end

function PassService.list(player: Player): { [string]: boolean }
	return owned[player] or {}
end

-- onChanged runs whenever a player's passes are loaded or one is bought
function PassService.init(onChanged: (Player) -> ())
	changed = onChanged
	Players.PlayerAdded:Connect(function(player) task.spawn(check, player) end)
	for _, player in Players:GetPlayers() do task.spawn(check, player) end
	Players.PlayerRemoving:Connect(function(player) owned[player] = nil end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		local key = keyOf(passId)
		if not (wasPurchased and key) then return end
		local mine = owned[player]
		if mine then
			mine[key] = true
			if changed then changed(player) end
		end
	end)
end

return PassService
