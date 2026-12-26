--!strict
-- The windows: Upgrades, Boosts, Zones, the Treasure Book and Settings. Every one opens only when its button is pressed.

local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local Dash = require(ReplicatedStorage.Shared.Dash)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Kit = require(script.Parent.Kit)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Look = require(ReplicatedStorage.Shared.Look)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local Net = require(ReplicatedStorage.Shared.Net)
local Options = require(script.Parent.Options)
local RaceView = require(script.Parent.RaceView)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local me = Players.LocalPlayer
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local NIGHT = rgb(20, 14, 40)
local ROBUX = utf8.char(0xE002) -- Roblox's own symbol, built into its fonts
local WIDE, STEP = 142, 151.5 -- five cards across a window

local Panels = {}

local function coinsNow(): number
	return me:GetAttribute("Coins") :: number? or 0
end

local function timesFound(kind: string): number
	return me:GetAttribute("Found_" .. kind) :: number? or 0
end

-- A tall card with a picture, a name, what it does, a dark strip for numbers and a button. Upgrades and boosts share it.
type Card = { root: Frame, strip: Frame, jump: UIScale, flash: Frame }
local function tallCard(window: Kit.Window, index: number, name: string, blurb: string, prop: string, color: Color3): Card
	local root = Kit.frame(window.body, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((index - 1) * STEP + WIDE / 2, 164), Size = UDim2.fromOffset(WIDE, 328), BackgroundColor3 = WHITE, ZIndex = 21 })
	local jump = Instance.new("UIScale")
	jump.Parent = root
	Kit.round(root, 18)
	Kit.outline(root, 4)
	Kit.gradient(root, color:Lerp(WHITE, 0.12), color:Lerp(NIGHT, 0.6))
	Kit.sheen(root, 18)
	local flash = Kit.frame(root, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 30 })
	Kit.round(flash, 18)
	Kit.icon(root, prop, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(108, 108), ZIndex = 22 })
	Kit.fit(Kit.text(root, name, 21, WHITE, { Position = UDim2.fromOffset(6, 114), Size = UDim2.new(1, -12, 0, 26), ZIndex = 22 }), 21)
	Kit.fit(Kit.text(root, blurb, 15, Look.CREAM, { Position = UDim2.fromOffset(7, 141), Size = UDim2.new(1, -14, 0, 42), TextWrapped = true, ZIndex = 22 }), 15)
	local strip = Kit.frame(root, { Position = UDim2.fromOffset(8, 190), Size = UDim2.new(1, -16, 0, 58), BackgroundColor3 = rgb(24, 18, 44), BackgroundTransparency = 0.25, ZIndex = 22 })
	Kit.round(strip, 12)
	return { root = root, strip = strip, jump = jump, flash = flash }
end

-- Bought: the whole card jumps, flashes and throws out sparks.
local function rejoice(card: Card, color: Color3)
	Kit.bump(card.jump, 0.14)
	Kit.burst(card.root, 14, color)
	card.flash.BackgroundTransparency = if Options.flashes then 0.15 else 0.6
	TweenService:Create(card.flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
end

-- Upgrades --------------------------------------------------------------------------------------------------------------
local shop: Kit.Window
local function buildShop(): () -> ()
	shop = Kit.window(Hud.gui, "Upgrades", Vector2.new(782, 430), rgb(178, 92, 255), rgb(255, 92, 190))
	local refreshers: { () -> () } = {}
	for index, upgrade in Upgrades.list do
		local card = tallCard(shop, index, upgrade.name, upgrade.blurb, upgrade.prop, upgrade.color)
		local level = Kit.text(card.strip, "", 17, WHITE, { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromOffset(0, 2), ZIndex = 23 })
		local effect = Kit.text(card.strip, "", 18, rgb(150, 246, 108), { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromScale(0, 0.48), ZIndex = 23 })
		local was = Upgrades.level(me, upgrade)
		local buy = Kit.button(card.root, "", 25, Look.GREEN, { Name = "Buy", Position = UDim2.new(0, 9, 1, -66), Size = UDim2.new(1, -18, 0, 54), ZIndex = 23 }, function()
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
		local coin = Kit.coin(buy.face, 26, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 21, 0.5, 0), ZIndex = 24 })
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
				rejoice(card, upgrade.color)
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

