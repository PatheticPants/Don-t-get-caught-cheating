--!nonstrict
-- Server bootstrap: start every service in dependency order.
local Players = game:GetService("Players")
local Services = script.Parent:WaitForChild("Services")

local Remotes = require(Services.Remotes)
local DataService = require(Services.DataService)
local TeacherService = require(Services.TeacherService)
local RoundService = require(Services.RoundService)

Players.CharacterAutoLoads = true
Players.RespawnTime = 1

Remotes.init()
DataService.init()
TeacherService.init()
RoundService.init()

print("[DGCC] server ready")
