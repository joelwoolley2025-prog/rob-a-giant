--!strict
-- The upgrades: what they cost, what they do, how they read. Used by the shop on screen and by the server that sells them.

export type Upgrade = {
	key: string, -- also the player attribute that holds the current effect
	name: string,
	blurb: string,
	start: number,
	step: number, -- added per level
	max: number,
	cost: number,
	growth: number,
	unit: string,
	color: Color3,
	prop: string,
}

local rgb = Color3.fromRGB

local list: { Upgrade } = {
	{ key = "Strength", name = "Strength", blurb = "Haul heavy loot faster", start = 1, step = 0.5, max = 6, cost = 60, growth = 2.1, unit = "x%.1f lift", color = rgb(255, 122, 92), prop = "Signet" },
	{ key = "Grip", name = "Sticky Gloves", blurb = "Climb further before you slip", start = 100, step = 30, max = 5, cost = 80, growth = 2, unit = "%d grip", color = rgb(84, 190, 255), prop = "Thimble" },
	{ key = "Quiet", name = "Quiet Boots", blurb = "Make less noise", start = 0, step = 12, max = 5, cost = 90, growth = 2, unit = "-%d%% noise", color = rgb(122, 214, 96), prop = "Buckle" },
	{ key = "Glider", name = "Silk Glider", blurb = "Fly faster and further", start = 100, step = 12, max = 5, cost = 120, growth = 2.1, unit = "%d%% speed", color = rgb(204, 122, 255), prop = "Brooch" },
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

-- Price of the next level, or nil at the top.
function Upgrades.cost(upgrade: Upgrade, level: number): number?
	if level > upgrade.max then
		return nil
	end
	return math.round(upgrade.cost * upgrade.growth ^ (level - 1) / 5) * 5
end

return Upgrades
