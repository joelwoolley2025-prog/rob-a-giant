--!strict
-- The GUI kit: fat white lettering with thick outlines, glossy buttons with a lip, windows with a bright header.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Fx = require(script.Parent.Fx)
local Look = require(ReplicatedStorage.Shared.Look)
local PropDefs = require(ReplicatedStorage.Shared.PropDefs)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local POP = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Kit = {}
Kit.FONT = Font.fromEnum(Enum.Font.FredokaOne)

local function apply(made: any, props: { [string]: any }?)
	for key, value in props or {} do
		made[key] = value
	end
end

function Kit.frame(parent: Instance?, props: { [string]: any }?): Frame
	local made = Instance.new("Frame")
	made.BorderSizePixel = 0
	apply(made, props)
	made.Parent = parent
	return made
end

function Kit.round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if radius <= 1 then UDim.new(radius, 0) else UDim.new(0, radius)
	corner.Parent = parent
end

function Kit.outline(parent: Instance, thickness: number, color: Color3?): UIStroke
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = color or Look.INK, thickness
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.LineJoinMode = Enum.LineJoinMode.Round
	line.Parent = parent
	return line
end

function Kit.gradient(parent: Instance, top: Color3, bottom: Color3, turn: number?): UIGradient
	local made = Instance.new("UIGradient")
	made.Color = ColorSequence.new(top, bottom)
	made.Rotation = turn or 90
	made.Parent = parent
	return made
end

-- Lettering. The outline sits behind the fill, so letters stay fat at every size.
function Kit.text(parent: Instance?, text: string, size: number, color: Color3?, props: { [string]: any }?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = Kit.FONT
	label.TextSize = size
	label.TextColor3 = color or WHITE
	label.Text = text
	label.Size = UDim2.fromScale(1, 1)
	local line = Instance.new("UIStroke")
	line.Name = "Line"
	line.Color = Look.INK
	line.Thickness = math.clamp(size * 0.105, 1.6, 6)
	line.LineJoinMode = Enum.LineJoinMode.Round
	line.Parent = label
	apply(label, props)
	label.Parent = parent
	return label
end

-- Shrinks lettering to fit its box, up to `size`.
function Kit.fit(label: TextLabel, size: number): TextLabel
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = label
	return label
end

-- Makes a flat card look moulded: light catches the top edge and the bottom falls into shade.
function Kit.sheen(card: GuiObject, radius: number)
	local top = Kit.frame(card, { Name = "Sheen", Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 0, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, ZIndex = card.ZIndex })
	Kit.round(top, 1)
	local foot = Kit.frame(card, { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = WHITE, ZIndex = card.ZIndex })
	Kit.round(foot, radius)
	local fall = Kit.gradient(foot, BLACK, BLACK)
	fall.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.95), NumberSequenceKeypoint.new(1, 0.62) })
end

export type Button = { root: TextButton, face: Frame, label: TextLabel, scale: UIScale, paint: (Color3) -> () }

-- A button with a glossy face sitting on a darker lip. It dips when pressed and swells under the mouse.
function Kit.button(parent: Instance?, text: string, textSize: number, color: Color3, props: { [string]: any }?, pressed: (() -> ())?): Button
	local root = Instance.new("TextButton")
	root.Text = ""
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	Kit.round(root, 14)
	Kit.outline(root, 3.5)
	local face = Kit.frame(root, { Name = "Face", Size = UDim2.new(1, 0, 1, -6) })
	Kit.round(face, 12)
	local shade = Kit.gradient(face, WHITE, Color3.fromRGB(214, 214, 214))
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.48, Color3.fromRGB(244, 244, 244)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(222, 222, 222)), ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 204, 204)),
	})
	local gloss = Kit.frame(face, { Name = "Gloss", BackgroundColor3 = WHITE, BackgroundTransparency = 0.62, Position = UDim2.new(0, 7, 0, 4), Size = UDim2.new(1, -14, 0, 5) })
	Kit.round(gloss, 1)
	local label = Kit.text(face, text, textSize, WHITE, { ZIndex = 3 })
	local scale = Instance.new("UIScale")
	scale.Parent = root
	apply(root, props)
	root.Parent = parent

	local function paint(now: Color3)
		face.BackgroundColor3 = now
		root.BackgroundColor3 = now:Lerp(BLACK, 0.42)
	end
	paint(color)

	local function dip(down: boolean)
		TweenService:Create(face, QUICK, { Position = UDim2.fromOffset(0, if down then 5 else 0) }):Play()
		TweenService:Create(scale, if down then QUICK else POP, { Scale = if down then 0.94 else 1 }):Play()
	end
	root.MouseButton1Down:Connect(function()
		dip(true)
	end)
	root.MouseButton1Up:Connect(function()
		dip(false)
	end)
	root.MouseEnter:Connect(function()
		TweenService:Create(scale, POP, { Scale = 1.06 }):Play()
	end)
	root.MouseLeave:Connect(function()
		dip(false)
	end)
	if pressed then
		root.Activated:Connect(function()
			Fx.play("click", 1, 0.9)
			pressed()
		end)
	end
	return { root = root, face = face, label = label, scale = scale, paint = paint }
