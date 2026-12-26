--!strict
-- The two action buttons: what they would do right now, and what happens on this screen the moment they are pressed.
-- Timing is judged on the shared clock here for instant feedback, then again on the server for real.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Beat = require(ReplicatedStorage.Shared.Beat)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local DashView = require(script.Parent.DashView)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local Fx = require(script.Parent.Fx)
local Grab = require(script.Parent.Grab)
local GiantBody = require(script.Parent.GiantBody)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Hud = require(script.Parent.Hud)
local Juice = require(script.Parent.Juice)
local Look = require(ReplicatedStorage.Shared.Look)
local LootView = require(script.Parent.LootView)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)

local WHITE = Color3.new(1, 1, 1)
local me = Players.LocalPlayer

local Interact = {}
Interact.__index = Interact

export type Interact = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	loot: LootView.LootView,
	mover: Mover.Mover,
	useAction: InputAction,
	heaveAction: InputAction,
	target: LootView.View?,
	waker: GiantTypes.Waker?, -- the ticklish spot within reach
	atPad: boolean,
	atPortal: boolean,
	pryView: LootView.View?,
	pryAt: number,
	glow: Highlight,
	up: boolean,
	creak: AudioPlayer?,
	onPad: (() -> ())?, -- opens the shop
	onPortal: (() -> ())?, -- opens the way into his dreams
}, Interact))

local function action(context: InputContext, name: string, keys: { Enum.KeyCode }, button: TextButton): InputAction
	local made = Instance.new("InputAction")
	made.Name = name
	made.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.Name = key.Name
		binding.KeyCode = key
		binding.Parent = made
	end
	local touch = Instance.new("InputBinding")
	touch.Name = "Touch"
	touch.UIButton = button
	touch.Parent = made
	made.Parent = context
	return made
end

function Interact.new(body: GiantBody.GiantBody, loot: LootView.LootView, mover: Mover.Mover): Interact
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	local glow = Instance.new("Highlight")
	glow.FillTransparency = 0.82
	glow.FillColor = WHITE
	glow.OutlineColor = WHITE
	glow.Enabled = false
	glow.Parent = workspace
	local self = setmetatable({
		body = body, loot = loot, mover = mover, glow = glow,
		useAction = action(context, "Use", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, Hud.use.button),
		heaveAction = action(context, "Heave", { Enum.KeyCode.F, Enum.KeyCode.ButtonY }, Hud.heave.button),
		target = nil, waker = nil, atPad = false, atPortal = false, onPortal = nil, pryView = nil, pryAt = 0, up = false, creak = nil, onPad = nil,
	}, Interact)
	context.Parent = ReplicatedStorage
	self.useAction.Pressed:Connect(function()
		self:use()
	end)
	self.useAction.Released:Connect(function()
		self:stopPry(true)
	end)
	self.heaveAction.Pressed:Connect(function()
		self:pull()
	end)
	return self
end

-- How forgiving this player's timing is on this piece.
local function window(view: LootView.View): number
	return view.def.window * Boosts.ease(me) * Dreams.now().window
end

function Interact.use(self: Interact)
	if self.mover.mode == "Held" then
		Grab.press()
		return
	elseif self.mover.mode == "Down" then
		return
	elseif DashView.on then
		DashView.leave()
		return
	end
	local held = self.loot:mine()
	local target = self.target
	if held then
		Net.event("Drop"):FireServer()
		Fx.play("swish", 0.9, 0.5)
	elseif target and target.locked then
		-- It doesn't budge: a rattle, a clunk, and the level it wants.
		Hud.popup("You need level " .. target.def.level .. "!", Hud.CORAL, 44)
		Hud.hit(Hud.use, false)
		Fx.play("tick", 0.45, 1)
		Fx.play("land", 1.5, 0.6)
		Fx.shake(0.3)
	elseif target and target.state == "Stuck" then
		if target.def.awakeOnly and not self.up then
			Hud.popup("Only comes loose while the giant is awake!", Hud.CREAM, 30)
			Fx.play("tick", 0.5, 0.7)
			return
		end
		self.pryView, self.pryAt = target, os.clock()
		self.loot.prying = target.id
		Net.event("PryStart"):FireServer(target.id)
		self.creak = Fx.play("creak", 1, 0.7)
		Fx.play("tick", 0.8, 0.6)
		Hud.hit(Hud.use, true)
	elseif target then
		Net.event("Grab"):FireServer(target.id)
		Fx.play("pop", 1.2, 0.6)
		Juice.burst("star", target.shown.Position, 6)
		Hud.hit(Hud.use, true)
	elseif self.waker then
		self:pull()
	elseif self.atPortal then
		Fx.play("click", 1, 0.9)
		if self.onPortal then
			self.onPortal()
		end
	elseif self.atPad then
		Fx.play("click", 1, 0.9)
		if self.onPad then
			self.onPad()
		end
	end
