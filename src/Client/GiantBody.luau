--!strict
-- This client's own copy of the giant. Built from data and moved locally every step.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)

type GiantDef = GiantTypes.GiantDef
type Bones = GiantTypes.Bones

local GiantBody = {}
GiantBody.__index = GiantBody

export type GiantBody = typeof(setmetatable({} :: {
	def: GiantDef,
	folder: Folder,
	parts: { BasePart },
	partBones: { string },
	offsets: { CFrame },
	boneOf: { [Instance]: string },
	bones: Bones,
	targets: { CFrame },
}, GiantBody))

function GiantBody.new(def: GiantDef): GiantBody
	local folder = Instance.new("Folder")
	folder.Name = "Giant"
	local parts, partBones, offsets, boneOf = {}, {}, {}, {}
	for _, spec in def.parts do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Shape = spec.shape or Enum.PartType.Block
		part.Size = spec.size
		part.Color = spec.color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = spec.solid ~= false
		part.CanTouch = false
		part:SetAttribute("Zone", spec.zone)
		part.Parent = folder
		table.insert(parts, part)
		table.insert(partBones, spec.bone)
		table.insert(offsets, spec.offset)
		boneOf[part] = spec.bone
	end
	folder.Parent = workspace
	return setmetatable({
		def = def, folder = folder, parts = parts, partBones = partBones,
		offsets = offsets, boneOf = boneOf, bones = {}, targets = table.create(#parts),
	}, GiantBody)
end

function GiantBody.apply(self: GiantBody, bones: Bones)
	self.bones = bones
	local targets = self.targets
	for index, bone in self.partBones do
		targets[index] = bones[bone] * self.offsets[index]
	end
	workspace:BulkMoveTo(self.parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
end

return GiantBody
