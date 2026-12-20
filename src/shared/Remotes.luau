--!strict
-- Semua RemoteEvent game ada di ReplicatedStorage.Remotes. Server membuatnya, klien menunggunya.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type Name =
	"RoundState"
	| "RaceStarted"
	| "PlayerFinished"
	| "Results"
	| "WalletChanged"
	| "CoinCollected"
	| "WalletReset"
	| "ShowQuestion"
	| "SubmitAnswer"
	| "Penalty"
	| "GatePassed"
	| "Notice"
	| "AdminCommand"
	| "AdminResults"

local NAMES: { Name } = {
	"RoundState",
	"RaceStarted",
	"PlayerFinished",
	"Results",
	"WalletChanged",
	"CoinCollected",
	"WalletReset",
	"ShowQuestion",
	"SubmitAnswer",
	"Penalty",
	"GatePassed",
	"Notice",
	"AdminCommand",
	"AdminResults",
}

local FOLDER_NAME = "Remotes"

local Remotes = {}

local function serverFolder(): Instance
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if folder then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = ReplicatedStorage
	return created
end

function Remotes.get(name: Name): RemoteEvent
	assert(table.find(NAMES, name), `remote tidak dikenal: {name}`)
	if RunService:IsServer() then
		local folder = serverFolder()
		local existing = folder:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			return existing
		end
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	local remote = ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name)
	assert(remote:IsA("RemoteEvent"), `{name} bukan RemoteEvent`)
	return remote
end

-- Dipanggil server saat mulai agar semua remote sudah ada sebelum klien menunggu.
function Remotes.createAll()
	for _, name in NAMES do
		Remotes.get(name)
	end
end

return Remotes
