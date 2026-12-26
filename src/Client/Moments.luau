--!strict
-- What big events look, sound and feel like: the wake, stomps, sneezes, banking, HEAVE and rare finds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local Hud = require(script.Parent.Hud)
local Juice = require(script.Parent.Juice)
local Look = require(Shared.Look)
local LootDefs = require(Shared.Loot.LootDefs)
local LootView = require(script.Parent.LootView)
local Mossback = require(Shared.Giant.Mossback)
local Mover = require(script.Parent.Mover)
local Net = require(Shared.Net)
local Options = require(script.Parent.Options)
local Upgrades = require(Shared.Upgrades)
local World = require(script.Parent.World)

local WHITE, SLEEPY = Color3.new(1, 1, 1), Color3.fromRGB(190, 214, 255)
local MOUTH = Vector3.new(-4, 14, -46) -- in head space, where the Zs come out
local UP = Vector3.yAxis

local me = Players.LocalPlayer

local Moments = {}
Moments.banked = 0 -- pieces this player has banked this session

local body: GiantBody.GiantBody
local loot: LootView.LootView
local mover: Mover.Mover

local function nameOf(userId: number): string
	local who = Players:GetPlayerByUserId(userId)
	return if who then who.DisplayName else "Someone"
end

local function find(id: string): LootView.View?
	for _, view in loot.views do
		if view.id == id then
			return view
		end
	end
	return nil
end

-- How loud something in the world should be from here.
local function near(at: Vector3, reach: number): number
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / reach, 0, 1)
end

-- Three Zs drift out of its beard on every breath.
function Moments.zzz()
	local mouth = body.bones.Head * MOUTH
	for index = 0, 2 do
		task.delay(index * 0.3, function()
			local at = mouth + Vector3.new(-8 - index * 7, index * 8, -index * 3)
			Juice.float(at, "Z", if index % 2 == 0 then WHITE else SLEEPY, 1.5 + index * 0.9, 16, 2)
		end)
	end
end

-- The wake ----------------------------------------------------------------------------------------------------------------
local lastTau, lastLeaves = -1, 0

local function stomp()
	local root = mover.root
	local foot = body.bones.FootR.Position
	local ground = Vector3.new(foot.X, 0.5, foot.Z)
	local gap = root and ((root.Position - foot) * Vector3.new(1, 0, 1)).Magnitude or 999
	Fx.play("boom", 0.7, math.clamp(2.2 - gap / 200, 0.5, 2))
	Fx.play("crash", 0.8, math.clamp(1.6 - gap / 200, 0.3, 1.4))
	Fx.shake(math.clamp(1.25 - gap / 260, 0.3, 1))
	Fx.punch(-6)
	Juice.burst("bigdust", ground + UP * 3, 46)
	Juice.ring(ground, UP, 190, Color3.fromRGB(255, 226, 190), 0.8)
	Juice.ring(ground + UP, UP, 120, WHITE, 0.5)
	if root and root.Position.Y < 9 and mover:bone() == nil then
		if gap < Config.stomp.knock then
			mover:knockDown("stomp")
		elseif gap < Config.stomp.near then
			Hud.popup("CLOSE!", Hud.GOLD, 66)
			Fx.play("bell", 1.2, 0.8)
			World.gasp()
			mover:throw(((root.Position - foot) * Vector3.new(1, 0, 1)).Unit * 24 + UP * 44, 0.4, false)
		end
	end
end

