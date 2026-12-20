--!strict
-- Alur ronde: menjalankan RoundStateMachine tiap 0,25 detik dan mengerjakan efek tiap fase
-- (teleport, gerbang start, mulai/akhiri balapan, podium, siaran RoundState & Results).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local RoundStateMachine = require(ReplicatedStorage.Shared.Logic.RoundStateMachine)
local Ranking = require(ReplicatedStorage.Shared.Logic.Ranking)
local RaceService = require(script.Parent.RaceService)

export type ResultsEvent = {
	roundNumber: number,
	competitionMode: boolean,
	ranked: { Ranking.Ranked },
}

-- Service lain (GateService) yang ikut mulai & berhenti bersama balapan.
export type RaceHook = {
	beginRace: (players: { Player }) -> (),
	endRace: () -> (),
}

local TICK_SECONDS = 0.25

local RoundService = {}

-- Payload: ResultsEvent. Didengar AdminService & LeaderboardService.
RoundService.onResults = Instance.new("BindableEvent")

local settings: RoundStateMachine.Settings = {
	minPlayers = Config.MIN_PLAYERS_AUTOSTART,
	intermission = if RunService:IsStudio() then Config.STUDIO_INTERMISSION_SECONDS else Config.INTERMISSION_SECONDS,
	countdown = Config.COUNTDOWN_SECONDS,
	raceMax = Config.RACE_MAX_SECONDS,
	results = Config.RESULTS_SECONDS,
}

local state = RoundStateMachine.initial(workspace:GetServerTimeNow())
local lastSentKey = ""
local joinedWhileLocked: { [Player]: boolean } = {}
local hooks: { RaceHook } = {}

local remoteRoundState = Remotes.get("RoundState")
local remoteResults = Remotes.get("Results")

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

