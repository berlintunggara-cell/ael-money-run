--!strict
-- Uji otomatis khusus Studio untuk daftar periksa playtest Task 8–10.
-- Cara pakai: Test → Local Server (2–3 pemain), lalu di command bar jendela SERVER:
--   require(game.ServerScriptService.Server.Dev.AutoTest).run()
-- Hasil LULUS/GAGAL dicetak ke Output. Tidak bisa berjalan di server publik.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local QuestionBank = require(ReplicatedStorage.Shared.Logic.QuestionBank)
local Services = script.Parent.Parent.Services
local RaceService = require(Services.RaceService)
local RoundService = require(Services.RoundService)
local GateService = require(Services.GateService)
local AdminService = require(Services.AdminService)

local AutoTest = {}

local passed, failed = 0, 0
local failures: { string } = {}

local function log(msg: string)
	print(`[AutoTest] {msg}`)
end

local function check(name: string, ok: boolean, detail: string?)
	if ok then
		passed += 1
		log(`LULUS  {name}`)
	else
		failed += 1
		local line = `GAGAL  {name}` .. (if detail then ` ({detail})` else "")
		table.insert(failures, line)
		warn(`[AutoTest] {line}`)
	end
end

-- Menunggu sampai cond() benar atau batas waktu habis.
local function waitFor(cond: () -> boolean, timeout: number): boolean
	local deadline = os.clock() + timeout
	while os.clock() < deadline do
		if cond() then
			return true
		end
		task.wait(0.1)
	end
	return cond()
end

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

local function partWith(tag: string, attribute: string, value: any): BasePart
	for _, p in mapParts(tag) do
		if p:GetAttribute(attribute) == value then
			return p
		end
	end
	error(`part {tag} dengan {attribute}={value} tidak ditemukan`)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function distanceTo(player: Player, pos: Vector3): number
	local root = rootOf(player)
	return if root then (root.Position - pos).Magnitude else math.huge
end

-- Memindahkan pemain ke dalam part agar Touched asli terpicu, lalu menunggu efeknya.
local function touch(player: Player, part: BasePart, effect: (() -> boolean)?, timeout: number?): boolean
	local height = if part.Size.Y < 2 then 3 else 0
	RaceService.teleportTo(player, CFrame.new(part.Position + Vector3.new(0, height, 0)))
	if effect then
		return waitFor(effect, timeout or 2)
	end
	task.wait(timeout or 0.6)
	return true
end

local function phase(): string
	return RoundService.state().phase
end

local function admin(player: Player, kind: string, on: unknown)
	AdminService.handleCommand(player, kind, on)
	task.wait(0.3) -- beri jarak agar tidak terkena rate limit
end

local function cancelIfRunning(adminPlayer: Player)
	if phase() == "Starting" or phase() == "Racing" then
		AdminService.handleCommand(adminPlayer, "Cancel", nil)
		waitFor(function()
			return phase() == "Lobby"
		end, 3)
	end
	if phase() == "Results" then
		waitFor(function()
			return phase() == "Lobby"
		end, Config.RESULTS_SECONDS + 3)
	end
end

local function startRound(adminPlayer: Player): boolean
	admin(adminPlayer, "Start", nil)
	return waitFor(function()
		return phase() == "Racing" and workspace:GetServerTimeNow() >= RaceService.goAt()
	end, Config.COUNTDOWN_SECONDS + 3)
end

local function coinsWithValue(value: number): { BasePart }
	local out: { BasePart } = {}
	for _, coin in mapParts("Coin") do
		if coin:GetAttribute("Value") == value then
			table.insert(out, coin)
		end
	end
	return out
end

local function testAdmin(p1: Player, p2: Player)
	log("— Admin & Mode Lomba —")
	check("Player1 (UserId -1) adalah admin", AdminService.isAdmin(p1))
	check("Player2 bukan admin", not AdminService.isAdmin(p2))
	check("Panel hanya untuk admin (atribut AelAdmin)", p1:GetAttribute("AelAdmin") == true and p2:GetAttribute("AelAdmin") ~= true)

	-- Mode Lomba sudah dinyalakan run() agar ronde otomatis tidak mengganggu uji.
	check("Mode Lomba ON", RoundService.state().competitionMode == true)
	admin(p2, "SetCompetitionMode", false)
	check("Perintah dari non-admin diabaikan", RoundService.state().competitionMode == true)
	admin(p1, "Hack", false)
	admin(p1, "SetCompetitionMode", "ya")
	check("Perintah tidak sah dari admin diabaikan", RoundService.state().competitionMode == true)
	task.wait(Config.STUDIO_INTERMISSION_SECONDS + 2)
	check("Mode Lomba ON: ronde tidak mulai sendiri", phase() == "Lobby", phase())

	admin(p1, "SetLocked", true)
	check("Kunci server ON", RoundService.state().locked == true)
	admin(p1, "SetLocked", false)
	check("Kunci server OFF", RoundService.state().locked == false)
end

