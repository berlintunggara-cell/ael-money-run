--!strict
-- Lobby 120×120 stud di sekitar titik (0, FLOOR_Y, 0), dikelilingi dinding kaca agar
-- pemain yang menunggu tidak jatuh. Jalur balapan terpisah (mulai X = 140).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local Lobby = {}

local RULES = table.concat({
	"CARA BERMAIN",
	"1. Tunggu ronde dimulai, lalu lari secepatnya ke garis finis.",
	"2. Gerbang 1: kumpulkan koin sampai TEPAT Rp100. Lebih dari itu, dompet kosong lagi.",
	"3. Gerbang 2: pilih belanjaan yang lebih hemat. Salah jawab = tertahan 5 detik.",
	"4. Jatuh? Kamu kembali ke checkpoint terakhir.",
	"Waktu tercepat menang!",
}, "\n")

function Lobby.build(map: Folder)
	local P = Config.PALETTE
	local Y = Util.FLOOR_Y
	local folder = Util.folder("Lobby", map)

	Util.floor("Floor", -60, 60, -60, 60, Y, P.Paper, folder)
	-- Garis hijau dekoratif di lantai.
	for i = -2, 2 do
		Util.part({
			name = "Stripe",
			size = Vector3.new(120, 0.2, 2),
			cframe = CFrame.new(0, Y + 0.1, i * 20),
			color = P.Money,
			canCollide = false,
			parent = folder,
		})
	end

	Util.wall("WallNorth", -60, -61, 60, -61, 20, P.Navy, 0.6, folder)
	Util.wall("WallSouth", -60, 61, 60, 61, 20, P.Navy, 0.6, folder)
	Util.wall("WallWest", -61, -60, -61, 60, 20, P.Navy, 0.6, folder)
	Util.wall("WallEast", 61, -60, 61, 60, 20, P.Navy, 0.6, folder)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, Y + 0.5, 10)
	spawn.Color = P.Gold
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	CollectionService:AddTag(spawn, "LobbySpawn")
	spawn.Parent = folder

	-- Papan besar "AEL 2027" menghadap ke tempat muncul (+Z).
	local title = Util.part({
		name = "TitleSign",
		size = Vector3.new(44, 16, 2),
		cframe = CFrame.new(0, Y + 12, -56),
		color = P.Navy,
		parent = folder,
	})
	Util.sign(title, Enum.NormalId.Back, "AEL 2027\nMONEY RUN", P.Gold, P.Navy)

	local board = Util.part({
		name = "LeaderboardBoard",
		size = Vector3.new(26, 20, 1),
		cframe = CFrame.new(-44, Y + 12, -50) * CFrame.Angles(0, math.rad(30), 0),
		color = P.Navy,
		tags = { "LeaderboardBoard" },
		parent = folder,
	})
	Util.sign(board, Enum.NormalId.Back, "PAPAN REKOR\n(memuat...)", P.Paper, P.Navy)

	local rules = Util.part({
		name = "RulesBoard",
		size = Vector3.new(26, 20, 1),
		cframe = CFrame.new(44, Y + 12, -50) * CFrame.Angles(0, math.rad(-30), 0),
		color = P.Navy,
		parent = folder,
	})
	local rulesText = Util.sign(rules, Enum.NormalId.Back, RULES, P.Paper, P.Navy)
	rulesText.Font = Enum.Font.GothamBold
	rulesText.TextXAlignment = Enum.TextXAlignment.Left

	-- Papan hasil ronde terakhir (diisi saat Task 10).
	local roundBoard = Util.part({
		name = "RoundBoard",
		size = Vector3.new(26, 20, 1),
		cframe = CFrame.new(0, Y + 12, 56),
		color = P.Navy,
		tags = { "RoundBoard" },
		parent = folder,
	})
	Util.sign(roundBoard, Enum.NormalId.Front, "HASIL RONDE TERAKHIR\nBelum ada ronde", P.Paper, P.Navy)
end

return Lobby
