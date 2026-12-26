--!strict
-- Every kind of loot. Weight is in "people of starting strength".
-- `size` is the space it takes up lying where it is found: X and Z on the surface, Y sticking out of it.

local Levels = require(script.Parent.Parent.Levels)
local Variants = require(script.Parent.Variants)

export type LootDef = {
	name: string,
	zone: string, -- where it is found, which decides the level you need
	level: number,
	size: Vector3,
	rarity: string, -- a key of Look.RARITY
	weight: number,
	value: number,
	xp: number,
	tough: number, -- pry progress needed; a perfect release gives 2
	window: number, -- how forgiving the timing is; 1 is normal
	odds: number, -- share of the spots in its zone
	awakeOnly: boolean?, -- only comes loose while the giant is standing
	proud: number, -- how far its middle sits off the surface while stuck, as a share of its height
}

local TOUGH = { Common = 2, Uncommon = 3, Rare = 4, Epic = 5, Legendary = 6, Mythic = 8 }
local WINDOW = { Common = 1.15, Uncommon = 1, Rare = 0.86, Epic = 0.74, Legendary = 0.64, Mythic = 0.56 }
local ODDS = { Common = 6, Uncommon = 4, Rare = 2.4, Epic = 1.1, Legendary = 0.5, Mythic = 0 }
local XP = { Common = 1, Uncommon = 1.25, Rare = 1.7, Epic = 2.6, Legendary = 4.5, Mythic = 12 }

local defs: { [string]: LootDef } = {}

local function loot(kind: string, zone: string, name: string, rarity: string, size: Vector3, weight: number, value: number): LootDef
	local where = Levels.zone(zone)
	local def: LootDef = {
		name = name, zone = zone, level = where.level, rarity = rarity, size = size, weight = weight, value = value,
		xp = math.round(where.xp * (XP :: any)[rarity]), tough = (TOUGH :: any)[rarity], window = (WINDOW :: any)[rarity],
		odds = (ODDS :: any)[rarity], proud = 0.36,
	}
	defs[kind] = def
	return def
end

-- Hands: what it dropped, or was fiddling with
loot("Coin", "Hand", "Giant's Coin", "Common", Vector3.new(6.4, 2.4, 6.4), 1, 30)
loot("Thimble", "Hand", "Thimble", "Common", Vector3.new(6, 4.3, 6), 1, 35)
loot("Button", "Hand", "Loose Button", "Common", Vector3.new(7, 1.8, 7), 1, 40)
loot("Marble", "Hand", "Lucky Marble", "Uncommon", Vector3.new(6, 6, 6), 1, 70)
loot("Signet", "Hand", "Signet Ring", "Rare", Vector3.new(8.6, 10.6, 7.2), 1.5, 130)
loot("Pearl", "Hand", "Lost Pearl", "Epic", Vector3.new(6.4, 6.4, 6.4), 1.5, 260)

-- Boots
loot("Florin", "Boot", "Silver Florin", "Common", Vector3.new(7.2, 2.7, 7.2), 1, 85)
loot("Buckle", "Boot", "Boot Buckle", "Common", Vector3.new(9.5, 3.6, 11.2), 1.5, 90)
loot("Sock", "Boot", "Stinky Sock", "Uncommon", Vector3.new(4.4, 9.8, 9.9), 1, 130)
loot("Domino", "Boot", "Lost Domino", "Uncommon", Vector3.new(7, 3.4, 11.7), 1.5, 150)
loot("Boat", "Boot", "Toy Boat", "Rare", Vector3.new(9.6, 11.6, 6.6), 2, 260)
loot("Pouch", "Boot", "Hidden Purse", "Epic", Vector3.new(6.2, 6.6, 6), 2, 480)
loot("Topaz", "Boot", "Heel Topaz", "Legendary", Vector3.new(9.5, 9.3, 6.4), 2.5, 950)

-- Belt
loot("Keys", "Belt", "Giant's Keys", "Common", Vector3.new(9.9, 3, 10.5), 2, 270)
loot("Canteen", "Belt", "Water Canteen", "Uncommon", Vector3.new(8.8, 5.6, 9.6), 2, 380)
loot("Spyglass", "Belt", "Spyglass", "Rare", Vector3.new(5, 5, 12.8), 2.5, 640)
loot("BeltBuckle", "Belt", "Belt Medallion", "Epic", Vector3.new(15, 7, 11.5), 3, 1250)
loot("Emerald", "Belt", "Belt Emerald", "Legendary", Vector3.new(10.2, 10, 6.9), 3, 2500)

-- Pockets
loot("Toffee", "Pocket", "Pocket Toffee", "Common", Vector3.new(4.2, 4.3, 13), 2, 720)
loot("Compass", "Pocket", "Brass Compass", "Uncommon", Vector3.new(9, 4, 7), 2.5, 1000)
loot("Watch", "Pocket", "Pocket Watch", "Rare", Vector3.new(8.6, 6, 11), 3, 1700)
loot("MusicBox", "Pocket", "Music Box", "Epic", Vector3.new(7.3, 10, 9.7), 3.5, 3200)
loot("Amethyst", "Pocket", "Secret Amethyst", "Legendary", Vector3.new(10.6, 10.4, 7.1), 3.5, 6400)

