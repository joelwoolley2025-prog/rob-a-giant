--!strict
-- Particles and other things that exist for a second and make an action feel good. Everything is pooled.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Look = require(ReplicatedStorage.Shared.Look)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local TEX = "rbxasset://textures/particles/"
local rgb = Color3.fromRGB

local Juice = {}

local folder = Instance.new("Folder")
folder.Name = "Juice"
folder.Parent = workspace

local anchor = Shapes.decor(Shapes.sharp(Vector3.one, CFrame.identity, rgb(255, 255, 255)))
anchor.Name = "Bursts"
anchor.Transparency = 1
anchor.Parent = folder

type Recipe = {
	texture: string, size: { number }, life: NumberRange, speed: NumberRange, color: ColorSequence,
	gravity: number, spin: number, light: number, drag: number, spread: number?, clear: number?,
}

local function pair(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end

local RECIPES: { [string]: Recipe } = {
	sparkle = {
		texture = TEX .. "sparkles_main.dds", size = { 1.6, 0 }, life = NumberRange.new(0.5, 1), speed = NumberRange.new(12, 26),
		color = pair(rgb(255, 240, 180), Look.GOLD), gravity = -18, spin = 200, light = 0.9, drag = 2,
	},
	star = {
		texture = "rbxasset://textures/sparkle.png", size = { 3.4, 0 }, life = NumberRange.new(0.35, 0.7), speed = NumberRange.new(18, 36),
		color = pair(rgb(255, 255, 255), rgb(255, 214, 110)), gravity = 0, spin = 160, light = 1, drag = 4,
	},
	dust = {
		texture = TEX .. "smoke_main.dds", size = { 2.5, 7 }, life = NumberRange.new(0.6, 1.2), speed = NumberRange.new(8, 18),
		color = pair(rgb(255, 238, 210), rgb(222, 196, 170)), gravity = 5, spin = 60, light = 0, drag = 4, clear = 0.45,
	},
	bigdust = {
		texture = TEX .. "smoke_main.dds", size = { 12, 34 }, life = NumberRange.new(1.2, 2.4), speed = NumberRange.new(38, 80),
		color = pair(rgb(255, 224, 190), rgb(200, 160, 160)), gravity = 6, spin = 40, light = 0, drag = 2.4, clear = 0.35,
	},
	chips = {
		texture = TEX .. "SquareParticle.png", size = { 0.9, 0.5 }, life = NumberRange.new(0.6, 1.1), speed = NumberRange.new(20, 40),
		color = pair(rgb(150, 212, 96), rgb(120, 80, 54)), gravity = -80, spin = 400, light = 0, drag = 0.5,
	},
	confetti = {
		texture = TEX .. "SquareParticle.png", size = { 0.8, 0.7 }, life = NumberRange.new(1.2, 2.2), speed = NumberRange.new(24, 52),
		color = pair(rgb(255, 255, 255), rgb(255, 255, 255)), gravity = -34, spin = 500, light = 0.2, drag = 2.2,
	},
	splash = {
		texture = TEX .. "smoke_main.dds", size = { 2, 5 }, life = NumberRange.new(0.5, 0.9), speed = NumberRange.new(20, 38),
		color = pair(rgb(214, 244, 255), rgb(130, 206, 240)), gravity = -60, spin = 40, light = 0.2, drag = 1, clear = 0.2,
	},
	leaves = {
		texture = TEX .. "SquareParticle.png", size = { 1.3, 1 }, life = NumberRange.new(2, 4), speed = NumberRange.new(10, 40),
		color = pair(rgb(140, 214, 86), rgb(86, 150, 62)), gravity = -12, spin = 260, light = 0, drag = 1.6,
	},
}

local spots: { [string]: { Attachment } } = {}
local turn: { [string]: number } = {}
local PAINTS = { Look.CORAL, rgb(120, 214, 255), rgb(176, 232, 96), rgb(214, 150, 255), Look.GOLD }

local function emitter(recipe: Recipe, parent: Instance): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = recipe.texture
	made.Size = NumberSequence.new(recipe.size[1], recipe.size[2])
	made.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, recipe.clear or 0), NumberSequenceKeypoint.new(0.6, recipe.clear or 0), NumberSequenceKeypoint.new(1, 1),
	})
	made.Lifetime, made.Speed, made.Color = recipe.life, recipe.speed, recipe.color
	made.Acceleration = Vector3.new(0, recipe.gravity, 0)
	made.RotSpeed, made.Rotation = NumberRange.new(-recipe.spin, recipe.spin), NumberRange.new(0, 360)
	made.LightEmission, made.LightInfluence = recipe.light, 1 - recipe.light
	made.Drag = recipe.drag
	made.SpreadAngle = Vector2.new(recipe.spread or 180, recipe.spread or 180)
	made.Rate, made.Enabled = 0, false
	made.Parent = parent
	return made
