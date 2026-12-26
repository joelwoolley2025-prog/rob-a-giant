--!strict
-- Giant #1. Sits slumped with its legs out towards the camp, one palm open on its knee.
-- Faces -Z. Grey-box shapes only: M2 replaces the parts list, not the skeleton.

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
		handL = CFrame.new(-54, 104, -96) * deg(0, 14),
		handR = CFrame.new(88, 10, -52) * deg(0, -10),
		footL = CFrame.new(-34, 24, -72) * deg(0, 8),
		footR = CFrame.new(34, 24, -72) * deg(0, -8),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = UP, kneeR = UP,
	},
	Crouch = {
		root = CFrame.new(0, 58, -34) * deg(-20),
		belly = deg(-4), chest = deg(-2), head = deg(22),
		handL = CFrame.new(-62, 150, -112) * deg(0, 14),
		handR = CFrame.new(92, 70, -70) * deg(-50, -10),
		footL = CFrame.new(-34, 24, -64) * deg(0, 8),
		footR = CFrame.new(34, 24, -64) * deg(0, -8),
		elbowL = OUT_L, elbowR = OUT_R, kneeL = FORWARD, kneeR = FORWARD,
	},
	-- Standing, looking at what is in its palm.
	Stand = {
		root = CFrame.new(0, 130, -52) * deg(0),
		belly = deg(2), chest = deg(0), head = deg(-8, 18),
		handL = CFrame.new(-44, 262, -138) * deg(0, 10),
		handR = CFrame.new(82, 126, -58) * deg(-84),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = Vector3.new(0.6, 0, 1), kneeL = FORWARD, kneeR = FORWARD,
	},
	LookAround = {
		root = CFrame.new(0, 130, -52) * deg(0, -8),
		belly = deg(0, -6), chest = deg(2, -8), head = deg(-4, -34),
		handL = CFrame.new(-70, 236, -122) * deg(0, 24),
		handR = CFrame.new(84, 128, -46) * deg(-84),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(28, 24, -58) * deg(0, -6),
		elbowL = OUT_L, elbowR = Vector3.new(0.6, 0, 1), kneeL = FORWARD, kneeR = FORWARD,
	},
	Stomp = {
		root = CFrame.new(-6, 128, -50) * deg(4),
		belly = deg(0), chest = deg(-4), head = deg(-14),
		handL = CFrame.new(-84, 226, -110) * deg(0, 30),
		handR = CFrame.new(98, 150, -70) * deg(-60),
		footL = CFrame.new(-28, 24, -58) * deg(0, 6),
		footR = CFrame.new(30, 62, -84) * deg(12, -6),
		elbowL = OUT_L, elbowR = Vector3.new(0.6, 0, 1), kneeL = FORWARD, kneeR = FORWARD,
	},
}

-- The foot lands and everything above it stays put, so only the ground gets hit.
poses.StompDown = table.clone(poses.Stomp)
poses.StompDown.footR = poses.Stand.footR

local SKIN = Color3.fromRGB(186, 140, 110)
local CLOTH = Color3.fromRGB(120, 128, 122)
local CLOTH_DARK = Color3.fromRGB(92, 98, 100)
local BOOT = Color3.fromRGB(110, 90, 78)
local BEARD = Color3.fromRGB(176, 172, 160)
local METAL = Color3.fromRGB(150, 150, 156)

local parts: { PartDef } = {}

local function add(name: string, bone: string, zone: string?, color: Color3, size: Vector3, offset: CFrame, shape: Enum.PartType?)
	table.insert(parts, { name = name, bone = bone, zone = zone, color = color, size = size, offset = offset, shape = shape })
end

-- Trunk
add("Hips", "Pelvis", "Belt", CLOTH_DARK, Vector3.new(86, 40, 58), CFrame.new(0, 19, 0))
add("BeltBand", "Belly", "Belt", BOOT, Vector3.new(94, 12, 68), CFrame.new(0, 2, 0))
add("Buckle", "Belly", "Belt", METAL, Vector3.new(26, 18, 8), CFrame.new(0, 3, -35))
add("BellyMass", "Belly", "Pocket", CLOTH, Vector3.new(90, 46, 64), CFrame.new(0, 26, -2))
add("PocketLip", "Belly", "Pocket", CLOTH_DARK, Vector3.new(30, 4, 14), CFrame.new(24, 20, -40))
add("PocketFront", "Belly", "Pocket", CLOTH_DARK, Vector3.new(30, 18, 3), CFrame.new(24, 13, -46))
add("ChestMass", "Chest", "Beard", CLOTH, Vector3.new(96, 54, 60), CFrame.new(0, 25, 0))
add("ShoulderL", "Chest", "Beard", CLOTH_DARK, Vector3.new(34, 14, 48), CFrame.new(-56, 50, 0))
add("ShoulderR", "Chest", "Beard", CLOTH_DARK, Vector3.new(34, 14, 48), CFrame.new(56, 50, 0))

