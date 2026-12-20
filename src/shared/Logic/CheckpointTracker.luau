--!strict
-- Melacak checkpoint & gerbang yang sudah dilewati satu pemain dalam satu ronde.
-- Murni: tanpa API Roblox, tanpa require.

local CheckpointTracker = {}
CheckpointTracker.__index = CheckpointTracker

export type Tracker = typeof(setmetatable(
	{} :: {
		_total: number,
		_requiredGate: { [number]: string },
		_gates: { [string]: boolean },
		_last: number,
		_finishMs: number?,
	},
	CheckpointTracker
))

-- requiredGate[i] = gerbang yang wajib dilewati sebelum checkpoint i sah.
function CheckpointTracker.new(total: number, requiredGate: { [number]: string }): Tracker
	return setmetatable({
		_total = total,
		_requiredGate = requiredGate,
		_gates = {},
		_last = 0,
		_finishMs = nil,
	}, CheckpointTracker)
end

function CheckpointTracker.passGate(self: Tracker, id: string)
	self._gates[id] = true
end

function CheckpointTracker.hasPassedGate(self: Tracker, id: string): boolean
	return self._gates[id] == true
end

-- true hanya bila index adalah checkpoint berikutnya dan syarat gerbangnya terpenuhi.
function CheckpointTracker.reach(self: Tracker, index: number): boolean
	if index ~= self._last + 1 or index > self._total then
		return false
	end
	local gate = self._requiredGate[index]
	if gate ~= nil and not self._gates[gate] then
		return false
	end
	self._last = index
	return true
end

function CheckpointTracker.lastIndex(self: Tracker): number
	return self._last
end

function CheckpointTracker.canFinish(self: Tracker): boolean
	return self._last == self._total
end

-- Idempoten: finis hanya tercatat sekali.
function CheckpointTracker.markFinished(self: Tracker, ms: number): boolean
	if self._finishMs ~= nil or not self:canFinish() then
		return false
	end
	self._finishMs = ms
	return true
end

function CheckpointTracker.finishMs(self: Tracker): number?
	return self._finishMs
end

return CheckpointTracker