local function hasCharacter(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:FindFirstChild("HumanoidRootPart") ~= nil
end

-- Pemain yang boleh ikut ronde: punya karakter, dan tidak bergabung saat server dikunci.
local function eligiblePlayers(): { Player }
	local out: { Player } = {}
	for _, player in Players:GetPlayers() do
		if hasCharacter(player) and not joinedWhileLocked[player] then
			table.insert(out, player)
		end
	end
	return out
end

local function setStartGate(open: boolean)
	for _, gate in mapParts("StartGate") do
		gate.CanCollide = not open
		gate.Transparency = if open then 1 else 0.3
		for _, gui in gate:GetChildren() do
			if gui:IsA("SurfaceGui") then
				gui.Enabled = not open
			end
		end
	end
end

local function phaseEndsAt(s: RoundStateMachine.State): number?
	if s.phase == "Lobby" then
		if s.competitionMode or #eligiblePlayers() < settings.minPlayers then
			return nil
		end
		return s.phaseStartedAt + settings.intermission
	elseif s.phase == "Starting" then
		return s.phaseStartedAt + settings.countdown
	elseif s.phase == "Racing" then
		return s.phaseStartedAt + settings.raceMax
	else
		return s.phaseStartedAt + settings.results
	end
end

local function payload(): Types.RoundStatePayload
	return {
		phase = state.phase,
		roundNumber = state.roundNumber,
		competitionMode = state.competitionMode,
		phaseEndsAt = phaseEndsAt(state),
		waitingCount = #eligiblePlayers(),
		minPlayers = settings.minPlayers,
		locked = state.locked,
	}
end

-- Kirim RoundState hanya bila isinya berubah.
local function broadcast()
	local p = payload()
	local key = `{p.phase}|{p.roundNumber}|{p.competitionMode}|{p.phaseEndsAt or -1}|{p.waitingCount}|{p.locked}`
	if key ~= lastSentKey then
		lastSentKey = key
		remoteRoundState:FireAllClients(p)
	end
end

local function placeOnPodiums(ranked: { Ranking.Ranked })
	local podiums: { [number]: BasePart } = {}
	for _, podium in mapParts("Podium") do
		local place = podium:GetAttribute("Place")
		if typeof(place) == "number" then
			podiums[place] = podium
		end
	end
	for i = 1, 3 do
		local r = ranked[i]
		local podium = podiums[i]
		if not r or r.finishMs == nil or not podium then
			break
		end
		local player = Players:GetPlayerByUserId(r.userId)
		if player then
			local pos = podium.Position + Vector3.new(0, podium.Size.Y / 2 + 3, 0)
			RaceService.teleportTo(player, CFrame.lookAt(pos, pos - Vector3.xAxis))
		end
	end
end

local function endHooks()
	for _, hook in hooks do
		hook.endRace()
	end
end

local function enterPhase(previous: Types.Phase)
	if state.phase == "Starting" then
		local racers = eligiblePlayers()
		setStartGate(false)
		RaceService.beginRace(racers, state.phaseStartedAt + settings.countdown)
		for _, hook in hooks do
			hook.beginRace(racers)
		end
		for i, player in racers do
			RaceService.teleportTo(player, RaceService.startSlot(i, #racers))
		end
	elseif state.phase == "Racing" then
		setStartGate(true)
	elseif state.phase == "Results" then
		setStartGate(false)
		endHooks()
		local ranked = Ranking.rank(RaceService.endRace())
		local lines: { string } = {}
		for _, r in ranked do
			table.insert(lines, Ranking.formatResultLine(r))
		end
		local results: Types.ResultsPayload = {
			roundNumber = state.roundNumber,
			competitionMode = state.competitionMode,
			lines = lines,
		}
		remoteResults:FireAllClients(results)
		placeOnPodiums(ranked)
		local event: ResultsEvent = {
			roundNumber = state.roundNumber,
			competitionMode = state.competitionMode,
			ranked = ranked,
		}
		RoundService.onResults:Fire(event)
	elseif state.phase == "Lobby" then
		if previous == "Starting" or previous == "Racing" then
			-- Ronde dibatalkan admin: hasil dibuang.
			endHooks()
			RaceService.endRace()
		end
		setStartGate(false)
		for _, player in Players:GetPlayers() do
			RaceService.teleportTo(player, RaceService.lobbyCFrame())
		end
	end
end

local function apply(event: RoundStateMachine.Event)
	local previous = state
	state = RoundStateMachine.step(state, event, settings)
	if state.phase ~= previous.phase or state.roundNumber ~= previous.roundNumber then
		enterPhase(previous.phase)
	end
	broadcast()
end

function RoundService.addRaceHook(hook: RaceHook)
	table.insert(hooks, hook)
end

function RoundService.state(): RoundStateMachine.State
	return state
end

-- Perintah admin yang sudah divalidasi AdminService. Perintah di waktu yang salah diabaikan.
function RoundService.handleAdmin(kind: string, on: boolean?)
	local now = workspace:GetServerTimeNow()
	if kind == "Start" then
		apply({ kind = "AdminStart", now = now, waitingCount = #eligiblePlayers() })
	elseif kind == "Cancel" then
		apply({ kind = "AdminCancel", now = now })
	elseif kind == "SetCompetitionMode" and on ~= nil then
		apply({ kind = "SetCompetitionMode", on = on })
	elseif kind == "SetLocked" and on ~= nil then
		if not on then
			table.clear(joinedWhileLocked)
		end
		apply({ kind = "SetLocked", on = on })
	end
end

function RoundService.init()
	setStartGate(false)

	Players.PlayerAdded:Connect(function(player: Player)
		if state.locked then
			joinedWhileLocked[player] = true
		end
		remoteRoundState:FireClient(player, payload())
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		joinedWhileLocked[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			apply({
				kind = "Tick",
				now = workspace:GetServerTimeNow(),
				waitingCount = #eligiblePlayers(),
				racersRemaining = RaceService.racersRemaining(),
			})
		end
	end)
end

return RoundService
