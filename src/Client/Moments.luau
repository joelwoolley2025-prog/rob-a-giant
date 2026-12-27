--!strict
-- What big events look, sound and feel like: knockouts, getting up, banking, levels and rare finds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local Hud = require(script.Parent.Hud)
local Juice = require(script.Parent.Juice)
local Levels = require(Shared.Levels)
local Look = require(Shared.Look)
local LootDefs = require(Shared.Loot.LootDefs)
local LootView = require(script.Parent.LootView)
local Mover = require(script.Parent.Mover)
local Net = require(Shared.Net)
local Options = require(script.Parent.Options)
local Powers = require(Shared.Powers)
local Upgrades = require(Shared.Upgrades)
local Variants = require(Shared.Loot.Variants)
local World = require(script.Parent.World)

local WHITE, SLEEPY, XP = Color3.new(1, 1, 1), Color3.fromRGB(190, 214, 255), Color3.fromRGB(122, 220, 255)
local MOUTH = Vector3.new(-4, 14, -46) -- in head space, where the Zs come out
local UP = Vector3.yAxis

local me = Players.LocalPlayer

local Moments = {}
Moments.banked = 0 -- pieces this player has banked this session
Moments.knockouts = 0 -- that this player has seen

local body: GiantBody.GiantBody
local loot: LootView.LootView
local mover: Mover.Mover

local function nameOf(userId: number): string
	local who = Players:GetPlayerByUserId(userId)
	return if who then who.DisplayName else "Someone"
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

-- Up and down ---------------------------------------------------------------------------------------------------------------
-- He is on his feet, and he is cross.
function Moments.up(stage: number)
	Hud.popup(if stage >= 5 then "HE'S FURIOUS!!" elseif stage >= 3 then "HE'S REALLY ANGRY!" else "HE'S UP! BONK HIM!", Hud.CORAL, if stage >= 3 then 80 else 68)
	Fx.play("roar", 0.95 - stage * 0.05, 1.3)
	Fx.play("boom", 0.6, 1.2)
	Fx.shake(0.9)
	Fx.punch(12)
	if Options.flashes and stage >= 3 then
		World.flash(0.6)
	end
	task.spawn(function()
		-- Moss, leaves and dust pour off him as he rises.
		for _ = 1, 9 do
			local bone = if math.random() < 0.5 then body.bones.Chest else body.bones.Belly
			Juice.burst("leaves", bone * Vector3.new(math.random(-60, 60), 30, -30), 14)
			Fx.shake(0.32)
			task.wait(0.3)
		end
	end)
	if stage > 1 then
		task.delay(2.4, function()
			Hud.popup("RAGE " .. stage .. ": RICHER TREASURE!", Hud.GOLD, 42)
		end)
	end
end

function Moments.stirring()
	Hud.popup("HE'S WAKING UP! RUN!", Hud.CORAL, 60)
	Fx.play("bell", 0.6, 0.9)
	Fx.play("creak", 0.6, 0.8)
end

-- He has hit the ground.
function Moments.landed()
	Moments.knockouts += 1
	Hud.popup("ROB HIM!!", Look.GREEN, 96)
	Fx.play("coins", 0.8, 1)
	Fx.play("purse", 0.9, 1)
	Fx.chime(1, 9)
	local belly = body.bones.Belly
	for index = 0, 2 do
		task.delay(index * 0.14, function()
			Juice.burst("confetti", belly * Vector3.new(-30 + index * 30, 44, -30), 60)
			Juice.burst("sparkle", belly * Vector3.new(30 - index * 30, 50, -40), 50, Look.GOLD)
		end)
	end
end

-- Banking --------------------------------------------------------------------------------------------------------------------
-- Paid the moment it is banked, celebrated piece by piece as it hits the plinths.
type Piece = { coins: number, first: boolean, set: boolean, star: number?, lucky: boolean, step: number, last: any }
local landing: { [string]: Piece } = {}

