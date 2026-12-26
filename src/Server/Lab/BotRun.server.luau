--!strict
-- Lab only. Referees a bot match:
-- "limp" stands in his palm and never fights back, then stands on his shoulder: it checks the flick and the shake.
-- { bot = "solo" | "crew" | "dash" | "limp", players = n, seconds = s, wakeAt = s?, leaveAt = s?, level = n?, strength = n?, tiers = "1,2"?, dream = key? }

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
local SleepService = require(ServerScriptService.Server.SleepService)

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
		player:SetAttribute("Strength", args.strength or 1)
	end
	if args.tiers then
		player:SetAttribute("DashTier", 5)
	end
end
if args.dream then
	ReplicatedStorage:SetAttribute("Dream", args.dream)
end
SleepService.onPhase(function(phase, reason)
	table.insert(phases, string.format("%ds %s (%s)", os.clock() - began, phase, reason))
end)
if args.wakeAt then
	task.delay(args.wakeAt, SleepService.wake, "test")
end
if args.leaveAt then
	task.delay(args.leaveAt, function()
		-- Whoever is leading a shared haul drops out.
		for _, node in ReplicatedStorage.Loot:GetChildren() do
			local ids = string.split(node:GetAttribute("Carriers") :: string, ",")
			if #ids > 1 and string.sub(ids[2], 1, 1) ~= "g" then
				local lead = Players:GetPlayerByUserId(tonumber(ids[1]) :: number)
				if lead then
					table.insert(phases, string.format("%ds %s left while leading %s", os.clock() - began, lead.Name, node.Name))
					lead:Kick("Lab")
					return
				end
			end
		end
		table.insert(phases, "nobody was sharing a haul when a leaver was wanted")
	end)
end

local loudest = 0
while os.clock() - began < args.seconds do
	task.wait(0.25)
	loudest = math.max(loudest, if SleepService.phase() == "Awake" then 0 else ReplicatedStorage:GetAttribute("Noise") :: number)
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
StudioTestService:EndTest(HttpService:JSONEncode({
	plan = args.bot, phases = phases, loudest = loudest, serverErrors = errors, reports = reports,
}))