-- Call every frame while it is awake. `tau` is seconds since it began to rise.
function Moments.wake(tau: number)
	for _, at in Mossback.stomps do
		if lastTau < at and tau >= at then
			stomp()
		end
	end
	local standing = Mossback.wake[4].at
	if lastTau < 0 and tau >= 0 then
		Hud.popup("IT'S AWAKE!", Hud.CORAL, 84)
		Fx.play("roar", 0.8, 1.6)
		Fx.play("boom", 0.55, 1.8)
		Fx.shake(1)
		Fx.punch(14)
		if Options.flashes then
			World.flash(1)
		end
	elseif lastTau < standing and tau >= standing then
		Hud.popup("BANK NOW: DOUBLE PAY!", Hud.GOLD, 48)
		Fx.play("roar", 1.1, 0.8)
	end
	if tau > 0 and tau < standing then
		-- Rising: the ground shudders, and moss, leaves and dust pour off it.
		Fx.shake(0.34)
		if os.clock() - lastLeaves > 0.28 then
			lastLeaves = os.clock()
			local bone = if math.random() < 0.5 then body.bones.Chest else body.bones.Belly
			Juice.burst("leaves", bone * Vector3.new(math.random(-60, 60), 30, -30), 16)
			Juice.burst("bigdust", Vector3.new(math.random(-60, 60), 4, math.random(-100, -10)), 5)
		end
	end
	lastTau = tau
end

function Moments.asleep()
	if lastTau > 10 then
		Hud.popup("Back to sleep...", SLEEPY, 44)
	end
	lastTau = -1
end

function Moments.stirring()
	Hud.popup("SHHH! It's stirring...", Hud.CORAL, 46)
	Fx.play("bell", 0.6, 0.8)
end

-- Banking --------------------------------------------------------------------------------------------------------------------
-- Paid the moment it is banked, celebrated when it hits the plinth.
local landing: { [string]: any } = {}
local streak, streakAt = 0, 0

local function onPlinth(view: LootView.View, foot: Vector3)
	local data = landing[view.id]
	landing[view.id] = nil
	local rarity = Look.RARITY[view.def.rarity]
	local close = near(foot, 260)
	Fx.play("boom", 1.5, 0.7 * close)
	Fx.play("land", 0.7, close)
	Juice.burst("dust", foot, 14)
	Juice.ring(foot + UP * 0.3, UP, 26, rarity.color)
	if not data then
		return
	end
	-- Quick banks in a row climb the scale.
	streak = if os.clock() - streakAt < 45 then streak + 1 else 1
	streakAt = os.clock()
	Hud.flyCoins(foot + UP * 5, math.clamp(math.floor(6 + data.each ^ 0.42), 8, 34), data.each)
	Juice.burst("sparkle", foot + UP * 4, 30, rarity.color)
	Juice.float(foot + UP * 9, "+" .. Look.short(data.each), Look.GOLD, 1.5, 9, 1.5)
	Fx.play("coins", 1, 1)
	Fx.chime(math.min(streak, 5), 5)
	Fx.shake(0.5)
	Fx.punch(-5)
	Hud.popup("+" .. Look.short(data.each) .. (if data.double then "  DOUBLE!" else ""), Hud.GOLD, if data.double then 74 else 60)
	if #data.who > 1 then
		Hud.popup("Crew bonus!", WHITE, 32)
	end
	if table.find(data.firsts, me.UserId) then
		Juice.burst("confetti", foot + UP * 8, 60)
		Hud.toast(view.kind, "NEW! " .. view.def.name, rarity.name .. " treasure", rarity)
		if rarity.order >= 3 then
			Fx.play("win", 1, 0.9)
		end
	end
end

