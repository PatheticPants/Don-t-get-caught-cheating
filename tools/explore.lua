local out = {}
local function count(inst) return #inst:GetDescendants() end
for _, svcName in {"Workspace","Lighting","ReplicatedStorage","ReplicatedFirst","ServerScriptService","ServerStorage","StarterGui","StarterPack","StarterPlayer","SoundService","Teams"} do
	local s = game:GetService(svcName)
	table.insert(out, svcName .. " (" .. count(s) .. " descendants)")
	for _, c in s:GetChildren() do
		table.insert(out, "   " .. c.ClassName .. " " .. c.Name .. " [" .. count(c) .. "]")
	end
end
table.insert(out, "PlaceId " .. game.PlaceId .. " GameId " .. game.GameId .. " Name " .. game.Name)
return table.concat(out, "\n")
