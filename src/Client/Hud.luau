--!strict
-- What stays on screen during play: how dizzy he is, your coins with the menu buttons under them, and what you can do now.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Look = require(ReplicatedStorage.Shared.Look)

local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local INK, GOLD, CORAL, CREAM = Look.INK, Look.GOLD, Look.CORAL, Look.CREAM

local Hud = {}
Hud.CREAM, Hud.GOLD, Hud.CORAL = CREAM, GOLD, CORAL

local touching: boolean = false -- on touch the button carries the word itself, not a key
local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2 -- windows cover Roblox's own touch controls
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Hud.gui = gui
local scale = Instance.new("UIScale")
scale.Parent = gui

-- How dizzy he is, or how long he will stay down -----------------------------------------------------------------------------------------------------------
local meter = Kit.frame(gui, { Name = "Dizzy", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 22, 0, 12), Size = UDim2.fromOffset(390, 38), BackgroundColor3 = rgb(40, 33, 66) })
Kit.round(meter, 1)
Kit.outline(meter, 4)
local fill = Kit.frame(meter, { Name = "Fill", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0, 0, 1, -8), BackgroundColor3 = WHITE })
Kit.round(fill, 1)
local fillPaint = Kit.gradient(fill, rgb(150, 236, 110), rgb(92, 196, 74))
local fillGloss = Kit.frame(fill, { Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0, 5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55 })
Kit.round(fillGloss, 1)
local status = Kit.text(meter, "", 22, WHITE, { ZIndex = 4 })
local meterScale = Instance.new("UIScale")
meterScale.Parent = meter

-- How angry he is: five little flames under the bar
local flames: { Frame } = {}
for index = 1, 5 do
	local flame = Kit.frame(meter, { Name = "Rage" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -104 + index * 17, 1, 9), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = rgb(40, 33, 66), Rotation = 45, ZIndex = 6 })
	Kit.round(flame, 0.3)
	Kit.outline(flame, 3)
	flames[index] = flame
end

-- Old Mossback's face, which does whatever the real one is doing
local badge = Kit.frame(meter, { Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -8, 0.5, 2), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = rgb(232, 156, 106), ZIndex = 5 })
Kit.round(badge, 1)
Kit.outline(badge, 4)
local lids, eyes, brows = {}, {}, {}
for index, x in { 0.3, 0.7 } do
	local eye = Kit.frame(badge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.4), Size = UDim2.fromScale(0.27, 0.27), BackgroundColor3 = WHITE, ZIndex = 6 })
	Kit.round(eye, 1)
	local dot = Kit.frame(eye, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = INK, ZIndex = 7 })
	Kit.round(dot, 1)
	eyes[index] = eye
	local lid = Kit.frame(badge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.42), Size = UDim2.fromScale(0.26, 0.07), BackgroundColor3 = rgb(104, 56, 40), ZIndex = 8 })
	Kit.round(lid, 1)
	lids[index] = lid
	local brow = Kit.frame(badge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.2), Size = UDim2.fromScale(0.32, 0.12), BackgroundColor3 = rgb(96, 164, 66), ZIndex = 8 })
	Kit.round(brow, 1)
	brows[index] = brow
end
local beard = Kit.frame(badge, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1.02), Size = UDim2.fromScale(0.86, 0.36), BackgroundColor3 = rgb(116, 188, 80), ZIndex = 6 })
Kit.round(beard, 0.6)
local snout = Kit.frame(badge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(0.34, 0.27), BackgroundColor3 = rgb(246, 132, 108), ZIndex = 9 })
Kit.round(snout, 1)

-- One short line of help
local hint = Kit.text(gui, "", 25, WHITE, { Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.new(0, 760, 0, 32) })
local hintScale = Instance.new("UIScale")
hintScale.Parent = hint

