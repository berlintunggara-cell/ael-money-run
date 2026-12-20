--!strict
-- Bootstrap klien AEL Money Run: hanya menampilkan state dari server.

local Hud = require(script.UI.Hud)
local QuestionPrompt = require(script.UI.QuestionPrompt)

Hud.start()
QuestionPrompt.start(Hud.screenGui())
