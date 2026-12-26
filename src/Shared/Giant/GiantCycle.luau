--!strict
-- The giant's sleep state, held in one replicated attribute so clients never see half an update.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantTypes = require(script.Parent.GiantTypes)

type Cycle = GiantTypes.Cycle

local ATTRIBUTE = "GiantCycle"

local GiantCycle = {}

GiantCycle.DEFAULT = { phase = "Asleep", start = 0, duration = 1e9, rest = "Slump", next = "Slump", stir = 0 } :: Cycle

function GiantCycle.write(cycle: Cycle)
	ReplicatedStorage:SetAttribute(ATTRIBUTE, string.format(
		"%s|%.4f|%.4f|%s|%s|%.3f", cycle.phase, cycle.start, cycle.duration, cycle.rest, cycle.next, cycle.stir or 0))
end

local cachedText: string? = nil
local cached: Cycle = GiantCycle.DEFAULT

function GiantCycle.read(): Cycle
	local text = ReplicatedStorage:GetAttribute(ATTRIBUTE) :: string?
	if text == nil or text == cachedText then
		return cached
	end
	local fields = string.split(text, "|")
	cachedText = text
	cached = {
		phase = fields[1],
		start = tonumber(fields[2]) or 0,
		duration = tonumber(fields[3]) or 1e9,
		rest = fields[4],
		next = fields[5],
		stir = tonumber(fields[6]) or 0,
	}
	return cached
end

return GiantCycle
