local Lighting = game:GetService("Lighting")
local hex = Color3.fromHex
Lighting.Ambient = hex("6E6C6A"); Lighting.OutdoorAmbient = hex("8A9098"); Lighting.Brightness = 2
Lighting.ExposureCompensation = -0.35; Lighting.EnvironmentDiffuseScale = 0.35; Lighting.EnvironmentSpecularScale = 0.3
Lighting.ClockTime = 9.2; Lighting.GeographicLatitude = 20
local bloom = Lighting:FindFirstChildOfClass("BloomEffect"); if bloom then bloom.Intensity = 0.25; bloom.Size = 18; bloom.Threshold = 2 end
local cc = Lighting:FindFirstChild("Grade") or Instance.new("ColorCorrectionEffect")
cc.Name = "Grade"; cc.Saturation = 0.12; cc.Contrast = 0.08; cc.Brightness = 0; cc.TintColor = hex("FFF8EE"); cc.Parent = Lighting
for _, d in workspace.Classroom:GetDescendants() do
	if d:IsA("SurfaceLight") then d.Brightness = 0.55; d.Range = 30 end
end
return "lit"
