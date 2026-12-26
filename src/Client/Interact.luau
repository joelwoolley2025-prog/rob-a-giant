--!strict
-- The two action buttons: what they would do right now, and what happens on this screen the moment they are pressed.
-- Timing is judged on the shared clock here for instant feedback, then again on the server for real.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Beat = require(ReplicatedStorage.Shared.Beat)
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local Hud = require(script.Parent.Hud)
local LootView = require(script.Parent.LootView)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)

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
	atHair: boolean,
	atPad: boolean,
	pryView: LootView.View?,
	pryAt: number,
	glow: Highlight,
	up: boolean,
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
	glow.FillTransparency = 0.8
	glow.FillColor = Color3.new(1, 1, 1)
	glow.OutlineColor = Hud.CREAM
	glow.Enabled = false
	glow.Parent = workspace
	local self = setmetatable({
		body = body, loot = loot, mover = mover, glow = glow,
		useAction = action(context, "Use", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, Hud.use.button),
		heaveAction = action(context, "Heave", { Enum.KeyCode.F, Enum.KeyCode.ButtonY }, Hud.heave.button),
		target = nil, atHair = false, atPad = false, pryView = nil, pryAt = 0, up = false,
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

function Interact.use(self: Interact)
	if self.mover.mode == "Down" then
		return
	end
	local held = self.loot:mine()
	local target = self.target
	if held then
		Net.event("Drop"):FireServer()
	elseif target and target.state == "Stuck" then
		if target.def.awakeOnly and not self.up then
			Hud.popup("Stuck fast. It only comes loose while the giant stands.", Hud.CREAM, 26)
			Fx.play("tick", 0.5, 0.7)
			return
		end
		self.pryView, self.pryAt = target, os.clock()
		self.loot.prying = target.id
		Net.event("PryStart"):FireServer(target.id)
		Fx.play("tick", 0.6, 0.6)
	elseif target then
		Net.event("Grab"):FireServer(target.id)
		Fx.play("pop", 1.2, 0.5)
	elseif self.atHair then
		self:pull()
	elseif self.atPad then
		local cost = me:GetAttribute("StrengthCost") :: number
		if (me:GetAttribute("Coins") :: number) < cost then
			Hud.popup(string.format("Strength costs %d coins", cost), Hud.CREAM, 28)
			Fx.play("tick", 0.5, 0.7)
		end
		Net.event("Buy"):FireServer()
	end
end

function Interact.stopPry(self: Interact, onPurpose: boolean)
	local view = self.pryView
	self.pryView, self.loot.prying, self.loot.pryGlow = nil, nil, 0
	if not view then
		return
	end
	local now = workspace:GetServerTimeNow()
	if not onPurpose or os.clock() - self.pryAt < Config.pry.minHold then
		Net.event("PryEnd"):FireServer(0)
		if onPurpose then
			Hud.popup("Hold it, then let go on the snore", Hud.CREAM, 28)
		end
		return
	end
	local grade = Beat.pryGrade(self.body.def.snorePeriod, now)
	Net.event("PryEnd"):FireServer(now)
	local free = (view.node:GetAttribute("Pried") :: number) + Config.pry.gain[grade] >= view.def.tough
	if grade == "perfect" then
		Hud.popup(if free then "PERFECT! POP!" else "PERFECT!", Hud.GOLD)
		Fx.chime(3, if free then 4 else 2)
	elseif grade == "good" then
		Hud.popup(if free then "POP!" else "Good", Hud.CREAM)
		Fx.chime(1, 2)
	else
		Hud.popup("CRRRK! Too loud", Hud.CORAL)
		Fx.play("ouch", 0.6, 0.7)
	end
	Fx.play("pop", if free then 0.8 else 1.3, 0.9)
	Fx.shake(if free then 0.6 else 0.35)
end

-- HEAVE and the nose hair are the same skill: press on the beat.
function Interact.pull(self: Interact)
	if self.mover.mode == "Down" then
		return
	end
	local now = workspace:GetServerTimeNow()
	local held = self.loot:mine()
	local hit = Beat.heaveHit(self.body.def.snorePeriod, now)
	if held and held.def.weight >= 2 then
		Net.event("Heave"):FireServer(now)
	elseif self.atHair then
		Net.event("Hair"):FireServer(now)
	else
		return
	end
	if hit then
		Fx.play("tick", 1.2, 1)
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

function Interact.update(self: Interact, up: boolean, asleepFor: number, pad: Vector3)
	self.up = up
	local root = self.mover.root
	local held, slot = self.loot:mine()
	local period = self.body.def.snorePeriod
	local now = workspace:GetServerTimeNow()
	local useKey, heaveKey = self:keyText(self.useAction), self:keyText(self.heaveAction)

	self.target, self.atHair, self.atPad = nil, false, false
	if root and self.mover.mode ~= "Down" and not held then
		local hair = self.body.def.hair
		local hairAt = self.body.bones[hair.bone] * hair.at
		local target, distance = self.loot:nearest(root.Position - Vector3.new(0, 1.5, 0), Config.pry.reach)
		local toHair = (root.Position - hairAt).Magnitude
		self.atHair = toHair < Config.hair.reach and not (target and distance < 2.5) and not up
		self.target = if self.atHair then nil else target
		self.atPad = not target and (root.Position - pad).Magnitude < 10
	end

	local prying = self.pryView
	if prying then
		local gone = held or prying.state ~= "Stuck" or not root or self.mover.mode == "Down"
		if gone or self.target ~= prying then
			self:stopPry(false)
			prying = nil
		end
	end

	local beat = Beat.untilNext(period, now, 1)
	local half = Beat.untilNext(period, now, 2)
	local halfHot = Beat.heaveHit(period, now)
	local lit = self.target
	self.glow.Enabled = lit ~= nil
	self.glow.Adornee = if lit then lit.part else nil
	if prying then
		local closeness = 1 - math.min(beat / period, 1)
		self.loot.pryGlow = closeness ^ 3
		local grade = Beat.pryGrade(period, now)
		Hud.action(Hud.use, "Let go on the snore", useKey, closeness, grade ~= "bad", "Let go!")
		Hud.target(prying.part, prying.def.name)
	elseif lit then
		local verb = if lit.state == "Stuck" then "Hold to pry" elseif lit.state == "Carried" then "Help carry" else "Pick up"
		Hud.action(Hud.use, verb, useKey, nil, nil, if lit.state == "Stuck" then "Pry" elseif lit.state == "Carried" then "Help" else "Take")
		local detail = if lit.def.awakeOnly and not up then "only while it stands" else string.format("%d coins", lit.def.value)
		Hud.target(lit.part, lit.def.name .. "\n" .. detail .. (if lit.def.weight > 1 then string.format(" - needs %d", lit.def.weight) else ""))
	else
		Hud.target(nil)
		if held then
			Hud.action(Hud.use, if slot > 1 then "Let go" else "Drop", useKey)
		elseif self.atPad then
			Hud.action(Hud.use, string.format("Strength: %d", me:GetAttribute("StrengthCost") :: number? or 0), useKey, nil, nil, "Buy")
		else
			Hud.action(Hud.use, nil, useKey)
		end
	end

	if held and held.def.weight >= 2 then
		Hud.action(Hud.heave, "HEAVE!", heaveKey, 1 - half / (period / 2), halfHot)
	elseif self.atHair then
		if asleepFor < Config.hair.lockedFor then
			Hud.action(Hud.heave, string.format("Nose hair in %ds", math.ceil(Config.hair.lockedFor - asleepFor)), heaveKey, nil, nil, "Wait")
		else
			local needs = ReplicatedStorage:GetAttribute("HairNeeds") :: number? or 1
			local verb = string.format("Wake it! %d%%", ReplicatedStorage:GetAttribute("Hair") :: number? or 0)
			Hud.action(Hud.heave, if needs > 1 then verb .. string.format(" (%d together)", needs) else verb, heaveKey, 1 - half / (period / 2), halfHot, "Pull!")
		end
	else
		Hud.action(Hud.heave, nil, heaveKey)
	end
end

return Interact