local reactions: { [string]: (any) -> () } = {
	bank = function(data)
		if table.find(data.who, me.UserId) then
			Moments.banked += 1
			mover.learning = false
			landing[data.id] = data
			Hud.hold(data.each)
			Fx.play("whoosh", 1.2, 0.8)
		elseif LootDefs[data.kind].value >= 500 then
			local def = LootDefs[data.kind]
			Hud.toast(data.kind, nameOf(data.who[1]) .. " banked", def.name .. "  +" .. Look.short(data.each), Look.RARITY[def.rarity])
		end
	end,
	pry = function(data)
		local view = if data.free then find(data.id) else nil
		local rarity = view and Look.RARITY[view.def.rarity]
		if not view or not rarity or rarity.order < 4 then
			return
		end
		-- A rare find is everybody's business.
		Juice.burst("confetti", view.shown.Position, 50)
		Fx.play("win", 1.1, 0.8)
		if data.who == me.UserId then
			Hud.popup(string.upper(rarity.name) .. " FIND!", rarity.color, 60)
		else
			Hud.toast(view.kind, view.def.name, nameOf(data.who) .. " pried it loose!", rarity)
		end
	end,
	heave = function(data)
		local view = find(data.id)
		if not view then
			return
		end
		local power = math.min(data.streak, 6)
		local paint = if data.streak >= 3 then Look.GOLD else WHITE
		local at = view.shown.Position - UP * (view.def.size.Y / 2 + 4.5)
		Juice.ring(at, UP, 22 + power * 5, paint)
		Juice.burst("dust", at, 10)
		local held = loot:mine()
		if held and held.id == data.id then
			Hud.popup(if data.streak > 1 then "HEAVE x" .. data.streak else "HEAVE!", paint, 42 + power * 5)
			Fx.chime(power, 2)
			Fx.play("land", 0.7 + power * 0.05, 1)
			Fx.play("swish", 0.8, 0.8)
			Fx.shake(0.45)
			Fx.punch(5)
		end
	end,
	goblin = function(data)
		if data.who == me.UserId then
			Hud.popup("Your goblin helps!", Color3.fromRGB(176, 240, 120), 32)
			Fx.play("squeak", 1.5, 0.7)
		end
	end,
	bought = function(data)
		local upgrade = Upgrades.get(data.key)
		if not upgrade then
			return
		end
		Hud.popup(string.upper(upgrade.name) .. " UP!", upgrade.color, 54)
		Fx.play("win", 1.15, 0.8)
		Fx.play("purse", 1, 0.8)
		Fx.punch(6)
		local root = mover.root
		if root then
			Juice.burst("sparkle", root.Position, 40, upgrade.color)
			Juice.ring(root.Position - UP * 2.6, UP, 24, upgrade.color)
		end
	end,
	hairPull = function(data)
		Hud.popup(if data.progress >= 0.99 then "AH..." else "Ah...", WHITE, 38 + data.progress * 26)
		Fx.play("creak", 1.6, 0.6)
		Fx.play("squeal", 0.6 + data.progress * 0.5, 0.8)
		Fx.shake(0.25 + data.progress * 0.3)
	end,
	hairWait = function(data)
		if data.who == me.UserId then
			Hud.popup("Pull together, same beat!", Hud.CREAM, 30)
		end
	end,
	sneezeWarning = function(data)
		Hud.popup(nameOf(data.who) .. " is waking the giant!", Hud.CORAL, 42)
		for index = 1, 3 do
			task.wait(0.8)
			Hud.popup("A" .. string.rep("A", index) .. "H...", WHITE, 48 + index * 14)
			Fx.play("whoosh", 0.7 + index * 0.18, 0.5 + index * 0.25)
			Fx.shake(0.25 * index)
		end
	end,
	sneeze = function()
		local head = body.bones.Head
		local mouth = head * MOUTH
		Hud.popup("CHOOO!", Hud.GOLD, 110)
		Fx.play("boom", 0.9, 1.8)
		Fx.play("whoosh", 0.55, 1.8)
		Fx.shake(1)
		Fx.punch(16)
		Juice.burst("splash", mouth, 60)
		Juice.burst("leaves", mouth, 40)
		Juice.ring(mouth, head.LookVector, 150, WHITE, 0.7)
		local root = mover.root
		if root and mover:bone() == "Head" and head:PointToObjectSpace(root.Position).Z < -14 then
			-- Everyone on the beard gets blown clean off, towards the camp.
			mover:throw(head.LookVector * 95 + UP * 85, 0.8, true)
		end
	end,
}

function Moments.start(giant: GiantBody.GiantBody, treasure: LootView.LootView, player: Mover.Mover)
	body, loot, mover = giant, treasure, player
	loot.onPlinth = onPlinth
	Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		local react = reactions[kind]
		if react then
			react(data)
		end
	end)
end

return Moments
