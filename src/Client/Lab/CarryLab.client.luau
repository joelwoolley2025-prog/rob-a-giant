--!strict
-- Lab only. Client half of the shared-carry test.

if not game:IsLoaded() then
	game.Loaded:Wait()
end
if workspace:GetAttribute("LabProbe") ~= "carry" then
	return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CarryMath = require(ReplicatedStorage.Shared.Loot.CarryMath)
local Net = require(ReplicatedStorage.Shared.Net)

local SPEED = 10
local SIZE = Vector3.new(10, 8, 10)
local mode = workspace:GetAttribute("LabMode") :: string
local me = Players.LocalPlayer

local function rootOf(id: string): BasePart?
	local who = Players:GetPlayerByUserId(tonumber(id) :: number)
	local character = who and who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

Net.event("LabPlace").OnClientEvent:Connect(function(_, startAt: number, leaveAt: number, endAt: number)
	local character = me.Character or me.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = SPEED
	local myId = tostring(me.UserId)

	local frame: CFrame? = CFrame.new(300, root.Position.Y, 0)
	local lastFrame = frame :: CFrame
	local function carriers(): { string }
		return string.split(workspace:GetAttribute("LabCarriers") :: string, ",")
	end
	local function readFrame(): CFrame
		local ids = carriers()
		if mode == "S" then
			local body = workspace:FindFirstChild("LabFrame") :: BasePart?
			return if body then body.CFrame else lastFrame
		end
		local lead = rootOf(ids[1])
		return if lead then CarryMath.frame(lead.CFrame, CarryMath.slots(#ids, SIZE)) else lastFrame
	end
	local function place(id: string, target: CFrame, slot: Vector3)
		local body = rootOf(id)
		if body then
			local to = target * slot
			body.CFrame = target.Rotation + Vector3.new(to.X, body.Position.Y, to.Z)
		end
	end

	local ids = carriers()
	place(myId, frame :: CFrame, CarryMath.slots(#ids, SIZE)[table.find(ids, myId) or 1])

	local pressedAt: number? = nil
	local pressedFrom = Vector3.zero
	local moving = false
	local responses: { number } = {}
	local driving = RunService.PreSimulation:Connect(function()
		local now = workspace:GetServerTimeNow() - startAt
		local list = carriers()
		local slot = table.find(list, myId)
		if not slot then
			return
		end
		local direction = Vector3.zero
		if now > 0 and now < endAt then
			-- One second moving, half a second stopped, so the start is measured many times over.
			local lap = now // 1.5
			if now % 1.5 < 1 then
				direction = if lap % 2 == 0 then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
			end
		end
		if slot == 1 then
			if direction.Magnitude > 0 and not moving then
				pressedAt, pressedFrom = os.clock(), lastFrame.Position
			end
			moving = direction.Magnitude > 0
			if mode == "S" then
				Net.unreliable("LabSteer"):FireServer(direction)
			else
				humanoid:Move(direction, false)
			end
		end
		if slot > 1 or mode == "S" then
			place(myId, readFrame(), CarryMath.slots(#list, SIZE)[slot])
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end)

	local t: { number }, p: { Vector3 }, gaps: { number } = {}, {}, {}
	local frames, first, reported = 0, os.clock(), false
	local logging: RBXScriptConnection
	logging = RunService.PreRender:Connect(function()
		local now = workspace:GetServerTimeNow()
		if now < startAt then
			first = os.clock()
			lastFrame = readFrame()
			return
		end
		local shown = readFrame()
		local list = carriers()
		local slots = CarryMath.slots(#list, SIZE)
		-- Every screen puts the other carriers at their places around the loot it is showing.
		for index, id in list do
			if id ~= myId and (index > 1 or mode == "S") then
				place(id, shown, slots[index])
			end
			local body = rootOf(id)
			if body and slots[index] then
				table.insert(gaps, ((body.Position - shown * slots[index]) * Vector3.new(1, 0, 1)).Magnitude)
			end
		end
		if pressedAt and (shown.Position - pressedFrom).Magnitude > 0.2 then
			table.insert(responses, os.clock() - pressedAt)
			pressedAt = nil
		end
		lastFrame = shown
		frames += 1
		table.insert(t, now)
		table.insert(p, shown.Position)

		local amLead = list[1] == myId and now < startAt + leaveAt + 0.2
		if not reported and ((amLead and now > startAt + leaveAt - 0.1) or now > startAt + endAt) then
			reported = true
			table.sort(gaps)
			table.sort(responses)
			Net.event("LabReport"):FireServer({
				t = t, p = p, response = responses[math.max(1, math.ceil(#responses / 2))] or -1, starts = #responses, fps = frames / (os.clock() - first),
				gapMedian = gaps[math.max(1, math.ceil(#gaps * 0.5))] or 0,
				gapP95 = gaps[math.max(1, math.ceil(#gaps * 0.95))] or 0,
			})
			if now > startAt + endAt then
				logging:Disconnect()
				driving:Disconnect()
			end
		end
	end)
end)
