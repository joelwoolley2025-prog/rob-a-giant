--!strict
-- The patchwork glider: striped cloth wings on a wooden bar, with ribbons of air off each tip.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(ReplicatedStorage.Shared.Look)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local Glider = {}
Glider.__index = Glider

export type Glider = typeof(setmetatable({} :: { parts: { BasePart }, offsets: { CFrame }, frames: { CFrame }, trails: { Trail }, open: number, shown: boolean }, Glider))

local rgb = Color3.fromRGB
local STRIPES = { Look.CORAL, rgb(255, 246, 226), rgb(84, 190, 255), rgb(255, 246, 226) }

function Glider.new(parent: Instance): Glider
	local parts, offsets, trails = {}, {}, {}
	local folder = Instance.new("Folder")
	folder.Name = "Glider"
	local function add(part: BasePart)
		Shapes.decor(part, true)
		part.Transparency = 1
		part.Parent = folder
		table.insert(parts, part)
		table.insert(offsets, part.CFrame)
		return part
	end
	for _, side in { -1, 1 } do
		for index = 0, 3 do
			-- Each panel hangs a little lower and further back than the last, like a wing.
			local at = CFrame.new(side * (1 + index * 1.75), -0.12 * index * index, index * 0.42) * CFrame.Angles(0, 0, side * -0.1 * (index + 0.5))
			local panel = add(Shapes.box(Vector3.new(1.9, 0.35, 4.6 - index * 0.55), at, STRIPES[index + 1], Enum.Material.Fabric))
			if index == 3 then
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Position, b.Position = Vector3.new(side * 0.9, 0, 1), Vector3.new(side * 0.9, 0.5, 1)
				a.Parent, b.Parent = panel, panel
				local trail = Instance.new("Trail")
				trail.Attachment0, trail.Attachment1 = a, b
				trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.7, 0.6, true
				trail.Color = ColorSequence.new(rgb(255, 255, 255))
				trail.Transparency = NumberSequence.new(0.35, 1)
				trail.Enabled = false
				trail.Parent = panel
				table.insert(trails, trail)
			end
		end
	end
	add(Shapes.rod(Vector3.new(4.4, 0.35, 0.35), CFrame.new(0, -1.6, -0.2), rgb(140, 90, 56)))
	for _, side in { -1, 1 } do
		add(Shapes.rod(Vector3.new(1.9, 0.2, 0.2), CFrame.new(side * 1.7, -0.8, -0.2) * CFrame.Angles(0, 0, math.rad(90 + side * 14)), rgb(140, 90, 56)))
	end
	folder.Parent = parent
	return setmetatable({ parts = parts, offsets = offsets, frames = table.create(#parts), trails = trails, open = 0, shown = false }, Glider)
end

-- `at` is just above the flyer's head. Pops open with a little overshoot.
function Glider.show(self: Glider, at: CFrame, dt: number)
	if not self.shown then
		self.shown = true
		self.open = 0
		for _, part in self.parts do
			part.Transparency = 0
		end
		for _, trail in self.trails do
			trail:Clear()
			trail.Enabled = true
		end
	end
	self.open = math.min(1, self.open + dt * 5)
	local s = self.open - 1
	local spread = 1 + 2.7 * s * s * s + 1.7 * s * s
	local flap = math.sin(os.clock() * 7) * 0.05
	for index, offset in self.offsets do
		local p = offset.Position
		self.frames[index] = at * CFrame.new(p.X * spread, p.Y + math.abs(p.X) * flap, p.Z) * offset.Rotation
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Glider.hide(self: Glider)
	if self.shown then
		self.shown = false
		for _, part in self.parts do
			part.Transparency = 1
		end
		for _, trail in self.trails do
			trail.Enabled = false
		end
	end
end

return Glider
