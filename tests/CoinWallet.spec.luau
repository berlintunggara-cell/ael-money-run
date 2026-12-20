local CoinWallet = require("../src/shared/Logic/CoinWallet")

return {
	["mencapai tepat target"] = function()
		local w = CoinWallet.new(100)
		assert(w:add(50) == "collecting", "50")
		assert(w:add(20) == "collecting", "70")
		assert(w:add(20) == "collecting", "90")
		assert(w:add(10) == "exact", "100")
		assert(w:total() == 100, "total 100")
	end,
	["melebihi target mengosongkan dompet"] = function()
		local w = CoinWallet.new(100)
		w:add(50)
		w:add(20)
		w:add(20)
		assert(w:add(20) == "overflow", "110 harus overflow")
		assert(w:total() == 0, "dompet kosong setelah overflow")
	end,
	["reset"] = function()
		local w = CoinWallet.new(100)
		w:add(50)
		w:reset()
		assert(w:total() == 0, "reset ke 0")
	end,
}