-- Tonight's race: your place and your points. Hidden until there is something to show.
local race = Kit.frame(gui, { Name = "Race", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.5, -226, 0, 14), Size = UDim2.fromOffset(138, 34), BackgroundColor3 = WHITE, Visible = false })
Kit.round(race, 1)
Kit.outline(race, 4)
local racePaint = Kit.gradient(race, rgb(255, 214, 92), rgb(240, 138, 28))
local raceText = Kit.fit(Kit.text(race, "", 20, WHITE, { Position = UDim2.fromOffset(10, 2), Size = UDim2.new(1, -20, 1, -4), ZIndex = 3 }), 20)
local raceScale = Instance.new("UIScale")
raceScale.Parent = race
local racePoints = 0
function Hud.race(place: number, points: number, rivals: number)
	race.Visible = place > 0
	if place == 0 then
		racePoints = 0
		return
	end
	local rank = if place == 1 then "1st" elseif place == 2 then "2nd" elseif place == 3 then "3rd" else place .. "th"
	raceText.Text = if rivals > 1 then string.format("%s  %d pts", rank, points) else points .. " points"
	racePaint.Color = if place == 1 then ColorSequence.new(rgb(255, 214, 92), rgb(240, 138, 28)) else ColorSequence.new(rgb(150, 176, 255), rgb(84, 88, 214))
	if points > racePoints then
		Kit.bump(raceScale, 0.35)
	end
	racePoints = points
end

-- A big clock at the top: the Dream Dash runs against it.
local clock = Kit.text(gui, "", 62, WHITE, { Name = "Clock", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(420, 64), Visible = false })
local clockNote = Kit.text(gui, "", 24, WHITE, { Name = "ClockNote", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(420, 28), Visible = false })
function Hud.clock(text: string?, note: string?, color: Color3?)
	clock.Visible, clockNote.Visible = text ~= nil, text ~= nil
	clock.Text, clockNote.Text = text or "", note or ""
	clock.TextColor3 = color or WHITE
end

-- What is on your head, and what banking it right now would multiply it by
local pile = Kit.frame(gui, { Name = "Stack", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -172), Size = UDim2.fromOffset(250, 34), BackgroundColor3 = rgb(40, 33, 66), Visible = false })
Kit.round(pile, 1)
Kit.outline(pile, 4)
local pileFill = Kit.frame(pile, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0, 0, 1, -8), BackgroundColor3 = WHITE })
Kit.round(pileFill, 1)
Kit.gradient(pileFill, rgb(255, 226, 110), rgb(255, 150, 54))
local pileText = Kit.text(pile, "", 20, WHITE, { ZIndex = 3 })
local pileScale = Instance.new("UIScale")
pileScale.Parent = pile
local pileCount = 0
function Hud.stack(count: number, most: number, times: number)
	pile.Visible = count > 0
	if count ~= pileCount then
		if count > pileCount then
			Kit.bump(pileScale, 0.3)
		end
		pileCount = count
	end
	if count > 0 then
		local s = math.min(1, count / most)
		pileFill.Size = UDim2.new(s, -8 * s, 1, -8)
		pileText.Text = string.format("%s %d/%d   PAYS x%s", if count >= most then "FULL" else "STACK", count, most, string.format("%.2f", times):gsub("%.?0+$", ""))
	end
end

-- Your chain: a fat number that shakes as it grows, and a line running out under it
local chain = Kit.frame(gui, { Name = "Chain", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 190, 0.4, 0), Size = UDim2.fromOffset(190, 84), BackgroundTransparency = 1, Visible = false })
local chainText = Kit.text(chain, "", 66, GOLD, { Size = UDim2.new(1, 0, 0, 64), TextXAlignment = Enum.TextXAlignment.Left })
Kit.text(chain, "CHAIN", 20, WHITE, { Position = UDim2.fromOffset(2, -12), Size = UDim2.fromOffset(120, 22), TextXAlignment = Enum.TextXAlignment.Left })
local chainBar = Kit.frame(chain, { Position = UDim2.fromOffset(2, 66), Size = UDim2.fromOffset(120, 10), BackgroundColor3 = rgb(40, 33, 66) })
Kit.round(chainBar, 1)
Kit.outline(chainBar, 3)
local chainFill = Kit.frame(chainBar, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD })
Kit.round(chainFill, 1)
local chainScale = Instance.new("UIScale")
chainScale.Parent = chain
local chainCount = 0
function Hud.chain(count: number, left: number)
	chain.Visible = count >= 2
	if count ~= chainCount then
		if count > chainCount then
			Kit.bump(chainScale, math.min(0.25 + count * 0.02, 0.5))
			chain.Rotation = math.random(-6, 6)
		end
		chainCount = count
		chainText.Text = "x" .. count
		chainText.TextColor3 = if count >= 15 then rgb(255, 110, 220) elseif count >= 10 then CORAL elseif count >= 5 then rgb(255, 160, 60) else GOLD
	end
	chainFill.Size = UDim2.fromScale(left, 1)
	chainFill.BackgroundColor3 = if left < 0.35 then CORAL else GOLD
