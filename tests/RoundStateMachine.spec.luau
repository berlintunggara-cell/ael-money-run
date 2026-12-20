local RSM = require("../src/shared/Logic/RoundStateMachine")

local cfg = { minPlayers = 2, intermission = 30, countdown = 3, raceMax = 480, results = 15 }

local function tick(s, now: number, waiting: number?, racers: number?)
	return RSM.step(s, { kind = "Tick", now = now, waitingCount = waiting or 0, racersRemaining = racers or 0 }, cfg)
end

-- bawa state ke Racing pada waktu t (mode OFF)
local function toRacing()
	local s = RSM.initial(0)
	s = tick(s, 30, 5) -- Starting
	s = tick(s, 33, 0, 5) -- Racing
	assert(s.phase == "Racing", `harus Racing, dapat {s.phase}`)
	return s
end

return {
	["state awal"] = function()
		local s = RSM.initial(7)
		assert(s.phase == "Lobby" and s.phaseStartedAt == 7 and s.roundNumber == 0)
		assert(s.competitionMode == false and s.locked == false)
	end,
	["mode OFF: mulai otomatis setelah jeda bila pemain cukup"] = function()
		local s = RSM.initial(0)
		s = tick(s, 29, 2)
		assert(s.phase == "Lobby", "belum 30 detik")
		s = tick(s, 30, 2)
		assert(s.phase == "Starting" and s.phaseStartedAt == 30)
		assert(s.roundNumber == 1)
	end,
	["mode OFF: pemain kurang mengulang jeda"] = function()
		local s = RSM.initial(0)
		s = tick(s, 20, 1)
		assert(s.phase == "Lobby" and s.phaseStartedAt == 20, "jeda diulang dari 20")
		s = tick(s, 40, 2)
		assert(s.phase == "Lobby", "baru 20 detik sejak reset")
		s = tick(s, 50, 2)
		assert(s.phase == "Starting")
	end,
	["mode ON: tick tidak pernah memulai"] = function()
		local s = RSM.initial(0)
		s = RSM.step(s, { kind = "SetCompetitionMode", on = true }, cfg)
		assert(s.competitionMode == true)
		s = tick(s, 1000, 10)
		assert(s.phase == "Lobby")
	end,
	["mode ON: AdminStart memulai bila pemain cukup"] = function()
		local s = RSM.initial(0)
		s = RSM.step(s, { kind = "SetCompetitionMode", on = true }, cfg)
		s = RSM.step(s, { kind = "AdminStart", now = 5, waitingCount = 3 }, cfg)
		assert(s.phase == "Starting" and s.phaseStartedAt == 5 and s.roundNumber == 1)
	end,
	["AdminStart dengan 1 pemain diabaikan"] = function()
		local s = RSM.initial(0)
		s = RSM.step(s, { kind = "AdminStart", now = 5, waitingCount = 1 }, cfg)
		assert(s.phase == "Lobby" and s.roundNumber == 0)
	end,
	["mode OFF: AdminStart juga diperbolehkan"] = function()
		local s = RSM.initial(0)
		s = RSM.step(s, { kind = "AdminStart", now = 2, waitingCount = 2 }, cfg)
		assert(s.phase == "Starting")
	end,
	["Starting ke Racing setelah hitung mundur"] = function()
		local s = RSM.initial(0)
		s = tick(s, 30, 2)
		s = tick(s, 32, 0, 2)
		assert(s.phase == "Starting")
		s = tick(s, 33, 0, 2)
		assert(s.phase == "Racing" and s.phaseStartedAt == 33)
	end,
	["AdminStart saat Racing diabaikan"] = function()
		local s = toRacing()
		local s2 = RSM.step(s, { kind = "AdminStart", now = 40, waitingCount = 10 }, cfg)
		assert(s2.phase == "Racing" and s2.roundNumber == s.roundNumber and s2.phaseStartedAt == s.phaseStartedAt)
	end,
	["Racing selesai bila semua pembalap habis"] = function()
		local s = toRacing()
		s = tick(s, 38, 0, 0)
		assert(s.phase == "Results" and s.phaseStartedAt == 38)
	end,
	["Racing selesai saat waktu maksimum"] = function()
		local s = toRacing()
		s = tick(s, 33 + 479, 0, 3)
		assert(s.phase == "Racing")
		s = tick(s, 33 + 480, 0, 3)
		assert(s.phase == "Results")
	end,
	["Results kembali ke Lobby"] = function()
		local s = toRacing()
		s = tick(s, 40, 0, 0)
		s = tick(s, 54, 0)
		assert(s.phase == "Results")
		s = tick(s, 55, 0)
		assert(s.phase == "Lobby" and s.phaseStartedAt == 55)
	end,
	["AdminCancel saat Racing kembali ke Lobby tanpa menambah nomor ronde"] = function()
		local s = toRacing()
		s = RSM.step(s, { kind = "AdminCancel", now = 50 }, cfg)
		assert(s.phase == "Lobby" and s.phaseStartedAt == 50 and s.roundNumber == 1)
	end,
	["AdminCancel saat Starting kembali ke Lobby"] = function()
		local s = RSM.initial(0)
		s = tick(s, 30, 2)
		s = RSM.step(s, { kind = "AdminCancel", now = 31 }, cfg)
		assert(s.phase == "Lobby")
	end,
	["AdminCancel di Lobby diabaikan"] = function()
		local s = RSM.initial(0)
		local s2 = RSM.step(s, { kind = "AdminCancel", now = 3 }, cfg)
		assert(s2.phase == "Lobby" and s2.phaseStartedAt == 0)
	end,
	["dua ronde berturut-turut"] = function()
		local s = toRacing()
		s = tick(s, 40, 0, 0)
		s = tick(s, 55, 0) -- Lobby @55
		s = tick(s, 85, 2) -- Starting
		assert(s.phase == "Starting" and s.roundNumber == 2)
	end,
	["SetLocked mengubah locked"] = function()
		local s = RSM.step(RSM.initial(0), { kind = "SetLocked", on = true }, cfg)
		assert(s.locked == true)
	end,
	["step tidak mengubah state lama"] = function()
		local s = RSM.initial(0)
		local s2 = tick(s, 30, 2)
		assert(s.phase == "Lobby" and s2.phase == "Starting")
	end,
}