end

-- One of our own treasures as an icon. `dark` draws it as a silhouette.
function Kit.icon(parent: Instance?, prop: string, props: { [string]: any }?, dark: boolean?): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient, view.LightColor = Color3.fromRGB(196, 188, 210), Color3.fromRGB(255, 250, 238)
	view.LightDirection = Vector3.new(0.5, -0.8, 1)
	apply(view, props)
	local def = PropDefs[prop]
	local part = Shapes.prop(prop, def.native, CFrame.Angles(0, math.rad(if def.flat then 18 else 24), 0))
	local mesh = part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh
	if dark then
		mesh.TextureId = ""
		mesh.VertexColor = Vector3.new(0.06, 0.05, 0.12)
		part.Color = Color3.fromRGB(12, 10, 26)
	end
	part.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local reach = def.native.Magnitude * 0.5 / math.tan(math.rad(15)) * 0.86
	camera.CFrame = CFrame.lookAt(Vector3.new(0, reach * 0.16, -reach), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	return view
end

-- The coin everywhere in the GUI: a drawn disc, so it can be spawned by the dozen.
function Kit.coin(parent: Instance?, size: number, props: { [string]: any }?): Frame
	local disc = Kit.frame(parent, { Name = "Coin", Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE })
	Kit.round(disc, 1)
	Kit.outline(disc, math.max(1.6, size * 0.08), Look.INK)
	Kit.gradient(disc, Color3.fromRGB(255, 228, 112), Color3.fromRGB(246, 160, 32))
	local inner = Kit.frame(disc, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), BackgroundTransparency = 1 })
	Kit.round(inner, 1)
	Kit.outline(inner, math.max(1.2, size * 0.07), Color3.fromRGB(214, 128, 22))
	-- The sleepy face from the real coins
	for _, x in { 0.28, 0.72 } do
		local eye = Kit.frame(inner, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.42), Size = UDim2.fromScale(0.26, 0.1), BackgroundColor3 = Color3.fromRGB(168, 90, 20) })
		Kit.round(eye, 1)
	end
	local smile = Instance.new("TextLabel")
	smile.BackgroundTransparency = 1
	smile.FontFace, smile.Text, smile.TextScaled = Kit.FONT, ")", true -- a bracket on its side makes a neat grin
	smile.TextColor3, smile.Rotation = Color3.fromRGB(168, 90, 20), 90
	smile.AnchorPoint, smile.Position, smile.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.66), UDim2.fromScale(0.7, 0.7)
	smile.Parent = inner
	apply(disc, props)
	return disc
end

export type Window = { root: Frame, body: Frame, open: (boolean) -> (), isOpen: () -> boolean }

-- On a phone a window grows to use the height there is, so its buttons are big enough for thumbs.
local function roomFor(parent: Instance, size: Vector2): number
	local screen = parent :: ScreenGui
	local gui = screen:FindFirstChildOfClass("UIScale")
	local s = if gui then gui.Scale else 1
	if s > 0.85 then
		return 1
	end
	local room = screen.AbsoluteSize * 0.95 / s
	return math.clamp(math.min(room.X / size.X, room.Y / size.Y), 0.7, 1.35)
