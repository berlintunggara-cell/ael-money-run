--!strict
-- Satu-satunya pendengar remote RoundState di klien. Menyimpan payload terakhir dan
-- meneruskannya ke semua UI, termasuk UI yang mendaftar setelah payload pertama tiba.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)

type Listener = (Types.RoundStatePayload) -> ()

local RoundStateStore = {}

local current: Types.RoundStatePayload? = nil
local listeners: { Listener } = {}

function RoundStateStore.get(): Types.RoundStatePayload?
	return current
end

-- Memanggil listener untuk setiap perubahan, dan langsung sekali bila state sudah ada.
function RoundStateStore.subscribe(listener: Listener)
	table.insert(listeners, listener)
	local now = current
	if now then
		task.spawn(listener, now)
	end
end

Remotes.get("RoundState").OnClientEvent:Connect(function(payload: Types.RoundStatePayload)
	current = payload
	for _, listener in listeners do
		task.spawn(listener, payload)
	end
end)

return RoundStateStore
