--!strict
-- Pembantu pembuat part untuk MapBuilder. Jalur berjalan ke arah +X, berpusat di Z = 0,
-- dengan permukaan lantai di Y = FLOOR_Y.

local CollectionService = game:GetService("CollectionService")

local Util = {}

Util.FLOOR_Y = 100

export type PartSpec = {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	shape: Enum.PartType?,
	tags: { string }?,
	attributes: { [string]: string | number | boolean }?,
}

function Util.part(spec: PartSpec): Part
	local p = Instance.new("Part")
	p.Name = spec.name
	p.Anchored = true
	p.Size = spec.size
	p.CFrame = spec.cframe
	p.Color = spec.color
	p.Material = spec.material or Enum.Material.SmoothPlastic
	p.Transparency = spec.transparency or 0
	p.CanCollide = if spec.canCollide == nil then true else spec.canCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if spec.shape then
		p.Shape = spec.shape
	end
	if spec.attributes then
		for key, value in spec.attributes do
			p:SetAttribute(key, value)
		end
	end
	if spec.tags then
		for _, tag in spec.tags do
			CollectionService:AddTag(p, tag)
		end
	end
	p.Parent = spec.parent
	return p
end

-- CFrame pusat sebuah balok setinggi `height` yang permukaan atasnya di `topY`.
function Util.onTop(x: number, topY: number, z: number, height: number): CFrame
	return CFrame.new(x, topY - height / 2, z)
end

-- Lantai datar dari minX..maxX dan minZ..maxZ, permukaan atas di topY.
function Util.floor(name: string, minX: number, maxX: number, minZ: number, maxZ: number, topY: number, color: Color3, parent: Instance): Part
	return Util.part({
		name = name,
		size = Vector3.new(maxX - minX, 2, maxZ - minZ),
		cframe = Util.onTop((minX + maxX) / 2, topY, (minZ + maxZ) / 2, 2),
		color = color,
		parent = parent,
	})
end

-- Dinding tegak dari (x1, z1) ke (x2, z2) di atas lantai FLOOR_Y. Salah satu sumbu harus sama.
function Util.wall(name: string, x1: number, z1: number, x2: number, z2: number, height: number, color: Color3, transparency: number, parent: Instance): Part
	local thickness = 2
	local sx = math.max(math.abs(x2 - x1), thickness)
	local sz = math.max(math.abs(z2 - z1), thickness)
	return Util.part({
		name = name,
		size = Vector3.new(sx, height, sz),
		cframe = CFrame.new((x1 + x2) / 2, Util.FLOOR_Y + height / 2, (z1 + z2) / 2),
		color = color,
		transparency = transparency,
		parent = parent,
	})
end

-- Volume tembus pandang melintang jalur (checkpoint, garis finis).
function Util.crossing(name: string, x: number, width: number, color: Color3, tag: string, attributes: { [string]: string | number | boolean }?, parent: Instance): Part
	return Util.part({
		name = name,
		size = Vector3.new(2, 14, width),
		cframe = CFrame.new(x, Util.FLOOR_Y + 7, 0),
		color = color,
		material = Enum.Material.Neon,
		transparency = 0.75,
		canCollide = false,
		tags = { tag },
		attributes = attributes,
		parent = parent,
	})
end

-- Teks pada satu sisi part. face: Front = -Z, Back = +Z, Left = -X, Right = +X.
function Util.sign(part: BasePart, face: Enum.NormalId, text: string, textColor: Color3, background: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = background
	label.BorderSizePixel = 0
	label.TextColor3 = textColor
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui

	local padding = Instance.new("UIPadding")
	local pad = UDim.new(0.04, 0)
	padding.PaddingTop = pad
	padding.PaddingBottom = pad
	padding.PaddingLeft = pad
	padding.PaddingRight = pad
	padding.Parent = label
	return label
end

-- Label melayang di atas part (dipakai untuk nilai koin).
function Util.billboard(part: BasePart, text: string, textColor: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(4, 1.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 80
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = textColor
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
end

function Util.folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

return Util
