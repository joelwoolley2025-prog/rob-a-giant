--!strict
-- Short boosts that make stealing easier for a while. Sold for a few Robux, and handed out free when a new part of the
-- giant opens, so everybody gets to use every one of them.
-- Time only runs while you are playing: what is left is saved with you.

export type Boost = {
	key: string,
	name: string,
	blurb: string, -- exactly what it does
	minutes: number,
	product: number, -- developer product id. 0 until the producer has created it; it can't be bought until then
	color: Color3,
	prop: string,
	gives: { string }?, -- a bundle of other boosts
}

local rgb = Color3.fromRGB

local list: { Boost } = {
	{ key = "Muscle", name = "Giant Muscles", blurb = "+3 strength. Heavy loot feels light.", minutes = 10, product = 0, color = rgb(255, 112, 86), prop = "Signet" },
	{ key = "Nimble", name = "Nimble Fingers", blurb = "The pry timing window is twice as wide.", minutes = 10, product = 0, color = rgb(74, 190, 255), prop = "Thimble" },
	{ key = "Slippers", name = "Fluffy Slippers", blurb = "You make 75% less noise.", minutes = 10, product = 0, color = rgb(255, 128, 196), prop = "Sock" },
	{ key = "Spray", name = "Flea Spray", blurb = "Fleas leave you alone.", minutes = 10, product = 0, color = rgb(118, 220, 92), prop = "Canteen" },
	{ key = "Kit", name = "Master Thief Kit", blurb = "All four boosts at once.", minutes = 15, product = 0, color = rgb(255, 186, 48), prop = "Jewel", gives = { "Muscle", "Nimble", "Slippers", "Spray" } },
}

local Boosts = { list = list, STRENGTH = 3, EASE = 2, HUSH = 0.25, GIFT_MINUTES = 4 }

local byKey: { [string]: Boost } = {}
for _, boost in list do
	byKey[boost.key] = boost
end

function Boosts.get(key: any): Boost?
	return if type(key) == "string" then byKey[key] else nil
end

function Boosts.fromProduct(id: number): Boost?
	for _, boost in list do
		if boost.product ~= 0 and boost.product == id then
			return boost
		end
	end
	return nil
end

-- Seconds left on a boost. The server publishes when it ends, on the shared clock.
function Boosts.left(player: Player, key: string): number
	local ends = player:GetAttribute("Boost_" .. key) :: number?
	return if ends then math.max(0, ends - workspace:GetServerTimeNow()) else 0
end

function Boosts.on(player: Player, key: string): boolean
	return Boosts.left(player, key) > 0
end

-- How many times wider than usual this player's pry timing is.
function Boosts.ease(player: Player): number
	return if Boosts.on(player, "Nimble") then Boosts.EASE else 1
end

return Boosts
