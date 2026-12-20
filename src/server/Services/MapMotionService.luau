--!strict
-- Menggerakkan rintangan saat game berjalan:
--   MovingPlatform: bolak-balik sejauh Distance di sumbu dunia Axis ("X"/"Z") tiap Period detik.
--   Spinner: berputar Speed derajat/detik pada sumbu Y.
--   Conveyor: mendorong pemain ke arah LookVector part dengan kecepatan Speed.
-- Platform dan spinner disimulasikan fisika (constraint) agar pemain yang berdiri di atasnya
-- ikut terbawa. Saat edit di Studio semuanya tetap anchored dan diam.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local MapMotionService = {}

type Mover = { prismatic: PrismaticConstraint, half: number, period: number }

local started = false

-- Titik jangkar tak terlihat yang tetap anchored di posisi awal part.
local function makeAnchor(part: BasePart): Part
	local anchor = Instance.new("Part")
	anchor.Name = part.Name .. "Anchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = part.CFrame
	anchor.Parent = part.Parent
	return anchor
end

-- Attachment yang sumbu utamanya (X lokal) mengarah ke `axis` di koordinat dunia.
local function makeAttachment(parent: BasePart, position: Vector3, axis: Vector3, up: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parent
	a.WorldCFrame = CFrame.fromMatrix(position, axis, up)
	return a
end

local function releaseToPhysics(part: BasePart)
	part.Anchored = false
	-- Server yang mensimulasikan, agar semua pemain melihat gerak yang sama.
	local ok, err = pcall(function()
		part:SetNetworkOwner(nil)
	end)
	if not ok then
		warn(`[MapMotion] {part:GetFullName()}: gagal mengatur network owner: {err}`)
	end
end

local function setupPlatform(part: BasePart): Mover?
	local axisName = part:GetAttribute("Axis")
	local distance = part:GetAttribute("Distance")
	local period = part:GetAttribute("Period")
	if (axisName ~= "X" and axisName ~= "Z") or typeof(distance) ~= "number" or typeof(period) ~= "number" or period <= 0 then
		warn(`[MapMotion] {part:GetFullName()}: atribut MovingPlatform tidak valid`)
		return nil
	end
	local axis = if axisName == "X" then Vector3.xAxis else Vector3.zAxis
	local anchor = makeAnchor(part)
	local pos = part.Position

	local prismatic = Instance.new("PrismaticConstraint")
	prismatic.Attachment0 = makeAttachment(anchor, pos, axis, Vector3.yAxis)
	prismatic.Attachment1 = makeAttachment(part, pos, axis, Vector3.yAxis)
	prismatic.ActuatorType = Enum.ActuatorType.Servo
	prismatic.ServoMaxForce = 1e8
	prismatic.Speed = distance / (period / 2)
	prismatic.LimitsEnabled = true
	prismatic.LowerLimit = -distance / 2
	prismatic.UpperLimit = distance / 2
	prismatic.TargetPosition = 0
	prismatic.Parent = part

	releaseToPhysics(part)
	return { prismatic = prismatic, half = distance / 2, period = period }
end

local function setupSpinner(part: BasePart)
	local speed = part:GetAttribute("Speed")
	if typeof(speed) ~= "number" then
		warn(`[MapMotion] {part:GetFullName()}: atribut Speed tidak valid`)
		return
	end
	local anchor = makeAnchor(part)
	local pos = part.Position

	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = makeAttachment(anchor, pos, Vector3.yAxis, Vector3.xAxis)
	hinge.Attachment1 = makeAttachment(part, pos, Vector3.yAxis, Vector3.xAxis)
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.MotorMaxTorque = 1e9
	hinge.AngularVelocity = math.rad(speed)
	hinge.Parent = part

	releaseToPhysics(part)
end

local function setupConveyor(part: BasePart)
	local speed = part:GetAttribute("Speed")
	if typeof(speed) ~= "number" then
		warn(`[MapMotion] {part:GetFullName()}: atribut Speed tidak valid`)
		return
	end
	-- Part anchored dengan kecepatan linear menggeser apa pun yang berdiri di atasnya.
	part.AssemblyLinearVelocity = part.CFrame.LookVector * speed
end

local function partsWithTag(map: Instance, tag: string): { BasePart }
	local out: { BasePart } = {}
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsA("BasePart") and inst:IsDescendantOf(map) then
			table.insert(out, inst)
		end
	end
	return out
end

function MapMotionService.start()
	if started then
		return
	end
	started = true

	local map = workspace:FindFirstChild("Map")
	if not map then
		warn("[MapMotion] Workspace.Map tidak ditemukan, rintangan tidak digerakkan")
		return
	end

	local movers: { Mover } = {}
	for _, part in partsWithTag(map, "MovingPlatform") do
		local mover = setupPlatform(part)
		if mover then
			table.insert(movers, mover)
		end
	end
	for _, part in partsWithTag(map, "Spinner") do
		setupSpinner(part)
	end
	for _, part in partsWithTag(map, "Conveyor") do
		setupConveyor(part)
	end

	-- Arah platform ditentukan oleh jam server, jadi semua platform tetap sinkron.
	RunService.Heartbeat:Connect(function()
		local t = workspace:GetServerTimeNow()
		for _, m in movers do
			local leg = math.floor(t / (m.period / 2)) % 2
			local target = if leg == 0 then m.half else -m.half
			if m.prismatic.TargetPosition ~= target then
				m.prismatic.TargetPosition = target
			end
		end
	end)
end

return MapMotionService