-- Beard Forest: whatever it had for dinner, and whoever moved in since
loot("Fork", "Beard", "Lost Fork", "Common", Vector3.new(4.5, 3.2, 15.5), 2.5, 1900)
loot("Bead", "Beard", "Beard Bead", "Common", Vector3.new(5.6, 6.3, 5.6), 2, 1800)
loot("Drumstick", "Beard", "Old Drumstick", "Uncommon", Vector3.new(9.4, 10.3, 9), 3, 2600)
loot("Nest", "Beard", "Cosy Nest", "Rare", Vector3.new(12.6, 8.3, 11.4), 3.5, 4300)
loot("Comb", "Beard", "Beard Comb", "Epic", Vector3.new(12.4, 3.7, 14.2), 4, 8200)
loot("Brooch", "Beard", "Sunflower Brooch", "Legendary", Vector3.new(9.8, 3.8, 10), 4, 16000)

-- Ear Caves
loot("Candle", "Ear", "Earwax Candle", "Common", Vector3.new(8, 10.8, 8), 3, 4600)
loot("Harmonica", "Ear", "Harmonica", "Uncommon", Vector3.new(11, 6.1, 8.1), 3.5, 6500)
loot("Glasses", "Ear", "Reading Glasses", "Rare", Vector3.new(15.5, 8, 7), 4, 11000)
loot("Tooth", "Ear", "Gold Tooth", "Epic", Vector3.new(8.4, 9.7, 8.4), 5, 21000)
loot("MoonRing", "Ear", "Moon Ring", "Epic", Vector3.new(9.4, 11.6, 7.9), 4.5, 19000)
loot("Earring", "Ear", "Sapphire Earring", "Legendary", Vector3.new(9.4, 3.1, 14.5), 5, 40000)

-- The Crown
loot("Sapphire", "Crown", "Crown Sapphire", "Rare", Vector3.new(11, 10.8, 7.4), 4.5, 26000)
loot("SilverGoblet", "Crown", "Silver Goblet", "Rare", Vector3.new(10.6, 11.5, 10.5), 4.5, 28000)
loot("Goblet", "Crown", "King's Goblet", "Epic", Vector3.new(11.5, 12.5, 11.4), 5, 48000)
loot("Gem", "Crown", "Crown Ruby", "Legendary", Vector3.new(12, 11.8, 8), 5.5, 90000)
loot("Sceptre", "Crown", "Royal Sceptre", "Legendary", Vector3.new(9.4, 5.8, 18.8), 5.5, 105000)

-- The one everyone can see from the camp
local jewel = loot("Jewel", "Crown", "The Crown Jewel", "Mythic", Vector3.new(18, 13.6, 17.9), 7, 500000)
jewel.awakeOnly, jewel.level = true, Levels.JEWEL

-- Falls out of its pockets when it stands up. Anyone can pick it up; its value grows with the robber who banks it.
local change = loot("Change", "Hand", "Pocket Change", "Common", Vector3.new(5.6, 2.1, 5.6), 1, 60)
change.odds = 0

-- Flat pieces lie on top of the cloth or hair instead of being half buried in it.
for _, kind in { "Coin", "Florin", "Change", "Button", "Buckle", "Domino", "BeltBuckle", "Brooch", "Compass", "Keys", "Fork", "Nest", "Sceptre", "Canteen" } do
	defs[kind].proud = 0.5
end
defs.Watch.proud, defs.Earring.proud, defs.Bead.proud, defs.Comb.proud = 0.6, 0.6, 0.75, 1.1

-- The very first piece is as kind as it gets.
defs.Coin.tough, defs.Coin.window, defs.Coin.xp = 1, 1.4, 15

local LootDefs = { all = defs }

-- Everything there is to find, in the order of the climb. Pocket change doesn't count.
LootDefs.book = {} :: { string }
for kind in defs do
	if kind ~= "Change" then
		table.insert(LootDefs.book, kind)
	end
end
table.sort(LootDefs.book, function(a, b)
	local da, db = defs[a], defs[b]
	local oa, ob = Levels.order(da.zone), Levels.order(db.zone)
	return if oa ~= ob then oa < ob else da.value < db.value
end)

function LootDefs.inZone(zone: string): { string }
	local list = {}
	for _, kind in LootDefs.book do
		if defs[kind].zone == zone then
			table.insert(list, kind)
		end
	end
	return list
end

-- Something for an empty spot: mostly ordinary, now and then a treasure.
function LootDefs.pick(zone: string, random: Random): string
	local list = LootDefs.inZone(zone)
	local total = 0
	for _, kind in list do
		total += defs[kind].odds
	end
	local at = random:NextNumber() * total
	for _, kind in list do
		at -= defs[kind].odds
		if at < 0 then
			return kind
		end
	end
	return list[1]
end

-- What this very piece is worth, before anyone's bonuses.
function LootDefs.worth(kind: string, variant: string?): (number, number)
	local def, special = defs[kind], Variants.get(variant)
	return def.value * (if special then special.pay else 1), def.xp * (if special then special.xp else 1)
end

-- Pocket change is worth picking up at any level.
function LootDefs.change(level: number): (number, number)
	local zone = Levels.best(level)
	return defs[LootDefs.inZone(zone.key)[1]].value, zone.xp
end

function LootDefs.weight(kind: string, variant: string?): number
	local special = Variants.get(variant)
	return defs[kind].weight * (if special then special.weight else 1)
end

return LootDefs