end

-- The banner while he is down
local banner = Kit.frame(gui, { Name = "RobHim", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(330, 58), BackgroundColor3 = WHITE, Visible = false })
Kit.round(banner, 18)
Kit.outline(banner, 5)
local bannerPaint = Kit.gradient(banner, rgb(150, 236, 92), rgb(54, 168, 62))
local bannerText = Kit.text(banner, "ROB HIM!", 36, WHITE, { ZIndex = 3 })
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner

-- Level, coins and menu ----------------------------------------------------------------------------------------------------
local side = Kit.frame(gui, { Name = "Side", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.42, 0), Size = UDim2.fromOffset(250, 302), BackgroundTransparency = 1 })

local xpBar = Kit.frame(side, { Name = "Xp", Position = UDim2.fromOffset(34, 3), Size = UDim2.fromOffset(204, 30), BackgroundColor3 = rgb(40, 33, 66) })
Kit.round(xpBar, 1)
Kit.outline(xpBar, 4)
local xpFill = Kit.frame(xpBar, { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(0, 0, 1, -6), BackgroundColor3 = WHITE })
Kit.round(xpFill, 1)
Kit.gradient(xpFill, rgb(110, 226, 255), rgb(44, 132, 255))
local xpText = Kit.text(xpBar, "", 17, WHITE, { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -30, 1, 0), ZIndex = 3 })
local badgeLevel = Kit.frame(side, { Name = "Level", Size = UDim2.fromOffset(62, 62), BackgroundColor3 = WHITE, ZIndex = 4 })
Kit.round(badgeLevel, 1)
Kit.outline(badgeLevel, 4)
Kit.gradient(badgeLevel, rgb(126, 214, 255), rgb(58, 88, 240))
Kit.text(badgeLevel, "LEVEL", 13, WHITE, { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 12), ZIndex = 5 })
local levelText = Kit.text(badgeLevel, "1", 33, WHITE, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 36), ZIndex = 5 })
local levelScale = Instance.new("UIScale")
levelScale.Parent = badgeLevel
-- What you are working towards, always in view
local goalText = Kit.text(side, "", 18, CREAM, { Name = "Goal", Position = UDim2.fromOffset(70, 37), Size = UDim2.fromOffset(240, 24), TextXAlignment = Enum.TextXAlignment.Left })

local purse = Kit.frame(side, { Name = "Purse", Size = UDim2.fromOffset(158, 46), Position = UDim2.fromOffset(20, 76), BackgroundColor3 = rgb(40, 33, 66) })
Kit.round(purse, 1)
Kit.outline(purse, 4)
local purseScale = Instance.new("UIScale")
purseScale.Parent = purse
local purseCoin = Kit.coin(purse, 56, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, 0), ZIndex = 3 })
local coins = Kit.text(purse, "0", 33, GOLD, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -52, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
local income = Kit.text(side, "", 20, rgb(140, 240, 100), { Position = UDim2.fromOffset(188, 88), Size = UDim2.fromOffset(110, 22), TextXAlignment = Enum.TextXAlignment.Left })

export type MenuButton = { button: Kit.Button, dot: Frame }

local menuCount = 0
-- `prop` is one of our treasures, used as the icon.
function Hud.menu(name: string, prop: string?, glyph: string?, color: Color3, pressed: () -> ()): MenuButton
	local place = UDim2.fromOffset(menuCount % 3 * 80, 140 + menuCount // 3 * 84)
	local made = Kit.button(side, "", 20, color, { Name = name, Position = place, Size = UDim2.fromOffset(70, 68) }, pressed)
	menuCount += 1
	if prop then
		Kit.icon(made.face, prop, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(1.02, 1.02), ZIndex = 3 })
	else
		Kit.text(made.face, glyph or "", 42, WHITE, { Position = UDim2.fromScale(0, -0.09), ZIndex = 3 })
	end
	Kit.text(made.face, name, 17, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 8), Size = UDim2.fromOffset(90, 20), ZIndex = 5 })
	local dot = Kit.frame(made.root, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = CORAL, Visible = false, ZIndex = 8 })
	Kit.round(dot, 1)
	Kit.outline(dot, 3)
	Kit.text(dot, "!", 18, WHITE, { ZIndex = 9 })
	return { button = made, dot = dot }
