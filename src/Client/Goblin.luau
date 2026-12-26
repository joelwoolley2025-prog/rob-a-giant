--!strict
-- A grey-box goblin. Drawn on each client; the server only knows whether it is helping.

local Goblin = {}
Goblin.__index = Goblin

local SKIN = Color3.fromRGB(128, 150, 118)

export type Goblin = typeof(setmetatable({} :: { model: Model, body: BasePart, at: CFrame }, Goblin))

function Goblin.new(parent: Instance): Goblin
	local model = Instance.new("Model")
	model.Name = "Goblin"
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, root: BasePart?): BasePart
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
		part.Anchored = root == nil
		part.CFrame = offset
		part.Parent = model
		if root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, part
			weld.Parent = part
		end
		return part
	end
	local body = piece("Body", Vector3.new(1.6, 1.7, 1.2), CFrame.new(), SKIN)
	piece("Head", Vector3.new(1.9, 1.5, 1.6), CFrame.new(0, 1.5, 0), SKIN, body)
	piece("EarL", Vector3.new(1.3, 0.5, 0.3), CFrame.new(-1.5, 1.7, 0) * CFrame.Angles(0, 0, -0.4), SKIN, body)
	piece("EarR", Vector3.new(1.3, 0.5, 0.3), CFrame.new(1.5, 1.7, 0) * CFrame.Angles(0, 0, 0.4), SKIN, body)
	piece("ArmL", Vector3.new(0.5, 2, 0.5), CFrame.new(-1.05, 1.1, -0.2), SKIN, body)
	piece("ArmR", Vector3.new(0.5, 2, 0.5), CFrame.new(1.05, 1.1, -0.2), SKIN, body)
	piece("LegL", Vector3.new(0.6, 1.1, 0.6), CFrame.new(-0.4, -1.3, 0), SKIN, body)
	piece("LegR", Vector3.new(0.6, 1.1, 0.6), CFrame.new(0.4, -1.3, 0), SKIN, body)
	model.PrimaryPart = body
	model.Parent = parent
	return setmetatable({ model = model, body = body, at = CFrame.new() }, Goblin)
end

-- `at` is where its feet's owner would have their root. Hops as it moves, because it is excited.
function Goblin.show(self: Goblin, at: CFrame, moving: boolean)
	local hop = if moving then math.abs(math.sin(os.clock() * 11)) * 0.7 else 0
	self.at = at
	self.body.CFrame = at * CFrame.new(0, -1.1 + hop, 0)
end

function Goblin.destroy(self: Goblin)
	self.model:Destroy()
end

return Goblin
