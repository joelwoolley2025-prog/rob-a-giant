--!strict
-- The upgrades: what they cost, what they do, how they read. Used by the shop on screen and by the server that sells them.

local Boosts = require(script.Parent.Boosts)
local Levels = require(script.Parent.Levels)
local LootDefs = require(script.Parent.Loot.LootDefs)
local Powers = require(script.Parent.Powers)

export type Upgrade = {
	key: string, -- also the player attribute that holds the current effect
	name: string,
	blurb: string,
	start: number,
	step: number, -- added per level
	times: number?, -- or multiplied by, for things that have to grow for ever
	max: number, -- how many times it can be bought
	cost: number,
	growth: number,
	unit: string,
	color: Color3,
	prop: string,
}

local rgb = Color3.fromRGB

local list: { Upgrade } = {
	{ key = "Power", name = "Bonker", blurb = "Hit harder: more coins, and you crack richer treasure", start = 1, step = 0, times = 1.3, max = 19, cost = 60, growth = 2.7, unit = "x%.1f power", color = rgb(255, 104, 78), prop = "Drumstick" },
	{ key = "Sack", name = "Big Stack", blurb = "Carry more at once. Big stacks pay much more", start = 3, step = 1, max = 7, cost = 150, growth = 5, unit = "%d treasures", color = rgb(255, 176, 44), prop = "Pouch" },
	{ key = "Spring", name = "Springy Boots", blurb = "Bounce higher and lock on from further away", start = 100, step = 6, max = 12, cost = 90, growth = 2.1, unit = "%d%% bounce", color = rgb(96, 206, 72), prop = "Sock" },
	{ key = "Speed", name = "Quick Feet", blurb = "Run and climb faster. Outrun him!", start = 100, step = 4, max = 12, cost = 80, growth = 2.1, unit = "%d%% speed", color = rgb(58, 172, 255), prop = "Watch" },
	{ key = "Glider", name = "Silk Glider", blurb = "Fly your haul home faster", start = 100, step = 6, max = 12, cost = 100, growth = 2, unit = "%d%% wind", color = rgb(192, 100, 255), prop = "Brooch" },
}

-- What you swing. It gets sillier as it gets stronger.
export type Weapon = { level: number, name: string, look: string, prop: string? }
local weapons: { Weapon } = {
	{ level = 1, name = "Wooden Spoon", look = "spoon" },
	{ level = 3, name = "Frying Pan", look = "pan" },
	{ level = 5, name = "Squeaky Mallet", look = "mallet" },
	{ level = 8, name = "Giant Drumstick", look = "prop", prop = "Drumstick" },
	{ level = 11, name = "Iron Anvil", look = "anvil" },
	{ level = 14, name = "Royal Sceptre", look = "prop", prop = "Sceptre" },
	{ level = 17, name = "Star Hammer", look = "star" },
}

local Upgrades = { list = list, weapons = weapons }

local byKey: { [string]: Upgrade } = {}
for _, upgrade in list do
	byKey[upgrade.key] = upgrade
end

function Upgrades.get(key: any): Upgrade?
	return if type(key) == "string" then byKey[key] else nil
end

function Upgrades.level(player: Player, upgrade: Upgrade): number
	return player:GetAttribute(upgrade.key .. "Level") :: number? or 1
end

function Upgrades.effect(upgrade: Upgrade, level: number): number
	if upgrade.times then
		return upgrade.start * upgrade.times ^ (level - 1)
	end
	return upgrade.start + upgrade.step * (level - 1)
end

-- What this player has right now.
function Upgrades.value(player: Player, key: string): number
	return player:GetAttribute(key) :: number? or byKey[key].start
end

function Upgrades.weapon(level: number): Weapon
	local best = weapons[1]
	for _, weapon in weapons do
		if level >= weapon.level then
			best = weapon
		end
	end
	return best
end

-- How hard this player bonks, with everything added in.
function Upgrades.power(player: Player): number
	return Upgrades.value(player, "Power") * Levels.power(Levels.of(player)) * Powers.times(player, "Bonk")
		* (if Boosts.on(player, "Muscle") then Boosts.POWER else 1)
end

-- What an ordinary treasure is worth to somebody this strong. Prizes are counted in these, so they never go stale.
function Upgrades.wage(player: Player): number
	return (LootDefs.change(Upgrades.power(player)))
end

-- How many pieces fit on this player's head.
function Upgrades.stack(player: Player): number
	return math.min(12, Upgrades.value(player, "Sack") + Powers.total(player, "Sack"))
end

function Upgrades.speed(player: Player): number
	return Upgrades.value(player, "Speed") / 100 * Powers.times(player, "Speed")
end

function Upgrades.spring(player: Player): number
	return Upgrades.value(player, "Spring") / 100 * Powers.times(player, "Spring")
end

-- Price of the next level, or nil at the top.
function Upgrades.cost(upgrade: Upgrade, level: number): number?
	if level > upgrade.max then
		return nil
	end
	return math.round(upgrade.cost * upgrade.growth ^ (level - 1) / 5) * 5
end

return Upgrades
