--!strict
-- Where things are on the island. The server measures against these; each client builds the scenery from them.

local Island = {}

Island.CENTRE = Vector3.new(0, 0, -95)
Island.RADIUS = 232 -- past this is water, and water bounces you back

Island.BANK = Vector3.new(0, 0.5, -205)
Island.BANK_RADIUS = 15
Island.PAD = Vector3.new(38, 0.5, -205) -- the upgrade stall
Island.PORTAL = Vector3.new(50, 0.5, -160) -- the way into his dreams
Island.BOARD = Vector3.new(-48, 0, -164) -- tonight's best thieves
-- Bouncy mushrooms, on the way from the camp to wherever he is stamping about
Island.MUSHROOMS = {
	Vector3.new(-62, 0, -128), Vector3.new(62, 0, -128), Vector3.new(-118, 0, -78), Vector3.new(118, 0, -78),
	Vector3.new(-128, 0, 2), Vector3.new(128, 0, 2), Vector3.new(-72, 0, 66), Vector3.new(72, 0, 66),
}
Island.MUSHROOM_WIDE = 15 -- across the cap
Island.DREAM = Vector3.new(0, 640, 520) -- where the Dream Dash floats
Island.CAMP_SPAWN = CFrame.lookAt(Vector3.new(-9, 4, -186), Vector3.new(0, 4, 0))

-- The display: three rows of six, each row a step higher than the one in front.
local SHELF = Vector3.new(-40, 1.6, -234)
Island.SHELF_SLOTS = 18
Island.SHELF_STEP = 3.2

-- Middle of the top of one plinth.
function Island.plinth(slot: number): Vector3
	local index = (slot - 1) % Island.SHELF_SLOTS
	local row = index // 6
	return SHELF + Vector3.new((index % 6) * 16, row * Island.SHELF_STEP, -row * 11)
end

-- How far a point is past the shore. Negative on land.
function Island.pastShore(at: Vector3): number
	return ((at - Island.CENTRE) * Vector3.new(1, 0, 1)).Magnitude - Island.RADIUS
end

-- The same point, moved back onto dry land if it was in the water.
function Island.ashore(at: Vector3, margin: number): Vector3
	local out = (at - Island.CENTRE) * Vector3.new(1, 0, 1)
	local limit = Island.RADIUS - margin
	if out.Magnitude <= limit then
		return at
	end
	local kept = Island.CENTRE + out.Unit * limit
	return Vector3.new(kept.X, at.Y, kept.Z)
end

return Island
