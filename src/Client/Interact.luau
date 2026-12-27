--!strict
-- The buttons: bonk, dodge and use. What each would do right now, and what happens when it is pressed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Bonk = require(script.Parent.Bonk)
local Config = require(ReplicatedStorage.Shared.Config)
local DashView = require(script.Parent.DashView)
local Fx = require(script.Parent.Fx)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Hud = require(script.Parent.Hud)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local LootView = require(script.Parent.LootView)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local me = Players.LocalPlayer

local Interact = {}
Interact.__index = Interact

export type Interact = typeof(setmetatable({} :: {
	loot: LootView.LootView,
	mover: Mover.Mover,
	bonkAction: InputAction,
	dodgeAction: InputAction,
	useAction: InputAction,
	atPad: boolean,
	atPortal: boolean,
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

function Interact.new(loot: LootView.LootView, mover: Mover.Mover): Interact
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	local self = setmetatable({
		loot = loot, mover = mover,
		bonkAction = action(context, "Bonk", { Enum.KeyCode.F, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonY }, Hud.bonk.button),
		dodgeAction = action(context, "Dodge", { Enum.KeyCode.Q, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonB }, Hud.dodge.button),
		useAction = action(context, "Use", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, Hud.use.button),
		atPad = false, atPortal = false, onPad = nil, onPortal = nil,
	}, Interact)
	context.Parent = ReplicatedStorage
	self.bonkAction.Pressed:Connect(Bonk.press)
	self.dodgeAction.Pressed:Connect(function()
		self:dodge()
	end)
	self.useAction.Pressed:Connect(function()
		self:use()
	end)
	UserInputService.InputBegan:Connect(function(input, taken)
		if not taken and input.UserInputType == Enum.UserInputType.MouseButton1 then
			Bonk.press()
		end
	end)
	return self
end

function Interact.dodge(self: Interact)
	if self.mover:dodge() then
		Fx.play("swish", 1.4, 1)
		Fx.play("whoosh", 1.7, 0.5)
		Fx.punch(6)
		Hud.hit(Hud.dodge, true)
		local root = self.mover.root
		if root then
			Juice.burst("dust", root.Position - Vector3.new(0, 2, 0), 12)
		end
	elseif self.mover.mode ~= "Down" then
		Hud.hit(Hud.dodge, false)
	end
end

function Interact.use(self: Interact)
	if self.mover.mode == "Down" then
		return
	elseif DashView.on then
		DashView.leave()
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

function Interact.keyText(_self: Interact, input: InputAction): string
	local binding = input.PreferredBinding
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch or not binding or binding.KeyCode == Enum.KeyCode.Unknown then
		return ""
	end
	return UserInputService:GetStringForKeyCode(binding.KeyCode)
end

-- Walk over loose treasure and it hops onto your head.
function Interact.gather(self: Interact)
	local root = self.mover.root
	local _, _, count = self.loot:mine()
	if not root or self.mover.mode == "Down" or DashView.on or count >= Upgrades.stack(me) then
		return
	end
	for _, view in self.loot:within(root.Position, Config.stack.pickup) do
		Net.event("Grab"):FireServer(view.id)
	end
end

function Interact.update(self: Interact, cycle: GiantTypes.Cycle)
	local root = self.mover.root
	self:gather()
	Bonk.update(cycle, if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "CLICK" else self:keyText(self.bonkAction))

	local useKey = self:keyText(self.useAction)
	self.atPad, self.atPortal = false, false
	if root and not DashView.on then
		self.atPad = (root.Position - Island.PAD).Magnitude < 11
		self.atPortal = (root.Position - Island.PORTAL).Magnitude < 13
	end
	if DashView.on then
		Hud.action(Hud.use, "Wake up", useKey, nil, nil, "Leave")
	elseif self.atPortal then
		Hud.action(Hud.use, "Enter his dream", useKey, nil, nil, "Dream")
	elseif self.atPad then
		Hud.action(Hud.use, "Upgrades", useKey, nil, nil, "Shop")
	else
		Hud.action(Hud.use, nil, useKey)
	end
	local wait = self.mover.dodgeReady - os.clock()
	if DashView.on then
		Hud.action(Hud.dodge, nil, "")
	else
		Hud.action(Hud.dodge, "Dodge", if wait > 0 then string.format("%.1f", wait) else self:keyText(self.dodgeAction), nil, nil, if wait > 0 then string.format("%.1f", wait) else "Dodge")
	end
	local _, _, count = self.loot:mine()
	local up = cycle.phase == "Awake"
	Hud.stack(count, Upgrades.stack(me), Config.stack.pays[math.clamp(count, 1, #Config.stack.pays)] * (if up then Config.stack.upBonus else 1))
end

return Interact
