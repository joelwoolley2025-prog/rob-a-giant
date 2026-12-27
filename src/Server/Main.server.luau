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
local Island = require(ReplicatedStorage.Shared.Island)
local Net = require(ReplicatedStorage.Shared.Net)
local Bodies = require(script.Parent.Bodies)
local BonkService = require(script.Parent.BonkService)
local BoostService = require(script.Parent.BoostService)
local DashService = require(script.Parent.DashService)
local DreamService = require(script.Parent.DreamService)
local GiantBrain = require(script.Parent.GiantBrain)
local JobService = require(script.Parent.JobService)
local LootService = require(script.Parent.LootService)
local PlayerState = require(script.Parent.PlayerState)
local RaceService = require(script.Parent.RaceService)
local RiderRelay = require(script.Parent.RiderRelay)

Bodies.start()
GiantBrain.start(Mossback)
RiderRelay.start()
PlayerState.start()
RaceService.start()
DreamService.start()
LootService.start(Island.BANK, Island.BANK_RADIUS)
JobService.start()
BonkService.start()
DashService.start()
BoostService.start()

Net.event("Wear").OnServerEvent:Connect(function(player: Player, kind: any)
	if PlayerState.allow(player, "wear", 0.1) then
		PlayerState.wear(player, kind)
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
