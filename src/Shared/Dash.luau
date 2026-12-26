--!strict
-- The Dream Dash: a race through one of his dreams, across clouds that blink, bounce, crumble and sweep you off.
-- The course is worked out from a tier and the date, so everyone runs the same one and there is a new one every day.

local Island = require(script.Parent.Island)

export type Step = {
	kind: string, -- "cloud" | "blink" | "bounce" | "crumble" | "sweep" | "gate"
	at: Vector3, -- the middle of its top
	size: Vector3,
	phase: number, -- 0 to 1: where in its cycle it starts
	gate: number, -- which gate this is, or 0
}

export type Course = { tier: number, name: string, steps: { Step }, gates: { Vector3 }, gold: number, silver: number }

local TIERS = {
	{ name = "Cloud Nine", steps = 15, gap = 5, size = 13, tricks = { blink = 1, bounce = 2, crumble = 0, sweep = 0 }, plain = 7 },
	{ name = "Pillow Fight", steps = 19, gap = 5.8, size = 11.5, tricks = { blink = 2, bounce = 2, crumble = 2, sweep = 1 }, plain = 6 },
	{ name = "Runaway Train", steps = 23, gap = 6.6, size = 10.5, tricks = { blink = 3, bounce = 2, crumble = 3, sweep = 2 }, plain = 5 },
	{ name = "Late for School", steps = 27, gap = 7.3, size = 9.5, tricks = { blink = 4, bounce = 2, crumble = 4, sweep = 3 }, plain = 3 },
	{ name = "The Falling One", steps = 31, gap = 8, size = 8.5, tricks = { blink = 5, bounce = 2, crumble = 5, sweep = 4 }, plain = 1 },
}

local Dash = { TIERS = #TIERS, BLINK = 3.4, SOLID = 0.64, CRUMBLE = 0.75, SPIN = 4.2, BOUNCE = 98 }

local EVERY = 6 -- steps between gates
local PACE = 22

function Dash.today(): number
	return math.floor(workspace:GetServerTimeNow() / 86400)
end

function Dash.name(tier: number): string
	return TIERS[tier].name
end

function Dash.course(tier: number, day: number): Course
	local plan = TIERS[tier]
	local random = Random.new(day * 31 + tier * 7919)
	local bag = { "cloud" }
	for _ = 1, plan.plain do
		table.insert(bag, "cloud")
	end
	for kind, count in { blink = plan.tricks.blink, bounce = plan.tricks.bounce, crumble = plan.tricks.crumble, sweep = plan.tricks.sweep } do
		for _ = 1, count do
			table.insert(bag, kind)
		end
	end
	table.sort(bag) -- dictionaries come out in any order, and every machine has to agree

	local steps: { Step }, gates: { Vector3 } = {}, {}
	local at, heading = Island.DREAM + Vector3.new(-150, 0, 0), 0
	local long = 0
	local last: Step? = nil
	for index = 0, plan.steps do
		local gate = index == 0 or index == plan.steps or index % EVERY == 0
		local kind = if gate then "gate" else bag[random:NextInteger(1, #bag)]
		if last and last.kind == kind and kind ~= "cloud" then
			kind = "cloud" -- never the same trick twice running
		end
		local wide = if gate then 15 elseif kind == "sweep" then 20 else plan.size * random:NextNumber(0.9, 1.15)
		if last then
			heading = math.clamp(heading + random:NextNumber(-0.6, 0.6), -1.1, 1.1)
			local gap = plan.gap * random:NextNumber(0.82, 1.06)
			local rise = if last.kind == "bounce" then random:NextNumber(12, 16) else random:NextNumber(-2.5, 2.6)
			local forward = last.size.X / 2 + wide / 2 + (if last.kind == "bounce" then gap * 0.8 else gap)
			at += Vector3.new(math.cos(heading) * forward, rise, math.sin(heading) * forward)
			long += forward + (if last.kind == "bounce" then 14 else 0)
		end
		local step: Step = { kind = kind, at = at, size = Vector3.new(wide, 3, wide), phase = random:NextNumber(), gate = 0 }
		if gate then
			table.insert(gates, at)
			step.gate = #gates
		end
		table.insert(steps, step)
		last = step
	end
	local ideal = long / PACE
	return { tier = tier, name = plan.name, steps = steps, gates = gates, gold = math.ceil(ideal * 1.45 + 2), silver = math.ceil(ideal * 2 + 5) }
end

-- Whether a blinking cloud is there at a time, and how close it is to going (0 to 1).
function Dash.solid(step: Step, t: number): (boolean, number)
	local s = (t / Dash.BLINK + step.phase) % 1
	return s < Dash.SOLID, math.clamp((s - Dash.SOLID + 0.2) / 0.2, 0, 1)
end

-- Which way a sweeper's bar points. Kept within one turn: a CFrame rounds off big angles, and the bar would stand still.
function Dash.sweep(step: Step, t: number): number
	return (t / Dash.SPIN + step.phase) % 1 * math.pi * 2
end

function Dash.medal(course: Course, seconds: number): string
	return if seconds <= course.gold then "Gold" elseif seconds <= course.silver then "Silver" else "Bronze"
end

return Dash
