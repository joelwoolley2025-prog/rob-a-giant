--!strict
-- The lantern-lit camp: the bank, the treasure display, the upgrade stall, tents and a fire.
-- Scenery only. The server never needs any of it, just the positions in Shared/Island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Look = require(ReplicatedStorage.Shared.Look)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local rgb = Color3.fromRGB
local WOOD, WOOD_LIGHT, WOOD_DARK = rgb(176, 112, 66), rgb(212, 150, 92), rgb(120, 72, 48)
local CREAM, STONE, LANTERN = Look.CREAM, rgb(178, 168, 198), rgb(255, 190, 96)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local CampView = {}

export type Board = { title: TextLabel, detail: TextLabel, price: TextLabel, button: Frame }

local folder: Folder
local bankRings: { CylinderHandleAdornment } = {}
local bankArrow: Model
local bankTag: BillboardGui
local bankFar: TextLabel
local bankLight: { BasePart } = {}
local flames: { BasePart } = {}
local board: Board
local standingsText: TextLabel
local portal: { BasePart } = {}
local portalHoops: { CylinderHandleAdornment } = {}
local DREAMY = { rgb(196, 92, 214), rgb(122, 92, 226), rgb(84, 166, 236) }

local function put(part: BasePart, solid: boolean?, shadow: boolean?): BasePart
	Shapes.decor(part, shadow ~= false)
	part.CanCollide = solid == true
	part.CanQuery = solid == true -- the glider lands on whatever it can find below it
	part.Parent = folder
	return part
end

local function flat(at: Vector3): CFrame
	return CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
end

local function words(parent: Instance, text: string, color: Color3, place: UDim2, size: UDim2, stroke: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Position, label.Size = place, size
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = Look.INK, stroke
	line.Parent = label
	label.Parent = parent
	return label
end

-- A painted wooden sign. Faces the way its frame looks.
local function sign(text: string, size: Vector3, at: CFrame, color: Color3, back: Color3)
	put(Shapes.box(size + Vector3.new(1.4, 1.4, 0), at, WOOD_DARK))
	local face = put(Shapes.box(size, at * CFrame.new(0, 0, -0.35), back))
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence = Enum.NormalId.Front, 0
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 24
	gui.Parent = face
	words(gui, text, color, UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), 6)
end

local function lantern(at: Vector3, tall: number, bright: boolean?)
	put(Shapes.rod(Vector3.new(tall, 0.9, 0.9), flat(at + Vector3.new(0, tall / 2, 0)), WOOD_DARK))
	put(Shapes.box(Vector3.new(2.6, 0.7, 2.6), CFrame.new(at + Vector3.new(0, tall + 2.7, 0)), WOOD_DARK), false, false)
	local glow = put(Shapes.box(Vector3.new(2, 2.6, 2), CFrame.new(at + Vector3.new(0, tall + 1.2, 0)), LANTERN, Enum.Material.Neon), false, false)
	if bright then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = LANTERN, 24, 0.55
		light.Parent = glow
	end
end

