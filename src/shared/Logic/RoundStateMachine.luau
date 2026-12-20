--!strict
-- Mesin state ronde: Lobby → Starting → Racing → Results → Lobby.
-- Fungsi murni: step() selalu mengembalikan tabel state baru, state lama tidak diubah.

export type Phase = "Lobby" | "Starting" | "Racing" | "Results"

export type Settings = {
	minPlayers: number,
	intermission: number,
	countdown: number,
	raceMax: number,
	results: number,
}

export type State = {
	phase: Phase,
	phaseStartedAt: number,
	roundNumber: number,
	competitionMode: boolean,
	locked: boolean,
}

export type Event =
	{ kind: "Tick", now: number, waitingCount: number, racersRemaining: number }
	| { kind: "AdminStart", now: number, waitingCount: number }
	| { kind: "AdminCancel", now: number }
	| { kind: "SetCompetitionMode", on: boolean }
	| { kind: "SetLocked", on: boolean }

local RoundStateMachine = {}

function RoundStateMachine.initial(now: number): State
	return { phase = "Lobby", phaseStartedAt = now, roundNumber = 0, competitionMode = false, locked = false }
end

local function with(s: State, changes: { [string]: any }): State
	local n: State = table.clone(s)
	for k, v in changes do
		(n :: any)[k] = v
	end
	return n
end

local function enterStarting(s: State, now: number): State
	return with(s, { phase = "Starting", phaseStartedAt = now, roundNumber = s.roundNumber + 1 })
end

local function onTick(s: State, now: number, waiting: number, racers: number, cfg: Settings): State
	local elapsed = now - s.phaseStartedAt
	if s.phase == "Lobby" then
		if s.competitionMode then
			return table.clone(s)
		end
		if waiting < cfg.minPlayers then
			return with(s, { phaseStartedAt = now })
		end
		if elapsed >= cfg.intermission then
			return enterStarting(s, now)
		end
	elseif s.phase == "Starting" then
		if elapsed >= cfg.countdown then
			return with(s, { phase = "Racing", phaseStartedAt = now })
		end
	elseif s.phase == "Racing" then
		if racers <= 0 or elapsed >= cfg.raceMax then
			return with(s, { phase = "Results", phaseStartedAt = now })
		end
	elseif s.phase == "Results" then
		if elapsed >= cfg.results then
			return with(s, { phase = "Lobby", phaseStartedAt = now })
		end
	end
	return table.clone(s)
end

function RoundStateMachine.step(s: State, e: Event, cfg: Settings): State
	if e.kind == "Tick" then
		return onTick(s, e.now, e.waitingCount, e.racersRemaining, cfg)
	elseif e.kind == "AdminStart" then
		if s.phase == "Lobby" and e.waitingCount >= cfg.minPlayers then
			return enterStarting(s, e.now)
		end
	elseif e.kind == "AdminCancel" then
		if s.phase == "Starting" or s.phase == "Racing" then
			return with(s, { phase = "Lobby", phaseStartedAt = e.now })
		end
	elseif e.kind == "SetCompetitionMode" then
		return with(s, { competitionMode = e.on })
	elseif e.kind == "SetLocked" then
		return with(s, { locked = e.on })
	end
	return table.clone(s)
end

return RoundStateMachine
