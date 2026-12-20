--!strict
-- Papan rekor sepanjang masa (OrderedDataStore: key = UserId, value = waktu terbaik dalam ms)
-- dan papan hasil ronde terakhir di lobby. Semua panggilan DataStore dibungkus pcall + retry;
-- bila DataStore gagal, papan menulis "Papan skor sedang tidak tersedia" dan game tetap jalan.

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ranking = require(ReplicatedStorage.Shared.Logic.Ranking)
local RoundService = require(script.Parent.RoundService)

local REFRESH_SECONDS = 60
local REFRESH_AFTER_SUBMIT = 8
local RETRIES = 3
local ROUND_BOARD_LINES = 12
local UNAVAILABLE = "PAPAN REKOR\nPapan skor sedang tidak tersedia"

local LeaderboardService = {}

local store: OrderedDataStore? = nil
local nameCache: { [number]: string } = {}
local refreshQueued = false

local function withRetry<T>(label: string, fn: () -> T): (boolean, T?)
	local delaySeconds = 1
	for attempt = 1, RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[Leaderboard] {label} gagal ({attempt}/{RETRIES}): {result}`)
		if attempt < RETRIES then
			task.wait(delaySeconds)
			delaySeconds *= 2
		end
	end
	return false, nil
end

local function boardLabel(tag: string): TextLabel?
	local map = workspace:FindFirstChild("Map")
	if not map then
		return nil
	end
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsDescendantOf(map) then
			local label = part:FindFirstChild("Text", true)
			if label and label:IsA("TextLabel") then
				return label
			end
		end
	end
	return nil
end

local function setBoard(tag: string, text: string)
	local label = boardLabel(tag)
	if label then
		label.Text = text
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Font = Enum.Font.GothamBold
	end
end

local function nameOf(userId: number): string
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local inGame = Players:GetPlayerByUserId(userId)
	if inGame then
		nameCache[userId] = inGame.Name
		return inGame.Name
	end
	local ok, name = pcall(function(): string
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local result = if ok and name then name else `#{userId}`
	nameCache[userId] = result
	return result
end

local function refresh()
	local s = store
	if not s then
		setBoard("LeaderboardBoard", UNAVAILABLE)
		return
	end
	local ok, page = withRetry("GetSortedAsync", function(): DataStorePages
		return s:GetSortedAsync(true, Config.LEADERBOARD_SIZE)
	end)
	if not ok or not page then
		setBoard("LeaderboardBoard", UNAVAILABLE)
		return
	end
	local lines = { "PAPAN REKOR (waktu tercepat)" }
	for i, entry in page:GetCurrentPage() do
		local userId = tonumber(entry.key)
		local ms = tonumber(entry.value)
		if userId and ms then
			table.insert(lines, `{i}. @{nameOf(userId)} — {Ranking.formatTime(ms)}`)
		end
	end
	if #lines == 1 then
		table.insert(lines, "Belum ada rekor. Jadilah yang pertama!")
	end
	setBoard("LeaderboardBoard", table.concat(lines, "\n"))
end

local function queueRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.delay(REFRESH_AFTER_SUBMIT, function()
		refreshQueued = false
		refresh()
	end)
end

-- Menyimpan waktu bila lebih cepat dari rekor lama pemain itu. Tidak memblokir pemanggil.
function LeaderboardService.submit(userId: number, ms: number)
	local s = store
	if not s or ms ~= ms or ms <= 0 or ms == math.huge then
		return
	end
	local value = math.floor(ms)
	-- Mengembalikan nil dari transform membatalkan penulisan (sah di Roblox, tetapi definisi
	-- tipenya tidak mengizinkan nil, jadi fungsi ini di-cast sekali ke any).
	local function keepFastest(old: unknown): number?
		if typeof(old) == "number" and old <= value then
			return nil -- rekor lama lebih cepat
		end
		return value
	end
	task.spawn(function()
		withRetry("UpdateAsync", function(): boolean
			s:UpdateAsync(tostring(userId), keepFastest :: any)
			return true
		end)
		queueRefresh()
	end)
end

local function showRound(event: RoundService.ResultsEvent)
	local header = `HASIL RONDE {event.roundNumber}` .. (if event.competitionMode then " (Lomba)" else "")
	local lines = { header }
	for i, r in event.ranked do
		if i > ROUND_BOARD_LINES then
			table.insert(lines, `... dan {#event.ranked - ROUND_BOARD_LINES} lainnya`)
			break
		end
		table.insert(lines, Ranking.formatResultLine(r))
	end
	if #event.ranked == 0 then
		table.insert(lines, "Tidak ada peserta")
	end
	setBoard("RoundBoard", table.concat(lines, "\n"))
end

function LeaderboardService.init()
	local ok, result = pcall(function(): OrderedDataStore
		return DataStoreService:GetOrderedDataStore(Config.LEADERBOARD_STORE)
	end)
	if ok then
		store = result
	else
		warn(`[Leaderboard] DataStore tidak tersedia: {result}`)
	end

	RoundService.onResults.Event:Connect(function(event: RoundService.ResultsEvent)
		showRound(event)
		for _, r in event.ranked do
			if r.finishMs ~= nil then
				LeaderboardService.submit(r.userId, r.finishMs)
			end
		end
	end)

	task.spawn(function()
		while true do
			refresh()
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return LeaderboardService
