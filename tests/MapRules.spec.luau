local MapRules = require("../src/shared/Logic/MapRules")

local function rep(value: number, n: number, into: { number })
	for _ = 1, n do
		table.insert(into, value)
	end
end

return {
	["koin standar map memberi 8 kombinasi Rp100"] = function()
		local coins = {}
		rep(50, 3, coins)
		rep(20, 5, coins)
		rep(10, 6, coins)
		local n = MapRules.countCoinCombinations(coins, 100)
		assert(n == 8, `harus 8, dapat {n}`)
	end,
	["tidak ada kombinasi"] = function()
		assert(MapRules.countCoinCombinations({ 50, 20 }, 100) == 0, "50+20 tidak bisa 100")
		assert(MapRules.countCoinCombinations({}, 100) == 0, "kosong")
	end,
	["koin kembar dihitung sebagai satu kombinasi"] = function()
		assert(MapRules.countCoinCombinations({ 50, 50, 50 }, 100) == 1, "50+50 sekali saja")
		local tens = {}
		rep(10, 10, tens)
		assert(MapRules.countCoinCombinations(tens, 100) == 1, "sepuluh koin 10")
	end,
}
