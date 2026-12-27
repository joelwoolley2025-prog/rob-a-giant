--!strict
-- The one thing you do in this game. Picks what you would hit, flies you at it, and makes hitting it feel wonderful.
-- Judged here for instant feedback, then again on the server for real.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BonkMath = require(ReplicatedStorage.Shared.BonkMath)
local Bonkers = require(script.Parent.Bonkers)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local Dangers = require(script.Parent.Dangers)
local Fleas = require(script.Parent.Fleas)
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
local Sores = require(script.Parent.Sores)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local B = Config.bonk
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)

export type Target = {
	kind: string, -- "sore" | "loot" | "boulder" | "flea"
	key: any,
	word: string,
	worth: number,
	at: () -> (Vector3?, Vector3), -- where it is now and which way it faces; nil once it has gone
	part: BasePart?,
	done: number?, -- how cracked it is
	view: LootView.View?,
}

local me = Players.LocalPlayer

local Bonk = {}
Bonk.chain = 0
Bonk.target = nil :: Target?
Bonk.total = 0 -- this session, for the lessons
Bonk.best = 0
Bonk.onHit = nil :: ((string, boolean) -> ())? -- the lab listens in

local body: GiantBody.GiantBody
local loot: LootView.LootView
local mover: Mover.Mover
local lastHit, lastSwing = 0, 0
local spot: Attachment -- a place to hang the reticle on
local reticle: BasePart

local function eases(): number
	return B.window * Boosts.ease(me)
end

-- Is now the moment? Only in the air, coming off a bounce.
function Bonk.perfect(): boolean
	return mover.airFor > 0 and mover.topAt > 0 and math.abs(os.clock() - mover.topAt) <= eases()
end

-- Everything that could be hit right now, with how far it is.
local function candidates(cycle: GiantTypes.Cycle, from: Vector3, reach: number): { { target: Target, at: Vector3, out: Vector3, far: number } }
	local list = {}
	local now = os.clock()
	local function offer(target: Target)
		local at, out = target.at()
		if not at then
			return
		end
		local gap = from - at
		if gap.Magnitude < reach and (gap:Dot(out) > -5 or gap.Magnitude < 7) then
			table.insert(list, { target = target, at = at, out = out, far = gap.Magnitude })
		end
	end
	for id, rock in Dangers.boulders do
		if rock.landed and not rock.back and cycle.phase == "Awake" then
			offer({ kind = "boulder", key = id, word = "BONK!", worth = 4, part = rock.part, at = function()
				local still = Dangers.boulders[id]
				return if still and not still.back then rock.part.Position else nil, UP
			end })
		end
	end
	for _, flea in Fleas.near(from, reach) do
		offer({ kind = "flea", key = flea.id, word = "SQUASH", worth = 1.5, part = flea.part, at = function()
			return if flea.part.Parent then flea.part.Position else nil, UP
		end })
	end
	if cycle.phase == "Awake" then
		if cycle.act.kind ~= "Topple" then
			for key, each in Sores.spots do
				if now >= each.numbUntil then
					offer({ kind = "sore", key = key, word = if key == "Nose" then "NOSE!" else "", worth = each.sore.worth, at = function()
						return Sores.place(key)
					end })
				end
			end
		end
	elseif cycle.act.kind == "Rest" then
		for _, view in loot.views do
			if view.state == "Stuck" then
				offer({ kind = "loot", key = view.id, word = "", worth = 0.6 + Levels.order(view.def.zone) * 0.2, part = view.part, view = view,
					done = view.node:GetAttribute("Crack") :: number?, at = function()
						return if view.state == "Stuck" then view.shown.Position + view.shown.UpVector * view.def.size.Y * 0.4 else nil, view.shown.UpVector
					end })
			end
		end
	end
	return list
end