-- Boosts ------------------------------------------------------------------------------------------------------------------
-- The only thing sold for Robux. Each card says exactly what it does and for how long. The price always comes from Roblox.
local store: Kit.Window
local askPrices: () -> ()
local function buildStore(): () -> ()
	store = Kit.window(Hud.gui, "Boosts", Vector2.new(782, 462), rgb(255, 146, 44), rgb(255, 70, 120))
	Kit.text(store.body, "Every new part of the giant you open gives you a free boost too!", 18, Look.CREAM, { Position = UDim2.fromOffset(0, 338), Size = UDim2.new(1, 0, 0, 26), ZIndex = 21 })
	local refreshers: { () -> () } = {}
	local askers: { () -> () } = {}
	for index, boost in Boosts.list do
		local card = tallCard(store, index, boost.name, boost.blurb, boost.prop, boost.color)
		local lasts = Kit.text(card.strip, boost.minutes .. " minutes", 20, WHITE, { ZIndex = 23 })
		local left = Kit.text(card.strip, "", 16, rgb(150, 246, 108), { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromScale(0, 0.48), ZIndex = 23 })
		local price: number? = nil
		local testing = boost.product == 0 and RunService:IsStudio()
		local buy = Kit.button(card.root, "", 22, Look.GREY, { Name = "Buy", Position = UDim2.new(0, 9, 1, -66), Size = UDim2.new(1, -18, 0, 54), ZIndex = 23 }, function()
			if testing then
				Net.event("TryBoost"):FireServer(boost.key)
			elseif me:GetAttribute("Unsaved") then
				-- A boost is only handed over once it is saved, so don't take Robux for one that would have to wait.
				Fx.play("tick", 0.5, 0.8)
				Hud.popup("Saving is down. Please try again later", Hud.CORAL, 30)
			elseif price then
				MarketplaceService:PromptProductPurchase(me, boost.product)
			else
				Fx.play("tick", 0.5, 0.8)
			end
		end)
		local function paint()
			buy.label.Text = if testing then "TEST FREE" elseif price then ROBUX .. " " .. price elseif boost.product == 0 then "SOON" else "..."
			buy.paint(if testing then Look.BLUE elseif price then Look.GREEN else Look.GREY)
		end
		paint()
		local asked = false
		table.insert(askers, function()
			if asked or boost.product == 0 then
				return
			end
			asked = true
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(boost.product, Enum.InfoType.Product)
				end)
				if ok and info.IsForSale then
					price = info.PriceInRobux
				else
					asked = false -- try again the next time the window opens
				end
				paint()
			end)
		end)
		local was = 0
		table.insert(refreshers, function()
			local least = math.huge
			for _, key in boost.gives or { boost.key } do
				least = math.min(least, Boosts.left(me, key))
			end
			left.Text = if least > 0 then string.format("On: %d:%02d left", least // 60, least % 60) else ""
			lasts.Size = UDim2.fromScale(1, if least > 0 then 0.52 else 1)
			if least > was + 5 and was >= 0 and store.isOpen() then
				rejoice(card, boost.color)
			end
			was = least
		end)
	end
	askPrices = function()
		for _, ask in askers do
			ask()
		end
	end
	return function()
		for _, refresh in refreshers do
			refresh()
		end
	end
end

-- Zones ---------------------------------------------------------------------------------------------------------------------
-- The whole road from the hands to the Crown Jewel on one page: what is open, what is next, and what each part still hides.
local map: Kit.Window
local function buildMap(): () -> ()
	map = Kit.window(Hud.gui, "The Climb", Vector2.new(782, 476), rgb(54, 196, 255), rgb(74, 98, 255))
	local refreshers: { () -> () } = {}
	local function stop(index: number, name: string, prop: string, color: Color3, level: number, detail: (boolean) -> (string, Color3))
		local column, row = (index - 1) % 4, (index - 1) // 4
		local card = Kit.frame(map.body, { Name = name, Position = UDim2.fromOffset(column * 189, row * 192), Size = UDim2.fromOffset(182, 184), BackgroundColor3 = WHITE, ZIndex = 21 })
		Kit.round(card, 16)
		local edge = Kit.outline(card, 4)
		local paint = Kit.gradient(card, color, color:Lerp(NIGHT, 0.6))
		Kit.sheen(card, 16)
		local bright = Kit.icon(card, prop, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(94, 94), ZIndex = 22 })
		local dark = Kit.icon(card, prop, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(94, 94), ZIndex = 22 }, true)
		local lock = Kit.icon(card, "Padlock", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(62, 62), ZIndex = 23 })
		Kit.fit(Kit.text(card, name, 23, WHITE, { Position = UDim2.fromOffset(6, 96), Size = UDim2.new(1, -12, 0, 28), ZIndex = 23 }), 23)
		local status = Kit.text(card, "", 20, WHITE, { Position = UDim2.fromOffset(4, 124), Size = UDim2.new(1, -8, 0, 24), ZIndex = 23 })
		local small = Kit.fit(Kit.text(card, "", 16, Look.CREAM, { Position = UDim2.fromOffset(6, 150), Size = UDim2.new(1, -12, 0, 24), ZIndex = 23 }), 16)
		table.insert(refreshers, function()
			local mine = Levels.of(me)
			local open = mine >= level
			local coming = Levels.goal(mine) == level
			bright.Visible, dark.Visible, lock.Visible = open, not open, not open
			paint.Color = if open then ColorSequence.new(color:Lerp(WHITE, 0.1), color:Lerp(NIGHT, 0.55)) else ColorSequence.new(color:Lerp(rgb(70, 62, 108), 0.75), rgb(40, 32, 68))
			edge.Color = if coming then Look.GOLD else Look.INK
			status.Text = if open then "OPEN" elseif coming then "NEXT: LEVEL " .. level else "LEVEL " .. level
			status.TextColor3 = if open then rgb(150, 246, 108) elseif coming then Look.GOLD else Look.CORAL
			small.Text, small.TextColor3 = detail(open)
		end)
	end
	for index, zone in Levels.zones do
		local kinds = {}
		for _, kind in LootDefs.inZone(zone.key) do
			if kind ~= "Jewel" then
				table.insert(kinds, kind)
			end
		end
		stop(index, zone.name, zone.prop, zone.color, zone.level, function(open)
			local found = 0
			for _, kind in kinds do
				found += if timesFound(kind) > 0 then 1 else 0
			end
			if not open then
				return #kinds .. " treasures to find", Look.CREAM
			end
			return string.format("Found %d of %d", found, #kinds), if found == #kinds then Look.GOLD else Look.CREAM
		end)
	end
	stop(#Levels.zones + 1, "The Crown Jewel", "Jewel", rgb(255, 98, 176), Levels.JEWEL, function(open)
		local times = timesFound("Jewel")
		if times > 0 then
			return string.format("Stolen %d times: +%d%% coins", times, times * Config.pay.jewelBonus * 100), Look.GOLD
		end
		return if open then "Steal it while he's awake!" else "The greatest prize", Look.CREAM
	end)
	return function()
		for _, refresh in refreshers do
			refresh()
		end
	end
end

-- Treasure book ------------------------------------------------------------------------------------------------------------
local book: Kit.Window
local function buildBook(): () -> ()
	book = Kit.window(Hud.gui, "Treasure Book", Vector2.new(782, 480), rgb(255, 168, 52), rgb(255, 98, 92))
	local count = Kit.text(book.root, "", 24, Look.CREAM, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -78, 0, 16), Size = UDim2.fromOffset(200, 32), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 24 })
	local pages = Instance.new("ScrollingFrame")
	pages.Name, pages.BackgroundTransparency, pages.BorderSizePixel = "Pages", 1, 0
	pages.Size, pages.ZIndex = UDim2.fromScale(1, 1), 21
	pages.ScrollBarThickness, pages.ScrollBarImageColor3 = 10, Look.GOLD
	pages.ScrollingDirection = Enum.ScrollingDirection.Y
	pages.Parent = book.body

	type Entry = { card: Frame, paint: UIGradient, name: TextLabel, detail: TextLabel, shown: string, icon: ViewportFrame? }
	local cards: { [string]: Entry } = {}
	local heads: { () -> () } = {}
	local down = 4
	for _, zone in Levels.zones do
		local kinds = LootDefs.inZone(zone.key)
		local head = Kit.text(pages, string.upper(zone.name), 25, zone.color, { Position = UDim2.fromOffset(6, down), Size = UDim2.fromOffset(300, 30), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
		local note = Kit.text(pages, "", 18, Look.CREAM, { Position = UDim2.fromOffset(236, down + 2), Size = UDim2.fromOffset(490, 28), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22 })
		down += 36
		for index, kind in kinds do
			local card = Kit.frame(pages, { Name = kind, Position = UDim2.fromOffset(6 + (index - 1) % 6 * 121, down + (index - 1) // 6 * 166), Size = UDim2.fromOffset(113, 158), BackgroundColor3 = WHITE, ZIndex = 21 })
			Kit.round(card, 14)
			Kit.outline(card, 3.5)
			Kit.sheen(card, 14)
			cards[kind] = {
				card = card, paint = Kit.gradient(card, rgb(90, 84, 122), rgb(48, 42, 78)), shown = "", icon = nil,
				name = Kit.fit(Kit.text(card, "", 17, WHITE, { Position = UDim2.fromOffset(5, 92), Size = UDim2.new(1, -10, 0, 24), ZIndex = 23 }), 17),
				detail = Kit.text(card, "", 16, Look.GOLD, { Position = UDim2.fromOffset(3, 116), Size = UDim2.new(1, -6, 0, 36), ZIndex = 23 }),
			}
		end
		down += 176 + (#kinds - 1) // 6 * 166
		table.insert(heads, function()
			local found = 0
			for _, kind in kinds do
				found += if timesFound(kind) > 0 then 1 else 0
			end
			local open = Levels.open(me, zone.key)
			head.TextColor3 = if open then zone.color else Look.GREY
			note.Text = if not open then "Opens at level " .. zone.level
				elseif found == #kinds then string.format("Set complete! +%d%% coins forever", Config.pay.setBonus * 100)
				else string.format("%d of %d. Find them all for +%d%% coins forever", found, #kinds, Config.pay.setBonus * 100)
			note.TextColor3 = if found == #kinds then Look.GOLD elseif open then Look.CREAM else Look.CORAL
		end)
	end
	pages.CanvasSize = UDim2.fromOffset(0, down)
	return function()
		for _, head in heads do
			head()
		end
		local found = 0
		for kind, entry in cards do
			local def = LootDefs.all[kind]
			local rarity = Look.RARITY[def.rarity]
			local times = timesFound(kind)
			if times > 0 then
				found += 1
			end
			local state = if times > 0 then "found" else "hidden"
			if entry.shown ~= state then
				entry.shown = state
				if entry.icon then
					entry.icon:Destroy()
				end
				entry.icon = Kit.icon(entry.card, kind, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(92, 92), ZIndex = 22 }, times == 0)
				entry.paint.Color = if times > 0 then ColorSequence.new(rarity.color, rarity.dark) else ColorSequence.new(rgb(92, 82, 138), rgb(46, 38, 84))
				entry.name.Text = if times > 0 then def.name else "???"
				entry.name.TextColor3 = if times > 0 then WHITE else rgb(186, 176, 222)
				entry.detail.TextColor3 = if times > 0 then Look.GOLD else rarity.color
			end
			entry.detail.Text = if times > 0 then Look.short(def.value) .. "\nx" .. times else def.rarity
		end
		count.Text = string.format("%d / %d", found, #LootDefs.book)
	end
end

-- Tonight -----------------------------------------------------------------------------------------------------------------------
-- What he is dreaming about, three jobs to do, and who is winning.
local tonight: Kit.Window
local function buildTonight(): () -> ()
	tonight = Kit.window(Hud.gui, "Tonight", Vector2.new(782, 440), rgb(255, 120, 190), rgb(150, 92, 255))
	local card = Kit.frame(tonight.body, { Size = UDim2.new(1, 0, 0, 82), BackgroundColor3 = WHITE, ZIndex = 21 })
	Kit.round(card, 16)
	Kit.outline(card, 4)
	local paint = Kit.gradient(card, WHITE, WHITE)
	Kit.sheen(card, 16)
	local name = Kit.text(card, "", 32, WHITE, { Position = UDim2.fromOffset(22, 8), Size = UDim2.new(1, -40, 0, 36), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 })
	local blurb = Kit.text(card, "", 21, Look.CREAM, { Position = UDim2.fromOffset(22, 44), Size = UDim2.new(1, -40, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 })
	Kit.text(tonight.body, "JOBS", 24, Look.GOLD, { Position = UDim2.fromOffset(6, 90), Size = UDim2.fromOffset(300, 28), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
	Kit.text(tonight.body, "TOP THIEVES", 24, Look.GOLD, { Position = UDim2.fromOffset(484, 90), Size = UDim2.fromOffset(260, 28), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })

	type Row = { root: Frame, words: TextLabel, reward: TextLabel, fill: Frame, count: TextLabel, icon: ViewportFrame?, key: string }
	local rows: { Row } = {}
	for index = 1, Config.jobs.count do
		local root = Kit.frame(tonight.body, { Position = UDim2.fromOffset(0, 120 + (index - 1) * 74), Size = UDim2.fromOffset(468, 68), BackgroundColor3 = rgb(74, 60, 126), ZIndex = 21 })
		Kit.round(root, 14)
		Kit.outline(root, 3)
		local bar = Kit.frame(root, { Position = UDim2.fromOffset(74, 40), Size = UDim2.fromOffset(222, 18), BackgroundColor3 = NIGHT, ZIndex = 22 })
		Kit.round(bar, 1)
		local fill = Kit.frame(bar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Look.GREEN, ZIndex = 23 })
		Kit.round(fill, 1)
		rows[index] = {
			root = root, fill = fill, icon = nil, key = "",
			words = Kit.fit(Kit.text(root, "", 21, WHITE, { Position = UDim2.fromOffset(74, 8), Size = UDim2.fromOffset(250, 28), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }), 21),
			count = Kit.text(bar, "", 15, WHITE, { ZIndex = 24 }),
			reward = Kit.text(root, "", 18, Look.GOLD, { Position = UDim2.new(1, -140, 0, 0), Size = UDim2.new(0, 130, 1, 0), ZIndex = 23 }),
		}
	end
	local places: { TextLabel } = {}
	local side = Kit.frame(tonight.body, { Position = UDim2.fromOffset(480, 120), Size = UDim2.fromOffset(270, 216), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.25, ZIndex = 21 })
	Kit.round(side, 14)
	Kit.outline(side, 3)
	for index = 1, 6 do
		places[index] = Kit.text(side, "", 21, WHITE, { Position = UDim2.fromOffset(14, 6 + (index - 1) * 34), Size = UDim2.new(1, -28, 0, 32), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 23 })
	end
	return function()
		local dream = Dreams.now()
		name.Text, blurb.Text = dream.name, dream.blurb
		paint.Color = ColorSequence.new(dream.color:Lerp(WHITE, 0.1), dream.color:Lerp(NIGHT, 0.55))
		local need = Levels.need(Levels.of(me))
		for index, row in rows do
			local job, done, goal = Jobs.read(me, index)
			row.root.Visible = job ~= nil
			if not job then
				continue
			end
			if row.key ~= job.key then
				row.key = job.key
				if row.icon then
					row.icon:Destroy()
				end
				row.icon = Kit.icon(row.root, job.prop, { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(60, 60), ZIndex = 22 })
			end
			local finished = done >= goal
			row.words.Text = Jobs.words(job, goal)
			row.fill.Size = UDim2.fromScale(done / goal, 1)
			row.fill.Visible = done > 0
			row.count.Text = string.format("%d / %d", done, goal)
			row.reward.Text = if finished then "DONE!" else string.format("%s coins\n%s XP", Look.short(need * Config.jobs.coins), Look.short(need * Config.jobs.xp))
			row.reward.TextColor3 = if finished then rgb(150, 246, 108) else Look.GOLD
		end
		local list = RaceView.standings()
		for index, label in places do
			local each = list[index]
			label.Text = if each then string.format("%d.  %s   %d", index, each.player.DisplayName, each.points) elseif index == 1 then "Nobody has banked yet" else ""
			label.TextColor3 = if each and each.player == me then Look.GOLD else WHITE
		end
	end
end

-- Dream Dash ----------------------------------------------------------------------------------------------------------------------
local dashes: Kit.Window
local function buildDashes(): () -> ()
	dashes = Kit.window(Hud.gui, "Dream Dash", Vector2.new(782, 462), rgb(120, 200, 255), rgb(186, 110, 255))
	Kit.text(dashes.body, "Win silver to open the next dream. New courses every day!", 18, Look.CREAM, { Position = UDim2.fromOffset(0, 338), Size = UDim2.new(1, 0, 0, 26), ZIndex = 21 })
	local refreshers: { () -> () } = {}
	local props = { "Pearl", "MoonRing", "Boat", "Watch", "Jewel" }
	local colors = { rgb(120, 206, 255), rgb(255, 140, 196), rgb(255, 176, 84), rgb(150, 226, 110), rgb(190, 104, 255) }
	for tier = 1, Dash.TIERS do
		local card = tallCard(dashes, tier, Dash.name(tier), "", props[tier], colors[tier])
		local blurb = Kit.fit(Kit.text(card.root, "", 16, Look.CREAM, { Position = UDim2.fromOffset(7, 141), Size = UDim2.new(1, -14, 0, 42), TextWrapped = true, ZIndex = 23 }), 16)
		local gold = Kit.text(card.strip, "", 18, Look.GOLD, { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromOffset(0, 2), ZIndex = 23 })
		local silver = Kit.text(card.strip, "", 18, rgb(214, 226, 244), { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromScale(0, 0.48), ZIndex = 23 })
		local run = Kit.button(card.root, "RUN!", 26, Look.GREEN, { Name = "Run", Position = UDim2.new(0, 9, 1, -66), Size = UDim2.new(1, -18, 0, 54), ZIndex = 23 }, function()
			if (me:GetAttribute("DashTier") :: number? or 1) >= tier then
				dashes.open(false)
				Net.event("DashStart"):FireServer(tier)
			else
				Fx.play("tick", 0.45, 1)
				Hud.popup("Win silver in " .. Dash.name(tier - 1) .. " first", Hud.CORAL, 34)
			end
		end)
		table.insert(refreshers, function()
			local open = (me:GetAttribute("DashTier") :: number? or 1) >= tier
			local course = Dash.course(tier, Dash.today())
			local best = ReplicatedStorage:GetAttribute("DashBest" .. tier) :: string?
			local fields = if best then string.split(best, "|") else nil
			blurb.Text = if fields then string.format("Best today: %ss\n%s", fields[1], fields[2]) else "No time set today"
			gold.Text, silver.Text = "Gold " .. course.gold .. "s", "Silver " .. course.silver .. "s"
			run.label.Text = if open then "RUN!" else "LOCKED"
			run.paint(if open then Look.GREEN else Look.GREY)
		end)
	end
	return function()
		for _, refresh in refreshers do
			refresh()
		end
	end
end

-- Settings --------------------------------------------------------------------------------------------------------------------
local settings: Kit.Window
local function buildSettings()
	settings = Kit.window(Hud.gui, "Settings", Vector2.new(520, 456), rgb(66, 170, 255), rgb(96, 104, 255))
	local function row(index: number, name: string): Frame
		local line = Kit.frame(settings.body, { Position = UDim2.fromOffset(0, (index - 1) * 72), Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = rgb(74, 60, 126), ZIndex = 21 })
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
				bar.BackgroundColor3 = if (Options :: any)[key] * 5 >= step - 0.6 then rgb(130, 236, 96) else rgb(44, 34, 80)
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
	volume(3, "Snoring", "snore")
	toggle(4, "Less camera shake", "shake")
	toggle(5, "Less flashing", "flashes")
end

function Panels.openShop()
	shop.open(true)
end

local paintDashes: () -> ()
function Panels.openDashes()
	paintDashes()
	dashes.open(true)
end

function Panels.anyOpen(): boolean
	return shop.isOpen() or store.isOpen() or map.isOpen() or book.isOpen() or settings.isOpen() or tonight.isOpen() or dashes.isOpen()
end

function Panels.start()
	local paintShop, paintStore, paintMap, paintBook = buildShop(), buildStore(), buildMap(), buildBook()
	local paintTonight = buildTonight()
	paintDashes = buildDashes()
	buildSettings()
	local refresh: () -> ()
	local function toggle(window: () -> Kit.Window): () -> ()
		return function()
			window().open(not window().isOpen())
			refresh()
		end
	end
	local shopButton = Hud.menu("Upgrade", "Signet", nil, Look.PURPLE, toggle(function() return shop end))
	local mapButton = Hud.menu("Zones", "Padlock", nil, rgb(54, 196, 255), toggle(function() return map end))
	local bookButton = Hud.menu("Book", "Gem", nil, Look.ORANGE, toggle(function() return book end))
	Hud.menu("Tonight", "Candle", nil, rgb(186, 110, 255), function()
		paintTonight()
		tonight.open(not tonight.isOpen())
	end)
	Hud.menu("Boosts", "Thimble", nil, rgb(255, 92, 140), function()
		store.open(not store.isOpen())
		askPrices()
		paintStore()
	end)
	Hud.menu("Settings", nil, "\u{2699}", Look.BLUE, toggle(function() return settings end))

	local knownFinds, knownZones: Levels.Zone? = 0, nil
	local queued, settled = false, false
	refresh = function()
		queued = false
		paintShop()
		if map.isOpen() then
			paintMap()
		end
		if book.isOpen() then
			paintBook()
		end
		local ready = false
		for _, upgrade in Upgrades.list do
			local cost = Upgrades.cost(upgrade, Upgrades.level(me, upgrade))
			ready = ready or (cost ~= nil and coinsNow() >= cost)
		end
		shopButton.dot.Visible = ready
		local finds = 0
		for _, kind in LootDefs.book do
			finds += if timesFound(kind) > 0 then 1 else 0
		end
		local best = Levels.best(Levels.of(me))
		if me:GetAttribute("Loaded") and not settled then
			settled = true
			knownFinds, knownZones = finds, best -- what you already had isn't news
		end
		if book.isOpen() then
			knownFinds = finds
		end
		if map.isOpen() then
			knownZones = best
		end
		bookButton.dot.Visible = finds > knownFinds
		mapButton.dot.Visible = settled and best ~= knownZones
	end
	me.AttributeChanged:Connect(function(name)
		if name ~= "LabMode" and not queued then
			queued = true
			task.defer(refresh)
		end
	end)
	refresh()
	task.spawn(function()
		while true do
			task.wait(0.5)
			if store.isOpen() then
				paintStore()
			end
			if tonight.isOpen() then
				paintTonight()
			end
		end
	end)
	-- Fetch the pictures now, so nothing has gaps the first time it is opened. The big book waits until the game has settled.
	task.spawn(function()
		ContentProvider:PreloadAsync({ shop.root, store.root, map.root, dashes.root })
		task.wait(8)
		paintBook()
		ContentProvider:PreloadAsync({ book.root })
	end)
end

return Panels
