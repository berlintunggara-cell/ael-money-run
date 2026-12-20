--!strict
-- Aturan pemeriksaan map yang bisa diuji tanpa Studio.
-- Murni: tanpa API Roblox, tanpa require.

local MapRules = {}

-- Banyaknya kombinasi koin berbeda (dibedakan menurut jumlah tiap nilai, bukan koin mana)
-- yang totalnya tepat `target`, dengan memakai koin yang tersedia di `values`.
function MapRules.countCoinCombinations(values: { number }, target: number): number
	local counts: { [number]: number } = {}
	local distinct: { number } = {}
	for _, v in values do
		if counts[v] == nil then
			counts[v] = 0
			table.insert(distinct, v)
		end
		counts[v] += 1
	end
	table.sort(distinct)

	local function count(i: number, remaining: number): number
		if remaining == 0 then
			return 1
		end
		if i > #distinct then
			return 0
		end
		local value = distinct[i]
		local total = 0
		for used = 0, counts[value] do
			local rest = remaining - used * value
			if rest < 0 then
				break
			end
			total += count(i + 1, rest)
		end
		return total
	end

	if target <= 0 then
		return 0
	end
	return count(1, target)
end

return MapRules
