--!strict
-- Zona 3 "Persediaan": gudang berlantai X 616..800 dengan rak zig-zag, conveyor, dan kardus,
-- lalu lompatan kardus menuju finis (X 804..836).
-- Jalur di dalam gudang: masuk lewat celah atas (Z > 16) rak 650, turun (Z < -16) ke celah rak 680,
-- naik lagi ke celah rak 710, turun ke celah rak 740, lalu keluar di X = 800.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local ZonePersediaan = {}

function ZonePersediaan.build(map: Folder)
	local P = Config.PALETTE
	local Y = Util.FLOOR_Y
	local folder = Util.folder("ZonePersediaan", map)

	Util.floor("WarehouseFloor", 616, 800, -30, 30, Y, P.Paper, folder)
	Util.wall("WarehouseBack", 615, -31, 615, 31, 20, P.Navy, 0.5, folder)
	Util.wall("WarehouseSideA", 616, -31, 800, -31, 20, P.Navy, 0.5, folder)
	Util.wall("WarehouseSideB", 616, 31, 800, 31, 20, P.Navy, 0.5, folder)
	Util.crossing("Checkpoint3", 632, 60, P.Money, "Checkpoint", { Index = 3 }, folder)

	-- Rak gudang setinggi 20 stud (tidak bisa dilompati). Celah 14 stud bergantian atas/bawah.
	local shelves = {
		{ x = 650, minZ = -30, maxZ = 16 },
		{ x = 680, minZ = -16, maxZ = 30 },
		{ x = 710, minZ = -30, maxZ = 16 },
		{ x = 740, minZ = -16, maxZ = 30 },
	}
	for i, s in shelves do
		local shelf = Util.part({
			name = "Shelf" .. i,
			size = Vector3.new(4, 20, s.maxZ - s.minZ),
			cframe = CFrame.new(s.x, Y + 10, (s.minZ + s.maxZ) / 2),
			color = P.Navy,
			material = Enum.Material.Metal,
			parent = folder,
		})
		Util.sign(shelf, Enum.NormalId.Left, "RAK " .. i, P.Gold, P.Navy).Size = UDim2.fromScale(1, 0.25)
	end

	-- Conveyor: arah dorong = LookVector part, besar dorongan = atribut Speed.
	local function conveyor(name: string, center: Vector3, size: Vector3, direction: Vector3, speed: number)
		local c = Util.part({
			name = name,
			size = size,
			cframe = CFrame.lookAt(center, center + direction),
			color = P.Navy,
			material = Enum.Material.DiamondPlate,
			tags = { "Conveyor" },
			attributes = { Speed = speed },
			parent = folder,
		})
		local arrows = Util.sign(c, Enum.NormalId.Top, "▲  ▲  ▲", P.Gold, P.Navy)
		arrows.BackgroundTransparency = 0.3
	end

	-- Lorong 1 (berjalan ke -Z): conveyor melawan arah.
	conveyor("ConveyorAgainst", Vector3.new(665, Y + 0.2, -2), Vector3.new(20, 0.4, 36), Vector3.zAxis, 6)
	-- Lorong 2 (berjalan ke +Z): conveyor membantu.
	conveyor("ConveyorHelp", Vector3.new(695, Y + 0.2, 0), Vector3.new(20, 0.4, 36), Vector3.zAxis, 12)
	-- Bagian akhir: conveyor mendorong mundur di sisi bawah; bisa dihindari lewat sisi atas.
	-- (ukuran dalam sumbu lokal: Z lokal = arah dorong, jadi panjang 40 stud ada di Z)
	conveyor("ConveyorBack", Vector3.new(772, Y + 0.2, -20), Vector3.new(18, 0.4, 40), -Vector3.xAxis, 6)

	local function box(name: string, center: Vector3, size: Vector3)
		local b = Util.part({
			name = name,
			size = size,
			cframe = CFrame.new(center),
			color = P.Cardboard,
			material = Enum.Material.Cardboard,
			parent = folder,
		})
		Util.sign(b, Enum.NormalId.Top, "KARDUS", P.Navy, P.Cardboard).BackgroundTransparency = 0.5
	end

	-- Lorong 3 (berjalan ke -Z): dua baris kardus untuk dilompati.
	box("BoxRowA", Vector3.new(725, Y + 1.5, 6), Vector3.new(26, 3, 4))
	box("BoxRowB", Vector3.new(725, Y + 2, -6), Vector3.new(26, 4, 4))
	-- Bagian akhir: tumpukan kardus sebagai rintangan.
	box("BoxStackA", Vector3.new(760, Y + 2, 8), Vector3.new(6, 4, 6))
	box("BoxStackB", Vector3.new(784, Y + 2, 0), Vector3.new(6, 4, 6))

	-- Lompatan kardus keluar gudang menuju finis.
	box("StepBox1", Vector3.new(808, Y - 3, -18), Vector3.new(8, 8, 8))
	box("StepBox2", Vector3.new(820, Y - 1, -8), Vector3.new(8, 8, 8))
	box("StepBox3", Vector3.new(832, Y - 3, 2), Vector3.new(8, 8, 8))
end

return ZonePersediaan
