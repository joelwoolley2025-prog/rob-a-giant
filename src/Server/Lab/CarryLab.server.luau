--!strict
-- Lab only. Compares two ways for several players to carry one object, including the lead leaving mid-haul.
-- mode "L": the lead carrier's own client moves it. mode "S": the server moves it from the lead's input.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StudioTestService = game:GetService("StudioTestService")

local args = if game:GetService("RunService"):IsStudio() then StudioTestService:GetTestArgs() :: any else nil
if type(args) ~= "table" or args.probe ~= "carry" then
	return
end

local Net = require(ReplicatedStorage.Shared.Net)

local SPEED = 10
local LEAVE_AT, END_AT = 12.2, 18

workspace:SetAttribute("LabProbe", "carry")
workspace:SetAttribute("LabMode", args.mode)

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

local reports: { [string]: any } = {}
Net.event("LabReport").OnServerEvent:Connect(function(player, report)
	reports[player.Name] = report
end)

local order: { string } = {}
for _, player in everyone do
	table.insert(order, tostring(player.UserId))
end
workspace:SetAttribute("LabCarriers", table.concat(order, ","))

local startAt = workspace:GetServerTimeNow() + 8
if args.mode == "S" then
	-- A server-owned body pulled along a server-side path, so the engine smooths it for every client.
	local body = Instance.new("Part")
	body.Name = "LabFrame"
	body.Size = Vector3.one * 2
	body.Transparency = 1
	body.CanCollide = false
	body.CFrame = CFrame.new(300, 3, 0)
	local at = Instance.new("Attachment")
	at.Parent = body
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = at
	align.RigidityEnabled = true
	align.Position = body.Position
	align.Parent = body
	local spin = Instance.new("AlignOrientation")
	spin.Mode = Enum.OrientationAlignmentMode.OneAttachment
	spin.Attachment0 = at
	spin.RigidityEnabled = true
	spin.Parent = body
	body.Parent = workspace
	body:SetNetworkOwner(nil)

	local steer = Vector3.zero
	Net.unreliable("LabSteer").OnServerEvent:Connect(function(player, direction)
		local lead = string.split(workspace:GetAttribute("LabCarriers") :: string, ",")[1]
		if tostring(player.UserId) == lead and Net.isFiniteVector(direction) and direction.Magnitude <= 1.01 then
			steer = direction
		end
	end)
	local position = body.Position
	RunService.PreSimulation:Connect(function(dt)
		position += steer * SPEED * dt
		align.Position = position
		if steer.Magnitude > 0.1 then
			spin.CFrame = CFrame.lookAlong(Vector3.zero, steer)
		end
	end)
end
Net.event("LabPlace"):FireAllClients(order, startAt, LEAVE_AT, END_AT)

local leaver = everyone[1]
local leftAt = 0
while workspace:GetServerTimeNow() < startAt + LEAVE_AT + 0.3 do
	task.wait()
end
leaver:Kick("Lab: the lead carrier leaves")
leaver.AncestryChanged:Wait()
table.remove(order, 1)
workspace:SetAttribute("LabCarriers", table.concat(order, ","))
leftAt = workspace:GetServerTimeNow()

while workspace:GetServerTimeNow() < startAt + END_AT + 5 do
	task.wait(0.2)
	local count = 0
	for _ in reports do
		count += 1
	end
	if count == #everyone then
		break
	end
end

local function at(track: any, t: number): Vector3?
	for index = 2, #track.t do
		if track.t[index] >= t and track.t[index - 1] <= t then
			local span = track.t[index] - track.t[index - 1]
			return track.p[index - 1]:Lerp(track.p[index], if span > 0 then (t - track.t[index - 1]) / span else 0)
		end
	end
	return nil
end

local out: { string } = {}
local leadTrack = reports[leaver.Name]
for _, player in everyone do
	local report = reports[player.Name]
	if not report then
		table.insert(out, player.Name .. ": NO REPORT")
		continue
	end
	local late = {}
	if leadTrack and player ~= leaver then
		for index, t in report.t do
			local real = if t < startAt + LEAVE_AT then at(leadTrack, t) else nil
			if real then
				table.insert(late, (report.p[index] - real).Magnitude)
			end
		end
		table.sort(late)
	end
	local stalled, jump, resumed = 0, 0, nil :: number?
	for index = 2, #report.t do
		local t = report.t[index]
		if t > startAt + LEAVE_AT then
			local moved = (report.p[index] - report.p[index - 1]).Magnitude
			jump = math.max(jump, moved)
			if t > leftAt + 0.05 and not resumed and moved / math.max(t - report.t[index - 1], 1e-3) > SPEED * 0.5 then
				resumed = t - leftAt
			end
		end
	end
	stalled = resumed or -1
	table.insert(out, string.format("%s: input to movement %.0f ms (%d starts) | carriers off their slot median %.2f p95 %.2f | loot behind lead's screen median %.2f | after lead left: moving again in %.2f s, biggest jump %.2f | fps %.0f",
		player.Name, report.response * 1000, report.starts, report.gapMedian, report.gapP95, late[math.max(1, math.ceil(#late / 2))] or 0, stalled, jump, report.fps))
end
StudioTestService:EndTest(HttpService:JSONEncode({ mode = args.mode, players = #everyone, results = out }))