end

-- Boosts that are running, with the time they have left ---------------------------------------------------------------------
local boostRow = Kit.frame(gui, { Name = "BoostTimers", Position = UDim2.new(0.5, 232, 0, 6), Size = UDim2.fromOffset(240, 60), BackgroundTransparency = 1 })
local boostLine = Instance.new("UIListLayout")
boostLine.FillDirection, boostLine.Padding = Enum.FillDirection.Horizontal, UDim.new(0, 10)
boostLine.Parent = boostRow
local boostChips: { [string]: { root: Frame, time: TextLabel } } = {}
for _, boost in Boosts.list do
	if not boost.gives then
		local chip = Kit.frame(boostRow, { Name = boost.key, Size = UDim2.fromOffset(46, 46), BackgroundColor3 = WHITE, Visible = false })
		Kit.round(chip, 1)
		Kit.outline(chip, 3.5)
		Kit.gradient(chip, boost.color:Lerp(WHITE, 0.25), boost.color:Lerp(Color3.new(), 0.3))
		Kit.icon(chip, boost.prop, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.98, 0.98), ZIndex = 2 })
		local time = Kit.text(chip, "", 16, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(60, 18), ZIndex = 3 })
		boostChips[boost.key] = { root = chip, time = time }
	end
end

function Hud.boosts()
	for key, chip in boostChips do
		local left = Boosts.left(Players.LocalPlayer, key)
		chip.root.Visible = left > 0
		if left > 0 then
			chip.time.Text = string.format("%d:%02d", left // 60, left % 60)
			chip.time.TextColor3 = if left < 15 and os.clock() % 0.6 < 0.3 then CORAL else WHITE
		end
	end
end

-- Grip, only while it matters ----------------------------------------------------------------------------------------------
local grip = Kit.frame(gui, { Name = "Grip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -168), Size = UDim2.fromOffset(190, 20), BackgroundColor3 = rgb(40, 33, 66), Visible = false })
Kit.round(grip, 1)
Kit.outline(grip, 3.5)
local gripFill = Kit.frame(grip, { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = WHITE })
Kit.round(gripFill, 1)
Kit.text(grip, "GRIP", 16, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(100, 18) })

-- Action buttons -----------------------------------------------------------------------------------------------------------
export type ActionButton = { button: TextButton, face: Frame, key: TextLabel, verb: TextLabel, ring: Frame, line: UIStroke, target: UIStroke, scale: UIScale, base: Color3 }

local function actionButton(name: string, base: Color3): ActionButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(86, 86)
	button.BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), 0.45)
	button.AutoButtonColor = false
	button.Text = ""
	button.Visible = false
	Kit.round(button, 1)
	local target = Kit.outline(button, 4.5)
	local face = Kit.frame(button, { Name = "Face", Size = UDim2.new(1, 0, 1, -7), BackgroundColor3 = base })
	Kit.round(face, 1)
	Kit.gradient(face, WHITE, rgb(196, 196, 196))
	local gloss = Kit.frame(face, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.fromScale(0.5, 0.13), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5 })
	Kit.round(gloss, 1)
	local key = Kit.text(face, "", 36, WHITE, { ZIndex = 3 })
	local verb = Kit.text(button, "", 24, WHITE, { Name = "Verb", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(260, 28) })
	local ring = Kit.frame(button, { Name = "BeatRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false })
	Kit.round(ring, 1)
	local line = Kit.outline(ring, 6, GOLD)
	local grow = Instance.new("UIScale")
	grow.Parent = button
	button.Parent = gui
	return { button = button, face = face, key = key, verb = verb, ring = ring, line = line, target = target, scale = grow, base = base }
end

Hud.use = actionButton("Use", rgb(94, 206, 92))
Hud.bonk = actionButton("Bonk", rgb(255, 118, 64))
Hud.dodge = actionButton("Dodge", rgb(80, 168, 255))

-- The prompt that floats on the thing itself: a beat ring you can watch without looking away from the loot.
local tag = Instance.new("BillboardGui")
tag.Name = "TargetTag"
tag.Size = UDim2.fromOffset(150, 150)
tag.AlwaysOnTop = true
tag.LightInfluence = 0
tag.Enabled = false
local tagScale = Instance.new("UIScale")
tagScale.Parent = tag
local tagGoal = Kit.frame(tag, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(58, 58), BackgroundColor3 = INK, BackgroundTransparency = 0.45 })
Kit.round(tagGoal, 1)
local tagGoalLine = Kit.outline(tagGoal, 6, WHITE)
local tagRing = Kit.frame(tag, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 })
Kit.round(tagRing, 1)
local tagRingLine = Kit.outline(tagRing, 8, GOLD)
local tagWord = Kit.text(tag, "", 24, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4 })
tag.Parent = gui

