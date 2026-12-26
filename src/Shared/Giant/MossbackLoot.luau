--!strict
-- Where Old Mossback keeps its treasure. Each spot is found by a ray against the "Slump" pose, so loot always sits
-- on the surface even when the body's shape changes.

export type Spot = { id: string, kind: string, from: Vector3, toward: Vector3 }

local DOWN = Vector3.new(0, -1, 0)
local BACK = Vector3.new(0, 0, 1) -- from the camp towards the giant

local spots: { Spot } = {
	{ id = "PalmCoin", kind = "Coin", from = Vector3.new(-48, 130, -100), toward = DOWN },
	{ id = "PalmThimble", kind = "Thimble", from = Vector3.new(-62, 130, -96), toward = DOWN },
	{ id = "HandSignet", kind = "Signet", from = Vector3.new(97, 60, -54), toward = DOWN },
	{ id = "BootBuckleL", kind = "Buckle", from = Vector3.new(-32, 66, -84), toward = DOWN },
	{ id = "BootBuckleR", kind = "Buckle", from = Vector3.new(32, 110, -88), toward = DOWN },
	{ id = "Pouch", kind = "Pouch", from = Vector3.new(-33, 60, -66), toward = BACK },
	{ id = "Watch", kind = "Watch", from = Vector3.new(24, 57, -62), toward = BACK },
	{ id = "Medallion", kind = "BeltBuckle", from = Vector3.new(0, 39, -90), toward = BACK },
	{ id = "BeadL", kind = "Bead", from = Vector3.new(-13, 128, -120), toward = BACK },
	{ id = "BeadR", kind = "Bead", from = Vector3.new(12, 112, -120), toward = BACK },
	{ id = "Comb", kind = "Comb", from = Vector3.new(-10, 146, -120), toward = BACK },
	{ id = "BroochL", kind = "Brooch", from = Vector3.new(-58, 260, 6), toward = DOWN },
	{ id = "BroochR", kind = "Brooch", from = Vector3.new(58, 260, 6), toward = DOWN },
	{ id = "EarringL", kind = "Earring", from = Vector3.new(-90, 164, -3), toward = Vector3.xAxis },
	{ id = "EarringR", kind = "Earring", from = Vector3.new(90, 164, 2), toward = -Vector3.xAxis },
	{ id = "GemL", kind = "Gem", from = Vector3.new(-17, 330, 14), toward = DOWN },
	{ id = "GemR", kind = "Gem", from = Vector3.new(17, 330, 14), toward = DOWN },
	{ id = "Jewel", kind = "Jewel", from = Vector3.new(0, 330, -26), toward = DOWN },
}

return spots
