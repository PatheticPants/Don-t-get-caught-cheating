-- Place settings applied once in Edit mode (run through the Studio MCP execute_luau tool).
-- The whole game is one room, so streaming only risks desks popping out.
workspace.StreamingEnabled = false
game:GetService("StarterPlayer").EnableMouseLockOption = false
game:GetService("ChangeHistoryService"):SetWaypoint("Game settings")
return "settings applied"
