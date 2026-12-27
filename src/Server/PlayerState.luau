--!strict
-- What the server knows about each player. The live values are attributes on the player, so their screen sees them too;
-- they are copied into the save just before every write.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local GiantBrain = require(script.Parent.GiantBrain)
local Levels = require(Shared.Levels)
local LootDefs = require(Shared.Loot.LootDefs)
local Net = require(Shared.Net)
local Powers = require(Shared.Powers)
local SaveService = require(script.Parent.SaveService)
local Upgrades = require(Shared.Upgrades)

local PlayerState = {}

local lastCall: { [Player]: { [string]: number } } = {}
local best: { [Player]: { number } } = {}
local owed: { [Player]: number } = {}

local function read(player: Player, name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function setIncome(player: Player)
	local total = 0
	for _, each in best[player] do
		total += each
	end
	player:SetAttribute("Income", math.round(total * Config.income.share * read(player, "PayBonus") * 10) / 10)
end

-- Whole sets and Crown Jewels make everything pay more, for good.
local function setBonus(player: Player)
	local sets = 0
	local bonus = 1 + Config.pay.jewelBonus * read(player, "Found_Jewel")
	for _, zone in Levels.zones do
		local whole = true
		for _, kind in LootDefs.inZone(zone.key) do
			whole = whole and read(player, "Found_" .. kind) > 0
		end
		if whole then
			sets += 1
		end
	end
	player:SetAttribute("Sets", sets)
	player:SetAttribute("PayBonus", bonus + Config.pay.setBonus * sets)
end

local function setLevel(player: Player, upgrade: Upgrades.Upgrade, level: number)
	player:SetAttribute(upgrade.key .. "Level", level)
	player:SetAttribute(upgrade.key, Upgrades.effect(upgrade, level))
end

local function apply(player: Player, data: SaveService.Data)
	player:SetAttribute("Coins", data.coins)
	player:SetAttribute("XP", data.xp)
	player:SetAttribute("Level", math.clamp(data.level, 1, Levels.MAX))
	for _, upgrade in Upgrades.list do
		setLevel(player, upgrade, math.clamp(data.upgrades[upgrade.key] or 1, 1, upgrade.max + 1))
	end
	for kind, count in data.found do
		player:SetAttribute("Found_" .. kind, count)
	end
	local now = workspace:GetServerTimeNow()
	for key, seconds in data.boosts do
		if seconds > 0 then
			player:SetAttribute("Boost_" .. key, now + seconds)
		end
	end
	player:SetAttribute("DashTier", math.max(1, data.dash))
	player:SetAttribute("BestNight", data.bestNight)
	player:SetAttribute("Wins", data.wins)
	player:SetAttribute("Worn", data.worn)
	best[player] = table.clone(data.best)
	setBonus(player)
	setIncome(player)
end

local function collect(player: Player, profile: SaveService.Profile)
	local data = profile.data
	data.coins, data.xp, data.level = read(player, "Coins"), read(player, "XP"), math.max(1, read(player, "Level"))
	for _, upgrade in Upgrades.list do
		data.upgrades[upgrade.key] = Upgrades.level(player, upgrade)
	end
	for kind in LootDefs.all do
		local count = read(player, "Found_" .. kind)
		if count > 0 then
			data.found[kind] = count
		end
	end
	for _, boost in Boosts.list do
		data.boosts[boost.key] = math.floor(Boosts.left(player, boost.key))
	end
	data.best = best[player] or data.best
	data.worn = player:GetAttribute("Worn") :: string? or ""
	data.dash, data.bestNight, data.wins = math.max(1, read(player, "DashTier")), read(player, "BestNight"), read(player, "Wins")
end

function PlayerState.start()
	local function added(player: Player)
		lastCall[player], best[player], owed[player] = {}, {}, 0
		player:SetAttribute("PayBonus", 1)
		player:SetAttribute("Income", 0)
		local profile = SaveService.load(player)
		if not player.Parent then
			return
		end
		apply(player, profile.data)
		if not profile.saved and not RunService:IsStudio() then
			player:SetAttribute("Unsaved", true) -- their screen says so
		end
		player:SetAttribute("Loaded", true)
	end
	SaveService.start(collect)
	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
		task.delay(40, function()
			best[player], owed[player] = nil, nil -- after the last save has read them
		end)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(added, player)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				if player:GetAttribute("Loaded") then
					owed[player] += read(player, "Income")
					local whole = math.floor(owed[player])
					if whole >= 1 then
						owed[player] -= whole
						PlayerState.pay(player, whole)
					end
				end
			end
		end
	end)