local function testRaceRound(p1: Player, p2: Player)
	log("— Ronde 1: alur balapan, gerbang, batalkan —")
	local roundBefore = RoundService.state().roundNumber
	local started = startRound(p1)
	check("Admin menekan Mulai → hitung mundur → balapan", started, phase())
	if not started then
		return
	end
	check("Nomor ronde bertambah", RoundService.state().roundNumber == roundBefore + 1)
	local startLine = mapParts("StartLine")[1]
	check("Pemain dipindah ke garis start", distanceTo(p2, startLine.Position) < 40)
	check("Gerbang start terbuka saat balapan", mapParts("StartGate")[1].CanCollide == false)

	admin(p1, "Start", nil)
	check("Mulai saat balapan berjalan diabaikan", RoundService.state().roundNumber == roundBefore + 1 and phase() == "Racing")

	RaceService.setMovementGuardEnabled(false)
	local tracker = RaceService.trackerFor(p1)
	check("Player1 tercatat sebagai pembalap", tracker ~= nil)
	if not tracker then
		return
	end
	local cp1 = partWith("Checkpoint", "Index", 1)
	local cp2 = partWith("Checkpoint", "Index", 2)
	local cp3 = partWith("Checkpoint", "Index", 3)
	local finish = mapParts("Finish")[1]

	check("Checkpoint 1 tercatat", touch(p1, cp1, function()
		return tracker:lastIndex() == 1
	end))
	touch(p1, finish)
	check("Finis tanpa semua checkpoint tidak sah", tracker:finishMs() == nil)
	touch(p1, cp2)
	check("Checkpoint 2 tidak sah sebelum Gerbang 1", tracker:lastIndex() == 1)

	-- Gerbang 1
	local pad1 = partWith("GatePad", "GateId", "Gate1")
	local pad2 = partWith("GatePad", "GateId", "Gate2")
	touch(p1, pad1)
	check("Gerbang 1 tertutup bila dompet belum Rp100", not tracker:hasPassedGate("Gate1"))
	local fifties = coinsWithValue(50)
	local twenties = coinsWithValue(20)
	check("Koin Rp50 diambil", touch(p1, fifties[1], function()
		return GateService.walletTotal(p1) == 50
	end))
	check("Koin yang sama diambil Player2 (koin per pemain)", touch(p2, fifties[1], function()
		return GateService.walletTotal(p2) == 50
	end))
	touch(p1, fifties[2], function()
		return GateService.walletTotal(p1) == 100
	end)
	check("Lebih dari Rp100 mengosongkan dompet", touch(p1, twenties[1], function()
		return GateService.walletTotal(p1) == 0
	end), `dompet Rp{GateService.walletTotal(p1)}`)
	touch(p1, fifties[1], function()
		return GateService.walletTotal(p1) == 50
	end)
	touch(p1, fifties[2], function()
		return GateService.walletTotal(p1) == 100
	end)
	check("Dompet tepat Rp100", GateService.walletTotal(p1) == 100, `dompet Rp{GateService.walletTotal(p1)}`)
	check("Gerbang 1 terbuka dengan tepat Rp100", touch(p1, pad1, function()
		return tracker:hasPassedGate("Gate1")
	end))
	local exit1 = partWith("GateExit", "GateId", "Gate1")
	check("Dipindah ke balik Gerbang 1", distanceTo(p1, exit1.Position) < 15)
	check("Checkpoint 2 tercatat", touch(p1, cp2, function()
		return tracker:lastIndex() == 2
	end))

	-- Gerbang 2
	local session = GateService.sessionFor(p1)
	check("Soal muncul di pijakan Gerbang 2", session ~= nil and touch(p1, pad2, function()
		return (session :: QuestionBank.Session):current() ~= nil
	end))
	if not session then
		return
	end
	local q = session:current()
	if q then
		local wrong = if QuestionBank.correctChoice(q) == "A" then "B" else "A"
		GateService.submitAnswer(p1, wrong)
		check("Jawaban salah memberi penalti", session:penaltyUntil() > workspace:GetServerTimeNow())
		local character = p1.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		check("Pemain dibekukan saat penalti", humanoid ~= nil and humanoid.WalkSpeed == 0)
		for _ = 1, 10 do
			GateService.submitAnswer(p1, "A")
			GateService.submitAnswer(p1, "B")
		end
		GateService.submitAnswer(p1, "C")
		GateService.submitAnswer(p1, 123)
		check("Spam jawaban saat penalti diabaikan", not tracker:hasPassedGate("Gate2"))
		local newQuestion = waitFor(function()
			return session:current() ~= nil
		end, Config.WRONG_ANSWER_PENALTY_SECONDS + 2)
		check("Soal baru muncul setelah penalti", newQuestion)
		check("Pemain bisa bergerak lagi", humanoid ~= nil and humanoid.WalkSpeed > 0)
	end
	local q2 = session:current()
	if q2 then
		GateService.submitAnswer(p1, QuestionBank.correctChoice(q2))
	end
	check("Jawaban benar membuka Gerbang 2", tracker:hasPassedGate("Gate2"))
	check("Checkpoint 3 tercatat", touch(p1, cp3, function()
		return tracker:lastIndex() == 3
	end))
	check("Finis sah setelah semua checkpoint & gerbang", touch(p1, finish, function()
		return tracker:finishMs() ~= nil
	end))
	local firstMs = tracker:finishMs()
	touch(p1, finish)
	check("Sentuhan ganda di finis tidak mengubah waktu", tracker:finishMs() == firstMs)

	-- Jatuh & reset (Player2 belum melewati checkpoint mana pun → kembali ke garis start)
	local killZone = mapParts("KillZone")[1]
	touch(p2, killZone, nil, 1.5)
	check("Jatuh ke Zona Rugi → kembali ke checkpoint terakhir", distanceTo(p2, startLine.Position) < 40)
	-- Sama seperti Esc → Reset: karakter mati lalu muncul kembali setelah RespawnTime.
	local oldCharacter = p2.Character
	local humanoid2 = if oldCharacter then oldCharacter:FindFirstChildOfClass("Humanoid") else nil
	if humanoid2 then
		humanoid2.Health = 0
	end
	waitFor(function()
		return p2.Character ~= oldCharacter and rootOf(p2) ~= nil
	end, Players.RespawnTime + 5)
	task.wait(1)
	check("Reset karakter → muncul di checkpoint terakhir, bukan lobby", distanceTo(p2, startLine.Position) < 40)

	-- Batalkan
	admin(p1, "Cancel", nil)
	check("Batalkan mengembalikan ke lobby", waitFor(function()
		return phase() == "Lobby"
	end, 3), phase())
	local lobby = mapParts("LobbySpawn")[1]
	check("Semua pemain kembali ke lobby", waitFor(function()
		for _, p in Players:GetPlayers() do
			if distanceTo(p, lobby.Position) > 40 then
				return false
			end
		end
		return true
	end, 3))
	RaceService.setMovementGuardEnabled(true)