-- What the player most likely means: close, in front of the camera, and preferably further up.
local function choose(cycle: GiantTypes.Cycle): Target?
	local root = mover.root
	if not root or mover.dashing or mover.mode == "Down" or mover.mode == "Strike" or mover.mode == "Thrown" then
		return nil
	end
	local from = root.Position
	local inAir = mover.airFor > 0.12 or mover.mode ~= "Free" or mover:bone() ~= nil
	local reach = BonkMath.reach(me, inAir)
	local camera = workspace.CurrentCamera.CFrame
	local best: Target?, bestScore = nil, math.huge
	for _, each in candidates(cycle, from, reach) do
		local way = (each.at - camera.Position)
		local facing = if way.Magnitude > 1 then camera.LookVector:Dot(way.Unit) else 1
		local score = each.far * (1.5 - 0.75 * facing)
		if each.target.kind == "sore" then
			score -= math.clamp(each.at.Y - from.Y, -20, 40) * (if inAir then 0.55 else 0.1)
			score -= if each.target.key == "Nose" then 26 else 0
		elseif each.target.kind == "boulder" then
			score -= 14
		elseif each.target.kind == "flea" then
			score -= 10
		else
			-- Finish what you started, and don't waste time on what you can't crack.
			local view = each.target.view
			local bonks = if view then view.tough * (1 - (each.target.done or 0)) / Upgrades.power(me) else 1
			score += math.min(bonks, 30) * 2.2 - (each.target.done or 0) * 22 - (if view then Look.RARITY[view.def.rarity].order * 2 else 0)
		end
		if score < bestScore then
			best, bestScore = each.target, score
		end
	end
	return best
end

local function celebrate(target: Target, at: Vector3, out: Vector3, perfect: boolean)
	local chain = Bonk.chain
	local coins = BonkMath.coins(me, target.worth, chain, perfect)
	local nose = target.key == "Nose"
	Fx.play("land", 1.5, 1.1)
	Fx.play("pop", 0.9 + math.min(chain, 12) * 0.05, 0.9)
	Fx.play("squeak", 1.2 + math.random() * 0.5, 0.45)
	Fx.play("note", ({ 1, 1.125, 1.25, 1.5, 1.667, 2, 2.25, 2.5, 3, 3.333, 4 })[math.min(chain, 11)], 0.8)
	Fx.punch(if perfect then 9 else 5)
	Fx.shake(if nose then 0.8 elseif perfect then 0.5 else 0.32)
	Juice.burst("star", at, if perfect then 20 else 11)
	Juice.burst("chips", at, 8)
	Juice.ring(at + out, out, if perfect then 40 else 24, if perfect then Look.GOLD else WHITE, 0.4)
	Juice.float(at + out * 4 + UP * 3, "+" .. Look.short(coins), Look.GOLD, if perfect then 2.4 else 1.6, 7, 0.8)
	if perfect then
		Juice.burst("sparkle", at, 26, Look.GOLD)
		Juice.float(at + out * 4 + UP * 8, "PERFECT!", Look.GOLD, 2.2, 9, 0.8)
	end
	if nose then
		Hud.popup("RIGHT ON THE NOSE!", Hud.CORAL, 64)
		Fx.play("squeal", 1.3, 1)
		Juice.burst("confetti", at, 50)
	elseif chain == 5 or chain == 10 or chain == 15 or chain == 20 or chain == 30 then
		Hud.popup("CHAIN x" .. chain .. "!", Hud.CORAL, 58)
		Fx.chime(3, 5)
	end
end

