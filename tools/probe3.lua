local pg = game.Players.LocalPlayer.PlayerGui
local g = pg:FindFirstChild("Chalk")
if not g then return "no Chalk gui" end
local l = g:FindFirstChildOfClass("TextLabel")
return string.format("adornee=%s face=%s enabled=%s abs=%s text=%q", tostring(g.Adornee and g.Adornee:GetFullName()), tostring(g.Face), tostring(g.Enabled), tostring(g.AbsoluteSize), l and l.Text or "nil")
