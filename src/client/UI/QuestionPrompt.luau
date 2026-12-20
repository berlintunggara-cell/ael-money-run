--!strict
-- Layar soal Gerbang 2: "Mana yang lebih hemat?" dengan dua tombol besar A/B (bisa disentuh di HP)
-- dan hitung mundur penalti. Klien hanya mengirim pilihan; benar/salah diputuskan server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RoundStateStore = require(script.Parent.Parent.RoundStateStore)
local Types = require(ReplicatedStorage.Shared.Types)

local P = Config.PALETTE
local OPEN = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local QuestionPrompt = {}

local panel: Frame
local panelScale: UIScale
local title: TextLabel
local penaltyText: TextLabel
local buttons: { [string]: TextButton } = {}
local penaltyUntil = 0
local waitingForServer = false

local remoteSubmit = Remotes.get("SubmitAnswer")

local function corner(parent: GuiObject, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
end

local function textConstraint(parent: GuiObject, max: number)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = parent
end

local function setEnabled(enabled: boolean)
	for _, button in buttons do
		button.Active = enabled
		button.AutoButtonColor = enabled
		button.BackgroundTransparency = if enabled then 0 else 0.5
		button.TextTransparency = if enabled then 0 else 0.4
	end
end

local function hide()
	panel.Visible = false
	waitingForServer = false
end

local function show(question: Types.QuestionPayload)
	buttons.A.Text = `A\n{question.a}`
	buttons.B.Text = `B\n{question.b}`
	title.Text = "Mana yang lebih hemat?"
	penaltyText.Visible = false
	waitingForServer = false
	setEnabled(true)
	if not panel.Visible then
		panel.Visible = true
		panelScale.Scale = 0.6
		TweenService:Create(panelScale, OPEN, { Scale = 1 }):Play()
	end
end

local function choose(choice: string)
	if waitingForServer or workspace:GetServerTimeNow() < penaltyUntil then
		return
	end
	waitingForServer = true
	setEnabled(false)
	local button = buttons[choice]
	local scale = button:FindFirstChildOfClass("UIScale")
	if scale then
		scale.Scale = 0.92
		TweenService:Create(scale, PRESS, { Scale = 1 }):Play()
	end
	remoteSubmit:FireServer(choice)
end

local function makeButton(choice: string, order: number, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Choice" .. choice
	b.LayoutOrder = order
	b.Size = UDim2.fromScale(0.48, 1)
	b.BackgroundColor3 = if choice == "A" then P.Money else P.Navy
	b.TextColor3 = P.Paper
	b.Font = Enum.Font.GothamBlack
	b.TextScaled = true
	b.TextWrapped = true
	b.Text = choice
	b.Parent = parent
	corner(b, 0.12)
	textConstraint(b, 40)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.06, 0)
	pad.PaddingBottom = UDim.new(0.06, 0)
	pad.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = P.Gold
	stroke.Thickness = 3
	stroke.Parent = b
	Instance.new("UIScale").Parent = b
	b.Activated:Connect(function()
		choose(choice)
	end)
	return b
end

local function build(parentGui: ScreenGui)
	panel = Instance.new("Frame")
	panel.Name = "QuestionPrompt"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.fromScale(0.5, 0.95)
	panel.Size = UDim2.fromScale(0.7, 0.42)
	panel.BackgroundColor3 = P.Paper
	panel.Visible = false
	panel.Parent = parentGui
	corner(panel, 0.06)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(720, 360)
	size.Parent = panel
	panelScale = Instance.new("UIScale")
	panelScale.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.05, 0)
	pad.PaddingBottom = UDim.new(0.05, 0)
	pad.PaddingLeft = UDim.new(0.03, 0)
	pad.PaddingRight = UDim.new(0.03, 0)
	pad.Parent = panel

	title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.22)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = P.Navy
	title.TextScaled = true
	title.Text = "Mana yang lebih hemat?"
	title.Parent = panel
	textConstraint(title, 34)

	local row = Instance.new("Frame")
	row.Name = "Choices"
	row.Position = UDim2.fromScale(0, 0.27)
	row.Size = UDim2.fromScale(1, 0.73)
	row.BackgroundTransparency = 1
	row.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0.04, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	buttons.A = makeButton("A", 1, row)
	buttons.B = makeButton("B", 2, row)

	penaltyText = Instance.new("TextLabel")
	penaltyText.Name = "Penalty"
	penaltyText.Position = UDim2.fromScale(0, 0.27)
	penaltyText.Size = UDim2.fromScale(1, 0.73)
	penaltyText.BackgroundColor3 = P.Danger
	penaltyText.BackgroundTransparency = 0.1
	penaltyText.Font = Enum.Font.GothamBlack
	penaltyText.TextColor3 = P.Paper
	penaltyText.TextScaled = true
	penaltyText.Visible = false
	penaltyText.ZIndex = 2
	penaltyText.Parent = panel
	corner(penaltyText, 0.08)
	textConstraint(penaltyText, 40)
end

function QuestionPrompt.start(parentGui: ScreenGui)
	build(parentGui)

	Remotes.get("ShowQuestion").OnClientEvent:Connect(function(payload: Types.QuestionPayload)
		show(payload)
	end)
	Remotes.get("Penalty").OnClientEvent:Connect(function(payload: Types.PenaltyPayload)
		penaltyUntil = payload.penaltyUntil
		waitingForServer = false
		title.Text = "Kurang tepat!"
		penaltyText.Visible = true
		setEnabled(false)
	end)
	Remotes.get("GatePassed").OnClientEvent:Connect(function(gateId: unknown)
		if gateId == "Gate2" then
			hide()
		end
	end)
	RoundStateStore.subscribe(function(payload: Types.RoundStatePayload)
		if payload.phase ~= "Racing" then
			hide()
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		-- Setelah muncul kembali jauh dari gerbang, soal ditampilkan lagi saat menginjak pijakan.
		hide()
	end)

	RunService.RenderStepped:Connect(function()
		if penaltyText.Visible then
			local left = penaltyUntil - workspace:GetServerTimeNow()
			penaltyText.Text = if left > 0 then `Tertahan {math.ceil(left)} detik...\nSoal baru segera muncul` else "Soal baru..."
		end
	end)
end

return QuestionPrompt