end

function PlayerState.pay(player: Player, amount: number)
	player:SetAttribute("Coins", read(player, "Coins") + amount)
end

-- Adds a boost's time on top of whatever is left of it.
function PlayerState.boost(player: Player, boost: Boosts.Boost, minutes: number)
	local now = workspace:GetServerTimeNow()
	for _, key in boost.gives or { boost.key } do
		player:SetAttribute("Boost_" .. key, now + Boosts.left(player, key) + minutes * 60)
	end
end

function PlayerState.addXp(player: Player, amount: number)
	local level, xp = Levels.of(player), read(player, "XP") + amount
	while level < Levels.MAX and xp >= Levels.need(level) do
		xp -= Levels.need(level)
		level += 1
		local coins = math.round(Upgrades.wage(player) * Config.pay.levelCoins)
		PlayerState.pay(player, coins)
		local reward = Levels.rewardAt(level)
		local boost = Boosts.get(reward and reward.gift)
		if boost then
			PlayerState.boost(player, boost, Boosts.GIFT_MINUTES)
		end
		Net.event("Effect"):FireClient(player, "level", { level = level, coins = coins, gift = boost and boost.key, slots = reward and reward.slots })
	end
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", xp)
end

-- Records a banked piece. Your best few pieces keep earning while you are out robbing.
-- Says whether it was the first of its kind, and whether it finished a set.
function PlayerState.banked(player: Player, kind: string, value: number): (boolean, boolean)
	local mine = best[player]
	if not mine then
		return false, false
	end
	local count = read(player, "Found_" .. kind)
	player:SetAttribute("Found_" .. kind, count + 1)
	table.insert(mine, value)
	table.sort(mine, function(a, b)
		return a > b
	end)
	mine[Config.income.pieces + 1] = nil
	local before = read(player, "Sets")
	setBonus(player)
	setIncome(player)
	return count == 0, read(player, "Sets") > before
end

function PlayerState.buy(player: Player, key: any): Upgrades.Upgrade?
	local upgrade = Upgrades.get(key)
	if not upgrade then
		return nil
	end
	local level = Upgrades.level(player, upgrade)
	local cost = Upgrades.cost(upgrade, level)
	local coins = read(player, "Coins")
	if not cost or coins < cost then
		return nil
	end
	player:SetAttribute("Coins", coins - cost)
	setLevel(player, upgrade, level + 1)
	return upgrade
end

-- Puts a treasure's power on, or takes it off. With every slot full, the oldest one makes room.
function PlayerState.wear(player: Player, kind: any)
	if type(kind) ~= "string" or not LootDefs.all[kind] or kind == "Change" or Powers.found(player, kind) < 1 then
		return
	end
	local worn = Powers.worn(player)
	local at = table.find(worn, kind)
	if at then
		table.remove(worn, at)
	else
		table.insert(worn, kind)
		while #worn > Levels.slots(Levels.of(player)) do
			table.remove(worn, 1)
		end
	end
	player:SetAttribute("Worn", table.concat(worn, ","))
end

PlayerState.position = GiantBrain.position

-- True if this player's save is in and enough time has passed since they last did `what`. Every remote goes through here.
function PlayerState.allow(player: Player, what: string, gap: number): boolean
	local calls = lastCall[player]
	if not calls or not player:GetAttribute("Loaded") then
		return false
	end
	local now = os.clock()
	if now - (calls[what] or 0) < gap then
		return false
	end
	calls[what] = now
	return true
end

return PlayerState
