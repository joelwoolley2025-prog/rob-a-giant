--!strict
-- Every kind of loot. Weight is in "people of starting strength".

export type LootDef = {
	name: string,
	size: Vector3,
	shape: Enum.PartType?,
	color: Color3,
	weight: number,
	value: number,
	tough: number, -- pry progress needed; a perfect release gives 2
	awakeOnly: boolean?, -- only comes loose while the giant is standing
}

local GOLD = Color3.fromRGB(255, 200, 61)
local PALE = Color3.fromRGB(255, 226, 150)

local defs: { [string]: LootDef } = {
	Coin = { name = "Giant's Coin", size = Vector3.new(6, 1.4, 6), color = GOLD, weight = 1, value = 30, tough = 1 },
	Thimble = { name = "Thimble", size = Vector3.new(4, 5, 4), color = PALE, weight = 1, value = 45, tough = 2 },
	Signet = { name = "Signet Ring", size = Vector3.new(9, 5, 9), color = GOLD, weight = 2, value = 140, tough = 2 },
	Buckle = { name = "Boot Buckle", size = Vector3.new(11, 3, 9), color = PALE, weight = 2, value = 160, tough = 2 },
	Pouch = { name = "Coin Pouch", size = Vector3.new(5, 6, 5), color = GOLD, weight = 1, value = 110, tough = 2 },
	Watch = { name = "Pocket Watch", size = Vector3.new(11, 4, 11), color = GOLD, weight = 2, value = 300, tough = 3 },
	BeltBuckle = { name = "Belt Medallion", size = Vector3.new(15, 4, 13), color = GOLD, weight = 3, value = 520, tough = 4 },
	Bead = { name = "Beard Bead", size = Vector3.new(5, 5, 5), shape = Enum.PartType.Ball, color = PALE, weight = 1, value = 170, tough = 2 },
	Comb = { name = "Beard Comb", size = Vector3.new(16, 3, 8), color = GOLD, weight = 2, value = 420, tough = 3 },
	Brooch = { name = "Shoulder Brooch", size = Vector3.new(9, 3, 9), color = PALE, weight = 2, value = 340, tough = 3 },
	Earring = { name = "Earring", size = Vector3.new(8, 4, 12), color = GOLD, weight = 2, value = 600, tough = 4 },
	Gem = { name = "Crown Gem", size = Vector3.new(9, 9, 9), color = GOLD, weight = 3, value = 1100, tough = 4 },
	Jewel = { name = "The Crown Jewel", size = Vector3.new(16, 8, 16), color = GOLD, weight = 4, value = 4000, tough = 3, awakeOnly = true },
	Change = { name = "Pocket Change", size = Vector3.new(6, 1.4, 6), color = GOLD, weight = 1, value = 90, tough = 1 },
}

return defs
