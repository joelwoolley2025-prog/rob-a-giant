--!strict
-- What the server knows about each player. Kept in memory for now; saving arrives in M4.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local RiderRelay = require(script.Parent.RiderRelay)
local SleepService = require(script.Parent.SleepService)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local PlayerState = {}

type Hoard = { best: { number }, owed: number }

local lastCall: { [Player]: { [string]: number } } = {}
local hoards: { [Player]: Hoard } = {}

function PlayerState.start()
	local function added(player: Player)
		lastCall[player] = {}
		hoards[player] = { best = {}, owed = 0 }
		player:SetAttribute("Coins", 0)
		player:SetAttribute("Income", 0)
		for _, upgrade in Upgrades.list do
			player:SetAttribute(upgrade.key .. "Level", 1)
			player:SetAttribute(upgrade.key, upgrade.start)
		end
	end
	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
		hoards[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		added(player)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for player, hoard in hoards do
				hoard.owed += player:GetAttribute("Income") :: number? or 0
				local whole = math.floor(hoard.owed)
				if whole >= 1 then
					hoard.owed -= whole
					PlayerState.pay(player, whole)
				end
			end
		end
	end)
end

function PlayerState.pay(player: Player, amount: number)
	player:SetAttribute("Coins", (player:GetAttribute("Coins") :: number? or 0) + amount)
end

-- Records a banked piece. Your best few pieces keep earning while you are out robbing.
function PlayerState.banked(player: Player, kind: string, value: number): boolean
	local hoard = hoards[player]
	if not hoard then
		return false
	end
	local count = player:GetAttribute("Found_" .. kind) :: number? or 0
	player:SetAttribute("Found_" .. kind, count + 1)
	table.insert(hoard.best, value)
	table.sort(hoard.best, function(a, b)
		return a > b
	end)
	hoard.best[Config.income.pieces + 1] = nil
	local total = 0
	for _, each in hoard.best do
		total += each
	end
	player:SetAttribute("Income", math.round(total * Config.income.share * 10) / 10)
	return count == 0
end

function PlayerState.strength(player: Player): number
	return Upgrades.value(player, "Strength")
end

-- How much of the usual noise this player makes.
function PlayerState.loudness(player: Player): number
	return 1 - Upgrades.value(player, "Quiet") / 100
end

function PlayerState.buy(player: Player, key: any): Upgrades.Upgrade?
	local upgrade = Upgrades.get(key)
	if not upgrade then
		return nil
	end
	local level = Upgrades.level(player, upgrade)
	local cost = Upgrades.cost(upgrade, level)
	local coins = player:GetAttribute("Coins") :: number? or 0
	if not cost or coins < cost then
		return nil
	end
	player:SetAttribute("Coins", coins - cost)
	player:SetAttribute(upgrade.key .. "Level", level + 1)
	player:SetAttribute(upgrade.key, Upgrades.effect(upgrade, level + 1))
	return upgrade
end

-- Where the player is, using their place on the giant when they are on it.
function PlayerState.position(player: Player): Vector3?
	local place = RiderRelay.placeOf(player)
	if place then
		return SleepService.bones()[place.bone] * place.position
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- True if enough time has passed since this player last did `what`. Every remote goes through here.
function PlayerState.allow(player: Player, what: string, gap: number): boolean
	local calls = lastCall[player]
	if not calls then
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
