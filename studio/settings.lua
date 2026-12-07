-- Place settings applied once in Edit mode (run through the Studio MCP execute_luau tool).
-- The whole game is one room, so streaming only risks desks popping out.
workspace.StreamingEnabled = false
game:GetService("StarterPlayer").EnableMouseLockOption = false
-- The HUD and the paper view are laid out for a wide screen: keep phones and tablets in landscape.
game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
game:GetService("ChangeHistoryService"):SetWaypoint("Game settings")
return "settings applied"
