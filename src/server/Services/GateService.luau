--!strict
-- Gerbang 1 (koin tepat Rp100) dan Gerbang 2 (soal "Mana yang lebih hemat?").
-- Semua keputusan di server. Koin bersifat per pemain: server mencatat koin yang sudah diambil
-- tiap pemain, klien hanya menyembunyikan koin itu di layarnya sendiri.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local CoinWallet = require(ReplicatedStorage.Shared.Logic.CoinWallet)
local QuestionBank = require(ReplicatedStorage.Shared.Logic.QuestionBank)
local RaceService = require(script.Parent.RaceService)
local RateLimit = require(script.Parent.RateLimit)

type GateState = {
	wallet: CoinWallet.CoinWallet,
	collected: { [string]: boolean },
	session: QuestionBank.Session,
	frozenHumanoid: Humanoid?,
	lastPadNotice: number,
	lastQuestionSent: number,
	-- Koin pemicu "lebih dari Rp100" diabaikan sebentar agar tidak langsung terambil lagi.
	cooldownCoin: string?,
	cooldownUntil: number,
}

local PAD_NOTICE_COOLDOWN = 2
local QUESTION_RESEND_COOLDOWN = 1
local OVERFLOW_COIN_COOLDOWN = 1.5
local ANSWER_MAX_DISTANCE = 40 -- stud dari pijakan Gerbang 2

local GateService = {}

local states: { [Player]: GateState } = {}
local gatePads: { [string]: BasePart } = {}
local gateExits: { [string]: BasePart } = {}

local remoteWalletChanged = Remotes.get("WalletChanged")
local remoteCoinCollected = Remotes.get("CoinCollected")
local remoteWalletReset = Remotes.get("WalletReset")
local remoteShowQuestion = Remotes.get("ShowQuestion")
local remoteSubmitAnswer = Remotes.get("SubmitAnswer")
local remotePenalty = Remotes.get("Penalty")
local remoteGatePassed = Remotes.get("GatePassed")
local remoteNotice = Remotes.get("Notice")

local function mapParts(tag: string): { BasePart }
	local map = workspace:FindFirstChild("Map")
	local out: { BasePart } = {}
	if not map then
		return out
	end
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsA("BasePart") and inst:IsDescendantOf(map) then
			table.insert(out, inst)
		end
	end
	return out
end

-- Pemain pemilik bagian tubuh yang menyentuh, hanya bila ia pembalap aktif yang masih hidup.
local function racerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end
	local player = Players:GetPlayerFromCharacter(model)
	if not player or not states[player] then
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	if workspace:GetServerTimeNow() < RaceService.goAt() then
		return nil
	end
	return player
end

local function notice(player: Player, text: string)
	remoteNotice:FireClient(player, text)
end

local function passGate(player: Player, gateId: Types.GateId)
	local tracker = RaceService.trackerFor(player)
	local exit = gateExits[gateId]
	if not tracker or not exit then
		return
	end
	tracker:passGate(gateId)
	RaceService.teleportTo(player, CFrame.lookAt(exit.Position, exit.Position + Vector3.xAxis))
	remoteGatePassed:FireClient(player, gateId)
end

local function freeze(player: Player, state: GateState)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid then
		return
	end
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	state.frozenHumanoid = humanoid
end

local function unfreeze(state: GateState)
	local humanoid = state.frozenHumanoid
	state.frozenHumanoid = nil
	if humanoid and humanoid.Parent then
		local defaults = game:GetService("StarterPlayer")
		humanoid.WalkSpeed = defaults.CharacterWalkSpeed
		humanoid.JumpPower = defaults.CharacterJumpPower
		humanoid.JumpHeight = defaults.CharacterJumpHeight
	end
end

local function sendQuestion(player: Player, state: GateState, question: QuestionBank.Question)
	state.lastQuestionSent = os.clock()
	local payload: Types.QuestionPayload = {
		id = question.id,
		a = QuestionBank.offerText(question.a),
		b = QuestionBank.offerText(question.b),
	}
	remoteShowQuestion:FireClient(player, payload)
end

local function onCoin(coin: BasePart, hit: BasePart)
	local player = racerFromHit(hit)
	if not player then
		return
	end
	local state = states[player]
	local tracker = RaceService.trackerFor(player)
	local coinId = coin:GetAttribute("CoinId")
	local value = coin:GetAttribute("Value")
	if not state or not tracker or typeof(coinId) ~= "string" or typeof(value) ~= "number" then
		return
	end
	if tracker:hasPassedGate("Gate1") or state.collected[coinId] then
		return
	end
	if coinId == state.cooldownCoin and os.clock() < state.cooldownUntil then
		return
	end

	local result = state.wallet:add(value)
	if result == "overflow" then
		table.clear(state.collected)
		state.cooldownCoin = coinId
		state.cooldownUntil = os.clock() + OVERFLOW_COIN_COOLDOWN
		remoteWalletReset:FireClient(player)
		remoteWalletChanged:FireClient(player, 0)
		notice(player, `Lebih dari Rp{Config.COIN_TARGET}! Dompet dikosongkan, kumpulkan lagi.`)
		return
	end
	state.collected[coinId] = true
	remoteCoinCollected:FireClient(player, coinId)
	remoteWalletChanged:FireClient(player, state.wallet:total())
	if result == "exact" then
		notice(player, `Pas Rp{Config.COIN_TARGET}! Injak pijakan emas di depan gerbang.`)
	end
end

