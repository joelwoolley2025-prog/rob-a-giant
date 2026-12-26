--!strict
-- The windows: Upgrades, the Treasure Book, and Settings. Everything shown here is real; nothing is for sale yet for Robux.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Look = require(ReplicatedStorage.Shared.Look)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local Net = require(ReplicatedStorage.Shared.Net)
local Options = require(script.Parent.Options)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local me = Players.LocalPlayer
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local Panels = {}

local function coinsNow(): number
	return me:GetAttribute("Coins") :: number? or 0
end

-- Upgrades --------------------------------------------------------------------------------------------------------------
local shop: Kit.Window
local function buildShop(): () -> ()
	shop = Kit.window(Hud.gui, "Upgrades", Vector2.new(760, 430), rgb(178, 92, 255), rgb(255, 92, 190))
	local refreshers: { () -> () } = {}
	for index, upgrade in Upgrades.list do
		local card = Kit.frame(shop.body, { Name = upgrade.key, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((index - 1) * 184 + 87, 164), Size = UDim2.fromOffset(174, 328), BackgroundColor3 = WHITE, ZIndex = 21 })
		local jump = Instance.new("UIScale")
		jump.Parent = card
		local flash = Kit.frame(card, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 30 })
		Kit.round(flash, 18)
		local was = Upgrades.level(me, upgrade)
		Kit.round(card, 18)
		Kit.outline(card, 4)
		Kit.gradient(card, upgrade.color, upgrade.color:Lerp(rgb(20, 14, 40), 0.62))
		Kit.icon(card, upgrade.prop, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(112, 112), ZIndex = 22 })
		Kit.text(card, upgrade.name, 23, WHITE, { Position = UDim2.fromOffset(4, 118), Size = UDim2.new(1, -8, 0, 28), ZIndex = 22 })
		Kit.text(card, upgrade.blurb, 15, Look.CREAM, { Position = UDim2.fromOffset(8, 146), Size = UDim2.new(1, -16, 0, 36), TextWrapped = true, ZIndex = 22 })
		local strip = Kit.frame(card, { Position = UDim2.fromOffset(8, 188), Size = UDim2.new(1, -16, 0, 58), BackgroundColor3 = rgb(24, 18, 44), BackgroundTransparency = 0.25, ZIndex = 22 })
		Kit.round(strip, 12)
		local level = Kit.text(strip, "", 17, WHITE, { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromOffset(0, 2), ZIndex = 23 })
		local effect = Kit.text(strip, "", 18, rgb(150, 246, 108), { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromScale(0, 0.48), ZIndex = 23 })
		local buy = Kit.button(card, "", 25, Look.GREEN, { Name = "Buy", Position = UDim2.new(0, 10, 1, -66), Size = UDim2.new(1, -20, 0, 54), ZIndex = 23 }, function()
			local cost = Upgrades.cost(upgrade, Upgrades.level(me, upgrade))
			if not cost then
				return
			elseif coinsNow() < cost then
				Fx.play("tick", 0.5, 0.8)
				Hud.popup("Need " .. Look.short(cost - coinsNow()) .. " more coins", Hud.CORAL, 30)
			else
				Net.event("Buy"):FireServer(upgrade.key)
			end
		end)
		local coin = Kit.coin(buy.face, 28, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 26, 0.5, 0), ZIndex = 24 })
		table.insert(refreshers, function()
			local at = Upgrades.level(me, upgrade)
			local cost = Upgrades.cost(upgrade, at)
			local current = string.format(upgrade.unit, Upgrades.effect(upgrade, at))
			level.Text = if cost then string.format("Level %d  >  %d", at, at + 1) else "MAX LEVEL"
			effect.Text = if cost then string.format(upgrade.unit, Upgrades.effect(upgrade, at + 1)) else current
			buy.label.Text = if cost then Look.short(cost) else "MAX"
			buy.label.Position = if cost then UDim2.fromOffset(12, 0) else UDim2.new()
			coin.Visible = cost ~= nil
			buy.paint(if not cost then Look.GREY elseif coinsNow() >= cost then Look.GREEN else rgb(196, 84, 96))
			if at > was and shop.isOpen() then
				-- Bought: the whole card jumps, flashes and throws out sparks.
				Kit.bump(jump, 0.14)
				Kit.burst(card, 14, upgrade.color)
				flash.BackgroundTransparency = if Options.flashes then 0.15 else 0.6
				TweenService:Create(flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			end
			was = at
		end)
	end
	return function()
		for _, refresh in refreshers do
			refresh()
		end
	end
end

-- Treasure book ------------------------------------------------------------------------------------------------------------
local book: Kit.Window
local function buildBook(): () -> ()
	book = Kit.window(Hud.gui, "Treasure Book", Vector2.new(760, 480), rgb(255, 168, 52), rgb(255, 98, 92))
	local count = Kit.text(book.root, "", 24, Look.CREAM, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -78, 0, 16), Size = UDim2.fromOffset(200, 32), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 24 })
	local kinds = {}
	for kind in LootDefs do
		table.insert(kinds, kind)
	end
	table.sort(kinds, function(a, b)
		local da, db = LootDefs[a], LootDefs[b]
		local ra, rb = Look.RARITY[da.rarity].order, Look.RARITY[db.rarity].order
		return if ra ~= rb then ra < rb else da.value < db.value
	end)
	local cards: { [string]: { card: Frame, paint: UIGradient, name: TextLabel, detail: TextLabel, shown: string, icon: ViewportFrame? } } = {}
	for index, kind in kinds do
		local column, row = (index - 1) % 7, (index - 1) // 7
		local card = Kit.frame(book.body, { Name = kind, Position = UDim2.fromOffset(column * 104.5, row * 190), Size = UDim2.fromOffset(98, 180), BackgroundColor3 = WHITE, ZIndex = 21 })
		Kit.round(card, 14)
		Kit.outline(card, 3.5)
		cards[kind] = {
			card = card, paint = Kit.gradient(card, rgb(90, 84, 122), rgb(48, 42, 78)), shown = "", icon = nil,
			name = Kit.text(card, "", 16, WHITE, { Position = UDim2.fromOffset(3, 94), Size = UDim2.new(1, -6, 0, 38), TextWrapped = true, ZIndex = 23 }),
			detail = Kit.text(card, "", 15, Look.GOLD, { Position = UDim2.fromOffset(3, 134), Size = UDim2.new(1, -6, 0, 38), TextWrapped = true, ZIndex = 23 }),
		}
	end
	return function()
		local found = 0
		for kind, entry in cards do
			local def = LootDefs[kind]
			local rarity = Look.RARITY[def.rarity]
			local times = me:GetAttribute("Found_" .. kind) :: number? or 0
			if times > 0 then
				found += 1
			end
			local state = if times > 0 then "found" else "hidden"
			if entry.shown ~= state then
				entry.shown = state
				if entry.icon then
					entry.icon:Destroy()
				end
				entry.icon = Kit.icon(entry.card, kind, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(90, 90), ZIndex = 22 }, times == 0)
				entry.paint.Color = if times > 0 then ColorSequence.new(rarity.color, rarity.dark) else ColorSequence.new(rgb(92, 86, 126), rgb(50, 44, 80))
				entry.name.Text = if times > 0 then def.name else "???"
				entry.name.TextColor3 = if times > 0 then WHITE else rgb(176, 170, 206)
				entry.detail.TextColor3 = if times > 0 then Look.GOLD else rarity.color
			end
			entry.detail.Text = if times > 0 then Look.short(def.value) .. "\nx" .. times else def.rarity
		end
		count.Text = string.format("%d / %d", found, #kinds)
	end
end

-- Settings --------------------------------------------------------------------------------------------------------------------
local settings: Kit.Window
local function buildSettings()
	settings = Kit.window(Hud.gui, "Settings", Vector2.new(520, 400), rgb(66, 170, 255), rgb(96, 104, 255))
	local function row(index: number, name: string): Frame
		local line = Kit.frame(settings.body, { Position = UDim2.fromOffset(0, (index - 1) * 74), Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = rgb(52, 45, 84), ZIndex = 21 })
		Kit.round(line, 14)
		Kit.text(line, name, 24, WHITE, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(0.5, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
		return line
	end
	local function volume(index: number, name: string, key: string)
		local line = row(index, name)
		local bars: { Frame } = {}
		for step = 1, 5 do
			local bar = Kit.frame(line, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(1, -186 + step * 18, 1, -14), Size = UDim2.fromOffset(12, 8 + step * 6), ZIndex = 22 })
			Kit.round(bar, 4)
			table.insert(bars, bar)
		end
		local function paint()
			for step, bar in bars do
				bar.BackgroundColor3 = if (Options :: any)[key] * 5 >= step - 0.6 then rgb(130, 236, 96) else rgb(92, 84, 128)
			end
		end
		for _, side in { { -1, -238, "-" }, { 1, -62, "+" } } do
			Kit.button(line, side[3] :: string, 32, Look.BLUE, { Position = UDim2.new(1, side[2] :: number, 0, 8), Size = UDim2.fromOffset(50, 48), ZIndex = 23 }, function()
				Options.set(key, math.clamp((Options :: any)[key] + (side[1] :: number) * 0.2, 0, 1))
				paint()
			end)
		end
		paint()
	end
	local function toggle(index: number, name: string, key: string)
		local line = row(index, name)
		local made: Kit.Button
		local function paint()
			local reduced = not (Options :: any)[key]
			made.label.Text = if reduced then "ON" else "OFF"
			made.paint(if reduced then Look.GREEN else Look.GREY)
		end
		made = Kit.button(line, "", 24, Look.GREY, { Position = UDim2.new(1, -112, 0, 8), Size = UDim2.fromOffset(100, 48), ZIndex = 23 }, function()
			Options.set(key, not (Options :: any)[key])
			paint()
		end)
		paint()
	end
	volume(1, "Music", "music")
	volume(2, "Sound effects", "effects")
	toggle(3, "Less camera shake", "shake")
	toggle(4, "Less flashing", "flashes")
end

function Panels.openShop()
	shop.open(true)
end

function Panels.anyOpen(): boolean
	return shop.isOpen() or book.isOpen() or settings.isOpen()
end

function Panels.start()
	local paintShop, paintBook = buildShop(), buildBook()
	buildSettings()
	local shopButton = Hud.menu("Upgrade", "Signet", nil, Look.PURPLE, function()
		shop.open(not shop.isOpen())
	end)
	local bookButton = Hud.menu("Book", "Gem", nil, Look.ORANGE, function()
		book.open(not book.isOpen())
	end)
	Hud.menu("Settings", nil, "\u{2699}", Look.BLUE, function()
		settings.open(not settings.isOpen())
	end)
	local known = 0
	local queued = false
	local function refresh()
		queued = false
		paintShop()
		paintBook()
		local ready = false
		for _, upgrade in Upgrades.list do
			local cost = Upgrades.cost(upgrade, Upgrades.level(me, upgrade))
			ready = ready or (cost ~= nil and coinsNow() >= cost)
		end
		shopButton.dot.Visible = ready
		local found = 0
		for kind in LootDefs do
			if me:GetAttribute("Found_" .. kind) then
				found += 1
			end
		end
		if book.isOpen() then
			known = found
		end
		bookButton.dot.Visible = found > known
	end
	me.AttributeChanged:Connect(function(name)
		if name ~= "LabMode" and not queued then
			queued = true
			task.defer(refresh)
		end
	end)
	bookButton.button.root.Activated:Connect(function()
		task.defer(refresh)
	end)
	refresh()
	-- Fetch the pictures now, so the book has no gaps the first time it is opened.
	task.spawn(function()
		ContentProvider:PreloadAsync({ shop.root, book.root })
	end)
end

return Panels
