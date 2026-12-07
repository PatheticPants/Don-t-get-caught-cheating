-- Edit mode: simulate a device by name (DEVICE below), or stop simulating when DEVICE is "".
local DEVICE = "iPad 10th Generation"
local svc = game:GetService("StudioDeviceSimulatorService")
if DEVICE == "" then
	local ok, err = pcall(function() svc:StopSimulationAsync() end)
	return "stopped " .. tostring(ok) .. " " .. tostring(err)
end
for _, id in svc:GetDeviceListAsync() do
	local info = svc:GetDeviceInfoAsync(id)
	if info.Name == DEVICE then
		svc:SetDeviceAsync(id)
		task.wait(0.3)
		pcall(function() svc:SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft) end)
		task.wait(0.3)
		local ok, res = pcall(function() return svc:GetResolutionAsync() end)
		return "set " .. id .. " " .. tostring(res)
	end
end
return "not found"
