--!strict
-- Balapan satu ronde: checkpoint, finis, jatuh, muncul kembali, dan pemeriksaan gerak.
-- Semua keputusan di server; klien hanya menerima RaceStarted & PlayerFinished.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local CheckpointTracker = require(ReplicatedStorage.Shared.Logic.CheckpointTracker)
local MovementGuard = require(ReplicatedStorage.Shared.Logic.MovementGuard)
local Ranking = require(ReplicatedStorage.Shared.Logic.Ranking)

type Tracker = CheckpointTracker.Tracker

type Racer = {
	tracker: Tracker,
	lastPos: Vector3?,
	lastCheck: number,
}

local CHECKPOINT_COUNT = 3
local REQUIRED_GATE = { [2] = "Gate1", [3] = "Gate2" }
local PLAYER_GROUP = "Pemain"
local KILL_DEBOUNCE = 0.5

local RaceService = {}

local racers: { [Player]: Racer } = {}
local departedFinishers: { Ranking.Entry } = {}
local goAt = 0
local lastKill: { [Player]: number } = {}
local guardEnabled = true

local startLine: BasePart? = nil
local finishPart: BasePart? = nil
local lobbySpawn: BasePart? = nil
local checkpoints: { [number]: BasePart } = {}

local remoteRaceStarted = Remotes.get("RaceStarted")
local remotePlayerFinished = Remotes.get("PlayerFinished")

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

local function characterRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end
	local player = Players:GetPlayerFromCharacter(model)
	if not player then
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return player
end

local function standOn(part: BasePart, offset: Vector3): CFrame
	local pos = part.Position + offset
	return CFrame.lookAt(pos, pos + Vector3.xAxis)
end

-- Titik di lantai tepat setelah volume checkpoint/finis (volume setinggi 14 stud, tengah di lantai + 7).
local function afterCrossing(part: BasePart): CFrame
	local spread = math.max(0, part.Size.Z / 2 - 6)
	local z = (math.random() * 2 - 1) * math.min(spread, 8)
	return standOn(part, Vector3.new(5, -part.Size.Y / 2 + 3, z))
end

-- Posisi start ke-i dari n: semua di garis X yang sama agar adil, tersebar merata di sepanjang Z.
function RaceService.startSlot(i: number, n: number): CFrame
	local line = startLine
	if not line then
		return CFrame.new(0, 110, 0)
	end
	local width = line.Size.Z - 4
	local z = -width / 2 + (i - 0.5) * (width / math.max(n, 1))
	return standOn(line, Vector3.new(0, 3, z))
end

function RaceService.lobbyCFrame(): CFrame
	local spawn = lobbySpawn
	if not spawn then
		return CFrame.new(0, 110, 0)
	end
	local offset = Vector3.new((math.random() * 2 - 1) * 8, 3, (math.random() * 2 - 1) * 8)
	return CFrame.new(spawn.Position + offset)
end

-- Tempat muncul pembalap: checkpoint terakhir, garis start bila belum ada, area finis bila sudah finis.
local function respawnCFrame(player: Player): CFrame
	local racer = racers[player]
	if not racer then
		return RaceService.lobbyCFrame()
	end
	if racer.tracker:finishMs() ~= nil and finishPart then
		return afterCrossing(finishPart)
	end
	local index = racer.tracker:lastIndex()
	local cp = checkpoints[index]
	if index > 0 and cp then
		return afterCrossing(cp)
	end
	return RaceService.startSlot(math.random(1, 10), 10)
end

-- Teleport dari server; posisi referensi MovementGuard ikut diperbarui agar tidak dianggap curang.
function RaceService.teleportTo(player: Player, cf: CFrame)
	local character = player.Character
	if not character then
		return
	end
	character:PivotTo(cf)
	local root = characterRoot(player)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
	local racer = racers[player]
	if racer then
		racer.lastPos = cf.Position
		racer.lastCheck = os.clock()
	end
end

function RaceService.trackerFor(player: Player): Tracker?
	local racer = racers[player]
	return if racer then racer.tracker else nil
end

function RaceService.goAt(): number
	return goAt
end

function RaceService.beginRace(players: { Player }, goAtTime: number)
	racers = {}
	departedFinishers = {}
	goAt = goAtTime
	local payload: Types.RaceStartedPayload = { goAt = goAtTime, raceEndsAt = goAtTime + Config.RACE_MAX_SECONDS }
	for _, player in players do
		racers[player] = {
			tracker = CheckpointTracker.new(CHECKPOINT_COUNT, REQUIRED_GATE),
			lastPos = nil,
			lastCheck = os.clock(),
		}
		remoteRaceStarted:FireClient(player, payload)
	end
end

-- Mengakhiri balapan dan mengembalikan hasil semua pembalap (termasuk finisher yang sudah keluar).
function RaceService.endRace(): { Ranking.Entry }
	local entries: { Ranking.Entry } = table.clone(departedFinishers)
	for player, racer in racers do
		table.insert(entries, {
			userId = player.UserId,
			username = player.Name,
			displayName = player.DisplayName,
			finishMs = racer.tracker:finishMs(),
		})
	end
	racers = {}
	departedFinishers = {}
	return entries
