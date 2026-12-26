--!strict
-- The upgrades: what they cost, what they do, how they read. Used by the shop on screen and by the server that sells them.

local Boosts = require(script.Parent.Boosts)

export type Upgrade = {
	key: string, -- also the player attribute that holds the current effect
	name: string,
	blurb: string,
	start: number,
	step: number, -- added per level
	max: number, -- how many times it can be bought
	cost: number,
	growth: number,
	unit: string,
	color: Color3,
	prop: string,
}

local rgb = Color3.fromRGB

local list: { Upgrade } = {
	{ key = "Strength", name = "Strength", blurb = "Haul and glide with heavier loot", start = 1, step = 0.5, max = 14, cost = 60, growth = 1.85, unit = "x%.1f lift", color = rgb(255, 104, 78), prop = "Signet" },
	{ key = "Speed", name = "Quick Feet", blurb = "Run and climb faster. Outrun fleas!", start = 100, step = 4, max = 12, cost = 75, growth = 1.9, unit = "%d%% speed", color = rgb(255, 176, 44), prop = "Watch" },
	{ key = "Grip", name = "Sticky Gloves", blurb = "Climb further before you slip", start = 100, step = 20, max = 12, cost = 70, growth = 1.85, unit = "%d grip", color = rgb(58, 172, 255), prop = "Thimble" },
	{ key = "Quiet", name = "Quiet Boots", blurb = "Make less noise", start = 0, step = 5, max = 12, cost = 80, growth = 1.85, unit = "-%d%% noise", color = rgb(96, 206, 72), prop = "Buckle" },
	{ key = "Glider", name = "Silk Glider", blurb = "Fly faster and further", start = 100, step = 5, max = 12, cost = 100, growth = 1.85, unit = "%d%% wind", color = rgb(192, 100, 255), prop = "Brooch" },
}

local Upgrades = { list = list }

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
	return upgrade.start + upgrade.step * (level - 1)
end

-- What this player has right now.
function Upgrades.value(player: Player, key: string): number
	return player:GetAttribute(key) :: number? or byKey[key].start
end

-- Lifting power with any boost added in.
function Upgrades.strength(player: Player): number
	return Upgrades.value(player, "Strength") + (if Boosts.on(player, "Muscle") then Boosts.STRENGTH else 0)
end

-- Share of the usual noise this player makes.
function Upgrades.loudness(player: Player): number
	return (1 - Upgrades.value(player, "Quiet") / 100) * (if Boosts.on(player, "Slippers") then Boosts.HUSH else 1)
end

-- Price of the next level, or nil at the top.
function Upgrades.cost(upgrade: Upgrade, level: number): number?
	if level > upgrade.max then
		return nil
	end
	return math.round(upgrade.cost * upgrade.growth ^ (level - 1) / 5) * 5
end

return Upgrades
