local CheckpointTracker = require("../src/shared/Logic/CheckpointTracker")

local function newTracker()
	return CheckpointTracker.new(3, { [2] = "Gate1", [3] = "Gate2" })
end

return {
	["checkpoint harus berurutan"] = function()
		local t = newTracker()
		assert(t:lastIndex() == 0)
		assert(t:reach(2) == false, "tidak boleh lompat ke 2")
		assert(t:reach(1) == true)
		assert(t:lastIndex() == 1)
	end,
	["checkpoint yang butuh gerbang ditolak sebelum gerbang dilewati"] = function()
		local t = newTracker()
		t:reach(1)
		assert(t:reach(2) == false, "Gate1 belum dilewati")
		t:passGate("Gate1")
		assert(t:hasPassedGate("Gate1"))
		assert(t:reach(2) == true)
	end,
	["menyentuh checkpoint lama tidak mengubah apa pun"] = function()
		local t = newTracker()
		t:reach(1)
		t:passGate("Gate1")
		t:reach(2)
		assert(t:reach(1) == false)
		assert(t:reach(2) == false)
		assert(t:lastIndex() == 2)
	end,
	["finis hanya sekali dan hanya setelah semua checkpoint"] = function()
		local t = newTracker()
		assert(t:canFinish() == false)
		assert(t:markFinished(1000) == false, "belum boleh finis")
		t:reach(1)
		t:passGate("Gate1")
		t:reach(2)
		t:passGate("Gate2")
		t:reach(3)
		assert(t:canFinish() == true)
		assert(t:markFinished(83500) == true)
		assert(t:markFinished(90000) == false, "finis kedua diabaikan")
		assert(t:finishMs() == 83500)
	end,
	["finishMs nil sebelum finis"] = function()
		assert(newTracker():finishMs() == nil)
	end,
}