-- How far through prying a tough piece is
local pips = Kit.frame(tag, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 44), Size = UDim2.fromOffset(96, 15), BackgroundColor3 = rgb(40, 33, 66), Visible = false })
Kit.round(pips, 1)
Kit.outline(pips, 3)
local pipFill = Kit.frame(pips, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD })
Kit.round(pipFill, 1)

-- Popups ---------------------------------------------------------------------------------------------------------------------
local popups = Kit.frame(gui, { Name = "Popups", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(10, 10), ZIndex = 40 }) -- over any open window
local stacked = 0
local BIG = 56

function Hud.popup(text: string, color: Color3?, size: number?)
	local tall = size or 40
	if tall >= BIG then
		-- A shout gets the stage to itself.
		popups:ClearAllChildren()
		stacked = 0
	else
		stacked = (stacked + 1) % 3
	end
	local pop = Kit.text(popups, text, tall, color or WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(980, 70), Position = UDim2.fromOffset(0, stacked * 56), Rotation = math.random(-4, 4), ZIndex = 12 })
	local grow = Instance.new("UIScale")
	grow.Scale = 0.2
	grow.Parent = pop
	local line = pop:FindFirstChild("Line") :: UIStroke
	TweenService:Create(grow, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.95 + tall / 110, function()
		local out = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(pop, out, { TextTransparency = 1, Position = pop.Position - UDim2.fromOffset(0, 46) }):Play()
		TweenService:Create(line, out, { Transparency = 1 }):Play()
		task.wait(0.32)
		pop:Destroy()
	end)
end

-- A card that slides in from the right: new finds, big hauls by other people.
local toasts = Kit.frame(gui, { Name = "Toasts", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0.27, 0), Size = UDim2.fromOffset(320, 10) })
local toastCount = 0
function Hud.toast(prop: string, title: string, detail: string, rarity: Look.Rarity, seconds: number?)
	toastCount += 1
	local slot = (toastCount - 1) % (if touching then 2 else 3) -- a third would cover the Dodge button on a phone
	local card = Kit.frame(toasts, { Size = UDim2.fromOffset(320, 74), Position = UDim2.fromOffset(380, slot * 84), BackgroundColor3 = WHITE, ZIndex = 10 })
	Kit.round(card, 16)
	Kit.outline(card, 4)
	Kit.gradient(card, rarity.color, rarity.dark)
	Kit.icon(card, prop, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(68, 68), ZIndex = 11 })
	Kit.text(card, title, 22, WHITE, { Position = UDim2.fromOffset(78, 9), Size = UDim2.new(1, -88, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 11 })
	Kit.fit(Kit.text(card, detail, 18, CREAM, { Position = UDim2.fromOffset(78, 37), Size = UDim2.new(1, -88, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 }), 18)
	TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, slot * 84) }):Play()
	task.delay(seconds or 3.4, function()
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(380, slot * 84) }):Play()
		task.wait(0.35)
		card:Destroy()
	end)
