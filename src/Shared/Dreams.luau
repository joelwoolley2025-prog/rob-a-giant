--!strict
-- Tonight's twist. Each night has a different one, and each bends one or two rules for everyone.
-- Every number is a multiplier unless it says otherwise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Dream = {
	key: string,
	name: string,
	blurb: string,
	color: Color3,
	prop: string,
	odds: number,
	pay: number,
	xp: number,
	luck: number, -- of a piece being Golden, Dreaming, Cursed or Rainbow
	fleas: number, -- extra ones, on everything
	pace: number, -- his wind-ups: below 1 is faster
	boulders: number, -- extra ones in every throw
	drops: number, -- how much he drops while you fight him
	bounce: number,
	gravity: number,
}

local rgb = Color3.fromRGB
local NORMAL = { pay = 1, xp = 1, luck = 1, fleas = 0, pace = 1, boulders = 0, drops = 1, bounce = 1, gravity = 1 }

local list: { Dream } = {}
local byKey: { [string]: Dream } = {}

local function dream(key: string, name: string, blurb: string, color: Color3, prop: string, odds: number, changes: { [string]: number })
	local made: any = table.clone(NORMAL)
	for what, value in changes do
		made[what] = value
	end
	made.key, made.name, made.blurb, made.color, made.prop, made.odds = key, name, blurb, color, prop, odds
	table.insert(list, made)
	byKey[key] = made
end

dream("Quiet", "Grumpy Giant", "He got out of bed on the wrong side", rgb(190, 214, 255), "Candle", 2, {})
dream("Golden", "Golden Night", "4x more special treasure", rgb(255, 208, 64), "Coin", 3, { luck = 4 })
dream("Pockets", "Holes in his Pockets", "He drops three times as much in a fight", rgb(255, 146, 96), "Pouch", 3, { drops = 3 })
dream("Moon", "Moon Night", "Low gravity and 1.25x XP", rgb(150, 226, 255), "MoonRing", 3, { gravity = 0.55, xp = 1.25 })
dream("Circus", "Flea Circus", "Fleas on everything! 1.75x XP", rgb(150, 236, 110), "Canteen", 2, { fleas = 2, xp = 1.75 })
dream("Bouncy", "Bouncy Night", "Everything bounces 1.5x higher", rgb(255, 128, 196), "Marble", 3, { bounce = 1.5 })
dream("Nightmare", "Furious Giant", "Fast, with twice the boulders. 2x coins and XP", rgb(214, 96, 255), "Amethyst", 2, { pace = 0.75, boulders = 2, pay = 2, xp = 2 })

local Dreams = { list = list }

function Dreams.now(): Dream
	return byKey[ReplicatedStorage:GetAttribute("Dream") :: string? or "Quiet"] or list[1]
end

-- Never the same one twice in a row.
function Dreams.pick(random: Random, last: string): string
	local total = 0
	for _, each in list do
		total += if each.key == last then 0 else each.odds
	end
	local at = random:NextNumber() * total
	for _, each in list do
		if each.key ~= last then
			at -= each.odds
			if at < 0 then
				return each.key
			end
		end
	end
	return "Quiet"
end

return Dreams
