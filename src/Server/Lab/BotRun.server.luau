--!strict
-- Lab only. Referees a bot match:
-- { bot = "solo" | "toddler" | "dash" | "watch" | "dummy" | "golfer", players = n, seconds = s, level = n?, power = n?, stage = n?, act = kind?, koAt = s?, upAt = s?, nightEnds = s?, gift = n?, found = true?, tiers = "1,2"?, dream = key? }
-- `power` is a Bonker level. `act` makes him do those things in turn ("Slam,Leap"). `upAt` gets him up early. "watch" stands still, for filming; "dummy" stands still and gets hit; "golfer" hits boulders back. `gift` starts them with that many treasures on their head. `koAt` knocks him over then.

local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")

local args = if RunService:IsStudio() then StudioTestService:GetTestArgs() :: any else nil
if type(args) ~= "table" or not args.bot then
	return
end
workspace:SetAttribute("LabBot", args.bot)
workspace:SetAttribute("LabTiers", args.tiers)

local Net = require(ReplicatedStorage.Shared.Net)
local GiantBrain = require(ServerScriptService.Server.GiantBrain)
local LootService = require(ServerScriptService.Server.LootService)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local errors: { string } = {}
LogService.MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageError and #errors < 5 and not string.find(message, "HttpRequestsCache") then
		table.insert(errors, message)
	end
end)

local phases: { string } = {}
local began = os.clock()
while #Players:GetPlayers() < args.players and os.clock() - began < 25 do
	task.wait(0.1)
end
began = os.clock()
for _, player in Players:GetPlayers() do
	while not player:GetAttribute("Loaded") do
		task.wait()
	end
	if args.level then
		player:SetAttribute("Level", args.level)
	end
	if args.power then
		player:SetAttribute("PowerLevel", args.power)
		player:SetAttribute("Power", Upgrades.effect(Upgrades.list[1], args.power))
	end
	if args.found then
		-- A shelf of finds, to look at the windows with
		for index, kind in LootDefs.book do
			if index % 3 ~= 0 and index < 24 then
				player:SetAttribute("Found_" .. kind, index % 11 + 1)
			end
		end
		player:SetAttribute("Worn", "Signet,Marble")
		player:SetAttribute("Coins", 5000)
	end
	if args.tiers then
		player:SetAttribute("DashTier", 5)
	end
end
if args.dream then
	ReplicatedStorage:SetAttribute("Dream", args.dream)
end
GiantBrain.onPhase(function(phase, reason)
	table.insert(phases, string.format("%ds %s (%s)", os.clock() - began, phase, reason))
end)
if args.gift then
	for _, player in Players:GetPlayers() do
		LootService.gift(player, args.gift)
	end
end
if args.stage then
	GiantBrain.setStage(args.stage)
end
if args.nightEnds then
	-- The next knockout is the last of the night, and he gets up from it early.
	GiantBrain.lastRound()
	task.delay(args.nightEnds, GiantBrain.getUp)
end
if args.koAt then
	task.delay(args.koAt, GiantBrain.knockOver)
end
if args.upAt then
	task.delay(args.upAt, GiantBrain.getUp)
end
if args.act then
	local acts = string.split(args.act, ",")
	local turn = 1
	local last = ""
	task.spawn(function()
		while true do
			local act = string.split(string.split(ReplicatedStorage:GetAttribute("GiantCycle") :: string? or "", "|")[5] or "", ",")[1]
			if act ~= last and act == acts[turn] then
				turn = turn % #acts + 1
			end
			last = act
			GiantBrain.force(acts[turn])
			task.wait(0.1)
		end
	end)
end

while os.clock() - began < args.seconds do
	task.wait(0.25)
end

local reports = {}
Net.event("LabReport").OnServerEvent:Connect(function(_, report)
	table.insert(reports, report)
end)
local expected = #Players:GetPlayers()
Net.event("LabPlace"):FireAllClients()
local waited = os.clock()
while #reports < expected and os.clock() - waited < 5 do
	task.wait(0.1)
end
local result = HttpService:JSONEncode({
	plan = args.bot, phases = phases, serverErrors = errors, reports = reports,
})
print("LABRESULT " .. result) -- the output window keeps it, whatever happens to the return value
task.wait(0.3)
StudioTestService:EndTest(result)