end

-- Numbers ----------------------------------------------------------------------------------------------------------------------
local shownCoins, wantedCoins = 0, 0
local held = 0 -- coins still in the air, not counted yet
function Hud.coins(value: number, perSecond: number)
	wantedCoins = value
	income.Text = if perSecond > 0 then string.format("+%s/s", if perSecond < 10 then string.format("%.1f", perSecond) else Look.short(perSecond)) else ""
end

-- Coins already paid by the server but still on their way, as far as the player can see.
function Hud.hold(amount: number, seconds: number)
	held += amount
	task.delay(seconds, function()
		held = 0
	end)
end

-- Coins burst out of a point in the world and stream into the purse. The number only moves as they land.
function Hud.flyCoins(from: Vector3, count: number, amount: number)
	local camera = workspace.CurrentCamera
	local at, seen = camera:WorldToScreenPoint(from)
	local s = scale.Scale
	local start = if seen then Vector2.new(at.X, at.Y) / s else gui.AbsoluteSize / s / 2
	local goal = (purseCoin.AbsolutePosition - gui.AbsolutePosition + purseCoin.AbsoluteSize / 2) / s
	for index = 1, count do
		task.delay(index * 0.035, function()
			local size = math.random(26, 40)
			local coin = Kit.coin(gui, size, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(start.X, start.Y), ZIndex = 15 })
			local angle = math.random() * math.pi * 2
			local out = start + Vector2.new(math.cos(angle), math.sin(angle)) * math.random(50, 170)
			TweenService:Create(coin, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(out.X, out.Y) }):Play()
			task.wait(0.3)
			local fly = TweenInfo.new(0.42 + math.random() * 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(coin, fly, { Position = UDim2.fromOffset(goal.X, goal.Y), Size = UDim2.fromOffset(24, 24) }):Play()
			task.wait(fly.Time)
			coin:Destroy()
			held = math.max(0, held - amount / count)
			Kit.bump(purseScale, 0.16)
			if index % 2 == 0 then
				Fx.play("note", 1.5 + index / count, 0.35)
			end
		end)
	end
end

-- The level badge. The bar slides up to where it should be; a new level empties it and makes the badge jump.
local shownLevel, shownShare = 0, 0
function Hud.level(level: number, xp: number, dt: number)
	local need = Levels.need(level)
	if level ~= shownLevel then
		if shownLevel ~= 0 then
			Kit.bump(levelScale, 0.5)
			Kit.burst(badgeLevel, 12, rgb(110, 226, 255))
		end
		shownLevel, shownShare = level, 0
		levelText.Text = tostring(level)
		local at, what = Levels.goal(level)
		goalText.Text = if at then string.format("Level %d: %s", at, what) else what
	end
	local share = if level >= Levels.MAX then 1 else math.clamp(xp / need, 0, 1)
	shownShare += (share - shownShare) * math.min(1, dt * 6)
	xpFill.Size = UDim2.new(shownShare, -6 * shownShare, 1, -6)
	xpFill.Visible = shownShare > 0.02
	xpText.Text = if level >= Levels.MAX then "MAX" else string.format("%s / %s XP", Look.short(xp), Look.short(need))
end

local lastHint = ""
function Hud.hint(text: string)
	hint.Visible = text ~= "" and not banner.Visible and not clock.Visible
	if text ~= lastHint then
		lastHint = text
		hint.Text = text
		Kit.bump(hintScale, 0.25)
	end
end