local function onGate1Pad(player: Player, state: GateState)
	local tracker = RaceService.trackerFor(player)
	if not tracker or tracker:hasPassedGate("Gate1") or tracker:lastIndex() < 1 then
		return
	end
	if state.wallet:total() == Config.COIN_TARGET then
		passGate(player, "Gate1")
		return
	end
	local now = os.clock()
	if now - state.lastPadNotice >= PAD_NOTICE_COOLDOWN then
		state.lastPadNotice = now
		notice(player, `Kumpulkan koin sampai tepat Rp{Config.COIN_TARGET} (sekarang Rp{state.wallet:total()})`)
	end
end

local function onGate2Pad(player: Player, state: GateState)
	local tracker = RaceService.trackerFor(player)
	if not tracker or tracker:hasPassedGate("Gate2") or tracker:lastIndex() < 2 then
		return
	end
	local now = workspace:GetServerTimeNow()
	if now < state.session:penaltyUntil() then
		return
	end
	local current = state.session:current()
	if current then
		-- Soal masih aktif: kirim ulang (mis. layar soal tertutup), tapi jangan terlalu sering.
		if os.clock() - state.lastQuestionSent >= QUESTION_RESEND_COOLDOWN then
			sendQuestion(player, state, current)
		end
		return
	end
	sendQuestion(player, state, state.session:next(now))
end

local function onPad(pad: BasePart, hit: BasePart)
	local player = racerFromHit(hit)
	local state = if player then states[player] else nil
	if not player or not state then
		return
	end
	local gateId = pad:GetAttribute("GateId")
	if gateId == "Gate1" then
		onGate1Pad(player, state)
	elseif gateId == "Gate2" then
		onGate2Pad(player, state)
	end
end

local function nearGate2(player: Player): boolean
	local pad = gatePads.Gate2
	local character = player.Character
	if not pad or not character then
		return false
	end
	return (character:GetPivot().Position - pad.Position).Magnitude <= ANSWER_MAX_DISTANCE
end

-- Handler remote SubmitAnswer (juga dipanggil uji otomatis Studio). Argumen dianggap tak tepercaya.
function GateService.submitAnswer(player: Player, choice: unknown)
	if not RateLimit.allow(player, "SubmitAnswer", 4, 6) then
		return
	end
	if typeof(choice) ~= "string" then
		return
	end
	local state = states[player]
	local tracker = RaceService.trackerFor(player)
	if not state or not tracker or tracker:hasPassedGate("Gate2") or not nearGate2(player) then
		return
	end

	local now = workspace:GetServerTimeNow()
	local result = state.session:answer(choice, now)
	if result == "correct" then
		passGate(player, "Gate2")
	elseif result == "wrong" then
		local penaltyUntil = state.session:penaltyUntil()
		local payload: Types.PenaltyPayload = { penaltyUntil = penaltyUntil }
		remotePenalty:FireClient(player, payload)
		freeze(player, state)
		task.delay(Config.WRONG_ANSWER_PENALTY_SECONDS, function()
			-- Ronde bisa saja sudah berakhir atau pemain keluar selama penalti.
			if states[player] ~= state then
				return
			end
			unfreeze(state)
			local t = RaceService.trackerFor(player)
			if t and not t:hasPassedGate("Gate2") and state.session:current() == nil then
				sendQuestion(player, state, state.session:next(workspace:GetServerTimeNow()))
			end
		end)
	end
	-- "ignored": tidak melakukan apa-apa (spam saat penalti, pilihan selain A/B, tanpa soal).
end

-- Untuk uji otomatis & diagnosis di server (tidak terjangkau klien).
function GateService.walletTotal(player: Player): number?
	local state = states[player]
	return if state then state.wallet:total() else nil
end

function GateService.sessionFor(player: Player): QuestionBank.Session?
	local state = states[player]
	return if state then state.session else nil
end

-- Dipanggil RoundService saat masuk Starting.
function GateService.beginRace(players: { Player })
	GateService.endRace()
	for _, player in players do
		local rng = Random.new()
		states[player] = {
			wallet = CoinWallet.new(Config.COIN_TARGET),
			collected = {},
			session = QuestionBank.newSession(QuestionBank.QUESTIONS, Config.WRONG_ANSWER_PENALTY_SECONDS, function(): number
				return rng:NextNumber()
			end),
			frozenHumanoid = nil,
			lastPadNotice = 0,
			lastQuestionSent = 0,
			cooldownCoin = nil,
			cooldownUntil = 0,
		}
		remoteWalletReset:FireClient(player)
		remoteWalletChanged:FireClient(player, 0)
	end
end

-- Dipanggil RoundService saat ronde selesai atau dibatalkan.
function GateService.endRace()
	for _, state in states do
		unfreeze(state)
	end
	table.clear(states)
end

function GateService.init()
	for _, coin in mapParts("Coin") do
		coin.Touched:Connect(function(hit: BasePart)
			onCoin(coin, hit)
		end)
	end
	for _, pad in mapParts("GatePad") do
		local gateId = pad:GetAttribute("GateId")
		if typeof(gateId) == "string" then
			gatePads[gateId] = pad
		end
		pad.Touched:Connect(function(hit: BasePart)
			onPad(pad, hit)
		end)
	end
	for _, exit in mapParts("GateExit") do
		local gateId = exit:GetAttribute("GateId")
		if typeof(gateId) == "string" then
			gateExits[gateId] = exit
		end
	end

	remoteSubmitAnswer.OnServerEvent:Connect(GateService.submitAnswer)
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
end

return GateService
