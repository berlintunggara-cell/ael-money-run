--!strict
-- Zona 2 "Piutang": platform nota bergerak & piringan kuitansi berputar, lalu Gerbang 2.
-- X 386..410: pendaratan setelah Gerbang 1 (Checkpoint 2), X 414..562: rintangan,
-- X 566..610: plaza soal berpagar, X 611: dinding Gerbang 2.
-- Platform di sini diam saat edit; MapMotionService menggerakkannya saat game berjalan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local ZonePiutang = {}

function ZonePiutang.build(map: Folder)
	local P = Config.PALETTE
	local Y = Util.FLOOR_Y
	local folder = Util.folder("ZonePiutang", map)

	Util.floor("Landing", 386, 410, -16, 16, Y, P.Paper, folder)
	Util.crossing("Checkpoint2", 402, 32, P.Money, "Checkpoint", { Index = 2 }, folder)

	local function nota(name: string, x: number, z: number, attributes: { [string]: string | number | boolean }?)
		local p = Util.part({
			name = name,
			size = Vector3.new(12, 1, 10),
			cframe = Util.onTop(x, Y, z, 1),
			color = P.Paper,
			tags = if attributes then { "MovingPlatform" } else nil,
			attributes = attributes,
			parent = folder,
		})
		Util.sign(p, Enum.NormalId.Top, "NOTA", P.Navy, P.Paper)
	end

	local function receipt(name: string, x: number)
		local p = Util.part({
			name = name,
			size = Vector3.new(12, 1, 12),
			cframe = Util.onTop(x, Y, 0, 1),
			color = P.Gold,
			parent = folder,
		})
		Util.sign(p, Enum.NormalId.Top, "KUITANSI", P.Navy, P.Gold)
	end

	local function spinner(name: string, x: number, speed: number)
		local disc = Util.part({
			name = name,
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(2, 22, 22),
			cframe = CFrame.new(x, Y - 1, 0) * CFrame.Angles(0, 0, math.rad(90)),
			color = P.Paper,
			tags = { "Spinner" },
			attributes = { Speed = speed },
			parent = folder,
		})
		-- Sisi +X lokal silinder yang sudah diputar menghadap ke atas.
		Util.sign(disc, Enum.NormalId.Right, "LUNAS", P.Money, P.Paper)
	end

	nota("Nota1", 420, 0, { Axis = "Z", Distance = 16, Period = 4 })
	receipt("Kuitansi1", 440)
	nota("Nota2", 458, 0, { Axis = "X", Distance = 10, Period = 3 })
	receipt("Kuitansi2", 482)
	spinner("Spinner1", 505, 40)
	spinner("Spinner2", 535, -50)
	nota("Nota3", 556, 0, { Axis = "Z", Distance = 20, Period = 5 })

	Util.floor("QuestionPlaza", 566, 610, -24, 24, Y, P.Paper, folder)
	Util.wall("PlazaSideA", 566, -25, 612, -25, 40, P.Navy, 0.5, folder)
	Util.wall("PlazaSideB", 566, 25, 612, 25, 40, P.Navy, 0.5, folder)

	Util.part({
		name = "Gate2Pad",
		size = Vector3.new(6, 0.4, 16),
		cframe = CFrame.new(604, Y + 0.2, 0),
		color = P.Gold,
		material = Enum.Material.Neon,
		tags = { "GatePad" },
		attributes = { GateId = "Gate2" },
		parent = folder,
	})
	local wall = Util.part({
		name = "Gate2",
		size = Vector3.new(2, 40, 52),
		cframe = CFrame.new(611, Y + 20, 0),
		color = P.Money,
		transparency = 0.25,
		parent = folder,
	})
	local sign = Util.sign(wall, Enum.NormalId.Left, "GERBANG 2\nMana yang lebih hemat?\nInjak pijakan emas untuk menjawab", P.Paper, P.Navy)
	sign.Size = UDim2.fromScale(1, 0.3)

	Util.part({
		name = "Gate2Exit",
		size = Vector3.new(4, 1, 4),
		cframe = CFrame.new(622, Y + 3, 0),
		color = P.Gold,
		transparency = 1,
		canCollide = false,
		tags = { "GateExit" },
		attributes = { GateId = "Gate2" },
		parent = folder,
	})
end

return ZonePiutang