end

-- What letting go looks and sounds like, by how well it was timed and whether the piece came free.
local function celebrate(view: LootView.View, grade: string, free: boolean)
	local at, out = view.shown.Position, view.shown.UpVector
	if grade == "perfect" then
		Hud.popup("PERFECT!", Hud.GOLD, 54)
		Fx.chime(3, if free then 5 else 3)
		Juice.burst("star", at, 14)
		Juice.ring(at, out, 34, Look.GOLD)
	elseif grade == "good" then
		Hud.popup("Good!", WHITE, 40)
		Fx.chime(1, 2)
		Juice.ring(at, out, 20, WHITE)
	else
		Hud.popup("TOO LOUD! It slipped back", Hud.CORAL, 40)
		Fx.play("squeal", 0.7, 0.8)
		Fx.play("crash", 1.7, 0.3)
	end
	Hud.hit(Hud.use, grade ~= "bad")
	if free then
		-- It comes out like a cork: a thump, chips flying, and the view kicks back.
		Fx.play("pop", 0.85, 1.2)
		Fx.play("boom", 1.9, 0.35)
		Fx.punch(9)
		Fx.shake(0.6)
		Juice.burst("chips", at, 26)
		Juice.burst("sparkle", at, 26, view.color)
		Juice.burst("dust", at, 10)
	else
		Fx.play("land", 1.4, 0.8)
		Fx.punch(4)
		Fx.shake(0.35)
		Juice.burst("chips", at, 10)
	end
end

function Interact.stopPry(self: Interact, onPurpose: boolean)
	local view = self.pryView
	self.pryView, self.loot.prying, self.loot.pryGlow = nil, nil, 0
	if self.creak then
		Fx.stop(self.creak)
		self.creak = nil
	end
	if not view then
		return
	end
	local now = workspace:GetServerTimeNow()
	if not onPurpose or os.clock() - self.pryAt < Config.pry.minHold then
		Net.event("PryEnd"):FireServer(0)
		if onPurpose then
			Hud.popup("Hold it, then let go when the ring closes", Hud.CREAM, 28)
		end
		return
	end
	local grade = Beat.pryGrade(self.body.def.snorePeriod, now, window(view))
	Net.event("PryEnd"):FireServer(now)
	celebrate(view, grade, (view.node:GetAttribute("Pried") :: number) + Config.pry.gain[grade] >= view.def.tough)
end

-- HEAVE and waking the giant are the same skill: press on the beat.
function Interact.pull(self: Interact)
	if self.mover.mode == "Held" then
		Grab.press()
		return
	elseif self.mover.mode == "Down" or DashView.on then
		return
	end
	local now = workspace:GetServerTimeNow()
	local held = self.loot:mine()
	local hit = Beat.heaveHit(self.body.def.snorePeriod, now)
	if held and held.weight >= 2 then
		Net.event("Heave"):FireServer(now)
	elseif self.waker then
		Net.event("Hair"):FireServer(now)
	else
		return
	end
	Hud.hit(Hud.heave, hit)
	if hit then
		Fx.play("tick", 1.2, 1)
		Fx.play("swish", 0.8, 0.5)
	else
		Hud.popup("Off the beat", Hud.CORAL, 28)
		Fx.play("tick", 0.5, 0.8)
	end
end

function Interact.keyText(_self: Interact, input: InputAction): string
	local binding = input.PreferredBinding
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch or not binding or binding.KeyCode == Enum.KeyCode.Unknown then
		return ""
	end
	return UserInputService:GetStringForKeyCode(binding.KeyCode)
end

-- How much of a tough piece's grip has gone, or nil if that isn't worth showing.
local function progress(view: LootView.View): number?
	local pried = view.node:GetAttribute("Pried") :: number? or 0
	return if view.state == "Stuck" and view.def.tough > 1 and pried > 0 then pried / view.def.tough else nil
end

