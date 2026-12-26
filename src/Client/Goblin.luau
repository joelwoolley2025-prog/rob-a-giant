--!strict
-- Your goblin: big ears, bigger grin, tiny rucksack. Drawn on each client; the server only knows whether it is helping.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local Goblin = {}
Goblin.__index = Goblin

local rgb = Color3.fromRGB
local SKIN, SKIN_LIGHT, TUNIC, STRAP, BAG = rgb(122, 206, 92), rgb(164, 232, 120), rgb(150, 82, 190), rgb(96, 58, 40), rgb(214, 146, 82)

type Limb = { part: BasePart, offset: CFrame, move: string? }

export type Goblin = typeof(setmetatable({} :: { model: Model, limbs: { Limb }, parts: { BasePart }, frames: { CFrame }, at: CFrame, hidden: boolean, blink: number }, Goblin))

function Goblin.new(parent: Instance): Goblin
	local model = Instance.new("Model")
	model.Name = "Goblin"
	local limbs: { Limb } = {}
	local parts: { BasePart } = {}
	local function add(part: BasePart, move: string?, shadow: boolean?)
		Shapes.decor(part, shadow)
		part.Parent = model
		table.insert(limbs, { part = part, offset = part.CFrame, move = move })
		table.insert(parts, part)
	end
	local function turn(z: number): CFrame
		return CFrame.Angles(0, 0, z)
	end
	add(Shapes.box(Vector3.new(1.7, 1.7, 1.3), CFrame.new(0, -0.1, 0), TUNIC), nil, true)
	add(Shapes.box(Vector3.new(1.8, 0.35, 1.4), CFrame.new(0, -0.45, 0), STRAP))
	add(Shapes.box(Vector3.new(1.3, 1.3, 0.8), CFrame.new(0, 0.15, 1), BAG))
	add(Shapes.blob(Vector3.new(2.7, 2.2, 2.3), CFrame.new(0, 1.75, -0.1), SKIN), "head", true)
	for _, side in { -1, 1 } do
		add(Shapes.blob(Vector3.new(2, 0.95, 0.4), CFrame.new(side * 1.95, 2.1, 0) * turn(side * 0.42), SKIN), "head")
		add(Shapes.blob(Vector3.new(1.3, 0.5, 0.36), CFrame.new(side * 1.95, 2.1, -0.1) * turn(side * 0.42), rgb(255, 160, 150)), "head")
		add(Shapes.blob(Vector3.new(0.78, 0.86, 0.4), CFrame.new(side * 0.5, 1.95, -1.08), rgb(255, 255, 255)), "head")
		add(Shapes.blob(Vector3.new(0.36, 0.42, 0.2), CFrame.new(side * 0.46, 1.92, -1.27), rgb(30, 24, 44)), "head")
		add(Shapes.box(Vector3.new(0.5, 1.5, 0.5), CFrame.new(side * 1.05, -0.1, -0.1), SKIN), if side < 0 then "armL" else "armR")
		add(Shapes.box(Vector3.new(0.65, 0.95, 0.8), CFrame.new(side * 0.45, -1.35, -0.1), STRAP), if side < 0 then "legL" else "legR")
	end
	add(Shapes.blob(Vector3.new(0.7, 0.6, 0.9), CFrame.new(0, 1.62, -1.35), SKIN_LIGHT), "head")
	add(Shapes.box(Vector3.new(1.05, 0.26, 0.2), CFrame.new(0, 1.15, -1.05), rgb(255, 252, 236)), "head")
	model.Parent = parent
	return setmetatable({ model = model, limbs = limbs, parts = parts, frames = table.create(#parts), at = CFrame.identity, hidden = false, blink = 0 }, Goblin)
end

-- `at` is where a person's root would be. Hops as it moves, because it is excited; arms go up when it carries.
function Goblin.show(self: Goblin, at: CFrame, moving: boolean, carrying: boolean)
	local t = os.clock() * 11
	local hop = if moving then math.abs(math.sin(t)) * 0.7 else math.abs(math.sin(t * 0.18)) * 0.12
	self.at = at
	local base = at * CFrame.new(0, -1.2 + hop, 0) * CFrame.Angles(0, 0, if moving then math.sin(t) * 0.12 else 0)
	local swing = if moving then math.sin(t) * 0.9 else 0
	local nod = CFrame.new(0, 1, 0) * CFrame.Angles(math.sin(t * 0.2) * 0.06, math.sin(t * 0.09) * 0.25, 0) * CFrame.new(0, -1, 0)
	for index, limb in self.limbs do
		local move = limb.move
		local offset = limb.offset
		if move == "head" then
			offset = nod * offset
		elseif move == "armL" or move == "armR" then
			local side = if move == "armL" then -1 else 1
			local lift = if carrying then 2.9 else swing * side
			offset = CFrame.new(side * 1.05, 0.5, 0) * CFrame.Angles(lift, 0, 0) * CFrame.new(0, -0.6, 0)
		elseif move then
			local side = if move == "legL" then -1 else 1
			offset = CFrame.new(side * 0.45, -0.95, 0) * CFrame.Angles(-swing * side, 0, 0) * CFrame.new(0, -0.4, -0.1)
		end
		self.frames[index] = base * offset
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Goblin.hide(self: Goblin, hidden: boolean)
	if self.hidden ~= hidden then
		self.hidden = hidden
		for _, part in self.parts do
			part.Transparency = if hidden then 1 else 0
		end
	end
end

function Goblin.destroy(self: Goblin)
	self.model:Destroy()
end

return Goblin
