--!strict
-- Deteksi gerak horizontal yang tidak wajar (teleport/speed hack).
-- Murni: menerima tabel {X, Y, Z} sehingga Vector3 Roblox juga bisa dipakai.

export type Vec = { X: number, Y: number, Z: number }

local MovementGuard = {}

function MovementGuard.isSuspicious(prev: Vec, curr: Vec, dt: number, maxHorizontalSpeed: number): boolean
	if dt <= 0 then
		return false
	end
	local dx = curr.X - prev.X
	local dz = curr.Z - prev.Z
	local horizontal = math.sqrt(dx * dx + dz * dz)
	return horizontal / dt > maxHorizontalSpeed
end

return MovementGuard
