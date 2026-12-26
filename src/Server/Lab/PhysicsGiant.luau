--!strict
-- Lab only. Approach A: the giant as unanchored, server-owned assemblies pulled along by constraints.

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)

local PhysicsGiant = {}

function PhysicsGiant.start(def: GiantTypes.GiantDef)
	PhysicsService:RegisterCollisionGroup("LabGiant")
	PhysicsService:CollisionGroupSetCollidable("LabGiant", "LabGiant", false)

	local bones = GiantPose.evaluate(def, GiantCycle.read(), workspace:GetServerTimeNow())
	local model = Instance.new("Model")
	model.Name = "PhysicsGiant"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local roots: { [string]: { position: AlignPosition, orientation: AlignOrientation, root: Part } } = {}

	for _, name in GiantPose.BONES do
		local root = Instance.new("Part")
		root.Name = "Bone_" .. name
		root.Size = Vector3.one
		root.Transparency = 1
		root.CanCollide = false
		root.CanQuery = false
		root.CFrame = bones[name]
		root.CollisionGroup = "LabGiant"
		root.Parent = model
		local attachment = Instance.new("Attachment")
		attachment.Parent = root
		local position = Instance.new("AlignPosition")
		position.Mode = Enum.PositionAlignmentMode.OneAttachment
		position.Attachment0 = attachment
		position.RigidityEnabled = true
		position.Position = bones[name].Position
		position.Parent = root
		local orientation = Instance.new("AlignOrientation")
		orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
		orientation.Attachment0 = attachment
		orientation.RigidityEnabled = true
		orientation.CFrame = bones[name].Rotation
		orientation.Parent = root
		roots[name] = { position = position, orientation = orientation, root = root }
	end

	for _, spec in def.parts do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Size = spec.size
		part.Color = spec.color
		part.Material = Enum.Material.SmoothPlastic
		part.CFrame = bones[spec.bone] * spec.offset
		part.CollisionGroup = "LabGiant"
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = roots[spec.bone].root
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	model.Parent = workspace
	for _, entry in roots do
		entry.root:SetNetworkOwner(nil)
	end

	RunService.PreSimulation:Connect(function()
		local pose = GiantPose.evaluate(def, GiantCycle.read(), workspace:GetServerTimeNow())
		for name, entry in roots do
			entry.position.Position = pose[name].Position
			entry.orientation.CFrame = pose[name].Rotation
		end
	end)
end

return PhysicsGiant