function Hud.grip(value: number, show: boolean)
	grip.Visible = show
	gripFill.Size = UDim2.new(value / 100, -6 * value / 100, 1, -6)
	gripFill.BackgroundColor3 = if value < 30 then (if os.clock() % 0.3 < 0.15 then WHITE else CORAL) elseif value < 60 then GOLD else rgb(130, 226, 96)
end

function Hud.target(part: BasePart?, word: string?, closeness: number?, hot: boolean?, done: number?, locked: boolean?)
	tag.Enabled = part ~= nil
	if not part then
		return
	end
	tag.Adornee = part
	tagWord.Text = word or ""
	tagRing.Visible = closeness ~= nil
	tagGoalLine.Color = if locked then CORAL elseif hot then GOLD else WHITE
	tagGoal.BackgroundColor3 = if locked then rgb(120, 26, 46) elseif hot then rgb(196, 134, 20) else INK
	tagScale.Scale = scale.Scale * (if hot then 1.18 else 1)
	if closeness then
		local wide = 58 + (1 - closeness) * 92
		tagRing.Size = UDim2.fromOffset(wide, wide)
		tagRingLine.Color = if hot then WHITE else GOLD
		tagRingLine.Transparency = 0.55 - 0.55 * closeness
	end
	pips.Visible = done ~= nil
	pipFill.Size = UDim2.fromScale(done or 0, 1)
end

-- `closeness` runs 0 to 1 up to the beat; nil hides the ring. `hot` means a press now would count.
function Hud.action(which: ActionButton, verb: string?, key: string, closeness: number?, hot: boolean?, short: string?)
	if verb and not which.button.Visible then
		Kit.bump(which.scale, 0.3)
	end
	which.button.Visible = verb ~= nil
	if not verb then
		return
	end
	which.verb.Text = verb
	which.key.Text = if touching then (short or verb) else key
	which.ring.Visible = closeness ~= nil
	which.target.Color = if hot then WHITE else INK
	which.face.BackgroundColor3 = if hot then GOLD else which.base
	if closeness then
		which.ring.Size = UDim2.fromScale(1 + (1 - closeness) * 1.2, 1 + (1 - closeness) * 1.2)
		which.line.Transparency = 0.7 - 0.7 * closeness
	end
end

function Hud.hit(which: ActionButton, good: boolean)
	Kit.bump(which.scale, if good then 0.28 else -0.14)
end

-- `share` is how dizzy he is, `left` how long he stays down, `long` how long that was to begin with.
local lastPhase = ""
local shownShare = 0
function Hud.giant(phase: string, landed: boolean, share: number, left: number, long: number, stage: number, dt: number)
	local up = phase == "Awake"
	local now = os.clock()
	if share > shownShare + 0.005 then
		Kit.bump(meterScale, 0.05)
	end
	shownShare += (share - shownShare) * math.min(1, dt * 10)
	local s = if up then shownShare else math.clamp(left / math.max(long, 1), 0, 1)
	fill.Size = UDim2.new(s, -8 * s, 1, -8)
	fill.Visible = s > 0.03
	fillPaint.Color = if up then ColorSequence.new(rgb(255, 226, 110):Lerp(rgb(255, 130, 220), shownShare), rgb(255, 146, 44):Lerp(rgb(190, 60, 230), shownShare))
		else ColorSequence.new(rgb(158, 238, 112), rgb(74, 190, 74))
	status.Text = if up then (if share > 0.8 then "NEARLY DOWN! BONK HIM!" elseif share > 0.02 then string.format("DIZZY  %d%%", share * 100) else "BONK HIM DIZZY!")
		elseif phase == "Stirring" then "HE'S WAKING UP!" elseif landed then "KNOCKED OUT" else "TIMBER!"
	if phase ~= lastPhase then
		lastPhase = phase
		Kit.bump(meterScale, 0.18)
		shownShare = share
	end
	for index, flame in flames do
		flame.BackgroundColor3 = if index <= stage then (if index == stage and now % 0.7 < 0.35 then rgb(255, 170, 60) else CORAL) else rgb(40, 33, 66)
	end
	local peeking = phase == "Stirring"
	for index = 1, 2 do
		local wide = up or (peeking and index == 1 and math.noise(now * 1.7) > 0)
		eyes[index].Visible = wide
		lids[index].Visible = not wide
		brows[index].Rotation = if up then (if index == 1 then 18 else -18) else 0
	end
	badge.Rotation = if up then math.sin(now * (6 + 16 * share)) * (4 + 14 * share) elseif peeking then math.sin(now * 14) * 4 else math.sin(now * 1.3) * 3
	local robbing = landed and not up
	if robbing ~= banner.Visible then
		banner.Visible = robbing
		if robbing then
			Kit.bump(bannerScale, 0.6)
		end
	end
	if robbing then
		banner.Rotation = math.sin(now * 5) * 1.6
		local hurry = left < 8
		bannerText.Text = string.format(if hurry then "GET OFF HIM!  %d" else "ROB HIM!  %d", math.max(0, math.ceil(left)))
		bannerPaint.Color = if hurry then ColorSequence.new(rgb(255, 104, 92), rgb(206, 36, 60)) else ColorSequence.new(rgb(150, 236, 92), rgb(54, 168, 62))
	end
