--!strict
-- FINISH "Neraca Seimbang": X 840..900, garis finis di X = 846, podium juara, timbangan raksasa.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local Finish = {}

function Finish.build(map: Folder)
	local P = Config.PALETTE
	local Y = Util.FLOOR_Y
	local folder = Util.folder("Finish", map)

	Util.floor("FinishFloor", 840, 900, -30, 30, Y, P.Paper, folder)
	Util.wall("FinishSideA", 840, -31, 902, -31, 20, P.Navy, 0.5, folder)
	Util.wall("FinishSideB", 840, 31, 902, 31, 20, P.Navy, 0.5, folder)
	local back = Util.wall("FinishBack", 901, -30, 901, 30, 20, P.Navy, 0, folder)
	Util.sign(back, Enum.NormalId.Left, "AEL 2027", P.Gold, P.Navy)

	local line = Util.crossing("FinishLine", 846, 60, P.Gold, "Finish", nil, folder)
	line.Transparency = 0.5
	Util.sign(line, Enum.NormalId.Left, "FINIS", P.Navy, P.Gold).BackgroundTransparency = 0.6

	-- Podium: 2 kiri, 1 tengah, 3 kanan.
	local podiums = {
		{ place = 1, z = 0, height = 6, color = P.Gold },
		{ place = 2, z = -6, height = 4, color = P.Paper },
		{ place = 3, z = 6, height = 3, color = P.Cardboard },
	}
	for _, d in podiums do
		local podium = Util.part({
			name = "Podium" .. d.place,
			size = Vector3.new(6, d.height, 6),
			cframe = Util.onTop(868, Y + d.height, d.z, d.height),
			color = d.color,
			tags = { "Podium" },
			attributes = { Place = d.place },
			parent = folder,
		})
		Util.sign(podium, Enum.NormalId.Left, tostring(d.place), P.Navy, d.color)
	end

	-- Timbangan raksasa: tiang, lengan, dan dua piringan "Debit" & "Kredit" yang seimbang.
	Util.part({
		name = "ScalePillar",
		size = Vector3.new(3, 30, 3),
		cframe = CFrame.new(888, Y + 15, 0),
		color = P.Gold,
		material = Enum.Material.Metal,
		parent = folder,
	})
	local beam = Util.part({
		name = "ScaleBeam",
		size = Vector3.new(2, 3, 42),
		cframe = CFrame.new(888, Y + 30, 0),
		color = P.Gold,
		material = Enum.Material.Metal,
		parent = folder,
	})
	Util.sign(beam, Enum.NormalId.Left, "NERACA SEIMBANG", P.Navy, P.Gold)
	for _, side in { { z = -19, text = "DEBIT" }, { z = 19, text = "KREDIT" } } do
		Util.part({
			name = "Chain" .. side.text,
			size = Vector3.new(0.4, 8, 0.4),
			cframe = CFrame.new(888, Y + 25, side.z),
			color = P.Navy,
			parent = folder,
		})
		local pan = Util.part({
			name = "Pan" .. side.text,
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(1, 10, 10),
			cframe = CFrame.new(888, Y + 21, side.z) * CFrame.Angles(0, 0, math.rad(90)),
			color = P.Gold,
			material = Enum.Material.Metal,
			parent = folder,
		})
		Util.billboard(pan, side.text, P.Navy)
	end
end

return Finish