-- Head
add("Skull", "Head", "Ear", SKIN, Vector3.new(56, 56, 56), CFrame.new(0, 30, 0))
add("Neck", "Head", "Ear", SKIN, Vector3.new(54, 16, 54), CFrame.new(0, -4, 0))
add("Brow", "Head", "Ear", BEARD, Vector3.new(50, 6, 10), CFrame.new(0, 42, -30))
add("Nose", "Head", "Ear", SKIN, Vector3.new(14, 16, 18), CFrame.new(0, 29, -35))
for _, side in { -1, 1 } do
	add("Eye" .. side, "Head", "Ear", Color3.fromRGB(240, 236, 220), Vector3.new(13, 9, 2), CFrame.new(side * 14, 36, -28.4))
	add("Pupil" .. side, "Head", "Ear", Color3.fromRGB(40, 36, 48), Vector3.new(5, 7, 1), CFrame.new(side * 13, 36, -29.4))
	add("Lid" .. side, "Head", "Ear", SKIN, Vector3.new(14, 10, 3), CFrame.new(side * 14, 36, -29))
end
add("NoseHair", "Head", "Ear", BOOT, Vector3.new(1.4, 14, 1.4), CFrame.new(9, 20, -42) * deg(0, 0, 6))
add("EarL", "Head", "Ear", SKIN, Vector3.new(12, 24, 18), CFrame.new(-33, 30, 2))
add("EarR", "Head", "Ear", SKIN, Vector3.new(12, 24, 18), CFrame.new(33, 30, 2))
add("BeardTop", "Head", "Beard", BEARD, Vector3.new(50, 20, 18), CFrame.new(0, 10, -30))
add("BeardMid", "Head", "Beard", BEARD, Vector3.new(42, 26, 16), CFrame.new(0, -10, -34) * deg(-8))
add("BeardTip", "Head", "Beard", BEARD, Vector3.new(26, 24, 14), CFrame.new(0, -31, -38) * deg(-10))
add("CrownBase", "Head", "Crown", METAL, Vector3.new(64, 8, 64), CFrame.new(0, 61, 0))
for index = 0, 5 do
	add("CrownSpike" .. index, "Head", "Crown", METAL, Vector3.new(10, 16, 6),
		CFrame.new(0, 72, 0) * deg(0, 30 + index * 60) * CFrame.new(0, 0, -28))
end

-- Limbs, mirrored
for _, side in { "L", "R" } do
	local sign = if side == "L" then -1 else 1
	add("Bicep" .. side, "UpperArm" .. side, "Beard", CLOTH, Vector3.new(28, 74, 28), CFrame.new(0, -34, 0))
	add("Sleeve" .. side, "ForeArm" .. side, "Hand", CLOTH, Vector3.new(30, 62, 30), CFrame.new(0, -29, 0))
	add("Palm" .. side, "Hand" .. side, "Hand", SKIN, Vector3.new(40, 9, 38), CFrame.new(0, -2, -18))
	add("Thumb" .. side, "Hand" .. side, "Hand", SKIN, Vector3.new(9, 9, 22), CFrame.new(sign * -23, 3, -16) * deg(18))
	for finger = 0, 3 do
		add("Finger" .. finger .. side, "Hand" .. side, "Hand", SKIN, Vector3.new(8.5, 8, 22),
			CFrame.new(-15 + finger * 10, 1, -44) * deg(22))
	end
	add("Thigh" .. side, "Thigh" .. side, "Pocket", CLOTH_DARK, Vector3.new(36, 72, 36), CFrame.new(0, -32, 0))
	add("Shin" .. side, "Shin" .. side, "Boot", BOOT, Vector3.new(34, 58, 34), CFrame.new(0, -28, 0))
	add("BootCuff" .. side, "Shin" .. side, "Boot", CLOTH_DARK, Vector3.new(42, 10, 42), CFrame.new(0, -10, 0))
	add("BootFoot" .. side, "Foot" .. side, "Boot", BOOT, Vector3.new(38, 26, 66), CFrame.new(0, -10, -16))
	add("BootSole" .. side, "Foot" .. side, "Boot", CLOTH_DARK, Vector3.new(42, 6, 70), CFrame.new(0, -21, -16))
end

local def: GiantTypes.GiantDef = {
	id = "Mossback",
	displayName = "Old Mossback",
	origin = CFrame.new(0, 0, 0),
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
	wake = {
		{ at = 0, pose = "@rest" },
		{ at = 3.2, pose = "Lean" },
		{ at = 6.4, pose = "Crouch" },
		{ at = 10, pose = "Stand" },
		{ at = 14, pose = "LookAround" },
		{ at = 17, pose = "Stomp" },
		{ at = 17.6, pose = "StompDown" },
		{ at = 21, pose = "LookAround" },
		{ at = 24.4, pose = "Stomp" },
		{ at = 25, pose = "StompDown" },
		{ at = 29, pose = "LookAround" },
		{ at = 32.4, pose = "Stomp" },
		{ at = 33, pose = "StompDown" },
		{ at = -12, pose = "Stand" },
		{ at = -9, pose = "Crouch" },
		{ at = -5.5, pose = "Lean" },
		{ at = -1, pose = "@next" },
	},
	snorePeriod = 4.8,
	stomps = { 17.6, 25, 33 },
	hair = { bone = "Head", at = Vector3.new(9, 24, -42) },
	spawnAt = { bone = "HandL", at = Vector3.new(-6, 2.5, -34) },
	parts = parts,
}

return def
