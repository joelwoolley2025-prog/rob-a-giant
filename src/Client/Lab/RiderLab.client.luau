--!strict
-- Lab only. Client half of the rider test: stand still while the giant rises, then walk while it settles.

if not game:IsLoaded() then
	game.Loaded:Wait()
end
if workspace:GetAttribute("LabProbe") ~= "rider" then
	return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage.Client
local GiantBody = require(Client.GiantBody)
local RemoteRiders = require(Client.RemoteRiders)
local Rider = require(Client.Rider)
local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local Mossback = require(ReplicatedStorage.Shared.Giant.Mossback)
local Net = require(ReplicatedStorage.Shared.Net)

local mode = workspace:GetAttribute("LabMode") :: string
local me = Players.LocalPlayer

local boneFrame: (string) -> CFrame?
local riders: any = nil
local rider: any = nil

if mode == "A" then
	local model = workspace:WaitForChild("PhysicsGiant")
	boneFrame = function(name)
		local part = model:FindFirstChild("Bone_" .. name) :: BasePart?
		return part and part.CFrame
	end
else
	local body = GiantBody.new(Mossback)
	rider = Rider.new(body)
	riders = RemoteRiders.new(body)
	body:apply(GiantPose.evaluate(Mossback, GiantCycle.read(), workspace:GetServerTimeNow()))
	RunService.PreSimulation:Connect(function(dt)
		body:apply(GiantPose.evaluate(Mossback, GiantCycle.read(), workspace:GetServerTimeNow()))
		rider:step(dt)
		riders:send(dt, rider.bone)
	end)
	boneFrame = function(name)
		return body.bones[name]
	end
end

Net.event("LabPlace").OnClientEvent:Connect(function(perchOf: any, wakeAt: number, walkAt: number, endAt: number)
	local character = me.Character or me.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local perch = perchOf[tostring(me.UserId)]
	root.CFrame = CFrame.new((boneFrame(perch.bone) :: CFrame) * perch.at + Vector3.new(0, 4, 0))
	root.AssemblyLinearVelocity = Vector3.zero

	local tracks: { [string]: any } = {}
	for id in perchOf do
		tracks[id] = { t = {}, p = {}, info = {} }
	end
	local previous: { [string]: Vector3 } = {}
	local steps: { number } = {}
	local frames, firstFrame, nextLog = 0, os.clock(), 0
	local trace: { string } = {}
	local nextTrace = 0

	local walking = RunService.PreSimulation:Connect(function()
		local now = workspace:GetServerTimeNow()
		local frame = boneFrame(perch.bone)
		if now > walkAt and now < endAt and frame then
			local angle = (now - walkAt) * 2
			local target = frame * (perch.at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 5)
			local away = (target - root.Position) * Vector3.new(1, 0, 1)
			humanoid:Move(if away.Magnitude > 0.2 then away.Unit else Vector3.zero, false)
		end
	end)

	local logging: RBXScriptConnection
	logging = RunService.PreRender:Connect(function()
		if riders and mode == "B1" then
			riders:render()
		end
		local now = workspace:GetServerTimeNow()
		if now < wakeAt then
			firstFrame = os.clock()
			return
		end
		frames += 1
		if now >= nextTrace then
			nextTrace = now + 1
			local frame = boneFrame(perch.bone) :: CFrame
			local rel = frame:PointToObjectSpace(root.Position) - perch.at
			table.insert(trace, string.format("%.0fs %s %s (%.1f %.1f %.1f) tilt %.0f", now - wakeAt, if rider then tostring(rider.bone) else "-",
				humanoid:GetState().Name, rel.X, rel.Y, rel.Z, math.deg(math.acos(math.clamp(frame.UpVector.Y, -1, 1)))))
		end
		local due = now >= nextLog
		if due then
			nextLog = now + 0.1
		end
		for id, track in tracks do
			local who = Players:GetPlayerByUserId(tonumber(id) :: number)
			local body = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local frame = boneFrame(perchOf[id].bone)
			if not (body and frame) then
				continue
			end
			local rel = frame:PointToObjectSpace(body.Position)
			if who ~= me and now < walkAt then
				if previous[id] then
					table.insert(steps, (rel - previous[id]).Magnitude)
				end
				previous[id] = rel
			end
			if due then
				table.insert(track.t, now)
				table.insert(track.p, rel)
				local list = if riders and who ~= me then riders.samples[who] else nil
				local newest = list and list[#list]
				table.insert(track.info, if newest then string.format("bone %d age %.2f n %d", newest.bone, os.clock() - newest.at, #list) else "no samples")
			end
		end
		if now > endAt then
			logging:Disconnect()
			walking:Disconnect()
			table.sort(steps)
			Net.event("LabReport"):FireServer({
				tracks = tracks,
				jitter = steps[math.max(1, math.ceil(#steps * 0.95))] or 0,
				fps = frames / (os.clock() - firstFrame),
				trace = trace,
			})
		end
	end)
end)