-- Little lights sagging between two posts.
local function bunting(from: Vector3, to: Vector3, count: number)
	local colors = { Look.CORAL, rgb(120, 214, 255), rgb(176, 232, 96), rgb(214, 150, 255) }
	local last = from
	for index = 1, count do
		local s = index / count
		local at = from:Lerp(to, s) - Vector3.new(0, math.sin(s * math.pi) * 4, 0)
		local gap = at - last
		put(Shapes.sharp(Vector3.new(0.18, 0.18, gap.Magnitude), CFrame.lookAt(last + gap / 2, at), WOOD_DARK), false, false)
		if index < count then
			local flag = CFrame.lookAt(at - Vector3.new(0, 1.1, 0), at - Vector3.new(0, 1.1, 0) + (to - from).Unit:Cross(Vector3.yAxis))
			put(Shapes.box(Vector3.new(1.9, 1.9, 0.35), flag * CFrame.Angles(0, 0, math.rad(45)), colors[index % #colors + 1]), false, false)
		end
		last = at
	end
end

local function bank()
	local at = Island.BANK
	put(Shapes.rod(Vector3.new(1, 34, 34), flat(at - Vector3.new(0, 0.42, 0)), WOOD_DARK), true, false)
	put(Shapes.rod(Vector3.new(1, 30, 30), flat(at - Vector3.new(0, 0.2, 0)), WOOD_LIGHT), true, false)
	put(Shapes.rod(Vector3.new(1, 21, 21), flat(at - Vector3.new(0, 0.1, 0)), CREAM), false, false)
	for index = 0, 15 do
		local turn = CFrame.new(at) * CFrame.Angles(0, index / 16 * math.pi * 2, 0)
		put(Shapes.box(Vector3.new(6.4, 2.2, 3), turn * CFrame.new(0, 0.3, -17), if index % 2 == 0 then STONE else rgb(158, 146, 182)), false)
	end
	-- Rings that sink into the deck: "put it here" without a word.
	for _ = 1, 3 do
		local ring = Juice.hoop()
		ring.CFrame = CFrame.lookAt(at + Vector3.new(0, 0.55, 0), at + Vector3.new(0, 9, 0), Vector3.xAxis)
		ring.Color3, ring.Visible = Look.GOLD, true
		table.insert(bankRings, ring)
	end
	local shaft = put(Shapes.rod(Vector3.new(240, 9, 9), flat(at + Vector3.new(0, 120, 0)), rgb(255, 206, 84), Enum.Material.Neon), false, false)
	local core = put(Shapes.rod(Vector3.new(240, 3.4, 3.4), flat(at + Vector3.new(0, 120, 0)), rgb(255, 226, 130), Enum.Material.Neon), false, false)
	bankLight = { shaft, core }

	-- A fat arrow pointing down at the deck
	bankArrow = Instance.new("Model")
	local stem = Shapes.decor(Shapes.box(Vector3.new(4, 6, 3), CFrame.new(0, 5, 0), Look.GOLD))
	stem.Parent = bankArrow
	for _, side in { -1, 1 } do
		-- Two wedges back to back make the head.
		local half = Shapes.decor(Shapes.wedge(Vector3.new(3, 5, 5), CFrame.new(side * 2.5, 0, 0) * CFrame.Angles(0, side * math.rad(90), 0) * CFrame.Angles(math.rad(180), 0, 0), Look.GOLD))
		half.Parent = bankArrow
	end
	bankArrow.PrimaryPart = stem
	bankArrow.Parent = folder

	-- Floats over the deck at the same size however far away you are, only while your hands are full.
	bankTag = Instance.new("BillboardGui")
	bankTag.Size = UDim2.fromOffset(190, 62)
	bankTag.StudsOffsetWorldSpace = Vector3.new(0, 26, 0)
	bankTag.AlwaysOnTop, bankTag.LightInfluence, bankTag.Enabled = true, 0, false
	words(bankTag, "BANK IT!", Look.GOLD, UDim2.new(), UDim2.fromScale(1, 0.62), 3.5)
	bankFar = words(bankTag, "", CREAM, UDim2.fromScale(0, 0.62), UDim2.fromScale(1, 0.36), 2.5)
	local spot = Instance.new("Attachment")
	spot.Parent = core
	spot.WorldPosition = at
	bankTag.Adornee = spot
	bankTag.Parent = folder
end

local function display()
	local front = Island.plinth(1)
	sign("TREASURE HOARD", Vector3.new(50, 8, 1.2), CFrame.new(0, 24.5, front.Z - 32) * CFrame.Angles(0, math.rad(180), 0), Look.GOLD, rgb(96, 58, 128))
	for _, x in { -27, 27 } do
		put(Shapes.rod(Vector3.new(29, 2, 2), flat(Vector3.new(x, 14.5, front.Z - 32.6)), WOOD_DARK))
	end
	for row = 0, 2 do
		local spot = Island.plinth(row * 6 + 1)
		put(Shapes.box(Vector3.new(97, spot.Y - 0.9, 11.4), CFrame.new(0, (spot.Y - 0.9) / 2, spot.Z), if row % 2 == 0 then WOOD else WOOD_LIGHT), true)
		for column = 1, 6 do
			local top = Island.plinth(row * 6 + column)
			put(Shapes.box(Vector3.new(13, 1.1, 9.6), CFrame.new(top - Vector3.new(0, 0.55, 0)), CREAM), false, false)
			put(Shapes.box(Vector3.new(10.6, 0.4, 7.4), CFrame.new(top - Vector3.new(0, 0.15, 0)), rgb(196, 82, 96), Enum.Material.Fabric), false, false)
		end
	end
	for _, x in { -52, 52 } do
		lantern(Vector3.new(x, 0, front.Z + 3), 11, true)
		lantern(Vector3.new(x, 0, front.Z - 27), 17)
	end
	bunting(Vector3.new(-52, 13, front.Z + 3), Vector3.new(-52, 19, front.Z - 27), 7)
	bunting(Vector3.new(52, 13, front.Z + 3), Vector3.new(52, 19, front.Z - 27), 7)
end

local function stall()
	local at = Island.PAD
	put(Shapes.rod(Vector3.new(0.8, 15, 15), flat(at - Vector3.new(0, 0.2, 0)), Look.PURPLE), true, false)
	put(Shapes.rod(Vector3.new(0.8, 12, 12), flat(at - Vector3.new(0, 0.05, 0)), rgb(206, 160, 255)), false, false)
	put(Shapes.prop("Stall", Vector3.new(19, 14, 19.5), CFrame.new(at + Vector3.new(16, 6.4, -2)) * CFrame.Angles(0, math.rad(90), 0)), false)
	sign("UPGRADES", Vector3.new(17, 4.6, 1), CFrame.new(at + Vector3.new(8.5, 16.5, -1)) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 255, 255), Look.PURPLE)
	-- The price board, like a chalk board outside a cafe
	local stand = CFrame.new(at + Vector3.new(4, 5.6, 9.5)) * CFrame.Angles(0, math.rad(64), 0) * CFrame.Angles(math.rad(8), 0, 0)
	put(Shapes.box(Vector3.new(10.4, 9.6, 0.8), stand, WOOD_DARK))
	local face = put(Shapes.box(Vector3.new(9.4, 8.6, 0.8), stand * CFrame.new(0, 0, -0.2), rgb(38, 32, 58)), false, false)
	for _, x in { -4, 4 } do
		put(Shapes.box(Vector3.new(0.9, 11, 0.9), stand * CFrame.new(x, -1.4, 0.8), WOOD_DARK), false, false)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence = Enum.NormalId.Front, 0
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 32
	gui.Parent = face
	local button = Instance.new("Frame")
	button.Position, button.Size = UDim2.fromScale(0.1, 0.64), UDim2.fromScale(0.8, 0.28)
	button.BackgroundColor3 = Look.GREEN
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = button
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = Look.INK, 5
	line.Parent = button
	button.Parent = gui
	board = {
		title = words(gui, "STRENGTH", rgb(255, 255, 255), UDim2.fromScale(0.05, 0.06), UDim2.fromScale(0.9, 0.24), 4),
		detail = words(gui, "", Look.MOSS_LIGHT, UDim2.fromScale(0.05, 0.33), UDim2.fromScale(0.9, 0.24), 4),
		price = words(button, "", rgb(255, 255, 255), UDim2.fromScale(0.06, 0.12), UDim2.fromScale(0.88, 0.76), 4),
		button = button,
	}
	lantern(at + Vector3.new(10, 0, -13), 10, true)
end

local function hearth()
	local at = Vector3.new(-37, 0, -205)
	for index = 0, 8 do
		local turn = CFrame.new(at) * CFrame.Angles(0, index / 9 * math.pi * 2, 0)
		put(Shapes.blob(Vector3.new(3.2, 2.4, 2.6), turn * CFrame.new(0, 0.5, -4.6), STONE))
	end
	for index = 0, 2 do
		put(Shapes.rod(Vector3.new(7.5, 1.5, 1.5), CFrame.new(at + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, index * 1.05, 0.3), WOOD_DARK), false, false)
	end
	for index, layer in { { 4.4, rgb(255, 108, 62) }, { 3.2, rgb(255, 164, 60) }, { 1.9, rgb(255, 226, 132) } } do
		local flame = put(Shapes.blob(Vector3.one * (layer[1] :: number), CFrame.new(at + Vector3.new(0, 2 + index * 0.6, 0)), layer[2] :: Color3, Enum.Material.Neon), false, false)
		table.insert(flames, flame)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = rgb(255, 150, 80), 32, 0.7
	light.Parent = flames[1]
	for index, angle in { 0.5, 2.2, 3.7 } do
		local seat = CFrame.new(at) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 1.2, -10)
		put(Shapes.rod(Vector3.new(8 + index % 2 * 2, 2.6, 2.6), seat, WOOD), false)
	end
end

local function tents()
	for _, spot in {
		{ Vector3.new(-62, 0, -214), 62, 1.35 }, { Vector3.new(-66, 0, -188), 96, 1.1 }, { Vector3.new(68, 0, -186), -118, 1.2 },
	} do
		local size = Vector3.new(15.7, 11.2, 16) * (spot[3] :: number)
		put(Shapes.prop("Tent", size, CFrame.new((spot[1] :: Vector3) + Vector3.new(0, size.Y / 2 - 0.6, 0)) * CFrame.Angles(0, math.rad(spot[2] :: number), 0)))
	end
	-- Lantern posts lead the eye from the camp to the giant
	for _, z in { -188, -160 } do
		for _, x in { -29, 29 } do
			lantern(Vector3.new(x, 0, z), 9, z == -188)
		end
		bunting(Vector3.new(-29, 11.6, z), Vector3.new(29, 11.6, z), 13)
	end
	-- Crates and barrels, so the camp looks lived in
	local random = Random.new(5)
	for _, spot in { Vector3.new(-50, 0, -228), Vector3.new(-54, 0, -231), Vector3.new(60, 0, -222), Vector3.new(57, 0, -227), Vector3.new(-51.5, 4, -229) } do
		local size = 4 + random:NextNumber() * 0.8
		local at = CFrame.new(spot + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, random:NextNumber(0, 1), 0)
		put(Shapes.box(Vector3.one * size, at, WOOD_LIGHT))
		put(Shapes.box(Vector3.new(size + 0.3, 0.8, size + 0.3), at * CFrame.new(0, size * 0.32, 0), WOOD_DARK), false, false)
		put(Shapes.box(Vector3.new(size + 0.3, 0.8, size + 0.3), at * CFrame.new(0, -size * 0.32, 0), WOOD_DARK), false, false)
	end
end

-- The way into his dreams: a ring of cloud with a swirl in it, and stars drifting out.
local function dreamGate()
	local at = Island.PORTAL
	put(Shapes.rod(Vector3.new(0.8, 20, 20), flat(at - Vector3.new(0, 0.2, 0)), rgb(150, 116, 226)), true, false)
	put(Shapes.rod(Vector3.new(0.8, 16.5, 16.5), flat(at - Vector3.new(0, 0.05, 0)), rgb(214, 190, 255)), false, false)
	local facing = CFrame.lookAt(at + Vector3.new(0, 9.5, 0), Vector3.new(Island.BANK.X, at.Y + 9.5, Island.BANK.Z))
	for index = 0, 15 do
		local angle = index / 16 * math.pi * 2
		local size = 4.6 + (index % 3) * 0.7
		put(Shapes.blob(Vector3.one * size, facing * CFrame.new(math.cos(angle) * 8.6, math.sin(angle) * 8.6, 0), if index % 2 == 0 then rgb(244, 226, 250) else rgb(206, 180, 244)), false, false)
	end
	for index, color in DREAMY do
		local disc = put(Shapes.rod(Vector3.new(0.3, 16.4 - index * 3.6, 16.4 - index * 3.6), facing * CFrame.new(0, 0, -index * 0.25) * CFrame.Angles(0, math.pi / 2, 0), color, Enum.Material.Neon), false, false)
		disc.Transparency = 0.25
		table.insert(portal, disc)
		local ring = Juice.hoop()
		ring.CFrame = facing * CFrame.new(0, 0, -1)
		ring.Color3, ring.Visible = color, true
		table.insert(portalHoops, ring)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = rgb(206, 150, 255), 34, 0.9
	light.Parent = portal[1]
	Juice.twinkle(portal[1], rgb(226, 190, 255), 12, 6)
	sign("DREAM DASH", Vector3.new(19, 4.6, 1), facing * CFrame.new(0, 14.2, 0), rgb(255, 255, 255), rgb(150, 92, 226))
end

-- Who is ahead tonight, painted on a big board by the path
local function raceBoard()
	local at = Island.BOARD
	local stand = CFrame.lookAt(at + Vector3.new(0, 10, 0), Vector3.new(Island.BANK.X, at.Y + 10, Island.BANK.Z))
	put(Shapes.box(Vector3.new(24, 17, 1.2), stand, WOOD_DARK))
	local face = put(Shapes.box(Vector3.new(22, 15, 1.2), stand * CFrame.new(0, 0, -0.3), rgb(44, 34, 78)), false, false)
	for _, x in { -10.5, 10.5 } do
		put(Shapes.rod(Vector3.new(19, 1.6, 1.6), stand * CFrame.new(x, -1, 0.8) * CFrame.Angles(0, 0, math.pi / 2), WOOD))
	end
	sign("TOP THIEVES TONIGHT", Vector3.new(25, 4, 1), stand * CFrame.new(0, 10.4, -0.3), Look.GOLD, rgb(196, 70, 96))
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence = Enum.NormalId.Front, 0
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 26
	gui.Parent = face
	standingsText = words(gui, "", CREAM, UDim2.fromScale(0.07, 0.07), UDim2.fromScale(0.86, 0.86), 3)
	standingsText.TextScaled = false
	standingsText.TextSize = 62
	standingsText.TextXAlignment, standingsText.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	standingsText.TextTruncate = Enum.TextTruncate.AtEnd
	lantern(at + Vector3.new(-13, 0, 6), 10, true)
end

function CampView.standings(text: string)
	if standingsText.Text ~= text then
		standingsText.Text = text
	end
end

function CampView.start()
	folder = Instance.new("Folder")
	folder.Name = "CampView"
	bank()
	display()
	stall()
	hearth()
	tents()
	dreamGate()
	raceBoard()
	folder.Parent = workspace
end

-- What the chalk board says. `cost` is nil once there is nothing left to buy.
function CampView.price(level: number, cost: number?, afford: boolean)
	board.detail.Text = if cost then string.format("Level %d  >  %d", level, level + 1) else "Level " .. level
	board.price.Text = if cost then Look.short(cost) .. " coins" else "MAX"
	board.button.BackgroundColor3 = if afford then Look.GREEN elseif cost then Look.CORAL else Look.GREY
end

-- `call` is 0 to 1: how much the bank should beg for attention. It is highest while you carry something.
function CampView.update(call: number, from: Vector3?)
	local now = os.clock()
	bankTag.Enabled = call > 0
	if from and call > 0 then
		bankFar.Text = math.round((from - Island.BANK).Magnitude) .. " studs"
	end
	-- The column of light fades as you walk into it, so it never washes out the screen.
	local gap = (workspace.CurrentCamera.CFrame.Position - Island.BANK) * Vector3.new(1, 0, 1)
	local away = math.clamp((gap.Magnitude - 24) / 50, 0, 1)
	bankLight[1].Transparency = 1 - away * (0.13 + 0.1 * call)
	bankLight[2].Transparency = 1 - away * (0.26 + 0.2 * call)
	for index, ring in bankRings do
		local s = (now * 0.45 + index / #bankRings) % 1
		local reach = 14.5 - 11.5 * s
		ring.Radius, ring.InnerRadius = reach, math.max(0, reach - 1.1)
		ring.Transparency = 1 - math.sin(s * math.pi) * (0.45 + 0.5 * call)
	end
	for index, ring in portalHoops do
		local s = (now * 0.35 + index / #portalHoops) % 1
		local reach = 8.2 * (1 - s)
		ring.Radius, ring.InnerRadius = reach, math.max(0, reach - 0.7)
		ring.Transparency = 1 - math.sin(s * math.pi) * 0.85
	end
	for index, disc in portal do
		disc.Transparency = 0.32 + math.sin(now * 1.7 + index * 2) * 0.12
	end
	local lift = 9 + math.abs(math.sin(now * 3)) * 3
	local size = if call > 0 then 1 else 0.001
	bankArrow:PivotTo(CFrame.new(Island.BANK + Vector3.new(0, if size == 1 then lift + 5 else -60, 0)) * CFrame.Angles(0, now * 1.4, 0))
	for index, flame in flames do
		local beat = 1 + math.noise(now * 3.4, index * 7) * 0.5
		local base = 5.6 - index * 1.2
		flame.Size = Vector3.new(base, base * 1.5 * beat, base)
	end
end

return CampView