-- The button. Something to hit: go. Nothing: a swing at thin air.
function Bonk.press()
	local now = os.clock()
	local root = mover.root
	if not root or mover.dashing or now - lastHit < B.gap or now - lastSwing < 0.16 then
		return
	end
	if mover.mode ~= "Free" and mover.mode ~= "Climb" and mover.mode ~= "Glide" then
		return
	end
	lastSwing = now
	local target = Bonk.target
	local perfect = target ~= nil and Bonk.perfect()
	Bonkers.swing(me)
	Hud.hit(Hud.bonk, target ~= nil)
	if not target then
		Fx.play("swish", 1.1, 0.7)
		return
	end
	Fx.play("whoosh", 1.5, 0.6)
	mover:strike(target.at, function(reached)
		if not reached then
			return
		end
		local hitAt, out = target.at()
		if not hitAt then
			mover:bounce(60, Vector3.zero)
			return
		end
		if target.kind == "sore" and Dangers.shaking() then
			Dangers.fling()
			return
		end
		Bonkers.swing(me)
		local since = os.clock() - lastHit
		lastHit = os.clock()
		Bonk.chain = if since > BonkMath.keeps(me) then 1 else Bonk.chain + 1
		Bonk.best = math.max(Bonk.best, Bonk.chain)
		Bonk.total += 1
		Net.event("Bonk"):FireServer(target.kind, target.key, perfect)
		if target.kind == "sore" then
			local each = Sores.spots[target.key]
			each.hitAt, each.numbUntil = os.clock(), os.clock() + B.numb
		elseif target.view then
			target.view.hitAt = os.clock()
		end
		celebrate(target, hitAt, out, perfect)
		if Bonk.onHit then
			Bonk.onHit(target.kind, perfect)
		end
		local up = if target.kind == "loot" then B.lootBounce elseif perfect then B.perfectBounce else B.bounce
		mover:bounce(up * (0.55 + 0.45 * Upgrades.spring(me)), out)
	end)
end

function Bonk.start(giant: GiantBody.GiantBody, treasure: LootView.LootView, player: Mover.Mover)
	body, loot, mover = giant, treasure, player
	reticle = Instance.new("Part")
	reticle.Name = "Reticle"
	reticle.Anchored, reticle.CanCollide, reticle.CanQuery, reticle.CanTouch = true, false, false, false
	reticle.Transparency, reticle.Size = 1, Vector3.one
	reticle.Parent = workspace
	spot = Instance.new("Attachment")
	spot.Parent = reticle
	Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "bonkSeen" then
			-- Somebody else's bonk: enough to see, not enough to drown yours out.
			local who = Players:GetPlayerByUserId(data.who)
			if who then
				Bonkers.swing(who)
			end
			if data.kind == "sore" and Sores.spots[data.key] then
				local at = Sores.place(data.key)
				Juice.burst("star", at, 6)
				Sores.spots[data.key].hitAt = os.clock()
			end
		end
	end)
end

function Bonk.reset()
	Bonk.chain, lastHit = 0, 0
end

-- `key` is what to press, to print on the target.
function Bonk.update(cycle: GiantTypes.Cycle, key: string)
	local now = os.clock()
	local left = 1 - (now - lastHit) / BonkMath.keeps(me)
	if left <= 0 and Bonk.chain > 0 then
		Bonk.chain = 0
	end
	Hud.chain(Bonk.chain, math.max(0, left))

	local target = choose(cycle)
	Bonk.target = target
	loot.target = if target and target.kind == "loot" then target.key else nil
	local at: Vector3? = nil
	if target then
		at = (target.at())
	end
	if not target or not at then
		Hud.target(nil)
		Hud.action(Hud.bonk, if mover.dashing or mover.mode == "Down" then nil else "Bonk", key)
		return
	end
	reticle.CFrame = CFrame.new(at)
	-- The ring closes as you reach the top of your bounce.
	local rising = mover.topAt - now
	local flying = mover.airFor > 0 and rising > -B.window * 1.5 and now - mover.bouncedAt < 1.6
	local closeness = if flying then 1 - math.clamp(rising / 0.5, 0, 1) else nil
	local hot = Bonk.perfect()
	local ready = now - lastHit >= B.gap
	Hud.target(reticle, if hot then "NOW!" elseif target.word ~= "" then target.word else key, closeness, hot, target.done)
	Hud.action(Hud.bonk, if hot then "NOW!" else "Bonk!", key, closeness, hot or (ready and not flying), if hot then "NOW!" else "BONK")
end

return Bonk
