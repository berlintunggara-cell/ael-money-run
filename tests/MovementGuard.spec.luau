local MovementGuard = require("../src/shared/Logic/MovementGuard")

local function v(x: number, y: number, z: number)
	return { X = x, Y = y, Z = z }
end

return {
	["gerak normal tidak mencurigakan"] = function()
		assert(MovementGuard.isSuspicious(v(0, 0, 0), v(10, 0, 0), 0.5, 40) == false)
	end,
	["gerak horizontal terlalu cepat mencurigakan"] = function()
		assert(MovementGuard.isSuspicious(v(0, 0, 0), v(30, 0, 0), 0.5, 40) == true)
	end,
	["gerak diagonal dihitung dengan jarak XZ"] = function()
		-- 15,0,15 => ~21.2 stud dalam 0.5 dtk = 42.4 stud/dtk
		assert(MovementGuard.isSuspicious(v(0, 0, 0), v(15, 0, 15), 0.5, 40) == true)
	end,
	["jatuh vertikal tidak pernah mencurigakan"] = function()
		assert(MovementGuard.isSuspicious(v(0, 100, 0), v(0, 0, 0), 0.5, 40) == false)
	end,
	["dt nol tidak membagi dengan nol"] = function()
		assert(MovementGuard.isSuspicious(v(0, 0, 0), v(5, 0, 0), 0, 40) == false)
	end,
}
