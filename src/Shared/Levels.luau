--!strict
-- The ladder every player climbs: how much XP each level takes, and which part of the giant each level opens.
-- Closed parts can't be climbed, stood on or robbed. The server checks the robbing.

export type Zone = {
	key: string, -- matches `zone` on the giant's parts
	name: string,
	level: number, -- opens at this level
	xp: number, -- for banking an ordinary piece from here
	flea: number, -- how fast the fleas that live here run
	color: Color3,
	prop: string, -- the treasure that stands for it
	sign: { bone: string, at: Vector3 }, -- where its padlock hangs
	gift: string?, -- the boost you get to try for free when it opens
}

local rgb = Color3.fromRGB

local zones: { Zone } = {
	{ key = "Hand", name = "Hands", level = 1, xp = 10, flea = 0, color = rgb(255, 170, 110), prop = "Coin", sign = { bone = "HandR", at = Vector3.new(0, 20, -20) } },
	{ key = "Boot", name = "Boots", level = 3, xp = 25, flea = 16.5, color = rgb(214, 128, 70), prop = "Buckle", sign = { bone = "FootR", at = Vector3.new(0, 14, -34) }, gift = "Nimble" },
	{ key = "Belt", name = "Belt", level = 6, xp = 60, flea = 18.5, color = rgb(190, 108, 255), prop = "BeltBuckle", sign = { bone = "Belly", at = Vector3.new(0, 6, -52) }, gift = "Muscle" },
	{ key = "Pocket", name = "Pockets", level = 10, xp = 130, flea = 20.5, color = rgb(66, 170, 255), prop = "Watch", sign = { bone = "Belly", at = Vector3.new(20, 34, -52) }, gift = "Slippers" },
	{ key = "Beard", name = "Beard Forest", level = 15, xp = 280, flea = 22.5, color = rgb(110, 214, 82), prop = "Comb", sign = { bone = "Head", at = Vector3.new(0, -12, -58) }, gift = "Spray" },
	{ key = "Ear", name = "Ear Caves", level = 20, xp = 600, flea = 24.5, color = rgb(255, 124, 150), prop = "Earring", sign = { bone = "Head", at = Vector3.new(-46, 34, -26) }, gift = "Kit" },
	{ key = "Crown", name = "The Crown", level = 25, xp = 1300, flea = 26.5, color = rgb(255, 196, 56), prop = "Gem", sign = { bone = "Head", at = Vector3.new(0, 60, -48) }, gift = "Kit" },
}

local Levels = { zones = zones, JEWEL = 30, MAX = 60 }

local byKey: { [string]: Zone } = {}
local order: { [string]: number } = {}
for index, zone in zones do
	byKey[zone.key], order[zone.key] = zone, index
end

function Levels.zone(key: string): Zone
	return byKey[key]
end

-- 1 for the hands up to 7 for the crown.
function Levels.order(key: string): number
	return order[key]
end

-- XP needed to get from this level to the next.
function Levels.need(level: number): number
	return math.round(25 * 1.26 ^ (level - 1) / 5) * 5
end

function Levels.of(player: Player): number
	return player:GetAttribute("Level") :: number? or 1
end

function Levels.open(player: Player, key: string): boolean
	local zone = byKey[key]
	return zone == nil or Levels.of(player) >= zone.level
end

-- The hands and legs are how everyone gets up there, so only the parts above them are closed to climbers.
function Levels.barred(player: Player, key: string?): boolean
	return key ~= nil and (order[key] or 0) >= 3 and not Levels.open(player, key)
end

-- The richest part this player can rob.
function Levels.best(level: number): Zone
	local best = zones[1]
	for _, zone in zones do
		if zone.level <= level then
			best = zone
		end
	end
	return best
end

-- Helping a friend with something far above your level pays you by what you could rob yourself, not by the prize.
function Levels.helperShare(level: number, needed: number, xp: number): number
	return if level >= needed then 1 else math.min(1, 4 * Levels.best(level).xp / xp)
end

-- The next thing worth levelling up for.
function Levels.nextZone(level: number): Zone?
	for _, zone in zones do
		if zone.level > level then
			return zone
		end
	end
	return nil
end

-- "Level 6 opens the Belt", as a pair: the level, and what it opens.
function Levels.goal(level: number): (number?, string)
	local zone = Levels.nextZone(level)
	if zone then
		return zone.level, zone.name
	elseif level < Levels.JEWEL then
		return Levels.JEWEL, "The Crown Jewel"
	end
	return nil, "Steal the Crown Jewel!"
end

return Levels
