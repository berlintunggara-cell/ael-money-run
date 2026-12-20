--!strict
-- HUD: status ronde, hitung mundur 3-2-1, stopwatch, sisa waktu, dan pesan singkat.
-- Hanya menampilkan; semua waktu dihitung dari payload server (GetServerTimeNow).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RoundStateStore = require(script.Parent.Parent.RoundStateStore)
local Types = require(ReplicatedStorage.Shared.Types)
local Ranking = require(ReplicatedStorage.Shared.Logic.Ranking)

local P = Config.PALETTE
local POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local Hud = {}

local localPlayer = Players.LocalPlayer

local round: Types.RoundStatePayload? = nil
local race: Types.RaceStartedPayload? = nil
local myFinishMs: number? = nil
local walletTotal = 0
local passedGate1 = false

local function corner(parent: GuiObject, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
end

local function label(name: string, parent: Instance, size: UDim2, maxText: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextColor3 = P.Paper
	l.TextScaled = true
	l.Text = ""
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxText
	constraint.Parent = l
	l.Parent = parent
	return l
end

local function mmss(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d", s // 60, s % 60)
end

local gui: ScreenGui
local statusText: TextLabel
local roundText: TextLabel
local stopwatch: TextLabel
local countdown: TextLabel
local countdownScale: UIScale
local toast: TextLabel
local toastTween: Tween? = nil
local wallet: TextLabel
local walletScale: UIScale
local lastCountdownText = ""

-- Pesan singkat di bawah layar; pesan baru menggantikan yang lama.
function Hud.toast(text: string, seconds: number?)
	if toastTween then
		toastTween:Cancel()
	end
	toast.Text = text
	toast.TextTransparency = 0
	toast.BackgroundTransparency = 0.25
	toast.Visible = true
	local fade = TweenService:Create(toast, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, seconds or 3), {
		TextTransparency = 1,
		BackgroundTransparency = 1,
	})
	toastTween = fade
	fade:Play()
end

function Hud.screenGui(): ScreenGui
	return gui
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- Bilah status di tengah atas.
	local top = Instance.new("Frame")
	top.Name = "Top"
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 6)
	top.Size = UDim2.fromScale(0.42, 0.11)
	top.BackgroundTransparency = 1
	top.Parent = gui
	local topSize = Instance.new("UISizeConstraint")
	topSize.MinSize = Vector2.new(260, 60)
	topSize.MaxSize = Vector2.new(560, 110)
	topSize.Parent = top
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0.04, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = top

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.LayoutOrder = 1
	pill.Size = UDim2.fromScale(1, 0.5)
	pill.BackgroundColor3 = P.Navy
	pill.BackgroundTransparency = 0.15
	pill.Parent = top
	corner(pill, 0.5)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = pill

	roundText = label("Round", pill, UDim2.fromScale(0.3, 1), 22)
	roundText.TextColor3 = P.Gold
	roundText.TextXAlignment = Enum.TextXAlignment.Left
	statusText = label("Status", pill, UDim2.fromScale(0.7, 1), 22)
	statusText.Position = UDim2.fromScale(0.3, 0)
	statusText.TextXAlignment = Enum.TextXAlignment.Right
	statusText.Font = Enum.Font.GothamBold

	stopwatch = label("Stopwatch", top, UDim2.fromScale(0.6, 0.46), 40)
	stopwatch.LayoutOrder = 2
	stopwatch.TextColor3 = P.Gold
	stopwatch.TextStrokeTransparency = 0.3
	stopwatch.Visible = false

	wallet = label("Wallet", top, UDim2.fromScale(0.6, 0.34), 28)
	wallet.LayoutOrder = 3
	wallet.BackgroundColor3 = P.Money
	wallet.BackgroundTransparency = 0.1
	wallet.Font = Enum.Font.GothamBold
	wallet.Visible = false
	corner(wallet, 0.5)
	walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet

	-- Angka hitung mundur besar di tengah layar.
	countdown = label("Countdown", gui, UDim2.fromScale(0.4, 0.25), 120)
	countdown.AnchorPoint = Vector2.new(0.5, 0.5)
	countdown.Position = UDim2.fromScale(0.5, 0.4)
	countdown.TextColor3 = P.Gold
	countdown.TextStrokeTransparency = 0
	countdown.Visible = false
	countdownScale = Instance.new("UIScale")
	countdownScale.Parent = countdown

	toast = label("Toast", gui, UDim2.fromScale(0.6, 0.07), 28)
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Position = UDim2.fromScale(0.5, 0.8)
	toast.BackgroundColor3 = P.Navy
	toast.Font = Enum.Font.GothamBold
	toast.Visible = false
	corner(toast, 0.3)
	local toastPad = Instance.new("UIPadding")
	toastPad.PaddingLeft = UDim.new(0.03, 0)
	toastPad.PaddingRight = UDim.new(0.03, 0)
	toastPad.Parent = toast
end

local function statusFor(r: Types.RoundStatePayload, now: number): string
	if r.phase == "Lobby" then
		if r.competitionMode then
			return "Mode Lomba: menunggu panitia"
		elseif r.phaseEndsAt then
			return `Ronde mulai dalam {math.max(0, math.ceil(r.phaseEndsAt - now))} dtk`
		else
			return `Menunggu pemain ({r.waitingCount}/{r.minPlayers})`
		end
	elseif r.phase == "Starting" then
		return "Bersiap di garis start!"
	elseif r.phase == "Racing" then
		if race then
			return `Sisa waktu {mmss((r.phaseEndsAt or now) - now)}`
		end
		return "Balapan berlangsung, tunggu ronde berikutnya"
	else
		return `Hasil Ronde {r.roundNumber}`
	end
end

local function render()
	local r = round
	if not r then
		statusText.Text = "Memuat..."
		return
	end
	local now = workspace:GetServerTimeNow()
	roundText.Text = if r.roundNumber > 0 then `Ronde {r.roundNumber}` .. (if r.competitionMode then " · Lomba" else "") else (if r.competitionMode then "Lomba" else "Latihan")
	statusText.Text = statusFor(r, now)

	local rc = race
	if rc and (r.phase == "Starting" or r.phase == "Racing" or myFinishMs ~= nil) then
		stopwatch.Visible = true
		local ms = myFinishMs or math.max(0, (now - rc.goAt) * 1000)
		stopwatch.Text = Ranking.formatTime(ms)
	else
		stopwatch.Visible = false
	end

	wallet.Visible = rc ~= nil and not passedGate1 and myFinishMs == nil and (r.phase == "Starting" or r.phase == "Racing")
	wallet.Text = `Dompet: Rp{walletTotal} / Rp{Config.COIN_TARGET}`

	local text = ""
	if rc and myFinishMs == nil then
		local remaining = rc.goAt - now
		if remaining > 0 then
			text = tostring(math.ceil(remaining))
		elseif remaining > -1 then
			text = "MULAI!"
		end
	end
	countdown.Visible = text ~= ""
	if text ~= lastCountdownText then
		lastCountdownText = text
		countdown.Text = text
		if text ~= "" then
			countdownScale.Scale = 1.6
			TweenService:Create(countdownScale, POP, { Scale = 1 }):Play()
		end
	end
end

-- Koin bersifat per pemain: koin yang sudah kita ambil disembunyikan di layar kita saja.
local function setCoinVisible(coin: Instance, visible: boolean)
	if not coin:IsA("BasePart") then
		return
	end
	-- Perubahan dari klien tidak direplikasi, jadi pemain lain tetap melihat koin ini.
	coin.Transparency = if visible then 0 else 1
	local billboard = coin:FindFirstChildOfClass("BillboardGui")
	if billboard then
		billboard.Enabled = visible
	end
end

local function showAllCoins()
	for _, coin in CollectionService:GetTagged("Coin") do
		setCoinVisible(coin, true)
	end
end

local function hideCoin(coinId: string)
	for _, coin in CollectionService:GetTagged("Coin") do
		if coin:GetAttribute("CoinId") == coinId then
			setCoinVisible(coin, false)
		end
	end
end

local function resetRaceView()
	walletTotal = 0
	passedGate1 = false
	showAllCoins()
end

function Hud.start()
	build()

	RoundStateStore.subscribe(function(payload: Types.RoundStatePayload)
		round = payload
		if payload.phase == "Lobby" then
			race = nil
			myFinishMs = nil
			resetRaceView()
		end
	end)
	Remotes.get("RaceStarted").OnClientEvent:Connect(function(payload: Types.RaceStartedPayload)
		race = payload
		myFinishMs = nil
		resetRaceView()
	end)
	Remotes.get("PlayerFinished").OnClientEvent:Connect(function(payload: Types.PlayerFinishedPayload)
		if payload.userId == localPlayer.UserId then
			myFinishMs = payload.ms
			Hud.toast(`Kamu finis! {Ranking.formatTime(payload.ms)}`, 4)
		else
			Hud.toast(`{payload.displayName} finis — {Ranking.formatTime(payload.ms)}`, 2.5)
		end
	end)
	Remotes.get("WalletChanged").OnClientEvent:Connect(function(total: unknown)
		if typeof(total) == "number" then
			if total > walletTotal then
				walletScale.Scale = 1.15
				TweenService:Create(walletScale, POP, { Scale = 1 }):Play()
			end
			walletTotal = total
		end
	end)
	Remotes.get("CoinCollected").OnClientEvent:Connect(function(coinId: unknown)
		if typeof(coinId) == "string" then
			hideCoin(coinId)
		end
	end)
	Remotes.get("WalletReset").OnClientEvent:Connect(function()
		walletTotal = 0
		showAllCoins()
	end)
	Remotes.get("GatePassed").OnClientEvent:Connect(function(gateId: unknown)
		if gateId == "Gate1" then
			passedGate1 = true
			Hud.toast("Gerbang 1 terbuka! Lanjut ke Zona Piutang.", 3)
		elseif gateId == "Gate2" then
			Hud.toast("Benar! Gerbang 2 terbuka. Ayo ke finis!", 3)
		end
	end)
	Remotes.get("Notice").OnClientEvent:Connect(function(text: unknown)
		if typeof(text) == "string" then
			Hud.toast(text, 3)
		end
	end)

	RunService.RenderStepped:Connect(render)
end

return Hud
