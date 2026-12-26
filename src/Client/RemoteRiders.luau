--!strict
-- Shows other players where they really are on the giant.
-- Normal replication sends world positions that are already old, so on a moving limb they lag behind it.
-- Riders send their place *on the bone* instead, and every client applies it to its own giant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantBody = require(script.Parent.GiantBody)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local Net = require(ReplicatedStorage.Shared.Net)

local SEND_RATE = 1 / 20
local DELAY = 0.1 -- shown this far behind, so late packets still have something to blend towards
local STALE = 4 -- a hitching player keeps their last spot on the bone, which beats an old world position
local GOODBYES = 6 -- leaving the giant is repeated, because an unreliable packet can be lost

type Sample = { at: number, bone: number, position: Vector3, look: Vector3 }

local localPlayer = Players.LocalPlayer

local RemoteRiders = {}
RemoteRiders.__index = RemoteRiders

export type RemoteRiders = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	samples: { [Player]: { Sample } },
	sinceSend: number,
	goodbyes: number,
	remote: UnreliableRemoteEvent,
}, RemoteRiders))

function RemoteRiders.new(body: GiantBody.GiantBody): RemoteRiders
	local self = setmetatable({
		body = body, samples = {}, sinceSend = 0, goodbyes = 0, remote = Net.unreliable("RiderState"),
	}, RemoteRiders)
	self.remote.OnClientEvent:Connect(function(who: Player, bone: number, position: Vector3, look: Vector3)
		if who == nil or who == localPlayer then
			return
		end
		local list = self.samples[who]
		if not list then
			list = {}
			self.samples[who] = list
		end
		table.insert(list, { at = os.clock(), bone = bone, position = position, look = look })
		if #list > 8 then
			table.remove(list, 1)
		end
	end)
	Players.PlayerRemoving:Connect(function(who)
		self.samples[who] = nil
	end)
	return self
end

function RemoteRiders.send(self: RemoteRiders, dt: number, boneName: string?)
	self.sinceSend += dt
	if self.sinceSend < SEND_RATE then
		return
	end
	self.sinceSend = 0
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local bone = if boneName and root then GiantPose.BONE_INDEX[boneName] else 0
	if bone == 0 or not root or not boneName then
		if self.goodbyes > 0 then
			self.goodbyes -= 1
			self.remote:FireServer(0, Vector3.zero, Vector3.zAxis)
		end
		return
	end
	local rel = self.body.bones[boneName]:ToObjectSpace(root.CFrame)
	self.remote:FireServer(bone, rel.Position, rel.LookVector)
	self.goodbyes = GOODBYES
end

function RemoteRiders.render(self: RemoteRiders)
	local now = os.clock()
	local showAt = now - DELAY
	for who, list in self.samples do
		local newest = list[#list]
		if not newest or newest.bone == 0 or now - newest.at > STALE then
			continue
		end
		local character = who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			continue
		end
		local a, b = newest, newest
		for index = #list, 2, -1 do
			if list[index - 1].at <= showAt then
				a, b = list[index - 1], list[index]
				break
			end
		end
		local frameA = self.body.bones[GiantPose.BONES[a.bone] or ""]
		local frameB = self.body.bones[GiantPose.BONES[b.bone] or ""]
		if not (frameA and frameB) then
			continue
		end
		local alpha = if b.at > a.at then math.clamp((showAt - a.at) / (b.at - a.at), 0, 1) else 1
		local position = (frameA * a.position):Lerp(frameB * b.position, alpha)
		local look = frameA:VectorToWorldSpace(a.look):Lerp(frameB:VectorToWorldSpace(b.look), alpha) * Vector3.new(1, 0, 1)
		root.CFrame = if look.Magnitude > 0.05 then CFrame.lookAlong(position, look.Unit) else root.CFrame.Rotation + position
	end
end

return RemoteRiders
