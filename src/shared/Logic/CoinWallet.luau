--!strict
-- Dompet koin per pemain untuk Gerbang 1 ("kumpulkan koin sampai pas").
-- Murni: tanpa API Roblox, tanpa require.

export type AddResult = "collecting" | "exact" | "overflow"

local CoinWallet = {}
CoinWallet.__index = CoinWallet

export type CoinWallet = typeof(setmetatable({} :: { _target: number, _total: number }, CoinWallet))

function CoinWallet.new(target: number): CoinWallet
	return setmetatable({ _target = target, _total = 0 }, CoinWallet)
end

-- Menambah koin. Melebihi target membuat dompet kembali ke 0.
function CoinWallet.add(self: CoinWallet, value: number): AddResult
	local nextTotal = self._total + value
	if nextTotal > self._target then
		self._total = 0
		return "overflow"
	end
	self._total = nextTotal
	return if nextTotal == self._target then "exact" else "collecting"
end

function CoinWallet.total(self: CoinWallet): number
	return self._total
end

function CoinWallet.reset(self: CoinWallet)
	self._total = 0
end

return CoinWallet
