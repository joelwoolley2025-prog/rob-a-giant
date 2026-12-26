--!strict
-- Starts the server. A lab probe runs instead of the game when a scripted test asks for one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StudioTestService = game:GetService("StudioTestService")

local args = if RunService:IsStudio() then StudioTestService:GetTestArgs() :: any else nil
if type(args) == "table" and args.probe then
	return
end

local Mossback = require(ReplicatedStorage.Shared.Giant.Mossback)
local Config = require(ReplicatedStorage.Shared.Config)
local Island = require(ReplicatedStorage.Shared.Island)
local Net = require(ReplicatedStorage.Shared.Net)
local Bodies = require(script.Parent.Bodies)
local BoostService = require(script.Parent.BoostService)
local DashService = require(script.Parent.DashService)
local DreamService = require(script.Parent.DreamService)
local HairService = require(script.Parent.HairService)
local HuntService = require(script.Parent.HuntService)
local JobService = require(script.Parent.JobService)
local LootService = require(script.Parent.LootService)
local PlayerState = require(script.Parent.PlayerState)
local RaceService = require(script.Parent.RaceService)
local RiderRelay = require(script.Parent.RiderRelay)
local SleepService = require(script.Parent.SleepService)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

Bodies.start()
SleepService.start(Mossback)
RiderRelay.start()
PlayerState.start()
RaceService.start()
DreamService.start() -- before the loot, which asks what tonight's dream is
LootService.start(Island.BANK, Island.BANK_RADIUS)
JobService.start()
HuntService.start()
DashService.start()
HairService.start()
BoostService.start()

Net.event("Knocked").OnServerEvent:Connect(function(player: Player)
	if PlayerState.allow(player, "knocked", 1) then
		LootService.knocked(player)
		SleepService.addNoise(Config.noise.crash * Upgrades.loudness(player))
	end
end)

Net.event("Buy").OnServerEvent:Connect(function(player: Player, key: any)
	if not PlayerState.allow(player, "buy", 0.2) then
		return
	end
	local bought = PlayerState.buy(player, key)
	if bought then
		Net.event("Effect"):FireClient(player, "bought", { key = bought.key })
	end
end)

workspace:SetAttribute("GameReady", true)
