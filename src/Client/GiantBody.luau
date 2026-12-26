--!strict
-- This client's own copy of the giant. Built from data and moved locally every step.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

type GiantDef = GiantTypes.GiantDef
type DressDef = GiantTypes.DressDef
type Bones = GiantTypes.Bones

local GiantBody = {}
GiantBody.__index = GiantBody

export type GiantBody = typeof(setmetatable({} :: {
	def: GiantDef,
	folder: Folder, -- only what can be climbed, so rays never hit the decoration
	parts: { BasePart },
	partBones: { string },
	offsets: { CFrame },
	boneOf: { [Instance]: string },
	tagged: { [string]: number }, -- decoration that moves on its own, by index
	bones: Bones,
	targets: { CFrame },
}, GiantBody))

local make: { [string]: any } = {
	box = Shapes.box, sharp = Shapes.sharp, blob = Shapes.blob, rod = Shapes.rod, wedge = Shapes.wedge,
}

function GiantBody.new(def: GiantDef, look: { DressDef }?): GiantBody
	local folder = Instance.new("Folder")
	folder.Name = "Giant"
	local parts, partBones, offsets, boneOf, tagged = {}, {}, {}, {}, {}
	for _, spec in def.parts do
		local part = Shapes.box(spec.size, CFrame.identity, spec.color, spec.material)
		part.Name = spec.name
		part.CanCollide = spec.solid ~= false
		part.CanTouch = false
		part.Transparency = if spec.hidden then 1 else 0
		part.CastShadow = not spec.hidden
		part:SetAttribute("Zone", spec.zone)
		part.Parent = folder
		table.insert(parts, part)
		table.insert(partBones, spec.bone)
		table.insert(offsets, spec.offset)
		boneOf[part] = spec.bone
	end
	local dressing = Instance.new("Folder")
	dressing.Name = "GiantLook"
	for _, spec in look or {} do
		local part = if spec.kind == "prop"
			then Shapes.prop(spec.prop :: string, spec.size, CFrame.identity)
			else make[spec.kind](spec.size, CFrame.identity, spec.color, spec.material)
		part.Name = spec.tag or spec.prop or spec.kind
		part.Transparency = spec.clear or 0
		Shapes.decor(part, spec.shadow).Parent = dressing
		table.insert(parts, part)
		table.insert(partBones, spec.bone)
		table.insert(offsets, spec.offset)
		if spec.tag then
			tagged[spec.tag] = #parts
		end
	end
	folder.Parent = workspace
	dressing.Parent = workspace
	return setmetatable({
		def = def, folder = folder, parts = parts, partBones = partBones,
		offsets = offsets, boneOf = boneOf, tagged = tagged, bones = {}, targets = table.create(#parts),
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
