--!strict
-- The island and the light it sits in. Built on each client; the only thing underneath is the place's own baseplate.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Island = require(ReplicatedStorage.Shared.Island)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local rgb = Color3.fromRGB
local TILE = 20
local GRASS_A, GRASS_B = rgb(104, 204, 58), rgb(78, 174, 48)
local PATH_A, PATH_B = rgb(244, 202, 128), rgb(226, 176, 104)
local SAND, WATER = rgb(255, 218, 140), rgb(30, 126, 214)

export type Mood = {
	clock: number, ambient: Color3, outdoor: Color3, bright: number, exposure: number,
	haze: number, density: number, air: Color3, decay: Color3, glare: number,
	tint: Color3, saturation: number, contrast: number, bloom: number,
}

-- One look per state of the giant. Everything glides between them.
-- Rich colour comes from saturation and contrast; depth from darker, violet shadows and thinner haze up close.
local MOODS: { [string]: Mood } = {
	Asleep = {
		clock = 17.05, ambient = rgb(104, 84, 142), outdoor = rgb(118, 98, 162), bright = 2.9, exposure = 0.06,
		haze = 1, density = 0.2, air = rgb(222, 176, 220), decay = rgb(122, 92, 176), glare = 0.25,
		tint = rgb(255, 248, 238), saturation = 0.32, contrast = 0.16, bloom = 0.35,
	},
	Stirring = {
		clock = 17.2, ambient = rgb(102, 76, 138), outdoor = rgb(116, 88, 154), bright = 2.8, exposure = 0.03,
		haze = 1.6, density = 0.25, air = rgb(232, 140, 160), decay = rgb(130, 60, 130), glare = 0.4,
		tint = rgb(255, 232, 226), saturation = 0.27, contrast = 0.2, bloom = 0.4,
	},
	Awake = {
		clock = 17.32, ambient = rgb(118, 80, 134), outdoor = rgb(134, 92, 146), bright = 3, exposure = 0.08,
		haze = 1.8, density = 0.24, air = rgb(255, 146, 118), decay = rgb(146, 62, 120), glare = 0.6,
		tint = rgb(255, 238, 230), saturation = 0.24, contrast = 0.19, bloom = 0.45,
	},
}

local World = {}

local colour: ColorCorrectionEffect
local bloom: BloomEffect
local air: Atmosphere
local now: { [string]: any } = table.clone(MOODS.Asleep) :: any
local flash = 0
local gasp = 0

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
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GeographicLatitude = -38
	colour, bloom, air = find("ColorCorrectionEffect"), find("BloomEffect"), find("Atmosphere")
	bloom.Threshold, bloom.Size = 1.6, 30
	for _, class in { "DepthOfFieldEffect", "SunRaysEffect" } do
		local effect = Lighting:FindFirstChildOfClass(class) :: any
		if effect then
			effect.Enabled = class == "SunRaysEffect" -- depth of field blurs the very thing you climb towards
			if class == "SunRaysEffect" then
				effect.Intensity, effect.Spread = 0.06, 0.7
			end
		end
	end
	local clouds = Instance.new("Clouds")
	clouds.Cover, clouds.Density, clouds.Color = 0.56, 0.5, rgb(255, 196, 214)
	clouds.Parent = workspace.Terrain
	World.update(10, "Asleep")
end

-- A quick white-out, for thunderclap moments.
function World.flash(amount: number)
	flash = math.max(flash, amount)
end

-- The colour drains out for a blink, for a brush with disaster.
function World.gasp()
	gasp = 1
end

function World.update(dt: number, phase: string)
	if workspace:GetAttribute("LabLook") then
		return -- somebody is trying out lighting by hand
	end
	local want: any = MOODS[phase] or MOODS.Asleep
	local alpha = 1 - math.exp(-dt * (if phase == "Awake" then 1.6 else 0.7))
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
