--!strict
-- Area start + Zona 1 "Kas" + Gerbang 1 "Pas Rp100".
-- X 140..210: area start (lebar 48 stud), X 214..316: lompatan tumpukan koin & uang kertas,
-- X 320..380: plaza koin berpagar, X 381: dinding Gerbang 1.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local ZoneKas = {}

-- 3 × Rp50, 5 × Rp20, 6 × Rp10: 14 koin, 8 kombinasi berbeda untuk tepat Rp100.
local COINS: { { x: number, z: number, value: number } } = {
	{ x = 328, z = -22, value = 10 },
	{ x = 328, z = 0, value = 20 },
	{ x = 328, z = 22, value = 10 },
	{ x = 338, z = -12, value = 50 },
	{ x = 338, z = 12, value = 20 },
	{ x = 348, z = -24, value = 20 },
	{ x = 348, z = 0, value = 10 },
	{ x = 348, z = 24, value = 50 },
	{ x = 358, z = -12, value = 10 },
	{ x = 358, z = 12, value = 20 },
	{ x = 366, z = -24, value = 50 },
	{ x = 366, z = 0, value = 10 },
	{ x = 366, z = 24, value = 20 },
	{ x = 358, z = 0, value = 10 },
}

function ZoneKas.build(map: Folder)
	local P = Config.PALETTE
	local Y = Util.FLOOR_Y
	local folder = Util.folder("ZoneKas", map)

	-- Area start: lebar 48 stud agar 30 pemain tidak berdesakan.
	Util.floor("StartFloor", 140, 210, -24, 24, Y, P.Paper, folder)
	Util.wall("StartBack", 139, -25, 139, 25, 12, P.Navy, 0.5, folder)
	Util.wall("StartSideA", 140, -25, 210, -25, 12, P.Navy, 0.5, folder)
	Util.wall("StartSideB", 140, 25, 210, 25, 12, P.Navy, 0.5, folder)

	Util.part({
		name = "StartLine",
		size = Vector3.new(14, 0.2, 44),
		cframe = CFrame.new(155, Y + 0.1, 0),
		color = P.Money,
		canCollide = false,
		tags = { "StartLine" },
		parent = folder,
	})
	local gate = Util.part({
		name = "StartGate",
		size = Vector3.new(2, 16, 48),
		cframe = CFrame.new(172, Y + 8, 0),
		color = P.Gold,
		material = Enum.Material.Neon,
		transparency = 0.3,
		tags = { "StartGate" },
		parent = folder,
	})
	Util.sign(gate, Enum.NormalId.Left, "START", P.Navy, P.Gold)

	Util.crossing("Checkpoint1", 182, 48, P.Money, "Checkpoint", { Index = 1 }, folder)

	-- Tumpukan koin (silinder tegak) sebagai lompatan mudah, naik sedikit demi sedikit.
	local stacks = {
		{ x = 220, top = Y, z = 0 },
		{ x = 236, top = Y + 2, z = 7 },
		{ x = 252, top = Y + 4, z = -5 },
		{ x = 268, top = Y + 2, z = 4 },
	}
	for i, s in stacks do
		Util.part({
			name = "CoinStack" .. i,
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(20, 12, 12),
			cframe = CFrame.new(s.x, s.top - 10, s.z) * CFrame.Angles(0, 0, math.rad(90)),
			color = P.Gold,
			material = Enum.Material.Metal,
			parent = folder,
		})
	end

	-- Uang kertas raksasa.
	local bills = {
		{ x = 288, z = 0 },
		{ x = 308, z = 5 },
	}
	for i, b in bills do
		local bill = Util.part({
			name = "Bill" .. i,
			size = Vector3.new(16, 1, 9),
			cframe = Util.onTop(b.x, Y, b.z, 1),
			color = P.Money,
			parent = folder,
		})
		Util.sign(bill, Enum.NormalId.Top, "Rp100.000", P.Paper, P.Money)
	end

	-- Plaza koin berpagar tinggi: satu-satunya jalan keluar adalah Gerbang 1.
	Util.floor("CoinPlaza", 320, 380, -30, 30, Y, P.Paper, folder)
	Util.wall("PlazaSideA", 320, -31, 382, -31, 40, P.Navy, 0.5, folder)
	Util.wall("PlazaSideB", 320, 31, 382, 31, 40, P.Navy, 0.5, folder)

	local coinFolder = Util.folder("Coins", folder)
	for i, c in COINS do
		local diameter = if c.value == 50 then 5 elseif c.value == 20 then 4 else 3.2
		local coin = Util.part({
			name = string.format("Coin%02d", i),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(0.8, diameter, diameter),
			cframe = CFrame.new(c.x, Y + 1 + diameter / 2, c.z),
			color = P.Gold,
			material = Enum.Material.Neon,
			canCollide = false,
			tags = { "Coin" },
			attributes = { CoinId = string.format("C%02d", i), Value = c.value },
			parent = coinFolder,
		})
		Util.billboard(coin, "Rp" .. c.value, P.Gold)
	end

	Util.part({
		name = "Gate1Pad",
		size = Vector3.new(6, 0.4, 16),
		cframe = CFrame.new(376, Y + 0.2, 0),
		color = P.Gold,
		material = Enum.Material.Neon,
		tags = { "GatePad" },
		attributes = { GateId = "Gate1" },
		parent = folder,
	})
	local wall = Util.part({
		name = "Gate1",
		size = Vector3.new(2, 40, 62),
		cframe = CFrame.new(381, Y + 20, 0),
		color = P.Money,
		transparency = 0.25,
		parent = folder,
	})
	local sign = Util.sign(wall, Enum.NormalId.Left, "GERBANG 1\nKumpulkan koin sampai TEPAT Rp100,\nlalu injak pijakan emas", P.Paper, P.Navy)
	sign.Size = UDim2.fromScale(1, 0.3)

	Util.part({
		name = "Gate1Exit",
		size = Vector3.new(4, 1, 4),
		cframe = CFrame.new(392, Y + 3, 0),
		color = P.Gold,
		transparency = 1,
		canCollide = false,
		tags = { "GateExit" },
		attributes = { GateId = "Gate1" },
		parent = folder,
	})
end

return ZoneKas
