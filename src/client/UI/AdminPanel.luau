--!strict
-- Panel panitia (hanya tampil bila server memberi atribut "AelAdmin"): Mode Lomba ON/OFF,
-- Mulai, Batalkan (tekan dua kali), Kunci server, dan hasil ronde terakhir yang bisa disalin.
-- Panel hanya mengirim permintaan; server memeriksa ulang hak admin di setiap perintah.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RoundStateStore = require(script.Parent.Parent.RoundStateStore)
local Types = require(ReplicatedStorage.Shared.Types)

local P = Config.PALETTE
local CANCEL_CONFIRM_SECONDS = 3

local AdminPanel = {}

local localPlayer = Players.LocalPlayer
local remoteCommand = Remotes.get("AdminCommand")

local round: Types.RoundStatePayload? = nil
local cancelArmedUntil = 0

local root: Frame
local body: Frame
local statusLabel: TextLabel
local modeButton: TextButton
local lockButton: TextButton
local startButton: TextButton
local cancelButton: TextButton
local resultsTitle: TextLabel
local resultsBox: TextBox

local function corner(parent: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.2, 0)
	c.Parent = parent
end

local function textLimit(parent: GuiObject, max: number)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = parent
end

local function button(name: string, text: string, color: Color3, order: number, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = color
	b.TextColor3 = P.Paper
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = text
	b.Parent = parent
	corner(b)
	textLimit(b, 18)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.15, 0)
	pad.PaddingBottom = UDim.new(0.15, 0)
	pad.Parent = b
	return b
end

local function send(kind: Types.AdminCommandKind, on: boolean?)
	remoteCommand:FireServer(kind, on)
end

local function render()
	local r = round
	if not r then
		return
	end
	local phaseText = ({
		Lobby = "Lobby",
		Starting = "Hitung mundur",
		Racing = "Balapan",
		Results = "Hasil",
	} :: { [string]: string })[r.phase] or r.phase
	statusLabel.Text = `Ronde {r.roundNumber} · {phaseText} · {r.waitingCount} pemain`
	modeButton.Text = if r.competitionMode then "Mode Lomba: ON" else "Mode Lomba: OFF"
	modeButton.BackgroundColor3 = if r.competitionMode then P.Money else P.Navy
	lockButton.Text = if r.locked then "Kunci server: ON" else "Kunci server: OFF"
	lockButton.BackgroundColor3 = if r.locked then P.Danger else P.Navy
	startButton.AutoButtonColor = r.phase == "Lobby"
	startButton.BackgroundTransparency = if r.phase == "Lobby" then 0 else 0.5
	local canCancel = r.phase == "Starting" or r.phase == "Racing"
	cancelButton.BackgroundTransparency = if canCancel then 0 else 0.5
	if os.clock() >= cancelArmedUntil then
		cancelButton.Text = "Batalkan ronde"
	end
end

