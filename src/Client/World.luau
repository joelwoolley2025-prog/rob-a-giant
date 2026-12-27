--!strict
-- The island and the light it sits in. Built on each client; the only thing underneath is the place's own baseplate.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Island = require(ReplicatedStorage.Shared.Island)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local rgb = Color3.fromRGB
local TILE = 20
local GRASS_A, GRASS_B = rgb(116, 214, 62), rgb(88, 188, 52)
local BLADE_A, BLADE_B = rgb(142, 232, 78), rgb(74, 164, 52)
local PATH_A, PATH_B = rgb(244, 202, 128), rgb(226, 176, 104)
local SAND, WATER = rgb(255, 218, 140), rgb(46, 160, 236)

export type Mood = {
	clock: number, ambient: Color3, outdoor: Color3, bright: number, exposure: number,
	haze: number, density: number, air: Color3, decay: Color3, glare: number,
	tint: Color3, saturation: number, contrast: number, bloom: number,
}

-- One look per state of the giant. Everything glides between them.
-- Rich colour comes from saturation and contrast; depth from darker, violet shadows and thinner haze up close.
local MOODS: { [string]: Mood } = {
	Asleep = {
		clock = 16.35, ambient = rgb(134, 122, 158), outdoor = rgb(156, 146, 184), bright = 2.6, exposure = 0.06,
		haze = 1.1, density = 0.21, air = rgb(206, 206, 246), decay = rgb(136, 112, 196), glare = 0.3,
		tint = rgb(255, 251, 244), saturation = 0.2, contrast = 0.09, bloom = 0.32,
	},
	Stirring = {
		clock = 17.2, ambient = rgb(126, 102, 150), outdoor = rgb(144, 118, 170), bright = 2.6, exposure = 0.03,
		haze = 1.6, density = 0.25, air = rgb(232, 140, 160), decay = rgb(130, 60, 130), glare = 0.4,
		tint = rgb(255, 236, 230), saturation = 0.18, contrast = 0.12, bloom = 0.32,
	},
	Awake = {
		clock = 17.32, ambient = rgb(142, 108, 148), outdoor = rgb(158, 124, 162), bright = 2.6, exposure = 0.06,
		haze = 1.8, density = 0.24, air = rgb(255, 146, 118), decay = rgb(146, 62, 120), glare = 0.6,
		tint = rgb(255, 242, 236), saturation = 0.12, contrast = 0.11, bloom = 0.32,
	},
	-- Inside one of his dreams: candy colours, nothing sharp in the distance
	Dream = {
		clock = 16.6, ambient = rgb(196, 170, 220), outdoor = rgb(206, 184, 232), bright = 2.6, exposure = 0.24,
		haze = 2, density = 0.24, air = rgb(255, 204, 240), decay = rgb(170, 160, 255), glare = 0.5,
		tint = rgb(255, 246, 255), saturation = 0.2, contrast = 0.05, bloom = 0.35,
	},
}

local World = {}

local colour: ColorCorrectionEffect
local bloom: BloomEffect
local air: Atmosphere
local now: { [string]: any } = table.clone(MOODS.Asleep) :: any
local flash = 0
local surf: { { part: BasePart, phase: number } } = {}
local waves: { { part: BasePart, angle: number, far: number, phase: number, wide: number } } = {}
local drifting: { { part: BasePart, at: Vector3, reach: number, turn: number, speed: number } } = {}
local flyers: { { wings: { BasePart }, middle: Vector3, reach: number, high: number, speed: number, phase: number, size: number } } = {}
local gasp = 0
local mushrooms: { { cap: BasePart, dots: { BasePart }, spots: { CFrame }, at: Vector3, jumpedAt: number } } = {}

local function find(class: string): any
	local existing = Lighting:FindFirstChildOfClass(class)
	if existing then
		return existing
	end
	local made = Instance.new(class :: any)
	made.Parent = Lighting
	return made
end

-- The place's own floor and spawn pad: still there to stand on, just not to look at. They can stream in late.
local function hide(item: Instance)
	if item:IsA("BasePart") and (item.Name == "Baseplate" or item:IsA("SpawnLocation")) then
		item.Transparency = 1
		item.CastShadow = false
		if item:IsA("SpawnLocation") then
			item.CanCollide = false
		end
		local function fade(child: Instance)
			if child:IsA("Decal") then
				child.Transparency = 1
			end
		end
		item.ChildAdded:Connect(fade)
		for _, child in item:GetChildren() do
			fade(child)
		end
	end
