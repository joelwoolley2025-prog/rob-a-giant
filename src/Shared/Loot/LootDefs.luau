--!strict
-- Every kind of loot. Weight is in "people of starting strength".
-- `size` is the space it takes up lying where it is found: X and Z on the surface, Y sticking out of it.

export type LootDef = {
	name: string,
	size: Vector3,
	rarity: string, -- a key of Look.RARITY
	weight: number,
	value: number,
	tough: number, -- pry progress needed; a perfect release gives 2
	awakeOnly: boolean?, -- only comes loose while the giant is standing
	proud: number, -- how far its middle sits off the surface while stuck, as a share of its height
}

local function loot(name: string, rarity: string, size: Vector3, weight: number, value: number, tough: number, awakeOnly: boolean?): LootDef
	return { name = name, rarity = rarity, size = size, weight = weight, value = value, tough = tough, awakeOnly = awakeOnly, proud = 0.36 }
end

local defs: { [string]: LootDef } = {
	Coin = loot("Giant's Coin", "Common", Vector3.new(6.4, 2.4, 6.4), 1, 30, 1),
	Change = loot("Pocket Change", "Common", Vector3.new(5.6, 2.1, 5.6), 1, 90, 1),
	Thimble = loot("Thimble", "Common", Vector3.new(6, 4.3, 6), 1, 45, 2),
	Pouch = loot("Coin Pouch", "Uncommon", Vector3.new(6.2, 6.6, 6), 1, 110, 2),
	Bead = loot("Beard Bead", "Uncommon", Vector3.new(5.6, 6.3, 5.6), 1, 170, 2),
	Signet = loot("Signet Ring", "Uncommon", Vector3.new(8.6, 10.6, 7.2), 2, 140, 2),
	Buckle = loot("Boot Buckle", "Uncommon", Vector3.new(9.5, 3.6, 11.2), 2, 160, 2),
	Watch = loot("Pocket Watch", "Rare", Vector3.new(8.6, 6, 11), 2, 300, 3),
	Brooch = loot("Shoulder Brooch", "Rare", Vector3.new(9.8, 3.8, 10), 2, 340, 3),
	Comb = loot("Beard Comb", "Rare", Vector3.new(12.4, 3.7, 14.2), 2, 420, 3),
	BeltBuckle = loot("Belt Medallion", "Epic", Vector3.new(15, 7, 11.5), 3, 520, 4),
	Earring = loot("Earring", "Epic", Vector3.new(9.4, 3.1, 14.5), 2, 600, 4),
	Gem = loot("Crown Ruby", "Legendary", Vector3.new(12, 11.8, 8), 3, 1100, 4),
	Jewel = loot("The Crown Jewel", "Mythic", Vector3.new(18, 13.6, 17.9), 4, 4000, 3, true),
}

-- Flat pieces lie on top of the cloth or hair instead of being half buried in it.
for _, kind in { "Coin", "Change", "Buckle", "Brooch", "BeltBuckle" } do
	defs[kind].proud = 0.5
end
defs.Watch.proud, defs.Earring.proud, defs.Bead.proud, defs.Comb.proud = 0.6, 0.6, 0.75, 1.1

return defs