end

-- A window: dark body, bright header with a diamond pattern, a big red X. Only one is open at a time.
local current: Window? = nil

-- Roblox's own player list sits in the top right corner, over everything, and would cover a window's X on a small screen.
local function playerList(show: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, show)
	end)
end
function Kit.window(parent: Instance, title: string, size: Vector2, top: Color3, bottom: Color3): Window
	local root = Kit.frame(parent, {
		Name = title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundTransparency = 1, Visible = false, ZIndex = 20, Active = true,
	})
	-- The world dims behind an open window, and the window casts a soft shadow, so it clearly floats in front.
	Kit.frame(root, { Name = "Dim", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5000, 5000), BackgroundColor3 = Color3.fromRGB(16, 8, 40), BackgroundTransparency = 0.55, ZIndex = -4 })
	for step = 1, 3 do
		local shade = Kit.frame(root, { Name = "Shade", Position = UDim2.fromOffset(-step * 5, 8 + step * 3), Size = UDim2.new(1, step * 10, 1, step * 5), BackgroundColor3 = BLACK, BackgroundTransparency = 0.8, ZIndex = -3 })
		Kit.round(shade, 26 + step * 4)
	end
	local back = Kit.frame(root, { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = -2 })
	Kit.round(back, 22)
	Kit.outline(back, 5)
	Kit.gradient(back, Color3.fromRGB(58, 44, 104), Color3.fromRGB(26, 20, 52))
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local header = Kit.frame(root, { Name = "Header", Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = WHITE, ClipsDescendants = true })
	Kit.round(header, 22)
	Kit.gradient(header, top, bottom, 20)
	for column = 0, 26 do
		for row = 0, 2 do
			local gem = Kit.frame(header, {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(column * 36 + (row % 2) * 18, row * 30 + 4), Size = UDim2.fromOffset(15, 15),
				Rotation = 45, BackgroundColor3 = WHITE, BackgroundTransparency = 0.88,
			})
			Kit.round(gem, 3)
		end
	end
	Kit.frame(root, { Name = "Rule", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Look.INK })
	Kit.text(header, title, 40, WHITE, { Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -110, 1, -4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
	local body = Kit.frame(root, { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 80), Size = UDim2.new(1, -32, 1, -96) })

	local window: Window
	local shown = false
	local function open(show: boolean)
		if show == shown then
			return
		end
		shown = show
		if show then
			if current and current ~= window then
				current.open(false)
			end
			current = window
			playerList(false)
			root.Visible = true
			local full = roomFor(parent, size)
			scale.Scale = full * 0.7
			TweenService:Create(scale, POP, { Scale = full }):Play()
			Fx.play("swish", 1.1, 0.6)
		else
			if current == window then
				current = nil
				playerList(true)
			end
			local out = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.7 })
			out.Completed:Once(function()
				if not shown then
					root.Visible = false
				end
			end)
			out:Play()
		end
	end
	Kit.button(root, "X", 30, Look.CORAL, {
		Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 7), Size = UDim2.fromOffset(52, 50), ZIndex = 24,
	}, function()
		open(false)
	end)
	window = { root = root, body = body, open = open, isOpen = function()
		return shown
	end }
	return window
end

-- Little diamonds bursting out of the middle of a card or button.
function Kit.burst(parent: GuiObject, count: number, color: Color3)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + math.random() * 0.4
		local size = math.random(12, 22)
		local bit = Kit.frame(parent, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(size, size), Rotation = 45,
			BackgroundColor3 = if index % 2 == 0 then WHITE else color, ZIndex = 35,
		})
		Kit.round(bit, 3)
		Kit.outline(bit, 2)
		local far = UDim2.new(0.5, math.cos(angle) * math.random(80, 150), 0.4, math.sin(angle) * math.random(80, 150))
		local out = TweenService:Create(bit, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = far, Size = UDim2.new(), Rotation = 225 })
		out.Completed:Once(function()
			bit:Destroy()
		end)
		out:Play()
	end
end

-- A quick squash and stretch, for anything that just changed.
function Kit.bump(scale: UIScale, amount: number)
	scale.Scale = 1 + amount
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

return Kit
