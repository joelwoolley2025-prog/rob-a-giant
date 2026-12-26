--!strict
-- Where Old Mossback keeps its treasure. What turns up in a spot is drawn from its zone's list each time it refills.
-- Each spot is found by a ray against the "Slump" pose, so loot always sits on the surface even when the body changes.

-- `kind` pins a spot to one piece for good.
export type Spot = { id: string, zone: string, kind: string?, from: Vector3, toward: Vector3 }

local DOWN = Vector3.new(0, -1, 0)
local BACK = Vector3.new(0, 0, 1) -- from the camp towards the giant
local FRONT = -BACK
local LEFT, RIGHT = -Vector3.xAxis, Vector3.xAxis

local spots: { Spot } = {}
local function spot(id: string, zone: string, from: Vector3, toward: Vector3, kind: string?)
	table.insert(spots, { id = id, zone = zone, from = from, toward = toward, kind = kind })
end

-- The first thing anyone sees is always the big gold coin.
spot("PalmCoin", "Hand", Vector3.new(-48, 130, -100), DOWN, "Coin")
spot("PalmL", "Hand", Vector3.new(-62, 130, -96), DOWN)
spot("PalmTip", "Hand", Vector3.new(-40, 130, -118), DOWN)
spot("PalmR", "Hand", Vector3.new(97, 60, -54), DOWN)
spot("WristR", "Hand", Vector3.new(84, 60, -44), DOWN)

spot("CuffL", "Boot", Vector3.new(-32, 66, -84), DOWN)
spot("ShinR", "Boot", Vector3.new(32, 110, -98), DOWN)
spot("CuffR", "Boot", Vector3.new(32, 110, -80), DOWN)
spot("BootSideR", "Boot", Vector3.new(130, 20, -115), LEFT)
spot("BootSideL", "Boot", Vector3.new(-130, 20, -115), RIGHT)

spot("Buckle", "Belt", Vector3.new(0, 39, -90), BACK)
spot("BeltL", "Belt", Vector3.new(-90, 39, 0), RIGHT)
spot("BeltR", "Belt", Vector3.new(90, 39, 0), LEFT)
spot("BeltFrontL", "Belt", Vector3.new(-30, 40, -60), BACK)

spot("BellyMid", "Pocket", Vector3.new(-6, 66, -66), BACK)
spot("BellyR", "Pocket", Vector3.new(90, 62, 4), LEFT)
spot("BellyL", "Pocket", Vector3.new(-90, 62, 4), RIGHT)
spot("PocketR", "Pocket", Vector3.new(24, 70, -66), BACK)

spot("BeardL", "Beard", Vector3.new(-13, 128, -120), BACK)
spot("BeardR", "Beard", Vector3.new(12, 112, -120), BACK)
spot("BeardTop", "Beard", Vector3.new(-10, 146, -120), BACK)
spot("ShoulderL", "Beard", Vector3.new(-58, 260, 6), DOWN)
spot("ShoulderR", "Beard", Vector3.new(58, 260, 6), DOWN)

spot("EarL", "Ear", Vector3.new(-90, 164, 4), RIGHT)
spot("EarR", "Ear", Vector3.new(90, 164, 2), LEFT)
spot("HeadBack", "Ear", Vector3.new(14, 164, 120), FRONT)
spot("HeadBackL", "Ear", Vector3.new(-14, 152, 120), FRONT)

spot("CrownL", "Crown", Vector3.new(-17, 330, 14), DOWN)
spot("CrownR", "Crown", Vector3.new(17, 330, 14), DOWN)
spot("CrownSide", "Crown", Vector3.new(20, 330, -12), DOWN)
spot("Jewel", "Crown", Vector3.new(0, 330, -26), DOWN, "Jewel")

return spots
