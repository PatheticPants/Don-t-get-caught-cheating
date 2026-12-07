local S = require(game.Players.LocalPlayer.PlayerScripts.Client.ClientState)
local GuiService = game:GetService("GuiService")
local a = {}
for k, v in (S.answers or {}) do table.insert(a, tostring(k) .. "=" .. tostring(v)) end
return string.format("phase=%s pose=%s page=%s active=%s handedIn=%s inset=%s answers={%s} caught=%s", tostring(S.phase), tostring(S.pose), tostring(S.page), tostring(S.active), tostring(S.handedIn), tostring(GuiService:GetGuiInset()), table.concat(a, ","), tostring(game.Players.LocalPlayer:GetAttribute("Caught")))
