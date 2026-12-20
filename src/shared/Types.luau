--!strict
-- Bentuk payload remote yang dipakai server dan klien.

export type Phase = "Lobby" | "Starting" | "Racing" | "Results"

-- RoundState (server → semua): waktu memakai workspace:GetServerTimeNow().
export type RoundStatePayload = {
	phase: Phase,
	roundNumber: number,
	competitionMode: boolean,
	phaseEndsAt: number?,
	waitingCount: number,
	minPlayers: number,
}

-- RaceStarted (server → pembalap): GO terjadi pada goAt.
export type RaceStartedPayload = { goAt: number, raceEndsAt: number }

-- PlayerFinished (server → semua).
export type PlayerFinishedPayload = { userId: number, displayName: string, ms: number }

-- Results (server → semua).
export type ResultsPayload = { roundNumber: number, competitionMode: boolean, lines: { string } }

return {}
