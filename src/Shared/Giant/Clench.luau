--!strict
-- How far his fists are shut, as a pure function of the cycle and the time, so every screen sees the same fingers.

local Config = require(script.Parent.Parent.Config)
local GiantTypes = require(script.Parent.GiantTypes)

local G = Config.grab

local Clench = {}

local function between(range: { number }, tau: number): number
	local s = math.clamp((tau - range[1]) / (range[2] - range[1]), 0, 1)
	return s * s * (3 - 2 * s)
end

function Clench.amount(cycle: GiantTypes.Cycle, t: number): number
	if cycle.phase ~= "Awake" then
		return 0
	end
	local tau = t - cycle.start
	return between(G.shuts, tau) - between(G.opens, tau)
end

-- Whether a point, in the space of a hand, is somewhere the fist closes on.
function Clench.inside(at: Vector3): boolean
	return math.abs(at.X) < 27 and at.Y > -4 and at.Y < 27 and at.Z > -60 and at.Z < 8
end

return Clench
