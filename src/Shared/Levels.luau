--!strict
-- The ladder every player climbs: how much XP each level takes, and what each level gives.
-- Nothing on the giant is ever locked. The higher up he keeps something, the tougher it is to crack, that's all.

export type Zone = {
	key: string, -- matches `zone` on the giant's parts
	name: string,
	tough: number, -- bonk power it takes to crack an ordinary piece from here
	xp: number, -- for banking one
	flea: number, -- how fast the fleas that live here run
	color: Color3,
	prop: string, -- the treasure that stands for it
}

local rgb = Color3.fromRGB

local zones: { Zone } = {
	{ key = "Hand", name = "Hands", tough = 2, xp = 5, flea = 0, color = rgb(255, 170, 110), prop = "Coin" },
	{ key = "Boot", name = "Boots", tough = 3.5, xp = 10, flea = 17.5, color = rgb(214, 128, 70), prop = "Buckle" },
	{ key = "Belt", name = "Belt", tough = 8, xp = 24, flea = 19.5, color = rgb(190, 108, 255), prop = "BeltBuckle" },
	{ key = "Pocket", name = "Pockets", tough = 18, xp = 50, flea = 21, color = rgb(66, 170, 255), prop = "Watch" },
	{ key = "Beard", name = "Beard Forest", tough = 40, xp = 105, flea = 23, color = rgb(110, 214, 82), prop = "Comb" },
	{ key = "Ear", name = "Ear Caves", tough = 90, xp = 225, flea = 25, color = rgb(255, 124, 150), prop = "Earring" },
	{ key = "Crown", name = "The Crown", tough = 200, xp = 480, flea = 27, color = rgb(255, 196, 56), prop = "Gem" },
}

-- What reaching a level gives you, besides coins and a little more power
export type Reward = { level: number, name: string, slots: number?, gift: string? }
local rewards: { Reward } = {
	{ level = 3, name = "a free boost", gift = "Muscle" },
	{ level = 5, name = "a 2nd power slot", slots = 2 },
	{ level = 8, name = "a free boost", gift = "Nimble" },
	{ level = 12, name = "a 3rd power slot", slots = 3 },
	{ level = 16, name = "a free boost", gift = "Slippers" },
	{ level = 20, name = "a 4th power slot", slots = 4 },
	{ level = 25, name = "every boost, free", gift = "Kit" },
	{ level = 30, name = "a 5th power slot", slots = 5 },
}

local Levels = { zones = zones, rewards = rewards, MAX = 60, SLOTS = 5 }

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
	return math.round(30 * 1.26 ^ (level - 1) / 5) * 5
end

function Levels.of(player: Player): number
	return player:GetAttribute("Level") :: number? or 1
end

-- Every level makes every bonk a little stronger.
function Levels.power(level: number): number
	return 1 + 0.03 * (level - 1)
end

-- How many treasures you can wear at once.
function Levels.slots(level: number): number
	local slots = 1
	for _, reward in rewards do
		if reward.slots and level >= reward.level then
			slots = reward.slots
		end
	end
	return slots
end

-- The richest part somebody this strong can crack in a few bonks.
function Levels.reach(power: number): Zone
	local best = zones[1]
	for _, zone in zones do
		if zone.tough <= power * 3 then
			best = zone
		end
	end
	return best
end

function Levels.rewardAt(level: number): Reward?
	for _, reward in rewards do
		if reward.level == level then
			return reward
		end
	end
	return nil
end

-- The next thing worth levelling up for: the level, and what it brings.
function Levels.goal(level: number): (number?, string)
	for _, reward in rewards do
		if reward.level > level then
			return reward.level, reward.name
		end
	end
	return nil, "Steal the Crown Jewel!"
end

return Levels