end

local function ground(folder: Folder)
	workspace.ChildAdded:Connect(hide)
	for _, item in workspace:GetChildren() do
		hide(item)
	end

	local function plain(name: string, size: Vector3, at: CFrame, color: Color3): BasePart
		local part = Shapes.decor(Shapes.sharp(size, at, color))
		part.Name = name
		part.Parent = folder
		return part
	end
	local sea = plain("Water", Vector3.new(2048, 1, 2048), CFrame.new(0, -3.4, 0), WATER)
	sea.Reflectance = 0.12
	local stretch = Instance.new("BlockMesh") -- drawn far wider than a part can be, so its edge is lost in the haze
	stretch.Scale = Vector3.new(7, 1, 7)
	stretch.Parent = sea
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local middle = Island.CENTRE
	for index, ring in { { 20, 2.6, rgb(74, 184, 232) }, { 13, 2, rgb(136, 224, 240) }, { 8, 0.5, SAND } } do
		local wide = (Island.RADIUS + ring[1] :: number) * 2
		local disc = Shapes.decor(Shapes.rod(Vector3.new(1, wide, wide), CFrame.new(middle - Vector3.new(0, (ring[2] :: number) + 0.5, 0)) * flat, ring[3] :: Color3))
		disc.Name = "Shore" .. index
		disc.Parent = folder
	end

	-- Foam that rolls up the beach, one line behind the other
	for index = 1, 3 do
		local foam = Shapes.decor(Shapes.rod(Vector3.new(0.4, 1, 1), CFrame.new(middle) * flat, rgb(232, 250, 255)))
		foam.Name = "Foam"
		foam.Parent = folder
		table.insert(surf, { part = foam, phase = index / 3 })
	end
	-- Wavelets out at sea: little white smiles that swell, drift in and sink again
	local random = Random.new(9)
	for index = 1, 64 do
		local angle, far = index / 64 * math.pi * 2 + random:NextNumber(-0.1, 0.1), Island.RADIUS + random:NextNumber(40, 430)
		local wave = Shapes.decor(Shapes.blob(Vector3.new(16, 0.5, 2.6), CFrame.new(middle), rgb(206, 240, 255)))
		wave.Parent = folder
		table.insert(waves, { part = wave, angle = angle, far = far, phase = random:NextNumber(0, 1), wide = random:NextNumber(14, 34) })
	end

	-- Chunky two-tone lawn, with a sandy path from the camp to the giant's hand and boots.
	local span = math.ceil(Island.RADIUS / TILE)
	for ix = -span, span do
		for iz = -span, span do
			local at = middle + Vector3.new(ix * TILE, 0, iz * TILE)
			if ((at - middle).Magnitude) > Island.RADIUS - 6 then
				continue
			end
			local odd = (ix + iz) % 2 == 0
			local path = math.abs(at.X) < 25 and at.Z < -130 and at.Z > -235
			local color = if path then (if odd then PATH_A else PATH_B) elseif odd then GRASS_A else GRASS_B
			plain("Tile", Vector3.new(TILE, 3, TILE), CFrame.new(at.X, -1.46, at.Z), color)
		end
	end
end

