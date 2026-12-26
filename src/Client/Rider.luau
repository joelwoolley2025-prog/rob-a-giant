--!strict
-- Keeps this player glued to whichever bone they stand on, by applying the bone's own motion to them.

local Players = game:GetService("Players")
local GiantBody = require(script.Parent.GiantBody)

local GROUND_REACH = 1.4 -- past the feet, when standing
local AIR_REACH = 36 -- how far above a bone a jump still belongs to it
local MAX_THROW = 90

local player = Players.LocalPlayer

local Rider = {}
Rider.__index = Rider

export type Rider = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	params: RaycastParams,
	bone: string?,
	part: BasePart?, -- the very piece underfoot
	last: CFrame,
	carry: Vector3,
	prepared: Humanoid?,
}, Rider))

function Rider.new(body: GiantBody.GiantBody): Rider
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	return setmetatable({
		body = body, params = params, bone = nil, part = nil, last = CFrame.identity, carry = Vector3.zero, prepared = nil,
	}, Rider)
end

function Rider.attach(self: Rider, bone: string?)
	self.bone = bone
	if not bone then
		self.part = nil
	end
	if bone then
		self.last = self.body.bones[bone]
	end
end

-- Moves a root by the bone's motion since the last step, keeping it upright.
function Rider.follow(self: Rider, root: BasePart, dt: number)
	local bone = self.bone
	if not bone then
		return
	end
	local now = self.body.bones[bone]
	local delta = now * self.last:Inverse()
	self.last = now
	local cf = root.CFrame
	local position = delta * cf.Position
	local look = delta:VectorToWorldSpace(cf.LookVector) * Vector3.new(1, 0, 1)
	self.carry = (position - cf.Position) / math.max(dt, 1e-3)
	root.CFrame = if look.Magnitude > 0.05 then CFrame.lookAlong(position, look.Unit) else cf.Rotation + position
end

function Rider.step(self: Rider, dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and root and humanoid) or humanoid.Health <= 0 then
		self.bone = nil
		return
	end

	if self.prepared ~= humanoid then
		-- Roblox's own trip states knock riders flat when the ground tilts. The game has its own ragdoll.
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		self.prepared = humanoid
	end

	self:follow(root, dt)

	self.params.FilterDescendantsInstances = { character }
	local feet = humanoid.HipHeight + root.Size.Y / 2
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local reach = feet + (if grounded then GROUND_REACH else AIR_REACH)
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), self.params)
	local under = hit and self.body.boneOf[hit.Instance]
	self.part = if hit and under then hit.Instance :: BasePart else nil

	if under then
		if under ~= self.bone then
			self:attach(under)
		end
	elseif self.bone and (hit or not grounded) then
		-- Left the giant: keep the speed it gave us, so being thrown feels like being thrown.
		if not grounded then
			local throw = self.carry
			if throw.Magnitude > MAX_THROW then
				throw = throw.Unit * MAX_THROW
			end
			root.AssemblyLinearVelocity += throw
		end
		self:attach(nil)
	end
end

return Rider
