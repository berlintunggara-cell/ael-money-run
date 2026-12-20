--!strict
-- Peringkat hasil ronde & format teks hasil.
-- Murni: tanpa API Roblox, tanpa require.

export type Entry = { userId: number, username: string, displayName: string, finishMs: number? }
export type Ranked = { userId: number, username: string, displayName: string, finishMs: number?, rank: number? }

local Ranking = {}

-- Finisher urut waktu naik dengan peringkat kompetisi standar (1, 1, 3);
-- yang tidak finis di akhir (rank = nil), urut nama tampilan.
function Ranking.rank(entries: { Entry }): { Ranked }
	local finished: { Ranked } = {}
	local dnf: { Ranked } = {}
	for _, e in entries do
		local r: Ranked = {
			userId = e.userId,
			username = e.username,
			displayName = e.displayName,
			finishMs = e.finishMs,
			rank = nil,
		}
		table.insert(if e.finishMs ~= nil then finished else dnf, r)
	end
	table.sort(finished, function(a: Ranked, b: Ranked): boolean
		return (a.finishMs :: number) < (b.finishMs :: number)
	end)
	table.sort(dnf, function(a: Ranked, b: Ranked): boolean
		return a.displayName < b.displayName
	end)
	for i, r in finished do
		local prev = finished[i - 1]
		r.rank = if prev ~= nil and prev.finishMs == r.finishMs then prev.rank else i
	end
	local out: { Ranked } = finished
	for _, r in dnf do
		table.insert(out, r)
	end
	return out
end

function Ranking.formatTime(ms: number): string
	local total = math.max(0, math.floor(ms))
	local minutes = total // 60000
	local seconds = (total // 1000) % 60
	local millis = total % 1000
	return string.format("%02d:%02d.%03d", minutes, seconds, millis)
end

function Ranking.formatResultLine(r: Ranked): string
	local place = if r.rank ~= nil then tostring(r.rank) else "-"
	local time = if r.finishMs ~= nil then Ranking.formatTime(r.finishMs) else "Tidak Finis"
	return `{place}. {r.displayName} (@{r.username}) — {time}`
end

return Ranking