end

local function testResultsRound(p1: Player)
	log("— Ronde 2: semua finis → hasil, podium, papan —")
	local started = startRound(p1)
	check("Ronde 2 dimulai", started, phase())
	if not started then
		return
	end
	RaceService.setMovementGuardEnabled(false)
	local finish = mapParts("Finish")[1]
	local order = Players:GetPlayers()
	table.sort(order, function(a: Player, b: Player): boolean
		return a.UserId > b.UserId -- Player1 (-1) finis pertama
	end)
	for _, p in order do
		local t = RaceService.trackerFor(p)
		if t then
			-- Jalur pintas khusus uji: tandai checkpoint & gerbang, lalu sentuh finis sungguhan.
			t:reach(1)
			t:passGate("Gate1")
			t:reach(2)
			t:passGate("Gate2")
			t:reach(3)
			touch(p, finish, function()
				return t:finishMs() ~= nil
			end)
			task.wait(0.2)
		end
	end
	check("Semua finis → hasil langsung tampil", waitFor(function()
		return phase() == "Results"
	end, 3), phase())
	local results = AdminService.lastResults()
	check("Hasil untuk admin bernomor Ronde 2", results ~= nil and results.roundNumber == RoundService.state().roundNumber)
	check("Hasil memuat semua pemain", results ~= nil and #results.lines == #order)
	if results then
		for _, line in results.lines do
			log(`   {line}`)
		end
	end
	local podium1 = partWith("Podium", "Place", 1)
	check("Juara 1 berdiri di podium 1", waitFor(function()
		return distanceTo(order[1], podium1.Position) < 8
	end, 2))
	RaceService.setMovementGuardEnabled(true)
end

function AutoTest.run()
	assert(RunService:IsStudio(), "AutoTest hanya untuk Studio")
	passed, failed = 0, 0
	table.clear(failures)

	local players = Players:GetPlayers()
	table.sort(players, function(a: Player, b: Player): boolean
		return a.UserId > b.UserId
	end)
	if #players < 2 or players[1].UserId ~= -1 then
		warn("[AutoTest] Butuh Test → Local Server dengan minimal 2 pemain (Player1 = admin).")
		return
	end
	local p1, p2 = players[1], players[2]
	log(`Mulai dengan {#players} pemain`)

	admin(p1, "SetCompetitionMode", true)
	cancelIfRunning(p1)
	local ok, err = pcall(function()
		testAdmin(p1, p2)
		testRaceRound(p1, p2)
		testResultsRound(p1)
	end)
	if not ok then
		check("AutoTest selesai tanpa error", false, tostring(err))
	end
	RaceService.setMovementGuardEnabled(true)
	AdminService.handleCommand(p1, "SetCompetitionMode", false)

	log(`SELESAI: {passed} lulus, {failed} gagal`)
	for _, line in failures do
		warn(`[AutoTest] {line}`)
	end
	log("Belum diuji otomatis: Mulai dengan 1 pemain (diuji di tes Lune), papan rekor (butuh API Services).")
end

return AutoTest
