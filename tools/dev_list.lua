local svc = game:GetService("StudioDeviceSimulatorService")
local out = {}
local ok, devices = pcall(function() return svc:GetDeviceListAsync() end)
if not ok then return "ERR " .. tostring(devices) end
for _, id in devices do
	local ok2, info = pcall(function() return svc:GetDeviceInfoAsync(id) end)
	if ok2 then
		local n = info.Name or "?"
		if string.find(n, "iPad") or string.find(n, "iPhone") then
			local parts = {}
			for k, v in info do table.insert(parts, k .. "=" .. tostring(v)) end
			table.insert(out, id .. " :: " .. table.concat(parts, ", "))
		end
	end
end
local sg = game:GetService("StarterGui")
table.insert(out, "ScreenOrientation: " .. tostring(sg.ScreenOrientation))
return table.concat(out, "\n")
