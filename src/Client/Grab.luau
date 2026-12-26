--!strict
-- His fists. The moment he wakes they snap shut, and anyone standing in one is caught: jumping doesn't help.
-- You wriggle free by pressing on the beat of his squeezing. Run out of time and he flicks you across the island.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clench = require(ReplicatedStorage.Shared.Giant.Clench)
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Hud = require(script.Parent.Hud)
local Juice = require(script.Parent.Juice)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Look = require(ReplicatedStorage.Shared.Look)
local LootView = require(script.Parent.LootView)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local G = Config.grab
local UP = Vector3.yAxis
local INSIDE = Vector3.new(0, 6.5, -20) -- where you are held, in the space of the hand
local CURL, STRETCH = math.rad(104), 1.5 -- how far his fingers fold over, and how much longer they get doing it

type Digit = { index: number, rest: CFrame, size: Vector3, knuckle: CFrame, turn: CFrame }

local me = Players.LocalPlayer

local Grab = {}
Grab.held = false
Grab.pulls = 0
Grab.needs = G.pulls

local body: GiantBody.GiantBody
local mover: Mover.Mover
local loot: LootView.LootView
local digits: { Digit } = {}
local shown = -1
local since = 0 -- when this player was caught
local beat = G.beat
local spent = false -- one catch each time he wakes
local lastPress = 0

function Grab.start(giant: GiantBody.GiantBody, player: Mover.Mover, treasure: LootView.LootView)
	body, mover, loot = giant, player, treasure
	for index, spec in body.def.parts do
		if string.sub(spec.name, 1, 6) == "Finger" then
			local at = spec.offset.Position
			table.insert(digits, { index = index, rest = spec.offset, size = spec.size, knuckle = CFrame.new(at.X, 0, -36), turn = CFrame.Angles(1, 0, 0) })
		elseif string.sub(spec.name, 1, 5) == "Thumb" then
			local side = math.sign(spec.offset.X)
			table.insert(digits, { index = index, rest = spec.offset, size = spec.size, knuckle = CFrame.new(side * 21, 2, -14), turn = CFrame.Angles(0, 0, side) })
		end
	end
end

local function curl(amount: number)
	if amount == shown then
		return
	end
	shown = amount
	for _, digit in digits do
		local long = 1 + (STRETCH - 1) * amount
		local x, _, z = digit.turn:ToOrientation()
		local fold = CFrame.Angles(x * CURL * amount, 0, z * math.rad(62) * amount)
		-- Longer fingers grow from the knuckle, not from the middle.
		local grow = CFrame.new(0, 0, -digit.size.Z * (long - 1) / 2)
		body.offsets[digit.index] = digit.knuckle * fold * digit.knuckle:Inverse() * digit.rest * grow
		body.parts[digit.index].Size = Vector3.new(digit.size.X, digit.size.Y, digit.size.Z * long)
	end
end

-- 0 to 1 up to the next squeeze, and whether a press now would count.
function Grab.ring(): (number, boolean)
	local s = ((os.clock() - since) / beat) % 1
	local off = math.min(s, 1 - s) * beat
	return s, off <= G.window
end

local function catch(hand: string)
	Grab.held, spent = true, true
	Grab.pulls = 0
	Grab.needs = math.clamp(G.pulls - math.floor((Upgrades.strength(me) - 1) / 2), G.pullsLeast, G.pulls)
	beat = math.max(G.beatLeast, G.beat - G.beatPerLevel * (Levels.of(me) - 1))
	since = os.clock()
	if loot:mine() then
		Net.event("Drop"):FireServer()
	end
	mover:hold(hand, INSIDE)
	Hud.popup("GOTCHA!", Hud.CORAL, 88)
	Fx.play("crash", 1.3, 0.9)
	Fx.play("squeal", 1.2, 0.8)
	Fx.shake(0.9)
	Fx.punch(-10)
end

local function letGo()
	Grab.held = false
	Hud.wriggle(nil, 0)
end

local function free()
	letGo()
	local hand = body.bones[mover.wallBone]
	local root = mover.root
	Net.event("Escaped"):FireServer()
	Hud.popup("SLIPPED FREE!", Hud.GOLD, 78)
	Fx.play("pop", 0.8, 1.3)
	Fx.play("win", 1.3, 0.8)
	Fx.punch(12)
	if root then
		Juice.burst("star", root.Position, 30)
		Juice.ring(root.Position, UP, 50, Look.GOLD)
	end
	mover:place(CFrame.new(hand * Vector3.new(0, 34, -34)))
	mover:throw((hand.LookVector * Vector3.new(1, 0, 1)).Unit * 46 + UP * 66, 0.5, true)
end

local function flick()
	letGo()
	local hand = body.bones[mover.wallBone]
	Hud.popup("FLICKED!", Hud.CORAL, 92)
	Fx.play("roar", 1.3, 0.8)
	Fx.play("whoosh", 0.7, 1.5)
	Fx.shake(1)
	mover:place(CFrame.new(hand * Vector3.new(0, 34, -34)))
	mover:throw(Vector3.new(math.random(-60, 60), 96, -118), 1.5, false)
	task.delay(1.3, function()
		mover:knockDown("flick")
	end)
end

function Grab.press()
	if not Grab.held or os.clock() - lastPress < 0.18 then
		return
	end
	lastPress = os.clock()
	local _, hot = Grab.ring()
	local root = mover.root
	Hud.hit(Hud.use, hot)
	if not hot then
		Grab.pulls = math.max(0, Grab.pulls - 0.5)
		Fx.play("tick", 0.45, 1)
		Fx.play("squeal", 0.8, 0.5)
		Hud.popup("He squeezes tighter!", Hud.CORAL, 30)
		return
	end
	Grab.pulls += 1
	Fx.play("squeak", 0.9 + Grab.pulls * 0.14, 0.9)
	Fx.chime(math.floor(Grab.pulls), 2)
	Fx.shake(0.5)
	Fx.punch(4)
	if root then
		Juice.burst("chips", root.Position + UP * 2, 10)
	end
	if Grab.pulls >= Grab.needs then
		free()
	end
end

-- Call after the giant is posed for the frame and before the player moves.
function Grab.fingers(cycle: GiantTypes.Cycle, now: number)
	curl(Clench.amount(cycle, now))
end

function Grab.step(cycle: GiantTypes.Cycle, now: number)
	local tau = now - cycle.start
	if cycle.phase ~= "Awake" then
		spent = false
		if Grab.held then
			letGo()
			mover:letGo()
		end
		return
	end
	local root = mover.root
	if Grab.held then
		if mover.mode ~= "Held" then
			letGo() -- something else took over, such as a respawn
		elseif tau >= G.opens[1] then
			flick()
		else
			local closeness, hot = Grab.ring()
			Hud.wriggle(Grab.pulls / Grab.needs, G.opens[1] - tau)
			Hud.action(Hud.use, if hot then "PULL!" else "Wriggle...", Grab.key, closeness, hot, "Pull")
		end
	elseif root and not spent and mover.mode ~= "Down" and tau >= G.shuts[2] - 0.1 and tau <= G.catches then
		for _, hand in { "HandL", "HandR" } do
			if Clench.inside(body.bones[hand]:PointToObjectSpace(root.Position)) then
				catch(hand)
				return
			end
		end
	end
end

Grab.key = "E"

return Grab
