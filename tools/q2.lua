local t = _G.dgccLog or { "nolog" }
local s = table.concat(t, "\n")
_G.dgccLog = {}
return s
