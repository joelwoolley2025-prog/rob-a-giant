--!strict
-- The snore is the game's clock: a breath in, a breath out, and a beat at the top and bottom of each.
-- Clients judge their own timing on the shared server clock and send the moment they acted, so a slow connection never
-- makes a good press count as a bad one.

local Config = require(script.Parent.Config)

local Beat = {}

local PEAK = 0.6 -- the top of the breath, where GiantPose.breath turns

-- Which beat is nearest to `t`, and how far off it `t` is. `split` 1 is every snore, 2 adds the half beat.
function Beat.nearest(period: number, t: number, split: number): (number, number)
	local length = period / split
	local shifted = t - PEAK * period
	local index = math.round(shifted / length)
	return index, shifted - index * length
end

function Beat.untilNext(period: number, t: number, split: number): number
	local length = period / split
	return length - (t - PEAK * period) % length
end

-- `window` stretches or shrinks the timing: rarer loot is stricter, Nimble Fingers are kinder.
function Beat.pryGrade(period: number, t: number, window: number): "perfect" | "good" | "bad"
	local _, off = Beat.nearest(period, t, 2)
	off = math.abs(off)
	return if off <= Config.pry.perfect * window then "perfect" elseif off <= Config.pry.good * window then "good" else "bad"
end

function Beat.heaveHit(period: number, t: number): (boolean, number)
	local index, off = Beat.nearest(period, t, 2)
	return math.abs(off) <= Config.heave.window, index
end

return Beat