local function scenery(folder: Folder)
	local random = Random.new(77)
	local function put(part: BasePart, solid: boolean?, shadow: boolean?)
		Shapes.decor(part, shadow)
		part.CanCollide = solid == true
		part.Parent = folder
	end
	-- A ring of trees, bushes and rocks round the shore, left open behind the camp and out of the giant's reach.
	for index = 1, 46 do
		local angle = index / 46 * math.pi * 2 + random:NextNumber(-0.05, 0.05)
		local far = Island.RADIUS - random:NextNumber(10, 44)
		local at = Island.CENTRE + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far)
		if at.Z < -196 and math.abs(at.X) < 76 then
			continue
		end
		local turn = CFrame.new(at) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
		local size = random:NextNumber(1.5, 2.9)
		if index % 4 ~= 0 then
			local tall = Vector3.new(11.9, 13.9, 12) * size
			put(Shapes.prop("Tree", tall, turn * CFrame.new(0, tall.Y / 2 - 1, 0)), false, true)
		else
			local rock = random:NextNumber(9, 17)
			put(Shapes.blob(Vector3.new(rock, rock * 0.7, rock * 0.85), turn * CFrame.new(0, rock * 0.18, 0), rgb(150, 142, 172)), false, true)
			put(Shapes.blob(Vector3.new(rock * 0.8, rock * 0.3, rock * 0.7), turn * CFrame.new(0, rock * 0.46, 0), rgb(120, 190, 80)))
		end
		if index % 3 == 0 then
			local side = turn * CFrame.new(random:NextNumber(-14, 14), 0, random:NextNumber(-14, 14))
			put(Shapes.prop("Mushrooms", Vector3.new(6, 5.7, 3.9) * 1.5, side * CFrame.new(0, 3.6, 0)), false, true)
		end
	end
	-- Bouncy mushrooms: fat red caps you can't miss
	for index, at in Island.MUSHROOMS do
		local wide = Island.MUSHROOM_WIDE
		put(Shapes.rod(Vector3.new(7, 5.4, 5.4), CFrame.new(at + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 240, 214)), false, true)
		put(Shapes.rod(Vector3.new(0.7, wide * 0.86, wide * 0.86), CFrame.new(at + Vector3.new(0, 5.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 222, 196)))
		local cap = Shapes.blob(Vector3.new(wide, 8, wide), CFrame.new(at + Vector3.new(0, 6.6, 0)), if index % 2 == 0 then rgb(255, 92, 92) else rgb(255, 122, 190))
		put(cap, false, true)
		local dots, spots = {}, {}
		for dot = 0, 6 do
			local turn = CFrame.Angles(0, dot * 1.05, 0) * CFrame.Angles(if dot == 6 then 0 else math.rad(52), 0, 0)
			local size = if dot == 6 then 3.6 else 2.5
			local part = Shapes.blob(Vector3.new(size, 0.8, size), CFrame.new(at), rgb(255, 252, 240))
			put(part)
			table.insert(dots, part)
			table.insert(spots, turn)
		end
		table.insert(mushrooms, { cap = cap, dots = dots, spots = spots, at = at + Vector3.new(0, 6.6, 0), jumpedAt = -10 })
	end
	-- Flowers and tufts all over the lawn
	local petals = { rgb(255, 150, 196), rgb(255, 250, 240), rgb(196, 160, 255), rgb(255, 122, 110) }
	for index = 1, 90 do
		local angle, far = random:NextNumber(0, 6.28), Island.RADIUS * math.sqrt(random:NextNumber(0.12, 0.92))
		local at = Island.CENTRE + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far)
		if math.abs(at.X) < 60 and at.Z < -120 then
			continue
		end
		local size = random:NextNumber(1.6, 2.8)
		if index % 3 == 0 then
			put(Shapes.blob(Vector3.new(size * 2.4, size * 1.5, size * 2.2), CFrame.new(at), rgb(140, 214, 86)))
		else
			put(Shapes.rod(Vector3.new(2, 0.4, 0.4), CFrame.new(at + Vector3.yAxis) * CFrame.Angles(0, 0, math.rad(90)), rgb(74, 150, 62)))
			put(Shapes.blob(Vector3.new(size, 0.8, size), CFrame.new(at + Vector3.new(0, 2, 0)), petals[index % #petals + 1]))
			put(Shapes.blob(Vector3.one * size * 0.45, CFrame.new(at + Vector3.new(0, 2.3, 0)), rgb(255, 240, 180)))
		end
	end
	-- Grass you could lose a shoe in. Three blades to a clump, leaning every which way.
	for index = 1, 230 do
		local angle, far = random:NextNumber(0, 6.28), Island.RADIUS * math.sqrt(random:NextNumber(0.02, 0.94))
		local at = Island.CENTRE + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far)
		if math.abs(at.X) < 27 and at.Z < -128 or at.Z < -150 and math.abs(at.X) < 60 then
			continue
		end
		local color = if index % 2 == 0 then BLADE_A else BLADE_B
		for blade = 0, 2 do
			local tall = random:NextNumber(1.8, 3.6)
			local turn = CFrame.new(at) * CFrame.Angles(0, blade * 2.1 + angle, 0) * CFrame.Angles(math.rad(random:NextNumber(8, 24)), 0, 0)
			put(Shapes.wedge(Vector3.new(0.35, tall, 0.9), turn * CFrame.new(0, tall / 2 - 0.1, 0.3), color))
		end
	end
	-- Stepping stones from the camp to the giant
	for index = 0, 11 do
		local wide = random:NextNumber(5, 7.4)
		local at = Vector3.new(math.sin(index * 1.3) * 5, 0.02, -184 + index * 4.6)
		put(Shapes.rod(Vector3.new(0.5, wide, wide * 0.86), CFrame.new(at) * CFrame.Angles(0, index, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(238, 222, 190)))
	end
	-- Fat clouds hanging round his shoulders, so you can feel how tall he is. They drift.
	for index = 1, 15 do
		local angle = index / 15 * math.pi * 2 + random:NextNumber(-0.15, 0.15)
		local reach, high = random:NextNumber(300, 520), random:NextNumber(150, 290)
		local wide = random:NextNumber(46, 92)
		local at = Vector3.new(0, high, 0)
		for lump = 0, 3 do
			local size = wide * (1 - math.abs(lump - 1.4) * 0.26)
			local part = Shapes.blob(Vector3.new(size, size * 0.5, size * 0.72), CFrame.new(at), if lump % 2 == 0 then rgb(255, 250, 255) else rgb(255, 226, 238))
			put(part)
			part.Transparency = 0.08
			table.insert(drifting, { part = part, at = at + Vector3.new((lump - 1.5) * wide * 0.5, math.sin(lump * 2) * wide * 0.08, 0), reach = reach, turn = angle, speed = random:NextNumber(0.004, 0.009) })
		end
	end
	-- Birds round his crown, butterflies in the meadow
	local function flyer(color: Color3, size: number, middle: Vector3, reach: number, high: number, speed: number)
		local wings = {}
		for _ = 1, 2 do
			local wing = Shapes.wedge(Vector3.new(0.12, 1.5, 1) * size, CFrame.new(middle), color)
			put(wing)
			table.insert(wings, wing)
		end
		table.insert(flyers, { wings = wings, middle = middle, reach = reach, high = high, speed = speed, phase = random:NextNumber(0, 6.28), size = size })
	end
	for index = 1, 9 do
		flyer(rgb(255, 252, 246), 3.4, Vector3.new(0, 236 + index * 7, 0), 70 + index * 11, 6, 0.32 - index * 0.012)
	end
	for index = 1, 16 do
		local angle, far = random:NextNumber(0, 6.28), Island.RADIUS * math.sqrt(random:NextNumber(0.2, 0.8))
		flyer(petals[index % #petals + 1], 0.95, Island.CENTRE + Vector3.new(math.cos(angle) * far, 5, math.sin(angle) * far), 7, 2.4, 0.9)
	end
	-- Petals on the wind by day, fireflies low in the grass
	local function drift(name: string, high: number, tall: number, texture: string, size: number, color: ColorSequence, rate: number, life: NumberRange, push: Vector3, light: number, wide: number?)
		local box = Shapes.sharp(Vector3.new(wide or 380, tall, wide or 380), CFrame.new(Island.CENTRE + Vector3.new(0, high, 0)), rgb(255, 255, 255))
		box.Name = name
		put(box)
		box.Transparency = 1
		local air_ = Instance.new("ParticleEmitter")
		air_.Texture, air_.Color, air_.LightEmission, air_.LightInfluence = texture, color, light, 1 - light
		air_.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, size), NumberSequenceKeypoint.new(0.8, size), NumberSequenceKeypoint.new(1, 0) })
		air_.Rate, air_.Lifetime, air_.Speed = rate, life, NumberRange.new(0.5, 2)
		air_.Acceleration, air_.SpreadAngle = push, Vector2.new(180, 180)
		air_.RotSpeed, air_.Rotation = NumberRange.new(-120, 120), NumberRange.new(0, 360)
		air_.Shape = Enum.ParticleEmitterShape.Box
		air_.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		air_.Parent = box
	end
	drift("Petals", 60, 90, "rbxasset://textures/particles/SquareParticle.png", 0.75, ColorSequence.new(rgb(255, 176, 214), rgb(255, 226, 240)), 34, NumberRange.new(7, 12), Vector3.new(0.9, -0.9, 0.4), 0.15)
	drift("Glitter", -2, 1, "rbxasset://textures/sparkle.png", 5, ColorSequence.new(rgb(255, 255, 255)), 30, NumberRange.new(0.6, 1.3), Vector3.zero, 1, 1100)
	drift("Fireflies", 7, 12, "rbxasset://textures/particles/sparkles_main.dds", 0.9, ColorSequence.new(rgb(255, 244, 150), rgb(190, 255, 130)), 26, NumberRange.new(3, 6), Vector3.new(0, 0.25, 0), 1)
	-- Other giants, asleep on the horizon: hills with shoulders, so the world feels bigger than this island.
	for index, spot in { Vector3.new(-620, 0, 520), Vector3.new(700, 0, 420), Vector3.new(120, 0, 900), Vector3.new(-820, 0, -260), Vector3.new(860, 0, -420) } do
		local size = 150 + index * 22
		local color = rgb(118, 118, 178):Lerp(rgb(150, 122, 184), index / 5)
		local moss = color:Lerp(rgb(92, 176, 96), 0.72)
		-- Turned to face this island: broad mossy shoulders, a square head with ears, and a floppy nightcap.
		local turn = CFrame.lookAt(spot, Vector3.new(0, spot.Y, 0))
		put(Shapes.blob(Vector3.new(2.5, 1.5, 1.5) * size, turn, color))
		put(Shapes.blob(Vector3.new(1.9, 0.6, 1.1) * size, turn * CFrame.new(0, size * 0.52, 0), moss))
		local head = turn * CFrame.new(size * 0.25, size * 1, -size * 0.2) * CFrame.Angles(0, 0, math.rad(-12))
		put(Shapes.box(Vector3.new(0.86, 0.78, 0.8) * size, head, color))
		for _, side in { -1, 1 } do
			put(Shapes.box(Vector3.new(0.16, 0.26, 0.2) * size, head * CFrame.new(side * size * 0.48, 0, 0), color))
			-- Fast asleep
			put(Shapes.box(Vector3.new(0.2, 0.045, 0.06) * size, head * CFrame.new(side * size * 0.2, size * 0.04, -size * 0.4) * CFrame.Angles(0, 0, side * -0.14), color:Lerp(rgb(40, 26, 70), 0.6)))
		end
		for step = 0, 3 do
			local wide = (0.94 - step * 0.22) * size
			put(Shapes.box(Vector3.new(wide, size * 0.24, wide * 0.95), head * CFrame.new(step * step * size * 0.05, (0.42 + step * 0.17) * size, 0) * CFrame.Angles(0, 0, math.rad(-step * 14)), moss))
		end
	end
end

function World.start()
	local folder = Instance.new("Folder")
	folder.Name = "World"
	ground(folder)
	scenery(folder)
	folder.Parent = workspace

	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.35
	Lighting.ShadowSoftness = 0.25
	Lighting.GeographicLatitude = -38
	colour, bloom, air = find("ColorCorrectionEffect"), find("BloomEffect"), find("Atmosphere")
	bloom.Threshold, bloom.Size = 1.6, 30
	local rays = find("SunRaysEffect") :: SunRaysEffect
	rays.Enabled, rays.Intensity, rays.Spread = true, 0.09, 0.8
	-- Only the horizon goes soft: everything on the island stays sharp, or it blurs the very thing you climb towards.
	local lens = find("DepthOfFieldEffect") :: DepthOfFieldEffect
	lens.Enabled, lens.NearIntensity, lens.FarIntensity = true, 0, 0.22
	lens.FocusDistance, lens.InFocusRadius = 120, 420
	local sky = find("Sky") :: Sky
	sky.StarCount, sky.SunAngularSize, sky.MoonAngularSize = 4000, 15, 13
	sky.CelestialBodiesShown = true
	local clouds = Instance.new("Clouds")
	clouds.Cover, clouds.Density, clouds.Color = 0.56, 0.5, rgb(255, 196, 214)
	clouds.Parent = workspace.Terrain
	World.update(10, "Asleep")
end

-- Somebody bounced on this one.
function World.boing(index: number)
	mushrooms[index].jumpedAt = os.clock()
end

-- A quick white-out, for thunderclap moments.
function World.flash(amount: number)
	flash = math.max(flash, amount)
end

-- The colour drains out for a blink, for a brush with disaster.
function World.gasp()
	gasp = 1
end

-- Everything in the scenery that moves by itself.
local function stir()
	local now_ = os.clock()
	local parts, frames = {}, {}
	for _, cloud in drifting do
		local turn = CFrame.Angles(0, cloud.turn + now_ * cloud.speed, 0)
		table.insert(parts, cloud.part)
		table.insert(frames, turn * CFrame.new(0, 0, cloud.reach) * CFrame.new(cloud.at + Vector3.new(0, math.sin(now_ * 0.2 + cloud.turn) * 4, 0)))
	end
	for _, flyer in flyers do
		local t = now_ * flyer.speed + flyer.phase
		local at = flyer.middle + Vector3.new(math.cos(t) * flyer.reach, math.sin(t * 2.7) * flyer.high, math.sin(t * (if flyer.reach < 20 then 1.6 else 1)) * flyer.reach)
		local frame = CFrame.lookAlong(at, Vector3.new(-math.sin(t), 0, math.cos(t)))
		local flap = 1.05 + math.sin(now_ * (if flyer.size > 2 then 7 else 17) + flyer.phase) * 0.75
		for index, wing in flyer.wings do
			local side = if index == 1 then 1 else -1
			table.insert(parts, wing)
			table.insert(frames, frame * CFrame.Angles(0, 0, side * flap) * CFrame.new(0, flyer.size * 0.75, 0))
		end
	end
	for index, mushroom in mushrooms do
		-- Breathing gently; squashed and wobbling when somebody has just used it.
		local since = now_ - mushroom.jumpedAt
		local boing = if since < 1.2 then math.cos(since * 17) * math.exp(-since * 3.6) * 0.5 else math.sin(now_ * 2.4 + index) * 0.035
		local wide, tall = Island.MUSHROOM_WIDE * (1 + boing * 0.4), 8 * (1 - boing)
		mushroom.cap.Size = Vector3.new(wide, tall, wide)
		for dot, part in mushroom.dots do
			local way = mushroom.spots[dot].UpVector
			local on = Vector3.new(way.X * wide / 2, way.Y * tall / 2, way.Z * wide / 2)
			local out = Vector3.new(way.X / wide, way.Y / tall, way.Z / wide).Unit
			table.insert(parts, part)
			table.insert(frames, CFrame.new(mushroom.at + on) * CFrame.fromMatrix(Vector3.zero, out:Cross(Vector3.new(0.3, 0, 1)).Unit, out))
		end
	end
	local shore = Island.CENTRE - Vector3.new(0, 2.3, 0)
	for _, line in surf do
		local s = (now_ * 0.11 + line.phase) % 1
		local reach = (Island.RADIUS + 21 - 13 * s) * 2
		line.part.Size = Vector3.new(0.4, reach, reach)
		line.part.CFrame = CFrame.new(shore + Vector3.new(0, 0.5 * s - 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		line.part.Transparency = 1 - 0.55 * math.sin(s * math.pi)
	end
	for _, wave in waves do
		local s = (now_ * 0.09 + wave.phase) % 1
		local swell = math.sin(s * math.pi)
		local turn = CFrame.new(Island.CENTRE) * CFrame.Angles(0, wave.angle, 0)
		wave.part.Size = Vector3.new(wave.wide * (0.4 + 0.6 * swell), 0.5, 2.6 * swell + 0.1)
		wave.part.Transparency = 1 - 0.7 * swell
		table.insert(parts, wave.part)
		table.insert(frames, turn * CFrame.new(0, -2.95, wave.far - 26 * s))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- `rage` is 0 to 1: the angrier he is, the redder the evening.
function World.update(dt: number, phase: string, rage: number?)
	stir()
	if workspace:GetAttribute("LabLook") then
		return -- somebody is trying out lighting by hand
	end
	local want: any = MOODS[phase] or MOODS.Asleep
	local alpha = 1 - math.exp(-dt * (if phase == "Awake" then 1.6 else 0.7))
	if phase == "Awake" then
		local calm: any, share = MOODS.Asleep, rage or 0
		local mixed: any = {}
		for key, value in want do
			mixed[key] = if type(value) == "number" then calm[key] + (value - calm[key]) * share else calm[key]:Lerp(value, share)
		end
		want = mixed
	end
	for key, value in want do
		now[key] = if type(value) == "number" then now[key] + (value - now[key]) * alpha else now[key]:Lerp(value, alpha)
	end
	flash = math.max(0, flash - dt * 1.8)
	Lighting.ClockTime = now.clock
	Lighting.Ambient, Lighting.OutdoorAmbient = now.ambient, now.outdoor
	Lighting.Brightness = now.bright
	Lighting.ExposureCompensation = now.exposure + flash * 1.4
	air.Haze, air.Density, air.Color, air.Decay, air.Glare = now.haze, now.density, now.air, now.decay, now.glare
	gasp = math.max(0, gasp - dt * 1.7)
	local drained = math.min(1, gasp * 1.6)
	colour.TintColor, colour.Saturation, colour.Contrast = now.tint, now.saturation - 1.1 * drained, now.contrast + 0.2 * drained
	bloom.Intensity = now.bloom
end

return World
