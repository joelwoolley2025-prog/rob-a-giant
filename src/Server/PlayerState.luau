--!strict
-- What the server knows about each player. Kept in memory for now; saving arrives in M4.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local RiderRelay = require(script.Parent.RiderRelay)
local SleepService = require(script.Parent.SleepService)

local PlayerState = {}

local lastCall: { [Player]: { [string]: number } } = {}

function PlayerState.start()
	local function added(player: Player)
		lastCall[player] = {}
		player:SetAttribute("Coins", 0)
		player:SetAttribute("Strength", Config.strength.start)
		player:SetAttribute("StrengthCost", Config.strength.firstCost)
	end
	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		added(player)
	end
end

function PlayerState.pay(player: Player, amount: number)
	player:SetAttribute("Coins", (player:GetAttribute("Coins") :: number? or 0) + amount)
end

function PlayerState.strength(player: Player): number
	return player:GetAttribute("Strength") :: number? or Config.strength.start
end

function PlayerState.buyStrength(player: Player): boolean
	local coins = player:GetAttribute("Coins") :: number? or 0
	local cost = player:GetAttribute("StrengthCost") :: number? or math.huge
	local strength = PlayerState.strength(player)
	if coins < cost or strength >= Config.strength.max then
		return false
	end
	player:SetAttribute("Coins", coins - cost)
	player:SetAttribute("Strength", strength + Config.strength.step)
	player:SetAttribute("StrengthCost", math.round(cost * Config.strength.costGrowth / 10) * 10)
	return true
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
