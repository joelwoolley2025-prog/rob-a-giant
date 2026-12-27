--!strict
-- What treasure is for. Every kind has a power, and you wear a few of them at a time. Better treasure is stronger, and
-- stealing the same thing again polishes it: more stars, more power. The server and the screen both work it out from
-- the same attributes, so what the window says is what you get.

local Levels = require(script.Parent.Levels)
local Look = require(script.Parent.Look)
local LootDefs = require(script.Parent.Loot.LootDefs)

export type Power = {
	key: string,
	name: string,
	words: string, -- %s is how much
	base: number, -- for a Common with one star
	unit: string,
	whole: boolean?, -- rounded down, for things that come in ones
	color: Color3,
}

local rgb = Color3.fromRGB

local list: { Power } = {
	{ key = "Bonk", name = "Bonk", words = "+%s bonk power", base = 12, unit = "%", color = rgb(255, 104, 78) },
	{ key = "Coins", name = "Coins", words = "+%s coins", base = 12, unit = "%", color = rgb(255, 200, 61) },
	{ key = "Speed", name = "Speed", words = "+%s running speed", base = 6, unit = "%", color = rgb(255, 160, 44) },
	{ key = "Spring", name = "Spring", words = "+%s bounce", base = 8, unit = "%", color = rgb(118, 220, 92) },
	{ key = "Reach", name = "Reach", words = "+%s lock-on reach", base = 9, unit = "%", color = rgb(84, 190, 255) },
	{ key = "Dizzy", name = "Dizzy", words = "+%s dizziness", base = 9, unit = "%", color = rgb(204, 122, 255) },
	{ key = "Luck", name = "Luck", words = "%s chance to be paid twice", base = 7, unit = "%", color = rgb(255, 128, 196) },
	{ key = "Chain", name = "Chain", words = "Chains last %s longer", base = 18, unit = "%", color = rgb(255, 146, 51) },
	{ key = "Wings", name = "Wings", words = "+%s gliding speed", base = 9, unit = "%", color = rgb(150, 226, 255) },
	{ key = "Sack", name = "Sack", words = "Carry %s more", base = 1, unit = "", whole = true, color = rgb(214, 146, 82) },
	{ key = "Shield", name = "Shield", words = "Shrug off hits %s sooner", base = 40, unit = "%", color = rgb(140, 170, 255) },
}

local RARE = { Common = 1, Uncommon = 1.4, Rare = 2, Epic = 2.8, Legendary = 4, Mythic = 7 }
local STARS = { 1, 3, 8, 20, 50 } -- how many of the same thing each star takes
local PER_STAR = 0.35
local SHIELD = 34 -- seconds between shrugs at 0%

local OF: { [string]: string } = {
	Coin = "Coins", Thimble = "Shield", Button = "Speed", Marble = "Spring", Signet = "Bonk", Pearl = "Luck",
	Florin = "Coins", Buckle = "Shield", Sock = "Speed", Domino = "Chain", Boat = "Wings", Pouch = "Sack", Topaz = "Bonk",
	Keys = "Luck", Canteen = "Speed", Spyglass = "Reach", BeltBuckle = "Dizzy", Emerald = "Coins",
	Toffee = "Chain", Compass = "Wings", Watch = "Speed", MusicBox = "Chain", Amethyst = "Spring",
	Fork = "Bonk", Bead = "Luck", Drumstick = "Dizzy", Nest = "Sack", Comb = "Spring", Brooch = "Shield",
	Candle = "Reach", Harmonica = "Dizzy", Glasses = "Reach", Tooth = "Bonk", MoonRing = "Spring", Earring = "Luck",
	Sapphire = "Wings", SilverGoblet = "Sack", Goblet = "Coins", Gem = "Bonk", Sceptre = "Dizzy", Jewel = "Coins",
}

local Powers = { list = list, STARS = STARS }

local byKey: { [string]: Power } = {}
for _, power in list do
	byKey[power.key] = power
end

function Powers.of(kind: string): Power
	return byKey[OF[kind] or "Coins"]
end

-- 0 if you have never banked one.
function Powers.stars(count: number): number
	local stars = 0
	for index, need in STARS do
		if count >= need then
			stars = index
		end
	end
	return stars
end

-- How many more it takes for the next star, or nil at the top.
function Powers.nextStar(count: number): number?
	for _, need in STARS do
		if count < need then
			return need - count
		end
	end
	return nil
end

function Powers.amount(kind: string, stars: number): number
	local power = Powers.of(kind)
	local much = power.base * (RARE :: any)[LootDefs.all[kind].rarity] * (1 + PER_STAR * (math.max(1, stars) - 1))
	return if power.whole then math.floor(much) else math.round(much)
end

function Powers.words(kind: string, stars: number): string
	local power = Powers.of(kind)
	if power.key == "Shield" then
		return string.format("Shrug off a hit every %ds", math.round(SHIELD / (1 + Powers.amount(kind, stars) / 100)))
	end
	return string.format(power.words, tostring(Powers.amount(kind, stars)) .. power.unit)
end

function Powers.found(player: Player, kind: string): number
	return player:GetAttribute("Found_" .. kind) :: number? or 0
end

-- What this player is wearing, in the order they put it on.
function Powers.worn(player: Player): { string }
	local text = player:GetAttribute("Worn") :: string? or ""
	local out = {}
	for _, kind in string.split(text, ",") do
		if OF[kind] and #out < Levels.slots(Levels.of(player)) then
			table.insert(out, kind)
		end
	end
	return out
end

-- Everything worn that does the same thing adds up.
function Powers.total(player: Player, key: string): number
	local total = 0
	for _, kind in Powers.worn(player) do
		if OF[kind] == key then
			total += Powers.amount(kind, Powers.stars(Powers.found(player, kind)))
		end
	end
	return total
end

-- 1.25 for "+25%".
function Powers.times(player: Player, key: string): number
	return 1 + Powers.total(player, key) / 100
end

-- Seconds between shrugged-off hits, or nil without a shield.
function Powers.shieldEvery(player: Player): number?
	local much = Powers.total(player, "Shield")
	return if much > 0 then SHIELD / (1 + much / 100) else nil
end

Powers.rarity = function(kind: string): Look.Rarity
	return Look.RARITY[LootDefs.all[kind].rarity]
end

return Powers