end

function Hud.update(dt: number)
	local want = math.max(0, wantedCoins - held)
	if shownCoins ~= want then
		local gap = want - shownCoins
		shownCoins = if math.abs(gap) < 1 then want else shownCoins + gap * math.min(1, dt * 9)
		coins.Text = Look.short(shownCoins)
	end
end

-- Layout -----------------------------------------------------------------------------------------------------------------------
local function jumpButton(): GuiObject?
	local touchGui = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("TouchGui")
	return touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
end

local function layout()
	local view = workspace.CurrentCamera.ViewportSize
	touching = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	scale.Scale = math.clamp(math.min(view.X / 1100, view.Y / 620), 0.6, 1.5)
	-- Clear of Roblox's player list, which fills the top right corner on bigger screens.
	toasts.Position = UDim2.new(1, -14, if touching then 0.27 else 0.44, 0)
	-- A phone's thumbstick lives bottom left, so the menu sits higher there.
	side.Position = if touching then UDim2.new(0, 14, 0.43, 0) else UDim2.new(0, 16, 0.44, 0)
	local jump = if touching then jumpButton() else nil
	local size = 86
	if jump and jump.AbsoluteSize.X > 0 then
		-- Sit around the real jump button, at least as big as it is, wherever this device puts it.
		local s = scale.Scale
		local across = jump.AbsoluteSize.X
		size = math.max(across * 1.12, 70) / s
		local middle = (jump.AbsolutePosition + jump.AbsoluteSize / 2 - gui.AbsolutePosition) / s
		local step = across / 2 / s + size / 2 + 24
		Hud.bonk.button.Position = UDim2.fromOffset(middle.X - step * 1.08, middle.Y)
		Hud.dodge.button.Position = UDim2.fromOffset(middle.X - step * 0.1, middle.Y - step)
		Hud.use.button.Position = UDim2.fromOffset(middle.X - step * 1.15, middle.Y - step)
	elseif touching then
		Hud.bonk.button.Position = UDim2.new(1, -250, 1, -110)
		Hud.dodge.button.Position = UDim2.new(1, -100, 1, -250)
		Hud.use.button.Position = UDim2.new(1, -250, 1, -250)
	else
		Hud.use.button.Position = UDim2.new(0.5, -128, 1, -88)
		Hud.bonk.button.Position = UDim2.new(0.5, 0, 1, -92)
		Hud.dodge.button.Position = UDim2.new(0.5, 128, 1, -88)
	end
	for _, which in { Hud.use, Hud.bonk, Hud.dodge } do
		which.button.Size = if which == Hud.bonk then UDim2.fromOffset(size * 1.14, size * 1.14) elseif touching then UDim2.fromOffset(size * 0.86, size * 0.86) else UDim2.fromOffset(74, 74)
		which.key.TextWrapped = touching
		which.key.TextSize = if touching then size * 0.27 elseif which == Hud.bonk then 38 else 30
		which.verb.Visible = not touching
	end
end

function Hud.start()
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
