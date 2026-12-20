--!strict
-- Pembangun map AEL Money Run. Dijalankan sekali dari command bar Studio:
--   local M = require(game.ServerScriptService.Server.MapBuilder); print(M.validate(M.build()))
-- Hasilnya (Workspace.Map) disimpan di file place dan boleh dihias panitia.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapRules = require(ReplicatedStorage.Shared.Logic.MapRules)
local Util = require(script.Util)
local Lobby = require(script.Lobby)
local ZoneKas = require(script.ZoneKas)
local ZonePiutang = require(script.ZonePiutang)
local ZonePersediaan = require(script.ZonePersediaan)
local Finish = require(script.Finish)

local MapBuilder = {}

function MapBuilder.build(): Folder
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end

	local map = Instance.new("Folder")
	map.Name = "Map"

	Lobby.build(map)
	ZoneKas.build(map)
	ZonePiutang.build(map)
	ZonePersediaan.build(map)
	Finish.build(map)

	-- "Zona Rugi": lantai lebar di bawah seluruh jalur. Menyentuhnya = kembali ke checkpoint.
	Util.part({
		name = "KillZone",
		size = Vector3.new(800, 2, 240),
		cframe = CFrame.new(520, Util.FLOOR_Y - 40, 0),
		color = Config.PALETTE.Danger,
		material = Enum.Material.Neon,
		transparency = 0.35,
		tags = { "KillZone" },
		parent = map,
	})

	map.Parent = workspace
	return map
end

local function tagged(map: Instance, tag: string): { BasePart }
	local out: { BasePart } = {}
	for _, d in map:GetDescendants() do
		if CollectionService:HasTag(d, tag) and d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end

-- Mengembalikan daftar masalah; daftar kosong berarti map valid.
function MapBuilder.validate(map: Instance): { string }
	local problems: { string } = {}
	local function problem(msg: string)
		table.insert(problems, msg)
	end

	-- Tag yang dipasang pada sesuatu selain part tidak akan dibaca service.
	for _, d in map:GetDescendants() do
		if not d:IsA("BasePart") and #CollectionService:GetTags(d) > 0 then
			problem(`{d:GetFullName()} punya tag tetapi bukan Part`)
		end
	end

	for _, tag in { "StartLine", "StartGate", "Finish", "LobbySpawn", "LeaderboardBoard" } do
		local n = #tagged(map, tag)
		if n ~= 1 then
			problem(`harus ada tepat 1 {tag}, ada {n}`)
		end
	end
	if #tagged(map, "KillZone") < 1 then
		problem("belum ada KillZone")
	end

	local function exactlyOnePerValue(tag: string, attribute: string, values: { string | number })
		local seen: { [string | number]: number } = {}
		for _, p in tagged(map, tag) do
			local v = p:GetAttribute(attribute)
			if typeof(v) == "string" or typeof(v) == "number" then
				seen[v] = (seen[v] or 0) + 1
				if not table.find(values, v) then
					problem(`{p:GetFullName()}: {attribute} = {v} tidak dikenal`)
				end
			else
				problem(`{p:GetFullName()}: atribut {attribute} hilang`)
			end
		end
		for _, v in values do
			if seen[v] ~= 1 then
				problem(`harus ada tepat 1 {tag} dengan {attribute} = {v}, ada {seen[v] or 0}`)
			end
		end
	end
	exactlyOnePerValue("Checkpoint", "Index", { 1, 2, 3 })
	exactlyOnePerValue("GatePad", "GateId", { "Gate1", "Gate2" })
	exactlyOnePerValue("GateExit", "GateId", { "Gate1", "Gate2" })
	exactlyOnePerValue("Podium", "Place", { 1, 2, 3 })

	local coins = tagged(map, "Coin")
	if #coins < 12 then
		problem(`koin Gerbang 1 minimal 12, ada {#coins}`)
	end
	local ids: { [string]: boolean } = {}
	local values: { number } = {}
	for _, coin in coins do
		local id = coin:GetAttribute("CoinId")
		local value = coin:GetAttribute("Value")
		if typeof(id) ~= "string" then
			problem(`{coin:GetFullName()}: CoinId hilang`)
		elseif ids[id] then
			problem(`CoinId {id} dipakai lebih dari sekali`)
		else
			ids[id] = true
		end
		if typeof(value) == "number" and table.find(Config.COIN_VALUES, value) then
			table.insert(values, value)
		else
			problem(`{coin:GetFullName()}: Value harus salah satu dari 10/20/50`)
		end
	end
	local combinations = MapRules.countCoinCombinations(values, Config.COIN_TARGET)
	if combinations < 3 then
		problem(`koin hanya bisa membentuk Rp{Config.COIN_TARGET} dengan {combinations} kombinasi (minimal 3)`)
	end

	for _, p in tagged(map, "MovingPlatform") do
		local axis = p:GetAttribute("Axis")
		local distance = p:GetAttribute("Distance")
		local period = p:GetAttribute("Period")
		if axis ~= "X" and axis ~= "Z" then
			problem(`{p:GetFullName()}: Axis harus "X" atau "Z"`)
		end
		if typeof(distance) ~= "number" or distance <= 0 or typeof(period) ~= "number" or period <= 0 then
			problem(`{p:GetFullName()}: Distance dan Period harus angka > 0`)
		end
	end
	for _, tag in { "Spinner", "Conveyor" } do
		for _, p in tagged(map, tag) do
			if typeof(p:GetAttribute("Speed")) ~= "number" then
				problem(`{p:GetFullName()}: atribut Speed harus angka`)
			end
		end
	end

	return problems
end

return MapBuilder