function Interact.update(self: Interact, up: boolean, asleepFor: number, pad: Vector3, portal: Vector3)
	self.up = up
	local root = self.mover.root
	local held, slot = self.loot:mine()
	local period = self.body.def.snorePeriod
	local now = workspace:GetServerTimeNow()
	local useKey, heaveKey = self:keyText(self.useAction), self:keyText(self.heaveAction)

	self.target, self.waker, self.atPad, self.atPortal = nil, nil, false, false
	if self.mover.mode == "Held" or DashView.on then
		if self.pryView then
			self:stopPry(false)
		end
		self.glow.Enabled, self.loot.target = false, nil
		Hud.target(nil)
		Hud.action(Hud.heave, nil, heaveKey)
		Grab.key = useKey
		if DashView.on then
			Hud.action(Hud.use, "Wake up", useKey, nil, nil, "Leave")
		end
		return
	end
	if root and self.mover.mode ~= "Down" and not held then
		local target, distance = self.loot:nearest(root.Position - Vector3.new(0, 1.5, 0), Config.pry.reach)
		if not up and not (target and distance < 2.5) then
			for _, waker in self.body.def.wakers do
				if (root.Position - self.body.bones[waker.bone] * waker.at).Magnitude < Config.hair.reach then
					self.waker = waker
				end
			end
		end
		self.target = if self.waker then nil else target
		self.atPad = not target and (root.Position - pad).Magnitude < 11
		self.atPortal = not target and (root.Position - portal).Magnitude < 13
	end

	local prying = self.pryView
	if prying then
		local gone = held or prying.state ~= "Stuck" or not root or self.mover.mode == "Down"
		if gone or self.target ~= prying then
			self:stopPry(false)
			prying = nil
		end
	end

	local closeness = 1 - math.min(Beat.untilNext(period, now, 2) / (period / 2), 1)
	local onBeat = Beat.heaveHit(period, now)
	local lit = self.target
	self.glow.Enabled = lit ~= nil
	self.glow.Adornee = if lit then lit.part else nil
	self.glow.OutlineColor = if lit and lit.locked then Look.CORAL else WHITE
	self.glow.FillColor = self.glow.OutlineColor
	self.loot.target = if lit then lit.id else nil
	if prying then
		self.loot.pryGlow = closeness ^ 3
		local hot = Beat.pryGrade(period, now, window(prying)) ~= "bad"
		Hud.action(Hud.use, if hot then "LET GO!" else "Hold...", useKey, closeness, hot, if hot then "LET GO!" else "Hold")
		Hud.target(prying.part, if hot then "NOW!" else useKey, closeness, hot, progress(prying))
		Fx.shake(0.1 + 0.26 * self.loot.pryGlow)
	elseif lit and lit.locked then
		local need = "Level " .. lit.def.level
		Hud.action(Hud.use, "Needs level " .. lit.def.level, useKey, nil, nil, need)
		Hud.target(lit.part, "LV " .. lit.def.level, nil, false, nil, true)
	elseif lit then
		local sleeping = lit.def.awakeOnly and not up
		local verb = if sleeping then "Only while it's awake" elseif lit.state == "Stuck" then "Hold to pry" elseif lit.state == "Carried" then "Help carry" else "Pick up"
		Hud.action(Hud.use, verb, useKey, nil, nil, if lit.state == "Stuck" then "Pry" elseif lit.state == "Carried" then "Help" else "Take")
		Hud.target(lit.part, useKey, nil, false, progress(lit))
	else
		Hud.target(nil)
		if held then
			Hud.action(Hud.use, if slot > 1 then "Let go" else "Drop", useKey)
		elseif self.atPortal then
			Hud.action(Hud.use, "Enter his dream", useKey, nil, nil, "Dream")
		elseif self.atPad then
			Hud.action(Hud.use, "Upgrades", useKey, nil, nil, "Shop")
		else
			Hud.action(Hud.use, nil, useKey)
		end
	end

	local waker = self.waker
	if held and held.weight >= 2 then
		Hud.action(Hud.heave, "HEAVE!", heaveKey, closeness, onBeat)
	elseif waker then
		if asleepFor < Config.hair.lockedFor then
			Hud.action(Hud.heave, string.format("Too deep asleep: %ds", math.ceil(Config.hair.lockedFor - asleepFor)), heaveKey, nil, nil, "Wait")
		else
			local needs = ReplicatedStorage:GetAttribute("HairNeeds") :: number? or 1
			local done = ReplicatedStorage:GetAttribute("Hair") :: number? or 0
			local verb = if done > 0 then string.format("WAKE IT! %d%%", done) else waker.name .. "!"
			Hud.action(Hud.heave, if needs > 1 then verb .. string.format(" (%d together)", needs) else verb, heaveKey, closeness, onBeat, "Tickle")
		end
	else
		Hud.action(Hud.heave, nil, heaveKey)
	end
end

return Interact
