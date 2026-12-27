--!strict
-- Giant #1. Sits slumped with its legs out towards the camp, one palm open on its knee.
-- Faces -Z. The parts here are what you climb, and what the server measures. MossbackLook adds everything decorative.

local GiantTypes = require(script.Parent.GiantTypes)

type PartDef = GiantTypes.PartDef
type Pose = GiantTypes.Pose

local function deg(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local OUT_L, OUT_R = Vector3.new(-1, -0.5, 0.4), Vector3.new(1, -0.5, 0.4)
local UP = Vector3.new(0, 1, -0.2)
local FORWARD = Vector3.new(0, 0.2, -1)

local poses: { [string]: Pose } = {
	-- Rest A: leaning back, legs straight out.
	Slump = {
		root = CFrame.new(0, 0, 0) * deg(4),
		belly = deg(8), chest = deg(-6), head = deg(-14, 6),
		handL = CFrame.new(-46, 74, -84) * deg(0, 14),
		handR = CFrame.new(92, 10, -34) * deg(0, -18),
		footL = CFrame.new(-34, 20, -116) * deg(72, 8),
		footR = CFrame.new(34, 20, -116) * deg(72, -8),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = UP, kneeR = UP,
	},
	-- Rest B: tipped to one side with a knee drawn up, so routes and gaps change.
	Curl = {
		root = CFrame.new(10, 0, 6) * deg(2, 10, -5),
		belly = deg(2, 0, -6), chest = deg(-8, 6, -4), head = deg(-12, -16, 8),
		handL = CFrame.new(-60, 52, -80) * deg(0, 24),
		handR = CFrame.new(76, 10, -72) * deg(0, 10),
		footL = CFrame.new(-40, 24, -70) * deg(0, 10),
		footR = CFrame.new(44, 20, -112) * deg(70, -20),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = UP, kneeR = UP,
	},
	Lean = {
		root = CFrame.new(0, 4, -10) * deg(-12),
		belly = deg(-6), chest = deg(-4), head = deg(16),
		handL = CFrame.new(-70, 40, -60) * deg(0, 14, 180),
		handR = CFrame.new(88, 14, -52) * deg(0, -10, 180),
		footL = CFrame.new(-34, 24, -72) * deg(0, 8),
		footR = CFrame.new(34, 24, -72) * deg(0, -8),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = UP, kneeR = UP,
	},
	Crouch = {
		root = CFrame.new(0, 58, -34) * deg(-20),
		belly = deg(-4), chest = deg(-2), head = deg(22),
		handL = CFrame.new(-74, 90, -92) * deg(-20, 14, 180),
		handR = CFrame.new(74, 90, -92) * deg(-20, -14, 180),
		footL = CFrame.new(-34, 24, -64) * deg(0, 8),
		footR = CFrame.new(34, 24, -64) * deg(0, -8),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	-- Up, hands out in front of him, ready to grab somebody
	Stand = {
		root = CFrame.new(0, 128, -52) * deg(-2),
		belly = deg(-2), chest = deg(-4), head = deg(-10),
		handL = CFrame.new(-66, 176, -112) * deg(-12, 10, 180),
		handR = CFrame.new(66, 176, -112) * deg(-12, -10, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	-- Everything below is written for his right hand or foot. GiantActs mirrors it for his left.
	Stomp = {
		root = CFrame.new(-8, 126, -48) * deg(5, 0, 4),
		belly = deg(0), chest = deg(-4), head = deg(-16),
		handL = CFrame.new(-104, 210, -70) * deg(0, 30, 180),
		handR = CFrame.new(104, 226, -80) * deg(20, -20, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(30, 72, -92) * deg(14, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	SlamUp = {
		root = CFrame.new(0, 120, -44) * deg(9, 12),
		belly = deg(4), chest = deg(6, 10), head = deg(-26, -16),
		handL = CFrame.new(-90, 150, -90) * deg(0, 20, 180),
		handR = CFrame.new(62, 336, -40) * deg(70, 0, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	SlamDown = {
		root = CFrame.new(0, 52, -6) * deg(-46, -8),
		belly = deg(-12), chest = deg(-8), head = deg(40, 6),
		handL = CFrame.new(-76, 40, -84) * deg(0, 20, 180),
		handR = CFrame.new(24, 4.5, -170) * deg(0, 4, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	ThrowBack = {
		root = CFrame.new(4, 124, -44) * deg(8, -18),
		belly = deg(4, -8), chest = deg(6, -14), head = deg(-14, 34),
		handL = CFrame.new(-60, 210, -130) * deg(0, 10, 180),
		handR = CFrame.new(118, 268, 26) * deg(60, 0, 0),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	ThrowOut = {
		root = CFrame.new(-2, 116, -60) * deg(-14, 14),
		belly = deg(-6, 6), chest = deg(-8, 12), head = deg(-4, -26),
		handL = CFrame.new(-100, 170, -40) * deg(0, 30, 180),
		handR = CFrame.new(26, 196, -186) * deg(-10, 0, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	Hug = {
		root = CFrame.new(0, 112, -48) * deg(-10),
		belly = deg(-6), chest = deg(-6), head = deg(-18),
		handL = CFrame.new(-26, 200, -108) * deg(40, -50, 180),
		handR = CFrame.new(26, 192, -108) * deg(40, 50, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	Coil = {
		root = CFrame.new(0, 60, -34) * deg(-26),
		belly = deg(-8), chest = deg(-6), head = deg(26),
		handL = CFrame.new(-100, 84, -16) * deg(0, 0, 180),
		handR = CFrame.new(100, 84, -16) * deg(0, 0, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	Tuck = {
		root = CFrame.new(0, 118, -52) * deg(-8),
		belly = deg(-4), chest = deg(-4), head = deg(-12),
		handL = CFrame.new(-120, 270, -40) * deg(60, 0, 180),
		handR = CFrame.new(120, 270, -40) * deg(60, 0, 180),
		footL = CFrame.new(-34, 40, -58) * deg(-24, 8),
		footR = CFrame.new(34, 40, -58) * deg(-24, -8),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	-- Hands on his knees, puffing
	Winded = {
		root = CFrame.new(0, 88, -36) * deg(-30),
		belly = deg(-8), chest = deg(-8), head = deg(12),
		handL = CFrame.new(-42, 100, -100) * deg(-30, 0, 180),
		handR = CFrame.new(42, 100, -100) * deg(-30, 0, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	-- Swatting at whoever is bouncing on him: out to the side, then across his front, palm first
	SwatHighBack = {
		root = CFrame.new(4, 126, -46) * deg(2, -16),
		belly = deg(0, -8), chest = deg(0, -12), head = deg(-10, 30),
		handL = CFrame.new(-90, 190, -90) * deg(0, 20, 180),
		handR = CFrame.new(156, 262, -20) * deg(0, -30, 90),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	SwatHighIn = {
		root = CFrame.new(-4, 126, -54) * deg(-4, 14),
		belly = deg(-2, 8), chest = deg(-4, 14), head = deg(-8, -26),
		handL = CFrame.new(-110, 170, -50) * deg(0, 20, 180),
		handR = CFrame.new(-46, 256, -150) * deg(0, 40, 90),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	SwatLowBack = {
		root = CFrame.new(6, 112, -48) * deg(-10, -18),
		belly = deg(-6, -8), chest = deg(-6, -10), head = deg(-18, 28),
		handL = CFrame.new(-90, 170, -100) * deg(0, 20, 180),
		handR = CFrame.new(140, 132, -40) * deg(0, -30, 90),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	SwatLowIn = {
		root = CFrame.new(-6, 104, -52) * deg(-16, 14),
		belly = deg(-8, 8), chest = deg(-6, 12), head = deg(-14, -24),
		handL = CFrame.new(-112, 150, -50) * deg(0, 20, 180),
		handR = CFrame.new(-34, 128, -146) * deg(0, 40, 90),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	Laugh = {
		root = CFrame.new(0, 126, -46) * deg(8),
		belly = deg(4), chest = deg(6), head = deg(18),
		handL = CFrame.new(-52, 168, -86) * deg(0, -60, 180),
		handR = CFrame.new(52, 168, -86) * deg(0, 60, 180),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	Wobble = {
		root = CFrame.new(10, 122, -42) * deg(6, 0, -9),
		belly = deg(2, 0, -4), chest = deg(4, 0, -4), head = deg(10, 0, 12),
		handL = CFrame.new(-126, 290, -50) * deg(50, 0, 180),
		handR = CFrame.new(130, 240, -60) * deg(20, 0, 180),
		footL = CFrame.new(-28, 34, -62) * deg(8, 6),
		footR = CFrame.new(30, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
}

-- The foot lands and everything above it stays put, so only the ground gets hit.
poses.StompDown = table.clone(poses.Stomp)
poses.StompDown.root = CFrame.new(4, 118, -54) * deg(-6, 0, -2)
poses.StompDown.footR = poses.Stand.footR

local rgb = Color3.fromRGB
local SKIN = rgb(226, 146, 98)
local SHIRT = rgb(62, 128, 176)
local SHIRT_DARK = rgb(48, 100, 148)
local TROUSERS = rgb(122, 82, 156)
local TROUSERS_DARK = rgb(98, 62, 130)
local LEATHER = rgb(142, 86, 52)
local LEATHER_DARK = rgb(94, 56, 40)
local WOOL = rgb(244, 224, 186)
local BEARD = rgb(104, 170, 74)
local CROWN = rgb(255, 200, 61)

local CLOTH, WOVEN = Enum.Material.Fabric, Enum.Material.Leather
local parts: { PartDef } = {}

local function add(name: string, bone: string, zone: string?, color: Color3, size: Vector3, offset: CFrame, material: Enum.Material?, hidden: boolean?)
	table.insert(parts, { name = name, bone = bone, zone = zone, color = color, size = size, offset = offset, material = material, hidden = hidden })
end

-- Trunk
add("Hips", "Pelvis", "Belt", TROUSERS, Vector3.new(86, 40, 58), CFrame.new(0, 19, 0), CLOTH)
add("BeltBand", "Belly", "Belt", LEATHER, Vector3.new(94, 12, 68), CFrame.new(0, 2, 0), WOVEN)
add("Buckle", "Belly", "Belt", LEATHER_DARK, Vector3.new(26, 18, 8), CFrame.new(0, 3, -35), WOVEN)
add("BellyMass", "Belly", "Pocket", SHIRT, Vector3.new(90, 46, 64), CFrame.new(0, 26, -2), CLOTH)
add("PocketLip", "Belly", "Pocket", WOOL, Vector3.new(30, 4, 14), CFrame.new(24, 20, -40), CLOTH)
add("PocketFront", "Belly", "Pocket", SHIRT_DARK, Vector3.new(30, 18, 3), CFrame.new(24, 13, -46), CLOTH)
add("ChestMass", "Chest", "Beard", SHIRT, Vector3.new(96, 54, 60), CFrame.new(0, 25, 0), CLOTH)
add("ShoulderL", "Chest", "Beard", SHIRT_DARK, Vector3.new(34, 14, 48), CFrame.new(-56, 50, 0), CLOTH)
add("ShoulderR", "Chest", "Beard", SHIRT_DARK, Vector3.new(34, 14, 48), CFrame.new(56, 50, 0), CLOTH)

-- Head. The nose and brow are hidden here because the face draws rounder ones over them.
add("Skull", "Head", "Ear", SKIN, Vector3.new(56, 56, 56), CFrame.new(0, 30, 0))
add("Neck", "Head", "Ear", SKIN, Vector3.new(54, 16, 54), CFrame.new(0, -4, 0))
add("Brow", "Head", "Ear", BEARD, Vector3.new(50, 6, 10), CFrame.new(0, 49, -30), nil, true)
add("Nose", "Head", "Ear", SKIN, Vector3.new(14, 16, 18), CFrame.new(0, 29, -35), nil, true)
add("NoseHair", "Head", "Ear", LEATHER_DARK, Vector3.new(1.6, 14, 1.6), CFrame.new(9, 18, -42) * deg(0, 0, 6))
add("EarL", "Head", "Ear", SKIN, Vector3.new(12, 24, 18), CFrame.new(-33, 30, 2))
add("EarR", "Head", "Ear", SKIN, Vector3.new(12, 24, 18), CFrame.new(33, 30, 2))
add("BeardTop", "Head", "Beard", BEARD, Vector3.new(50, 20, 18), CFrame.new(0, 10, -30))
add("BeardMid", "Head", "Beard", BEARD, Vector3.new(42, 26, 16), CFrame.new(0, -10, -34) * deg(-8))
add("BeardTip", "Head", "Beard", BEARD, Vector3.new(26, 24, 14), CFrame.new(0, -31, -38) * deg(-10))
add("CrownBase", "Head", "Crown", CROWN, Vector3.new(64, 8, 64), CFrame.new(0, 61, 0))
for index = 0, 5 do
	add("CrownSpike" .. index, "Head", "Crown", CROWN, Vector3.new(10, 16, 6),
		CFrame.new(0, 72, 0) * deg(0, 30 + index * 60) * CFrame.new(0, 0, -28))
end

-- Limbs, mirrored
for _, side in { "L", "R" } do
	local sign = if side == "L" then -1 else 1
	add("Bicep" .. side, "UpperArm" .. side, "Hand", SHIRT, Vector3.new(28, 74, 28), CFrame.new(0, -34, 0), CLOTH)
	add("Sleeve" .. side, "ForeArm" .. side, "Hand", SHIRT, Vector3.new(30, 62, 30), CFrame.new(0, -29, 0), CLOTH)
	add("Palm" .. side, "Hand" .. side, "Hand", SKIN, Vector3.new(40, 9, 38), CFrame.new(0, -2, -18))
	add("Thumb" .. side, "Hand" .. side, "Hand", SKIN, Vector3.new(9, 9, 22), CFrame.new(sign * -23, 3, -16) * deg(18))
	for finger = 0, 3 do
		add("Finger" .. finger .. side, "Hand" .. side, "Hand", SKIN, Vector3.new(8.5, 8, 22),
			CFrame.new(-15 + finger * 10, 1, -44) * deg(22))
	end
	add("Thigh" .. side, "Thigh" .. side, "Boot", TROUSERS, Vector3.new(36, 72, 36), CFrame.new(0, -32, 0), CLOTH)
	add("Shin" .. side, "Shin" .. side, "Boot", LEATHER, Vector3.new(34, 58, 34), CFrame.new(0, -28, 0), WOVEN)
	add("BootCuff" .. side, "Shin" .. side, "Boot", WOOL, Vector3.new(42, 10, 42), CFrame.new(0, -10, 0), CLOTH)
	add("BootFoot" .. side, "Foot" .. side, "Boot", LEATHER, Vector3.new(38, 26, 66), CFrame.new(0, -10, -16), WOVEN)
	add("BootSole" .. side, "Foot" .. side, "Boot", LEATHER_DARK, Vector3.new(42, 6, 70), CFrame.new(0, -21, -16), WOVEN)
end

-- Where it hurts, from the ground up. A chain goes toe, shin, knee, hip, buckle, belly, chest, nose.
-- On his limbs, +Z is the way the joint bends: the front of a leg, the point of an elbow.
local sores: { GiantTypes.Sore } = {}
local function sore(key: string, name: string, bone: string, at: Vector3, out: Vector3, worth: number)
	table.insert(sores, { key = key, name = name, bone = bone, at = at, out = out.Unit, worth = worth })
end
local FRONT, BACK = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1)
for _, side in { "L", "R" } do
	local sign = if side == "L" then -1 else 1
	sore("Toe" .. side, "toe", "Foot" .. side, Vector3.new(0, -8, -50), FRONT, 1)
	sore("Heel" .. side, "heel", "Foot" .. side, Vector3.new(0, -8, 18), BACK, 1)
	sore("Shin" .. side, "shin", "Shin" .. side, Vector3.new(0, -30, 18), BACK, 1.2)
	sore("Knee" .. side, "knee", "Thigh" .. side, Vector3.new(0, -60, 20), BACK, 1.4)
	sore("Hip" .. side, "hip", "Pelvis", Vector3.new(sign * 32, 8, -31), FRONT, 1.6)
	sore("Bum" .. side, "bum", "Pelvis", Vector3.new(sign * 20, 10, 31), BACK, 2)
	sore("Chest" .. side, "chest", "Chest", Vector3.new(sign * 32, 22, -32), FRONT, 2.4)
	sore("Back" .. side, "back", "Chest", Vector3.new(sign * 26, 20, 32), BACK, 2.4)
	sore("Elbow" .. side, "elbow", "ForeArm" .. side, Vector3.new(0, -4, 18), BACK, 2)
	sore("Hand" .. side, "hand", "Hand" .. side, Vector3.new(0, -8, -20), Vector3.new(0, -1, 0), 2)
	sore("Ear" .. side, "ear", "Head", Vector3.new(sign * 41, 30, 2), Vector3.new(sign, 0, 0), 3)
end
sore("Buckle", "belt buckle", "Belly", Vector3.new(0, 3, -41), FRONT, 1.8)
sore("Button", "belly button", "Belly", Vector3.new(0, 34, -36), FRONT, 2)
sore("Spine", "back", "Belly", Vector3.new(0, 26, 32), BACK, 2)
sore("Nose", "NOSE", "Head", Vector3.new(0, 28, -48), FRONT, 6)
sore("Crown", "crown", "Head", Vector3.new(0, 67, 0), Vector3.yAxis, 4)

local def: GiantTypes.GiantDef = {
	id = "Mossback",
	displayName = "Old Mossback",
	skeleton = {
		bellyAt = Vector3.new(0, 36, 0),
		chestAt = Vector3.new(0, 44, 0),
		headAt = Vector3.new(0, 54, -4),
		shoulder = Vector3.new(-52, 42, 0),
		upperArm = 70,
		foreArm = 66,
		hip = Vector3.new(-22, 14, -8),
		thigh = 64,
		shin = 60,
	},
	poses = poses,
	restPoses = { "Slump", "Curl" },
	stance = Vector3.new(0, 0, 58),
	sores = sores,
	snorePeriod = 4.8,
	parts = parts,
}

return def
