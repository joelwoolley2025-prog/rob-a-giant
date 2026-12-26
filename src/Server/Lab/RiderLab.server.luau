--!strict
-- Lab only. Runs when a scripted test asks for the "rider" probe; does nothing in a normal game.
-- mode "A": physics-driven giant. "B0": local giant with rider compensation. "B1": B0 plus bone-space remote riders.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")

local args = if game:GetService("RunService"):IsStudio() then StudioTestService:GetTestArgs() :: any else nil
if type(args) ~= "table" or args.probe ~= "rider" then
	return
end

local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local Mossback = require(ReplicatedStorage.Shared.Giant.Mossback)
local Net = require(ReplicatedStorage.Shared.Net)
local PhysicsGiant = require(ServerScriptService.Server.Lab.PhysicsGiant)
local RiderRelay = require(ServerScriptService.Server.RiderRelay)

local WAKE = 50
local IDLE_END = 14
local PERCHES = {
	{ bone = "HandL", at = Vector3.new(0, 2.5, -18) },
	{ bone = "Head", at = Vector3.new(0, 65, 8) },
	{ bone = "Chest", at = Vector3.new(58, 57, 0) },
	{ bone = "HandL", at = Vector3.new(10, 2.5, -10) },
}

workspace:SetAttribute("LabProbe", "rider")
workspace:SetAttribute("LabMode", args.mode)
Players.RespawnTime = 1000
GiantCycle.write({ phase = "Asleep", start = 0, duration = 1e9, rest = "Slump", next = "Slump", stir = 0 })
RiderRelay.start()
if args.mode == "A" then
	PhysicsGiant.start(Mossback)
end

local want = args.players :: number
local began = os.clock()
while #Players:GetPlayers() < want and os.clock() - began < 25 do
	task.wait(0.1)
end
local everyone = Players:GetPlayers()
for _, player in everyone do
	while not player.Character and os.clock() - began < 30 do
		task.wait(0.1)
	end
end
task.wait(1.5)

local reports: { [Player]: any } = {}
Net.event("LabReport").OnServerEvent:Connect(function(player, report)
	reports[player] = report
end)

local perchOf: { [string]: any } = {}
for index, player in everyone do
	perchOf[tostring(player.UserId)] = PERCHES[(index - 1) % #PERCHES + 1]
end
local wakeAt = workspace:GetServerTimeNow() + 3.5
Net.event("LabPlace"):FireAllClients(perchOf, wakeAt, wakeAt + IDLE_END, wakeAt + WAKE)
task.wait(1.5)
GiantCycle.write({ phase = "Awake", start = wakeAt, duration = WAKE, rest = "Slump", next = "Curl", stir = 0 })

while workspace:GetServerTimeNow() < wakeAt + WAKE + 6 do
	task.wait(0.2)
	local count = 0
	for _ in reports do
		count += 1
	end
	if count == #everyone then
		break
	end
end

-- Each viewer's picture of a player is compared with where that player really was at the same moment.
type Track = { t: { number }, p: { Vector3 } }
local function truthAt(track: Track, t: number): Vector3?
	for index = 2, #track.t do
		if track.t[index] >= t and track.t[index - 1] <= t then
			local span = track.t[index] - track.t[index - 1]
			return track.p[index - 1]:Lerp(track.p[index], if span > 0 then (t - track.t[index - 1]) / span else 0)
		end
	end
	return nil
end

local function stats(values: { number }): string
	if #values == 0 then
		return "none"
	end
	table.sort(values)
	return string.format("median %.2f p95 %.2f max %.2f", values[math.ceil(#values * 0.5)], values[math.ceil(#values * 0.95)], values[#values])
end

local out: { any } = {}
for _, viewer in everyone do
	local report = reports[viewer]
	if not report then
		table.insert(out, viewer.Name .. ": NO REPORT")
		continue
	end
	local own = report.tracks[tostring(viewer.UserId)] :: Track
	local perch = perchOf[tostring(viewer.UserId)]
	local start = truthAt(own, wakeAt + 0.1) or own.p[1]
	local drift, fell = 0, false
	for index, t in own.t do
		if t >= wakeAt and t <= wakeAt + IDLE_END then
			drift = math.max(drift, (own.p[index] - start).Magnitude)
		end
		if (own.p[index] - perch.at).Magnitude > 25 then
			fell = true
		end
	end
	local idle, walk, odd = {}, {}, {} :: { string }
	for id, track in report.tracks do
		local subject = Players:GetPlayerByUserId(tonumber(id) :: number)
		if not subject or subject == viewer or not reports[subject] then
			continue
		end
		local truth = reports[subject].tracks[id]
		for index, t in track.t do
			local real = truthAt(truth, t)
			if real then
				local err = (track.p[index] - real).Magnitude
				table.insert(if t <= wakeAt + IDLE_END then idle else walk, err)
				if err > 4 and #odd < 6 then
					table.insert(odd, string.format("%.1fs %s off %.0f: %s", t - wakeAt, subject.Name, err, track.info[index]))
				end
			end
		end
	end
	table.insert(out, string.format("%s on %s: own drift %.2f, fell %s | others idle: %s | others walking: %s | others' jitter per frame p95 %.3f | fps %.0f ping %.0fms",
		viewer.Name, perch.bone, drift, tostring(fell), stats(idle), stats(walk), report.jitter, report.fps, viewer:GetNetworkPing() * 1000))
	if #odd > 0 then
		table.insert(out, "   odd: " .. table.concat(odd, " | "))
	end
	if drift > 1 or fell or args.trace then
		table.insert(out, "   trace: " .. table.concat(report.trace, " | "))
	end
end
StudioTestService:EndTest(HttpService:JSONEncode({ mode = args.mode, players = #everyone, serverFps = math.floor(workspace:GetRealPhysicsFPS()), results = out }))
