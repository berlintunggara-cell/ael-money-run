--!strict
-- Panel panitia: Mode Lomba, Mulai, Batalkan, Kunci server, dan hasil ronde untuk admin.
-- Hak admin diputuskan server dari Config.ADMIN_USER_IDS (+ pemilik game).
-- Klien hanya diberi atribut "AelAdmin" agar tahu kapan panel ditampilkan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Ranking = require(ReplicatedStorage.Shared.Logic.Ranking)
local RoundService = require(script.Parent.RoundService)
local RateLimit = require(script.Parent.RateLimit)

local ADMIN_ATTRIBUTE = "AelAdmin"
local KINDS: { Types.AdminCommandKind } = { "Start", "Cancel", "SetCompetitionMode", "SetLocked" }

local AdminService = {}

local lastResults: Types.ResultsPayload? = nil
local remoteAdminResults = Remotes.get("AdminResults")

function AdminService.isAdmin(player: Player): boolean
	if table.find(Config.ADMIN_USER_IDS, player.UserId) then
		return true
	end
	-- Pemilik game (bila dimiliki akun pribadi) selalu admin.
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId ~= 0 and player.UserId == game.CreatorId then
		return true
	end
	-- Uji di Studio (Test → Local Server): Player1 memakai UserId -1.
	if RunService:IsStudio() and table.find(Config.STUDIO_ADMIN_USER_IDS, player.UserId) then
		return true
	end
	return false
end

-- Handler remote AdminCommand (juga dipanggil uji otomatis Studio). Argumen dianggap tak tepercaya.
function AdminService.handleCommand(player: Player, kind: unknown, on: unknown)
	if not RateLimit.allow(player, "AdminCommand", 5, 8) then
		return
	end
	if not AdminService.isAdmin(player) then
		warn(`[Admin] perintah ditolak dari bukan-admin: {player.Name}`)
		return
	end
	if typeof(kind) ~= "string" or not table.find(KINDS, kind :: Types.AdminCommandKind) then
		return
	end
	if kind == "SetCompetitionMode" or kind == "SetLocked" then
		if typeof(on) ~= "boolean" then
			return
		end
		RoundService.handleAdmin(kind, on)
	else
		RoundService.handleAdmin(kind, nil)
	end
end

function AdminService.lastResults(): Types.ResultsPayload?
	return lastResults
end

local function sendResults(player: Player)
	local results = lastResults
	if results and AdminService.isAdmin(player) then
		remoteAdminResults:FireClient(player, results)
	end
end

function AdminService.init()
	Remotes.get("AdminCommand").OnServerEvent:Connect(AdminService.handleCommand)

	local function onPlayer(player: Player)
		if AdminService.isAdmin(player) then
			player:SetAttribute(ADMIN_ATTRIBUTE, true)
			sendResults(player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	RoundService.onResults.Event:Connect(function(event: RoundService.ResultsEvent)
		local lines: { string } = {}
		for _, r in event.ranked do
			table.insert(lines, Ranking.formatResultLine(r))
		end
		lastResults = {
			roundNumber = event.roundNumber,
			competitionMode = event.competitionMode,
			lines = lines,
		}
		for _, player in Players:GetPlayers() do
			sendResults(player)
		end
	end)
end

return AdminService
