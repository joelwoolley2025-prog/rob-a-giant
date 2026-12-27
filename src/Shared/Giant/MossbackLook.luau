--!strict
-- Everything about Old Mossback that you look at but never touch: face, stitching, moss, flowers and little trees.
-- Offsets are in bone space. Nothing here may stick out more than about a stud past the climbable parts.

local GiantTypes = require(script.Parent.GiantTypes)

type DressDef = GiantTypes.DressDef

local rgb = Color3.fromRGB
local SKIN, SKIN_DARK, NOSE, CHEEK = rgb(226, 146, 98), rgb(196, 112, 78), rgb(242, 136, 104), rgb(244, 122, 108)
local SHIRT, STRIPE = rgb(62, 128, 176), rgb(104, 172, 208)
local TROUSERS, PATCH, PATCH_B = rgb(122, 82, 156), rgb(240, 140, 84), rgb(92, 188, 170)
local LEATHER, LEATHER_DARK, WOOL = rgb(142, 86, 52), rgb(94, 56, 40), rgb(244, 224, 186)
local RUBBER = rgb(66, 40, 38)
local MOSS, MOSS_LIGHT, MOSS_DARK = rgb(111, 178, 70), rgb(152, 212, 86), rgb(74, 132, 62)
local BEARD, BEARD_LIGHT, BEARD_DARK = rgb(104, 170, 74), rgb(140, 202, 92), rgb(78, 138, 62)
local CROWN, CROWN_LIGHT = rgb(255, 200, 61), rgb(255, 222, 116)
local CLOTH, GRASS = Enum.Material.Fabric, Enum.Material.Grass
local PETALS = { rgb(255, 150, 196), rgb(255, 246, 232), rgb(196, 160, 255), rgb(255, 122, 110) }

local dress: { DressDef } = {}

