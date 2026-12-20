--!strict
-- Bootstrap server AEL Money Run.

local MapBuilder = require(script.MapBuilder)
local MapMotionService = require(script.Services.MapMotionService)

if not workspace:FindFirstChild("Map") then
	warn("[AEL] Workspace.Map belum ada; membangun map sementara. Bangun dari command bar lalu simpan place.")
	MapBuilder.build()
end

local problems = MapBuilder.validate(workspace:WaitForChild("Map"))
if #problems > 0 then
	warn("[AEL] Map bermasalah:\n- " .. table.concat(problems, "\n- "))
end

MapMotionService.start()
