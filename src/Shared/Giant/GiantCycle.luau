--!strict
-- What the giant is doing, held in one replicated attribute so clients never see half an update.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantTypes = require(script.Parent.GiantTypes)

type Cycle = GiantTypes.Cycle
type Act = GiantTypes.Act

local ATTRIBUTE = "GiantCycle"

local GiantCycle = {}

local HOME: Act = {
	kind = "Rest", start = 0, lasts = 1e9, pace = 1, from = CFrame.new(0, 0, -58), to = CFrame.new(0, 0, -58), rest = "Slump", side = 1,
}
GiantCycle.HOME = HOME
GiantCycle.DEFAULT = { phase = "Asleep", start = 0, duration = 1e9, stage = 1, act = HOME, prev = HOME } :: Cycle

local function yaw(place: CFrame): number
	local look = place.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function pack(act: Act): string
	return string.format("%s,%.4f,%.4f,%.3f,%.3f,%.3f,%.5f,%.3f,%.3f,%.5f,%s,%d", act.kind, act.start, act.lasts, act.pace,
		act.from.X, act.from.Z, yaw(act.from), act.to.X, act.to.Z, yaw(act.to), act.rest, act.side)
end

local function unpack_(text: string): Act
	local f = string.split(text, ",")
	local function n(index: number): number
		return tonumber(f[index]) or 0
	end
	return {
		kind = f[1], start = n(2), lasts = n(3), pace = n(4),
		from = CFrame.new(n(5), 0, n(6)) * CFrame.Angles(0, n(7), 0),
		to = CFrame.new(n(8), 0, n(9)) * CFrame.Angles(0, n(10), 0),
		rest = f[11], side = n(12),
	}
end

function GiantCycle.write(cycle: Cycle)
	ReplicatedStorage:SetAttribute(ATTRIBUTE, string.format(
		"%s|%.4f|%.4f|%d|%s|%s", cycle.phase, cycle.start, cycle.duration, cycle.stage, pack(cycle.act), pack(cycle.prev)))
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
		stage = tonumber(fields[4]) or 1,
		act = unpack_(fields[5]),
		prev = unpack_(fields[6]),
	}
	return cached
end

return GiantCycle