end

for name, recipe in RECIPES do
	spots[name], turn[name] = {}, 0
	for _ = 1, 3 do
		local spot = Instance.new("Attachment")
		spot.Parent = anchor
		if name == "confetti" then
			for _, paint in PAINTS do
				emitter(recipe, spot).Color = ColorSequence.new(paint)
			end
		else
			emitter(recipe, spot)
		end
		table.insert(spots[name], spot)
	end
end

function Juice.burst(kind: string, at: Vector3, count: number, color: Color3?)
	turn[kind] = turn[kind] % 3 + 1
	local spot = spots[kind][turn[kind]]
	spot.WorldPosition = at
	local emitters = spot:GetChildren()
	for _, each in emitters do
		local made = each :: ParticleEmitter
		if color and kind ~= "confetti" then
			made.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color)
		end
		made:Emit(math.ceil(count / #emitters))
	end
end

-- A flat ring racing outwards along a surface.
-- Drawn as hollow hoops, so they never cover what is inside them.
function Juice.hoop(): CylinderHandleAdornment
	local hoop = Instance.new("CylinderHandleAdornment")
	hoop.Adornee = anchor
	hoop.AdornCullingMode = Enum.AdornCullingMode.Never
	hoop.Height, hoop.Transparency, hoop.Visible = 0.3, 1, false
	hoop.Parent = folder
	return hoop
end

local hoops: { CylinderHandleAdornment } = {}
local hoopTurn = 0
for _ = 1, 8 do
	table.insert(hoops, Juice.hoop())
end
function Juice.ring(at: Vector3, normal: Vector3, wide: number, color: Color3, seconds: number?)
	hoopTurn = hoopTurn % #hoops + 1
	local hoop = hoops[hoopTurn]
	local side = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	hoop.CFrame = CFrame.lookAt(at, at + normal, side)
	hoop.Radius, hoop.InnerRadius = wide * 0.08, wide * 0.055 -- a thin band from the start: a filled disc would blind a close camera
	hoop.Color3, hoop.Transparency, hoop.Visible = color, 0.1, true
	local out = TweenService:Create(hoop, TweenInfo.new(seconds or 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Radius = wide / 2, InnerRadius = wide / 2 * 0.93, Transparency = 1,
	})
	out.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			hoop.Visible = false
		end
	end)
	out:Play()
end

-- Drifting twinkles for something valuable. Lives as long as its parent does.
function Juice.twinkle(parent: BasePart, color: Color3, rate: number, reach: number)
	local spot = Instance.new("Attachment")
	spot.Parent = parent
	local made = emitter(RECIPES.sparkle, spot)
	made.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.6), color)
	made.Speed = NumberRange.new(reach * 0.8, reach * 1.6)
	made.Lifetime = NumberRange.new(0.8, 1.6)
	made.Acceleration = Vector3.new(0, 3, 0)
	made.Rate, made.Enabled = rate, true
end

-- "+30" and friends, floating up out of the world.
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local floats: { BillboardGui } = {}
local floatTurn = 0
for _ = 1, 10 do
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 3)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Enabled = false
	local spot = Instance.new("Attachment")
	spot.Parent = anchor
	gui.Adornee = spot
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.TextScaled = true
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = Look.INK, 3
	line.Parent = label
	label.Parent = gui
	gui.Parent = folder
	table.insert(floats, gui)
end
function Juice.float(at: Vector3, text: string, color: Color3, size: number?, rise: number?, seconds: number?)
	floatTurn = floatTurn % #floats + 1
	local gui = floats[floatTurn]
	local spot = gui.Adornee :: any
	local label = gui:FindFirstChild("Text") :: TextLabel
	local line = label:FindFirstChildOfClass("UIStroke") :: UIStroke
	local s, long = size or 1, seconds or 1
	spot.WorldPosition = at
	gui.StudsOffsetWorldSpace = Vector3.zero
	gui.Size = UDim2.fromScale(5 * s, 1.2 * s)
	label.Text, label.TextColor3, label.TextTransparency, line.Transparency = text, color, 0, 0
	gui.Enabled = true
	TweenService:Create(gui, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(12 * s, 3 * s) }):Play()
	TweenService:Create(gui, TweenInfo.new(long, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, rise or 6, 0) }):Play()
	local out = TweenInfo.new(long * 0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, long * 0.65)
	TweenService:Create(label, out, { TextTransparency = 1 }):Play()
	TweenService:Create(line, out, { Transparency = 1 }):Play()
end

return Juice