local function build(parentGui: ScreenGui)
	root = Instance.new("Frame")
	root.Name = "AdminPanel"
	root.AnchorPoint = Vector2.new(0, 0.5)
	root.Position = UDim2.new(0, 10, 0.5, 0)
	root.Size = UDim2.fromScale(0.24, 0.7)
	root.BackgroundColor3 = P.Paper
	root.BackgroundTransparency = 0.05
	root.Visible = false
	root.Parent = parentGui
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0, 10)
	rc.Parent = root
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(240, 320)
	size.MaxSize = Vector2.new(340, 620)
	size.Parent = root
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = root

	local header = button("Header", "PANEL PANITIA  ▾", P.Navy, 0, root)
	header.Size = UDim2.new(1, 0, 0, 30)
	header.TextColor3 = P.Gold

	body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.new(0, 0, 0, 38)
	body.Size = UDim2.new(1, 0, 1, -38)
	body.BackgroundTransparency = 1
	body.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body

	statusLabel = Instance.new("TextLabel")
	statusLabel.LayoutOrder = 1
	statusLabel.Size = UDim2.new(1, 0, 0, 22)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextColor3 = P.Navy
	statusLabel.TextScaled = true
	statusLabel.Parent = body
	textLimit(statusLabel, 16)

	modeButton = button("Mode", "Mode Lomba", P.Navy, 2, body)
	startButton = button("Start", "Mulai ronde", P.Money, 3, body)
	cancelButton = button("Cancel", "Batalkan ronde", P.Danger, 4, body)
	lockButton = button("Lock", "Kunci server", P.Navy, 5, body)

	resultsTitle = Instance.new("TextLabel")
	resultsTitle.LayoutOrder = 6
	resultsTitle.Size = UDim2.new(1, 0, 0, 22)
	resultsTitle.BackgroundTransparency = 1
	resultsTitle.Font = Enum.Font.GothamBlack
	resultsTitle.TextColor3 = P.Navy
	resultsTitle.TextScaled = true
	resultsTitle.Text = "Belum ada hasil ronde"
	resultsTitle.Parent = body
	textLimit(resultsTitle, 16)

	-- TextBox agar teks hasil bisa diseleksi lalu disalin (Ctrl+C) oleh panitia.
	resultsBox = Instance.new("TextBox")
	resultsBox.LayoutOrder = 7
	resultsBox.Size = UDim2.new(1, 0, 1, -(22 + 34 * 4 + 22 + 6 * 6))
	resultsBox.BackgroundColor3 = Color3.new(1, 1, 1)
	resultsBox.TextColor3 = P.Navy
	resultsBox.Font = Enum.Font.Code
	resultsBox.TextSize = 14
	resultsBox.TextWrapped = true
	resultsBox.MultiLine = true
	resultsBox.ClearTextOnFocus = false
	resultsBox.TextEditable = false
	resultsBox.TextXAlignment = Enum.TextXAlignment.Left
	resultsBox.TextYAlignment = Enum.TextYAlignment.Top
	resultsBox.Text = ""
	resultsBox.Parent = body
	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 6)
	boxCorner.Parent = resultsBox
	local boxPad = Instance.new("UIPadding")
	boxPad.PaddingLeft = UDim.new(0, 6)
	boxPad.PaddingTop = UDim.new(0, 6)
	boxPad.Parent = resultsBox

	header.Activated:Connect(function()
		body.Visible = not body.Visible
		header.Text = if body.Visible then "PANEL PANITIA  ▾" else "PANEL PANITIA  ▸"
		root.Size = if body.Visible then UDim2.fromScale(0.24, 0.7) else UDim2.new(0.24, 0, 0, 46)
	end)
	modeButton.Activated:Connect(function()
		local r = round
		if r then
			send("SetCompetitionMode", not r.competitionMode)
		end
	end)
	lockButton.Activated:Connect(function()
		local r = round
		if r then
			send("SetLocked", not r.locked)
		end
	end)
	startButton.Activated:Connect(function()
		send("Start", nil)
	end)
	cancelButton.Activated:Connect(function()
		-- Tekan dua kali dalam 3 detik agar ronde lomba tidak batal karena salah klik.
		if os.clock() < cancelArmedUntil then
			cancelArmedUntil = 0
			send("Cancel", nil)
			render()
			return
		end
		cancelArmedUntil = os.clock() + CANCEL_CONFIRM_SECONDS
		cancelButton.Text = "Tekan lagi untuk membatalkan"
		task.delay(CANCEL_CONFIRM_SECONDS, render)
	end)
end

local function showResults(payload: Types.ResultsPayload)
	resultsTitle.Text = `Hasil Ronde {payload.roundNumber}` .. (if payload.competitionMode then " (Lomba)" else "")
	local header = `AEL Money Run — Ronde {payload.roundNumber}` .. (if payload.competitionMode then " (Lomba)" else "")
	resultsBox.Text = header .. "\n" .. (if #payload.lines > 0 then table.concat(payload.lines, "\n") else "Tidak ada peserta")
end

function AdminPanel.start(parentGui: ScreenGui)
	build(parentGui)

	local function updateVisibility()
		root.Visible = localPlayer:GetAttribute("AelAdmin") == true
	end
	localPlayer:GetAttributeChangedSignal("AelAdmin"):Connect(updateVisibility)
	updateVisibility()

	RoundStateStore.subscribe(function(payload: Types.RoundStatePayload)
		round = payload
		render()
	end)
	Remotes.get("AdminResults").OnClientEvent:Connect(function(payload: Types.ResultsPayload)
		showResults(payload)
	end)
end

return AdminPanel
