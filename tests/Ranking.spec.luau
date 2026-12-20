local Ranking = require("../src/shared/Logic/Ranking")

local function e(id: number, name: string, ms: number?)
	return { userId = id, username = string.lower(name) .. "_u", displayName = name, finishMs = ms }
end

return {
	["formatTime"] = function()
		assert(Ranking.formatTime(135340) == "02:15.340", Ranking.formatTime(135340))
		assert(Ranking.formatTime(0) == "00:00.000", Ranking.formatTime(0))
		assert(Ranking.formatTime(480000) == "08:00.000", Ranking.formatTime(480000))
		assert(Ranking.formatTime(5007) == "00:05.007", Ranking.formatTime(5007))
	end,
	["peringkat kompetisi standar dengan seri dan DNF di akhir"] = function()
		local r = Ranking.rank({ e(1, "Andi", 5000), e(2, "Budi", 3000), e(3, "Cici", 3000), e(4, "Dodi", nil) })
		assert(#r == 4)
		assert(r[1].finishMs == 3000 and r[1].rank == 1)
		assert(r[2].finishMs == 3000 and r[2].rank == 1)
		assert(r[3].finishMs == 5000 and r[3].rank == 3, `rank ketiga {r[3].rank}`)
		assert(r[4].finishMs == nil and r[4].rank == nil)
	end,
	["DNF diurutkan berdasarkan nama tampilan"] = function()
		local r = Ranking.rank({ e(1, "Zaki", nil), e(2, "Ayu", nil), e(3, "Maya", 1000) })
		assert(r[1].displayName == "Maya")
		assert(r[2].displayName == "Ayu")
		assert(r[3].displayName == "Zaki")
	end,
	["rank tidak mengubah input"] = function()
		local input = { e(1, "Andi", 5000), e(2, "Budi", 3000) }
		Ranking.rank(input)
		assert(input[1].displayName == "Andi")
		assert((input[1] :: any).rank == nil)
	end,
	["formatResultLine"] = function()
		local a = Ranking.formatResultLine({
			userId = 1,
			username = "budi123",
			displayName = "Budi",
			finishMs = 135340,
			rank = 1,
		})
		assert(a == "1. Budi (@budi123) — 02:15.340", a)
		local b = Ranking.formatResultLine({
			userId = 2,
			username = "sari_x",
			displayName = "Sari",
			finishMs = nil,
			rank = nil,
		})
		assert(b == "-. Sari (@sari_x) — Tidak Finis", b)
	end,
	["daftar kosong"] = function()
		assert(#Ranking.rank({}) == 0)
	end,
}