local function deg(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local function add(kind: string, bone: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): DressDef
	local piece: DressDef = { kind = kind, bone = bone, size = size, offset = offset, color = color, material = material }
	table.insert(dress, piece)
	return piece
end

local function prop(name: string, bone: string, size: Vector3, offset: CFrame)
	local piece = add("prop", bone, size, offset, rgb(255, 255, 255))
	piece.prop, piece.shadow = name, true
end

-- A little meadow: flowers and tufts scattered over a flat patch. `face` sits on the surface with +Y pointing out of it.
local function meadow(bone: string, face: CFrame, width: number, depth: number, flowers: number, tufts: number, seed: number)
	local random = Random.new(seed)
	for index = 1, flowers do
		local at = face * CFrame.new((random:NextNumber() - 0.5) * width, 0, (random:NextNumber() - 0.5) * depth)
		local tall = 1.6 + random:NextNumber() * 1.6
		local tilt = deg(random:NextNumber(-14, 14), random:NextNumber(0, 360), random:NextNumber(-14, 14))
		local size = 2.4 + random:NextNumber() * 1.6
		add("rod", bone, Vector3.new(tall, 0.4, 0.4), at * tilt * CFrame.new(0, tall / 2, 0) * deg(0, 0, 90), MOSS_DARK)
		add("blob", bone, Vector3.new(size, 0.9, size), at * tilt * CFrame.new(0, tall, 0), PETALS[index % #PETALS + 1])
		add("blob", bone, Vector3.one * size * 0.42, at * tilt * CFrame.new(0, tall + 0.35, 0), rgb(255, 244, 200))
	end
	for _ = 1, tufts do
		local at = face * CFrame.new((random:NextNumber() - 0.5) * width, 0.2, (random:NextNumber() - 0.5) * depth)
		local size = 2.6 + random:NextNumber() * 3
		add("blob", bone, Vector3.new(size, size * 0.62, size), at, if random:NextNumber() > 0.5 then MOSS_LIGHT else MOSS)
	end
end

-- Moss that hangs over an edge in fat drips. `face` is the edge: X runs along it and -Y hangs down.
local function drips(bone: string, face: CFrame, width: number, count: number, seed: number)
	local random = Random.new(seed)
	for index = 1, count do
		local x = ((index - 0.5) / count - 0.5) * width
		local long = 6 + random:NextNumber() * 9
		local fat = width / count * 1.25
		add("blob", bone, Vector3.new(fat, long, 4), face * CFrame.new(x, -long * 0.28, 0), if index % 2 == 0 then MOSS else MOSS_LIGHT)
	end
end

-- Crossed stitches round a patch.
local function patch(bone: string, face: CFrame, width: number, height: number, color: Color3)
	add("box", bone, Vector3.new(width, height, 1.2), face, color, CLOTH)
	for _, side in { -1, 1 } do
		for index = -1, 1 do
			add("sharp", bone, Vector3.new(3.4, 0.9, 1.5), face * CFrame.new(side * width / 2, index * height * 0.3, 0), WOOL)
			add("sharp", bone, Vector3.new(0.9, 3.4, 1.5), face * CFrame.new(index * width * 0.3, side * height / 2, 0), WOOL)
		end
	end
end

-- Face ----------------------------------------------------------------------------------------------------------------
for _, side in { -1, 1 } do
	local at = CFrame.new(side * 13, 38, -20)
	add("blob", "Head", Vector3.one * 20, at, rgb(255, 250, 238))
	add("blob", "Head", Vector3.new(10.5, 10.5, 3), at * CFrame.new(0, 0, -8.7), rgb(64, 196, 178)).tag = "Iris" .. side
	add("blob", "Head", Vector3.new(6, 6, 2), at * CFrame.new(0, 0, -9.6), rgb(30, 24, 44)).tag = "Pupil" .. side
	add("blob", "Head", Vector3.new(2.4, 2.4, 1), at * CFrame.new(1.8, 2, -10.3), rgb(255, 255, 255)).tag = "Glint" .. side
	local lid = add("blob", "Head", Vector3.one * 22.4, at, SKIN_DARK)
	lid.tag, lid.shadow = "Lid" .. side, true
	add("box", "Head", Vector3.new(15, 1.6, 2), at * CFrame.new(0, -4.5, -10.6) * deg(0, 0, side * -4), LEATHER_DARK).tag = "Lash" .. side
	add("blob", "Head", Vector3.new(17, 11, 8), CFrame.new(side * 21, 24, -25.5), CHEEK)
	add("blob", "Head", Vector3.new(7, 4, 6), CFrame.new(side * 5.5, 20.4, -38), SKIN_DARK)
	-- Bushy brows, in lumps
	for index = 0, 2 do
		local piece = add("blob", "Head", Vector3.new(12 - index, 7.5 - index, 9), CFrame.new(side * (7 + index * 8), 50.5 + (if index == 1 then 1.4 else 0), -29.5) * deg(0, 0, side * (10 - index * 14)), if index == 1 then BEARD_LIGHT else BEARD)
		piece.tag = "Brow" .. side .. index
	end
	-- Moustache
	local tash = add("blob", "Head", Vector3.new(27, 11, 11), CFrame.new(side * 11.5, 15.5, -38.5) * deg(0, side * 8, side * -14), BEARD_LIGHT)
	tash.shadow = true
	add("blob", "Head", Vector3.new(13, 8, 8), CFrame.new(side * 25, 11.5, -36) * deg(0, 0, side * 22), BEARD_LIGHT)
	-- Ears, sideburns
	add("blob", "Head", Vector3.new(3.4, 15, 11), CFrame.new(side * 38.4, 30, 0.5), SKIN_DARK)
	for index = 0, 2 do
		add("blob", "Head", Vector3.new(7, 15, 12), CFrame.new(side * 27, 14 + index * 9, -16 + index * 6), if index % 2 == 0 then BEARD else BEARD_DARK)
	end
end
local nose = add("blob", "Head", Vector3.new(23, 19, 21), CFrame.new(0, 28.5, -34.5), NOSE)
nose.shadow, nose.tag = true, "Nose"
add("blob", "Head", Vector3.new(6, 4, 3), CFrame.new(-4.5, 33.5, -43.2) * deg(0, 0, 24), rgb(255, 190, 160))
add("blob", "Head", Vector3.new(15, 6, 5), CFrame.new(0, 8.5, -38), rgb(92, 34, 48)).tag = "Mouth"
add("blob", "Head", Vector3.new(8, 3, 3), CFrame.new(0, 6.8, -39.4), rgb(244, 122, 130)).tag = "Tongue"
local bubble = add("blob", "Head", Vector3.one, CFrame.new(-6.5, 19.5, -43), rgb(168, 232, 255), Enum.Material.Glass)
bubble.tag, bubble.clear = "Bubble", 0.35
local shine = add("blob", "Head", Vector3.one, CFrame.new(-6.5, 19.5, -43), rgb(255, 255, 255), Enum.Material.Neon)
shine.tag, shine.clear = "Shine", 0.15

-- Beard Forest: overlapping locks, with a few things living in it
for row = 0, 3 do
	local count = if row == 0 then 5 elseif row == 1 then 5 elseif row == 2 then 4 else 3
	local spread = if row == 0 then 10.4 elseif row == 1 then 9.4 elseif row == 2 then 8.6 else 7.6
	for index = 1, count do
		local x = (index - (count + 1) / 2) * spread
		local y = 1 - row * 12 + (index % 2) * 3
		local z = -37.6 - row * 1.55
		local color = if (row + index) % 3 == 0 then BEARD_LIGHT elseif (row + index) % 3 == 1 then BEARD else BEARD_DARK
		add("blob", "Head", Vector3.new(spread * 1.25, 21 - row * 1.5, 7), CFrame.new(x, y, z) * deg(-8, 0, -x * 0.5), color)
	end
end
add("blob", "Head", Vector3.new(13, 16, 11), CFrame.new(0, -44, -40.5) * deg(-14), BEARD_LIGHT)
prop("Mushrooms", "Head", Vector3.new(7, 6.6, 4.6), CFrame.new(20, -1, -41) * deg(-50, 10))
prop("Mushrooms", "Head", Vector3.new(5, 4.8, 3.4), CFrame.new(-16, -23, -42) * deg(-46, -14))
meadow("Head", CFrame.new(0, -8, -42.2) * deg(-98), 34, 34, 7, 0, 11)

-- Crown
add("sharp", "Head", Vector3.new(56, 0.6, 56), CFrame.new(0, 65, 0), rgb(140, 62, 158), CLOTH)
add("box", "Head", Vector3.new(66.5, 3, 66.5), CFrame.new(0, 58, 0), CROWN_LIGHT)
for index = 0, 5 do
	local spike = CFrame.new(0, 72, 0) * deg(0, 30 + index * 60) * CFrame.new(0, 0, -28)
	add("blob", "Head", Vector3.one * 8.5, spike * CFrame.new(0, 10.5, 0), CROWN_LIGHT).shadow = true
end
for index = -2, 2 do
	local color = if index % 2 == 0 then rgb(255, 82, 120) else rgb(96, 214, 255)
	add("blob", "Head", Vector3.new(6, 6, 3), CFrame.new(index * 11.5, 61.5, -32.2), color, Enum.Material.Glass)
	add("blob", "Head", Vector3.new(3, 6, 6), CFrame.new(-32.2, 61.5, index * 11.5), color, Enum.Material.Glass)
	add("blob", "Head", Vector3.new(3, 6, 6), CFrame.new(32.2, 61.5, index * 11.5), color, Enum.Material.Glass)
end

-- Shirt ---------------------------------------------------------------------------------------------------------------
for _, y in { 11, 33 } do
	add("box", "Chest", Vector3.new(96.8, 8, 60.8), CFrame.new(0, y, 0), STRIPE, CLOTH)
end
for _, y in { 14, 35 } do
	add("box", "Belly", Vector3.new(90.8, 8, 64.8), CFrame.new(0, y, -2), STRIPE, CLOTH)
end
for _, side in { -1, 1 } do
	add("box", "Chest", Vector3.new(9, 54, 1.6), CFrame.new(side * 33, 25, -30.3), LEATHER, Enum.Material.Leather)
	add("box", "Belly", Vector3.new(9, 46, 1.6), CFrame.new(side * 33, 26, -34.3), LEATHER, Enum.Material.Leather)
	add("rod", "Belly", Vector3.new(1.6, 8, 8), CFrame.new(side * 33, 8, -35.4) * deg(0, 90), WOOL)
	-- Moss on the shoulders, spilling over the edge
	add("box", "Chest", Vector3.new(36, 6, 50), CFrame.new(side * 56, 54.7, 0), MOSS, GRASS).shadow = true
	drips("Chest", CFrame.new(side * 56, 55, -24.6), 34, 5, 20 + side)
	drips("Chest", CFrame.new(side * 73.4, 55, 0) * deg(0, 90), 46, 6, 30 + side)
	drips("Chest", CFrame.new(side * 56, 55, 24.6), 34, 5, 40 + side)
	prop("Tree", "Chest", Vector3.new(15, 18, 15), CFrame.new(side * 65, 66, 15) * deg(0, side * 50, side * -4))
	prop("Tree", "Chest", Vector3.new(9, 11, 9), CFrame.new(side * 47, 62.6, 18) * deg(0, side * -20, 3))
	prop("Mushrooms", "Chest", Vector3.new(8, 7.5, 5.2), CFrame.new(side * 67, 61, -18) * deg(0, side * 30))
	meadow("Chest", CFrame.new(side * 56, 57.7, 0), 28, 42, 6, 6, 50 + side)
end
for _, y in { 20, 40 } do
	add("rod", "Belly", Vector3.new(1.8, 8, 8), CFrame.new(-4, y, -34.7) * deg(0, 90), WOOL)
	for _, hole in { -1.4, 1.4 } do
		add("rod", "Belly", Vector3.new(2.1, 1.4, 1.4), CFrame.new(-4 + hole, y, -34.7) * deg(0, 90), LEATHER_DARK)
	end
end
patch("Belly", CFrame.new(-24, 15, -35) * deg(0, 0, 7), 15, 14, PATCH)
for _, x in { -30, -16, 40 } do
	add("box", "Belly", Vector3.new(5, 14, 70), CFrame.new(x, 2, 0), LEATHER_DARK, Enum.Material.Leather)
end
add("box", "Belly", Vector3.new(20, 12, 9), CFrame.new(0, 3, -35.3), LEATHER, Enum.Material.Leather)
add("blob", "Belly", Vector3.new(15, 10, 6), CFrame.new(28, 24.5, -41.5) * deg(0, 0, -12), rgb(255, 120, 116), CLOTH)
drips("Belly", CFrame.new(0, 49, 29.5), 70, 8, 71)
patch("Chest", CFrame.new(18, 26, 30.6), 22, 20, PATCH_B)

-- Arms and legs -------------------------------------------------------------------------------------------------------
for _, side in { "L", "R" } do
	local sign = if side == "L" then -1 else 1
	add("blob", "UpperArm" .. side, Vector3.one * 37, CFrame.new(0, 0, 0), SHIRT, CLOTH).shadow = true
	add("blob", "ForeArm" .. side, Vector3.one * 36, CFrame.new(0, 1, 0), SHIRT, CLOTH).shadow = true
	for _, y in { -20, -42, -62 } do
		add("box", "UpperArm" .. side, Vector3.new(28.7, 7, 28.7), CFrame.new(0, y, 0), STRIPE, CLOTH)
	end
	for _, y in { -20, -40 } do
		add("box", "ForeArm" .. side, Vector3.new(30.7, 7, 30.7), CFrame.new(0, y, 0), STRIPE, CLOTH)
	end
	add("box", "ForeArm" .. side, Vector3.new(35, 11, 35), CFrame.new(0, -56, 0), WOOL, CLOTH).shadow = true
	patch("ForeArm" .. side, CFrame.new(0, -9, 15.4), 17, 17, PATCH_B)
	add("blob", "Hand" .. side, Vector3.new(27, 17, 24), CFrame.new(0, -2, 0), SKIN)
	add("blob", "Hand" .. side, Vector3.new(33, 1.6, 28), CFrame.new(0, 2.2, -18), NOSE)

	add("blob", "Thigh" .. side, Vector3.one * 42, CFrame.new(0, 0, 0), TROUSERS, CLOTH).shadow = true
	-- Square, patched knees
	add("box", "Shin" .. side, Vector3.new(37, 33, 37), CFrame.new(0, 2, 0), TROUSERS, CLOTH).shadow = true
	patch("Shin" .. side, CFrame.new(0, 5, -18.7) * deg(0, 0, -sign * 6), 19, 16, if side == "L" then PATCH_B else PATCH)
	patch("Thigh" .. side, CFrame.new(sign * 3, -54, -18.2) * deg(0, 0, sign * 8), 20, 20, if side == "L" then PATCH else PATCH_B)
	-- Moss where the lap faces the sky
	add("box", "Thigh" .. side, Vector3.new(30, 32, 3), CFrame.new(0, -22, -17.2), MOSS, GRASS)
	meadow("Thigh" .. side, CFrame.new(0, -22, -18.7) * deg(-90), 24, 26, 5, 5, 80 + sign)
	drips("Thigh" .. side, CFrame.new(sign * 17.2, -22, -16) * CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, -Vector3.zAxis, -Vector3.xAxis), 30, 5, 90 + sign)
	-- Boots: laces, toe cap, moss
	for index = 0, 2 do
		for _, lean in { -1, 1 } do
			add("rod", "Shin" .. side, Vector3.new(20, 2.2, 2.2), CFrame.new(0, -24 - index * 11, -17.4) * deg(0, 0, lean * 22), WOOL)
		end
	end
	add("box", "Foot" .. side, Vector3.new(39.4, 21, 24), CFrame.new(0, -11.5, -38.4), LEATHER_DARK, Enum.Material.Leather)
	add("box", "Foot" .. side, Vector3.new(30, 3, 36), CFrame.new(0, 1.9, -20), MOSS, GRASS)
	-- The soles face the camp, so they get treads, and one of them a hole
	for index = 0, 5 do
		add("box", "Foot" .. side, Vector3.new(34, 2.4, 5), CFrame.new(0, -24.4, -45 + index * 8.4 + (if index > 3 then 10 else 0)) * deg(0, (index % 2 * 2 - 1) * 7), RUBBER)
	end
	drips("Foot" .. side, CFrame.new(sign * 18.6, 2.5, -20) * deg(0, 90), 34, 5, 100 + sign)
	meadow("Foot" .. side, CFrame.new(0, 3.4, -20), 24, 30, 4, 4, 110 + sign)
end
add("blob", "FootR", Vector3.new(15, 3, 13), CFrame.new(3, -24.6, -24), rgb(244, 122, 108), CLOTH)
patch("FootL", CFrame.new(-2, -25.2, -26) * deg(90, 0, 12), 16, 14, PATCH_B)
prop("Tree", "ThighR", Vector3.new(13, 15, 13), CFrame.new(-6, -14, -25.5) * deg(-90, 0, 0) * deg(0, 40))
prop("Mushrooms", "FootL", Vector3.new(9, 8.4, 5.8), CFrame.new(-10, 7, -6) * deg(0, 160))

return dress