end

function RaceService.racersRemaining(): number
	local n = 0
	for _, racer in racers do
		if racer.tracker:finishMs() == nil then
			n += 1
		end
	end
	return n
end

local function onCheckpoint(part: BasePart, hit: BasePart)
	local index = part:GetAttribute("Index")
	if typeof(index) ~= "number" then
		return
	end
	local player = playerFromHit(hit)
	local racer = if player then racers[player] else nil
	if racer then
		racer.tracker:reach(index)
	end
end

local function onFinish(hit: BasePart)
	local player = playerFromHit(hit)
	if not player then
		return
	end
	local racer = racers[player]
	if not racer or workspace:GetServerTimeNow() < goAt then
		return
	end
	local ms = math.floor((workspace:GetServerTimeNow() - goAt) * 1000)
	if racer.tracker:markFinished(ms) then
		local payload: Types.PlayerFinishedPayload = { userId = player.UserId, displayName = player.DisplayName, ms = ms }
		remotePlayerFinished:FireAllClients(payload)
	end
end

local function onKillZone(hit: BasePart)
	local player = playerFromHit(hit)
	if not player then
		return
	end
	local now = os.clock()
	if now - (lastKill[player] or 0) < KILL_DEBOUNCE then
		return
	end
	lastKill[player] = now
	RaceService.teleportTo(player, respawnCFrame(player))
end

-- Uji otomatis Studio mematikan pemeriksaan gerak sementara karena memindah pemain berkali-kali.
function RaceService.setMovementGuardEnabled(enabled: boolean)
	guardEnabled = enabled
end

local function checkMovement()
	if not guardEnabled then
		return
	end
	local now = os.clock()
	for player, racer in racers do
		if racer.tracker:finishMs() ~= nil then
			continue
		end
		local root = characterRoot(player)
		if not root then
			continue
		end
		local pos = root.Position
		local prev = racer.lastPos
		if prev then
			local dt = now - racer.lastCheck
			local a = { X = prev.X, Y = prev.Y, Z = prev.Z }
			local b = { X = pos.X, Y = pos.Y, Z = pos.Z }
			if MovementGuard.isSuspicious(a, b, dt, Config.MAX_HORIZONTAL_SPEED) then
				warn(`[Race] gerak tidak wajar: {player.Name}, dikembalikan ke checkpoint`)
				RaceService.teleportTo(player, respawnCFrame(player))
				continue
			end
		end
		racer.lastPos = pos
		racer.lastCheck = now
	end
end

local function setCollisionGroup(character: Model)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = PLAYER_GROUP
		end
	end
	character.DescendantAdded:Connect(function(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = PLAYER_GROUP
		end
	end)
end

local function onCharacterAdded(player: Player, character: Model)
	setCollisionGroup(character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			local racer = racers[player]
			if racer then
				racer.lastPos = nil
			end
		end)
	end
	if not racers[player] then
		return
	end
	character:WaitForChild("HumanoidRootPart", 5)
	task.wait() -- biarkan sistem spawn bawaan selesai memosisikan karakter
	if player.Character == character and racers[player] then
		RaceService.teleportTo(player, respawnCFrame(player))
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

function RaceService.init()
	-- Antarpemain tidak saling bertabrakan: 30 pemain bisa start di garis yang sama
	-- dan tidak saling menghalangi di platform sempit.
	PhysicsService:RegisterCollisionGroup(PLAYER_GROUP)
	PhysicsService:CollisionGroupSetCollidable(PLAYER_GROUP, PLAYER_GROUP, false)

	local lines = mapParts("StartLine")
	startLine = lines[1]
	finishPart = mapParts("Finish")[1]
	lobbySpawn = mapParts("LobbySpawn")[1]

	for _, cp in mapParts("Checkpoint") do
		local index = cp:GetAttribute("Index")
		if typeof(index) == "number" then
			checkpoints[index] = cp
			cp.Touched:Connect(function(hit: BasePart)
				onCheckpoint(cp, hit)
			end)
		end
	end
	if finishPart then
		finishPart.Touched:Connect(onFinish)
	end
	for _, kz in mapParts("KillZone") do
		kz.Touched:Connect(onKillZone)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local racer = racers[player]
		local finishMs = if racer then racer.tracker:finishMs() else nil
		if finishMs ~= nil then
			-- Waktu yang sudah tercatat tetap masuk hasil walau pemainnya keluar.
			table.insert(departedFinishers, {
				userId = player.UserId,
				username = player.Name,
				displayName = player.DisplayName,
				finishMs = finishMs,
			})
		end
		racers[player] = nil
		lastKill[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.MOVEMENT_CHECK_INTERVAL)
			checkMovement()
		end
	end)
end

return RaceService
