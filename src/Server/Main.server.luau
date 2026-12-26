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
local Net = require(ReplicatedStorage.Shared.Net)
local Bodies = require(script.Parent.Bodies)
local Camp = require(script.Parent.Camp)
local HairService = require(script.Parent.HairService)
local LootService = require(script.Parent.LootService)
local PlayerState = require(script.Parent.PlayerState)
local RiderRelay = require(script.Parent.RiderRelay)
local SleepService = require(script.Parent.SleepService)

Bodies.start()
SleepService.start(Mossback)
RiderRelay.start()
PlayerState.start()
Camp.start()
LootService.start(Camp.BANK, Camp.RADIUS)
HairService.start()

Net.event("Knocked").OnServerEvent:Connect(function(player: Player)
	if PlayerState.allow(player, "knocked", 1) then
		LootService.release(player)
		SleepService.addNoise(Config.noise.crash)
	end
end)

workspace:SetAttribute("GameReady", true)
