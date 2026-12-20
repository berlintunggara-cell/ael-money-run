--!strict
-- Bootstrap server AEL Money Run.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MapBuilder = require(script.MapBuilder)
local MapMotionService = require(script.Services.MapMotionService)

Remotes.createAll()

if not workspace:FindFirstChild("Map") then
	warn("[AEL] Workspace.Map belum ada; membangun map sementara. Bangun dari command bar lalu simpan place.")
	MapBuilder.build()
end

local problems = MapBuilder.validate(workspace:WaitForChild("Map"))
if #problems > 0 then
	warn("[AEL] Map bermasalah:\n- " .. table.concat(problems, "\n- "))
end

MapMotionService.start()

local RaceService = require(script.Services.RaceService)
local RoundService = require(script.Services.RoundService)
local GateService = require(script.Services.GateService)
local LeaderboardService = require(script.Services.LeaderboardService)
local AdminService = require(script.Services.AdminService)

RaceService.init()
GateService.init()
LeaderboardService.init()
AdminService.init()
RoundService.addRaceHook(GateService)
RoundService.init()