local function onPlinth(view: LootView.View, foot: Vector3)
	local piece = landing[view.id]
	landing[view.id] = nil
	local rarity = Look.RARITY[view.def.rarity]
	local close = near(foot, 260)
	Fx.play("boom", 1.5, 0.6 * close)
	Fx.play("land", 0.7, close)
	Juice.burst("dust", foot, 10)
	Juice.ring(foot + UP * 0.3, UP, 26, view.color)
	if not piece then
		return
	end
	Hud.flyCoins(foot + UP * 5, math.clamp(math.floor(4 + piece.coins ^ 0.3), 5, 16), piece.coins)
	Juice.burst("sparkle", foot + UP * 4, 22, view.color)
	Juice.float(foot + UP * 9, "+" .. Look.short(piece.coins) .. (if piece.lucky then " LUCKY!" else ""), if piece.lucky then Color3.fromRGB(255, 150, 210) else Look.GOLD, 1.5, 9, 1.4)
	Fx.play("coins", 0.94 + piece.step * 0.05, 0.9)
	Fx.chime(math.min(piece.step, 7), 3)
	Fx.shake(0.4)
	if piece.first then
		Juice.burst("confetti", foot + UP * 8, 50)
		Hud.toast(view.kind, "NEW! " .. view.def.name, Powers.words(view.kind, 1), rarity, 5)
		if rarity.order >= 3 then
			Fx.play("win", 1, 0.9)
		end
	elseif piece.star then
		Hud.toast(view.kind, string.rep("\u{2605}", piece.star) .. " " .. view.def.name, "Stronger: " .. Powers.words(view.kind, piece.star), rarity, 5)
		Fx.play("win", 1.3, 0.7)
	end
	if piece.set then
		task.delay(1.3, function()
			local zone = Levels.zone(view.def.zone)
			Hud.popup("SET COMPLETE!", Hud.GOLD, 66)
			Hud.toast(view.kind, "Every " .. zone.name .. " treasure!", string.format("+%d%% coins forever", Config.pay.setBonus * 100), Look.RARITY.Legendary, 6)
			Fx.play("win", 0.9, 1)
			Juice.burst("confetti", foot + UP * 12, 90)
		end)
	end
	local all = piece.last
	if all then
		-- The whole haul, added up
		Hud.popup("+" .. Look.short(all.coins) .. (if all.up then "  DOUBLE!" else ""), Hud.GOLD, if all.up or #all.pieces >= 4 then 78 else 60)
		if #all.pieces > 1 then
			Hud.popup(string.format("STACK OF %d!  x%s", #all.pieces, (string.format("%.2f", all.haul):gsub("%.?0+$", ""))), WHITE, 38)
		end
		Juice.float(foot + UP * 5.6, "+" .. Look.short(all.xp) .. " XP", XP, 1.2, 8, 1.7)
		Fx.punch(-6)
		if #all.pieces >= 5 then
			Fx.play("win", 1, 1)
			Juice.burst("confetti", foot + UP * 10, 70)
		end
	end
end

local reactions: { [string]: (any) -> () } = {
	bank = function(data)
		if data.who == me.UserId then
			Moments.banked += #data.pieces
			mover.learning = false
			for index, piece in data.pieces do
				landing[piece.id] = { coins = piece.coins, first = piece.first, set = piece.set, star = piece.star, lucky = piece.lucky, step = index, last = if index == #data.pieces then data else nil }
			end
			Hud.hold(data.coins, #data.pieces * 0.13 + 3)
			Fx.play("whoosh", 1.2, 0.8)
			return
		end
		local best, order = nil :: any, 0
		for _, piece in data.pieces do
			local rank = Look.RARITY[LootDefs.all[piece.kind].rarity].order + (if piece.variant then 2 else 0)
			if rank > order then
				best, order = piece, rank
			end
		end
		if best and (order >= 4 or #data.pieces >= 5) then
			local def = LootDefs.all[best.kind]
			Hud.toast(best.kind, nameOf(data.who) .. " banked " .. #data.pieces, "+" .. Look.short(data.coins) .. " coins", Look.RARITY[def.rarity])
		end
	end,
	crack = function(data)
		local view = loot:find(data.id)
		if not view or not data.free then
			return
		end
		local rarity = Look.RARITY[view.def.rarity]
		local special = view.node:GetAttribute("Variant") ~= nil
		local at = view.shown.Position
		if data.who == me.UserId then
			-- Out like a cork
			Fx.play("pop", 0.85, 1.2)
			Fx.play("boom", 1.9, 0.35)
			Fx.punch(9)
			Fx.shake(0.55)
			Juice.burst("chips", at, 20)
			Juice.burst("sparkle", at, 26, view.color)
			if data.full then
				Hud.popup("YOUR STACK IS FULL! BANK IT!", Hud.CORAL, 40)
			elseif special or rarity.order >= 4 then
				Hud.popup(if special then string.upper(view.name) .. "!" else string.upper(rarity.name) .. "!", view.color, 58)
			else
				Hud.popup(view.name .. "!", view.color, 36)
			end
		end
		if rarity.order >= 4 or special then
			-- A rare find is everybody's business.
			Juice.burst("confetti", at, 50)
			Fx.play("win", 1.1, 0.8)
			if data.who ~= me.UserId then
				Hud.toast(view.kind, view.name, nameOf(data.who) .. " cracked it loose!", rarity)
			end
		end
	end,
	grabbed = function(data)
		if data.who == me.UserId then
			local _, _, count = loot:mine()
			Fx.play("pop", 1.1 + count * 0.06, 0.7)
			Fx.play("note", 1 + count * 0.12, 0.5)
		end
	end,
	scatter = function(data)
		if data.who == me.UserId then
			Hud.popup("GRAB IT BACK!", Hud.CORAL, 44)
			Fx.play("crash", 1.5, 0.6)
		end
	end,
	shed = function(data)
		Juice.burst("sparkle", data.from, 50, Look.GOLD)
		Juice.burst("confetti", data.from, 30)
		Fx.play("coins", 1.1, 0.9 * near(data.from, 420))
		Hud.popup("HE DROPPED SOMETHING!", Hud.GOLD, 44)
	end,
	knockout = function(data)
		local mine = data.pay[tostring(me.UserId)]
		Hud.popup("K.O.!!", Hud.GOLD, 120)
		Fx.play("bell", 0.9, 1)
		Fx.play("doll", 0.5, 1.2)
		Fx.play("roar", 1.5, 0.8)
		Fx.shake(0.8)
		Fx.punch(16)
		World.gasp()
		local head = body.bones.Head * Vector3.new(0, 50, -20)
		Juice.burst("star", head, 60)
		Juice.ring(head, UP, 120, Look.GOLD, 0.8)
		task.wait(0.9)
		if data.by and data.by ~= me.UserId then
			Hud.toast("Drumstick", nameOf(data.by), "landed the knockout!", Look.RARITY.Legendary, 4)
		end
		if mine then
			Hud.toast("Coin", "+" .. Look.short(mine.coins) .. " coins", string.format("You did %d%% of the bonking", math.round(mine.share * 100)), Look.RARITY.Rare, 4)
		end
	end,
	level = function(data)
		task.wait(1.25) -- let the treasure land and the coins fly first
		Hud.popup("LEVEL " .. data.level .. "!", XP, 78)
		Fx.play("win", 1.2, 1)
		Fx.play("purse", 1.1, 0.7)
		Fx.chime(1, 8)
		Fx.punch(8)
		local root = mover.root
		if root then
			Juice.burst("sparkle", root.Position, 50, XP)
			Juice.burst("confetti", root.Position + UP * 3, 40)
			Juice.ring(root.Position - UP * 2.6, UP, 40, XP, 0.7)
		end
		if data.slots then
			task.wait(1.4)
			Hud.popup("NEW POWER SLOT!", Hud.GOLD, 70)
			Fx.play("win", 0.8, 1)
			Hud.toast("Gem", "Wear " .. data.slots .. " treasures at once", "Open Powers to choose", Look.RARITY.Legendary, 6)
		end
		local boost = Boosts.get(data.gift)
		if boost then
			task.wait(0.8)
			Hud.toast(boost.prop, "FREE: " .. boost.name, string.format("%d minutes, on the house", Boosts.GIFT_MINUTES), Look.RARITY.Epic, 6)
		end
	end,
	boost = function(data)
		local boost = Boosts.get(data.key)
		if boost then
			Hud.popup(string.upper(boost.name) .. "!", boost.color, 58)
			Fx.play("win", 1.2, 0.9)
			Fx.chime(3, 5)
			local root = mover.root
			if root then
				Juice.burst("sparkle", root.Position, 50, boost.color)
				Juice.ring(root.Position - UP * 2.6, UP, 30, boost.color)
			end
		end
	end,
	bought = function(data)
		local upgrade = Upgrades.get(data.key)
		if not upgrade then
			return
		end
		local level = Upgrades.level(me, upgrade)
		local weapon = Upgrades.weapon(level)
		local fresh = upgrade.key == "Power" and weapon.level == level
		Hud.popup(if fresh then "NEW: " .. string.upper(weapon.name) .. "!" else string.upper(upgrade.name) .. " UP!", upgrade.color, if fresh then 66 else 54)
		Fx.play("win", 1.15, 0.8)
		Fx.play("purse", 1, 0.8)
		Fx.punch(6)
		local root = mover.root
		if root then
			Juice.burst("sparkle", root.Position, 40, upgrade.color)
			Juice.ring(root.Position - UP * 2.6, UP, 24, upgrade.color)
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
