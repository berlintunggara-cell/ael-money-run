--!strict
-- Bootstrap klien AEL Money Run: hanya menampilkan state dari server.

-- Wajib dimuat pertama: pendengar RoundState harus terpasang sebelum payload pertama tiba.
require(script.RoundStateStore)

local Hud = require(script.UI.Hud)
local QuestionPrompt = require(script.UI.QuestionPrompt)
local ResultsScreen = require(script.UI.ResultsScreen)
local AdminPanel = require(script.UI.AdminPanel)

Hud.start()
local gui = Hud.screenGui()
QuestionPrompt.start(gui)
ResultsScreen.start(gui)
AdminPanel.start(gui)
