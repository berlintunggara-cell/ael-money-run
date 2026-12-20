--!strict
-- Layar hasil ronde untuk semua pemain, tampil selama Config.RESULTS_SECONDS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RoundStateStore = require(script.Parent.Parent.RoundStateStore)
local Types = require(ReplicatedStorage.Shared.Types)

local P = Config.PALETTE
local OPEN = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local ROW_COLORS = { P.Gold, P.Paper, P.Cardboard }

local ResultsScreen = {}

local panel: Frame
local panelScale: UIScale
local title: TextLabel
local list: ScrollingFrame
local shownRound = -1

local function corner(parent: GuiObject, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
end

local function build(parentGui: ScreenGui)
	panel = Instance.new("Frame")
	panel.Name = "Results"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.55)
	panel.Size = UDim2.fromScale(0.6, 0.62)
	panel.BackgroundColor3 = P.Navy
	panel.BackgroundTransparency = 0.05
	panel.Visible = false
	panel.Parent = parentGui
	corner(panel, 0.04)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(720, 560)
	size.Parent = panel
	panelScale = Instance.new("UIScale")
	panelScale.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingBottom = UDim.new(0.04, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = panel

	title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.13)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = P.Gold
	title.TextScaled = true
	title.Parent = panel
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 40
	tc.Parent = title

	list = Instance.new("ScrollingFrame")
	list.Name = "Lines"
	list.Position = UDim2.fromScale(0, 0.16)
	list.Size = UDim2.fromScale(1, 0.84)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
end

local function show(payload: Types.ResultsPayload)
	shownRound = payload.roundNumber
	title.Text = `Hasil Ronde {payload.roundNumber}` .. (if payload.competitionMode then " (Lomba)" else "")
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local lines = if #payload.lines > 0 then payload.lines else { "Tidak ada peserta" }
	for i, line in lines do
		local row = Instance.new("TextLabel")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, 30)
		row.BackgroundTransparency = 1
		row.Font = if i <= 3 then Enum.Font.GothamBlack else Enum.Font.GothamMedium
		row.TextColor3 = ROW_COLORS[i] or P.Paper
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = line
		row.Parent = list
		local tc = Instance.new("UITextSizeConstraint")
		tc.MaxTextSize = 24
		tc.Parent = row
	end
	list.CanvasPosition = Vector2.zero
	panel.Visible = true
	panelScale.Scale = 0.7
	TweenService:Create(panelScale, OPEN, { Scale = 1 }):Play()

	local round = payload.roundNumber
	task.delay(Config.RESULTS_SECONDS, function()
		if shownRound == round then
			panel.Visible = false
		end
	end)
end

function ResultsScreen.start(parentGui: ScreenGui)
	build(parentGui)
	Remotes.get("Results").OnClientEvent:Connect(function(payload: Types.ResultsPayload)
		show(payload)
	end)
	RoundStateStore.subscribe(function(payload: Types.RoundStatePayload)
		if payload.phase ~= "Results" then
			panel.Visible = false
		end
	end)
end

return ResultsScreen
