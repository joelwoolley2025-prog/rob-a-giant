--!strict
-- Grey-box HUD. Three things stay on screen: the noise meter, coins, and the buttons for what you can do right now.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CREAM = Color3.fromRGB(255, 244, 220)
local INK = Color3.fromRGB(34, 32, 52)
local GOLD = Color3.fromRGB(255, 200, 61)
local CORAL = Color3.fromRGB(255, 93, 93)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local Hud = {}
Hud.CREAM, Hud.GOLD, Hud.CORAL = CREAM, GOLD, CORAL

local touching: boolean = false -- on touch the button carries the word itself, not a key
local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local scale = Instance.new("UIScale")
scale.Parent = gui

local function label(parent: Instance, name: string, size: number, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.FontFace = FONT
	text.TextSize = size
	text.TextColor3 = color
	text.Text = ""
	local outline = Instance.new("UIStroke")
	outline.Color = INK
	outline.Thickness = 2.5
	outline.Parent = text
	text.Parent = parent
	return text
end

local function round(parent: Instance, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

-- Noise meter
local meter = Instance.new("Frame")
meter.Name = "Noise"
meter.AnchorPoint = Vector2.new(0.5, 0)
meter.Position = UDim2.new(0.5, 0, 0, 10)
meter.Size = UDim2.fromOffset(320, 24)
meter.BackgroundColor3 = INK
meter.BackgroundTransparency = 0.25
round(meter, UDim.new(0.5, 0))
meter.Parent = gui
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = CREAM
round(fill, UDim.new(0.5, 0))
fill.Parent = meter
local mark = Instance.new("Frame")
mark.Name = "StirMark"
mark.Position = UDim2.fromScale(0.7, 0)
mark.Size = UDim2.new(0, 3, 1, 0)
mark.BorderSizePixel = 0
mark.BackgroundColor3 = CORAL
mark.Parent = meter
local status = label(meter, "Status", 18, CREAM)
status.Size = UDim2.fromScale(1, 1)

-- One short line of help
local hint = label(gui, "Hint", 24, CREAM)
hint.AnchorPoint = Vector2.new(0.5, 0)
hint.Position = UDim2.new(0.5, 0, 0, 44)
hint.Size = UDim2.new(0, 640, 0, 30)

-- Coins
local coins = label(gui, "Coins", 34, GOLD)
coins.Position = UDim2.new(0, 18, 0, 8)
coins.Size = UDim2.fromOffset(240, 40)
coins.TextXAlignment = Enum.TextXAlignment.Left

-- Grip, only while it matters
local grip = Instance.new("Frame")
grip.Name = "Grip"
grip.AnchorPoint = Vector2.new(0.5, 1)
grip.Position = UDim2.new(0.5, 0, 1, -150)
grip.Size = UDim2.fromOffset(180, 12)
grip.BackgroundColor3 = INK
grip.BackgroundTransparency = 0.25
grip.Visible = false
round(grip, UDim.new(0.5, 0))
grip.Parent = gui
local gripFill = Instance.new("Frame")
gripFill.BackgroundColor3 = CREAM
round(gripFill, UDim.new(0.5, 0))
gripFill.Parent = grip

export type ActionButton = { button: TextButton, verb: TextLabel, ring: Frame, line: UIStroke, target: UIStroke }

local function actionButton(name: string): ActionButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(82, 82)
	button.BackgroundColor3 = INK
	button.BackgroundTransparency = 0.2
	button.AutoButtonColor = false
	button.FontFace = FONT
	button.TextSize = 32
	button.TextColor3 = CREAM
	button.Text = ""
	button.Visible = false
	round(button, UDim.new(0.5, 0))
	local target = Instance.new("UIStroke")
	target.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	target.Color = CREAM
	target.Thickness = 4
	target.Parent = button
	local verb = label(button, "Verb", 22, CREAM)
	verb.AnchorPoint = Vector2.new(0.5, 0)
	verb.Position = UDim2.new(0.5, 0, 1, 8)
	verb.Size = UDim2.fromOffset(200, 24)
	local ring = Instance.new("Frame")
	ring.Name = "BeatRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.BackgroundTransparency = 1
	ring.Visible = false
	round(ring, UDim.new(0.5, 0))
	local line = Instance.new("UIStroke")
	line.Thickness = 5
	line.Color = GOLD
	line.Parent = ring
	ring.Parent = button
	button.Parent = gui
	return { button = button, verb = verb, ring = ring, line = line, target = target }
end

Hud.use = actionButton("Use")
Hud.heave = actionButton("Heave")

local tag = Instance.new("BillboardGui")
tag.Name = "TargetTag"
tag.Size = UDim2.fromOffset(260, 60)
tag.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
tag.AlwaysOnTop = true
tag.Enabled = false
local tagText = label(tag, "Text", 20, CREAM)
tagText.Size = UDim2.fromScale(1, 1)
tag.Parent = gui

local popups = Instance.new("Frame")
popups.Name = "Popups"
popups.BackgroundTransparency = 1
popups.AnchorPoint = Vector2.new(0.5, 0.5)
popups.Position = UDim2.fromScale(0.5, 0.34)
popups.Size = UDim2.fromOffset(10, 10)
popups.Parent = gui
local stacked = 0

function Hud.popup(text: string, color: Color3?, size: number?)
	local pop = label(popups, "Popup", size or 40, color or CREAM)
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Size = UDim2.fromOffset(900, 60)
	stacked = (stacked + 1) % 3
	pop.Position = UDim2.fromOffset(0, stacked * 46)
	local grow = Instance.new("UIScale")
	grow.Scale = 0.4
	grow.Parent = pop
	pop.Text = text
	TweenService:Create(grow, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.1, function()
		local out = TweenInfo.new(0.4)
		TweenService:Create(pop, out, { TextTransparency = 1, Position = pop.Position - UDim2.fromOffset(0, 40) }):Play()
		TweenService:Create(pop:FindFirstChildOfClass("UIStroke") :: UIStroke, out, { Transparency = 1 }):Play()
		task.wait(0.45)
		pop:Destroy()
	end)
end

function Hud.noise(value: number, phase: string, up: boolean)
	fill.Size = UDim2.fromScale(math.clamp(value / 100, 0, 1), 1)
	fill.BackgroundColor3 = CREAM:Lerp(CORAL, math.clamp((value - 35) / 50, 0, 1))
	status.Text = if phase == "Awake" then (if up then "AWAKE! Double pay" else "...") elseif phase == "Stirring" then "Stirring..." else "Asleep"
end

local shownCoins, wantedCoins = 0, 0
function Hud.coins(value: number)
	wantedCoins = value
end

function Hud.hint(text: string)
	hint.Text = text
end

function Hud.grip(value: number, show: boolean)
	grip.Visible = show
	gripFill.Size = UDim2.fromScale(value / 100, 1)
	gripFill.BackgroundColor3 = if value < 30 then CORAL else CREAM
end

function Hud.target(part: BasePart?, text: string?)
	tag.Enabled = part ~= nil
	tag.Adornee = part
	tagText.Text = text or ""
end

-- `closeness` runs 0 to 1 up to the beat; nil hides the ring. `hot` means a press now would count.
function Hud.action(which: ActionButton, verb: string?, key: string, closeness: number?, hot: boolean?, short: string?)
	which.button.Visible = verb ~= nil
	if not verb then
		return
	end
	which.verb.Text = verb
	which.button.Text = if touching then (short or verb) else key
	which.ring.Visible = closeness ~= nil
	which.target.Color = if hot then GOLD else CREAM
	which.button.BackgroundColor3 = if hot then Color3.fromRGB(120, 92, 30) else INK
	if closeness then
		which.ring.Size = UDim2.fromScale(1 + (1 - closeness) * 1.5, 1 + (1 - closeness) * 1.5)
		which.line.Transparency = 0.7 - 0.7 * closeness
	end
end

function Hud.update(dt: number)
	if shownCoins ~= wantedCoins then
		local gap = wantedCoins - shownCoins
		shownCoins = if math.abs(gap) < 1 then wantedCoins else shownCoins + gap * math.min(1, dt * 7)
		coins.Text = string.format("%d coins", math.round(shownCoins))
	end
end

local function jumpButton(): GuiObject?
	local touchGui = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("TouchGui")
	return touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
end

local function layout()
	local view = workspace.CurrentCamera.ViewportSize
	touching = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	scale.Scale = math.clamp(math.min(view.X / 1100, view.Y / 620), 0.62, 1.5)
	local jump = if touching then jumpButton() else nil
	local size = 82
	if jump and jump.AbsoluteSize.X > 0 then
		-- Sit around the real jump button, at least as big as it is, wherever this device puts it.
		local s = scale.Scale
		local across = jump.AbsoluteSize.X
		size = math.max(across * 1.08, 66) / s
		local middle = (jump.AbsolutePosition + jump.AbsoluteSize / 2 - gui.AbsolutePosition) / s
		local step = across / 2 / s + size / 2 + 26
		Hud.use.button.Position = UDim2.fromOffset(middle.X - step, middle.Y)
		Hud.heave.button.Position = UDim2.fromOffset(middle.X - step * 0.18, middle.Y - step)
	elseif touching then
		Hud.use.button.Position = UDim2.new(1, -240, 1, -110)
		Hud.heave.button.Position = UDim2.new(1, -100, 1, -240)
	else
		Hud.use.button.Position = UDim2.new(0.5, -70, 1, -90)
		Hud.heave.button.Position = UDim2.new(0.5, 70, 1, -90)
	end
	for _, which in { Hud.use, Hud.heave } do
		which.button.Size = UDim2.fromOffset(size, size)
		which.button.TextWrapped = touching
		which.button.TextSize = if touching then 22 else 32
		which.verb.Visible = not touching
	end
end
function Hud.start()
	coins.Text = "0 coins"
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	layout()
	playerGui.DescendantAdded:Connect(function(added)
		if added.Name == "JumpButton" and added:IsA("GuiObject") then
			added:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
			task.defer(layout)
		end
	end)
	local jump = jumpButton()
	if jump then
		jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	end
end

return Hud
