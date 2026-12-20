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
	locked: boolean,
}

-- RaceStarted (server → pembalap): GO terjadi pada goAt.
export type RaceStartedPayload = { goAt: number, raceEndsAt: number }

-- PlayerFinished (server → semua).
export type PlayerFinishedPayload = { userId: number, displayName: string, ms: number }

-- Results (server → semua) dan AdminResults (server → admin saja).
export type ResultsPayload = { roundNumber: number, competitionMode: boolean, lines: { string } }

export type AdminCommandKind = "Start" | "Cancel" | "SetCompetitionMode" | "SetLocked"

-- ShowQuestion (server → satu pemain). Kunci jawaban tidak pernah dikirim.
export type QuestionPayload = { id: number, a: string, b: string }

-- Penalty (server → satu pemain): tertahan sampai penaltyUntil (waktu server).
export type PenaltyPayload = { penaltyUntil: number }

export type GateId = "Gate1" | "Gate2"

return {}
