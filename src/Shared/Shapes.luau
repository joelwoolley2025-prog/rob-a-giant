--!strict
-- The building blocks of the art style: soft-edged boxes, ellipsoids and our own meshes.
-- Everything here is made at run time from data, so the whole look lives in Git.

local GeometryService = game:GetService("GeometryService")
local PropDefs = require(script.Parent.PropDefs)

local Shapes = {}

local SIDE, BEVEL = 10, 1.3
local template: BasePart? = nil

-- One soft cube, stretched to fit wherever it is used. It keeps box collision, so it climbs like a plain part.
local function softCube(): BasePart
	local pieces: { Instance } = {}
	local function piece(size: Vector3, at: CFrame, shape: Enum.PartType?)
		local part = Instance.new("Part")
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = at
		part.Anchored = true
		table.insert(pieces, part)
	end
	local inner, h = SIDE - 2 * BEVEL, SIDE / 2 - BEVEL
	piece(Vector3.new(SIDE, inner, inner), CFrame.identity)
	piece(Vector3.new(inner, SIDE, inner), CFrame.identity)
	piece(Vector3.new(inner, inner, SIDE), CFrame.identity)
	local rod = Vector3.new(inner, 2 * BEVEL, 2 * BEVEL)
	for _, a in { -h, h } do
		for _, b in { -h, h } do
			piece(rod, CFrame.new(0, a, b), Enum.PartType.Cylinder)
			piece(rod, CFrame.new(a, 0, b) * CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
			piece(rod, CFrame.new(a, b, 0) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
			for _, c in { -h, h } do
				piece(Vector3.one * 2 * BEVEL, CFrame.new(a, b, c), Enum.PartType.Ball)
			end
		end
	end
	local first = table.remove(pieces, 1) :: Instance
	local made = GeometryService:UnionAsync(first, pieces, {
		CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic, SplitApart = false,
	})
	local soft = made[1] :: any
	soft.UsePartColor = true
	return soft
end

-- Yields the first time. If the shape can't be made, everything falls back to plain boxes.
function Shapes.load()
	if template then
		return
	end
	local ok, made = pcall(softCube)
	if ok and made then
		template = made
	else
		warn("Soft shapes unavailable, using plain boxes:", made)
		template = Instance.new("Part")
	end
end

local function finish(part: BasePart, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	part.Size = size
	part.CFrame = at
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	return part
end

function Shapes.box(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	Shapes.load()
	return finish((template :: BasePart):Clone(), size, at, color, material)
end

function Shapes.sharp(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	return finish(Instance.new("Part"), size, at, color, material)
end

function Shapes.wedge(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	return finish(Instance.new("WedgePart"), size, at, color, material)
end

-- `size.X` is the length, along the part's X axis.
function Shapes.rod(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	return finish(part, size, at, color, material)
end

-- A sphere that can be squashed.
function Shapes.blob(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	local part = Instance.new("Part")
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return finish(part, size, at, color, material)
end

-- One of our meshes, stretched to fill `size` (given in the mesh's own upright axes).
function Shapes.prop(name: string, size: Vector3, at: CFrame): BasePart
	local def = PropDefs[name]
	local part = Instance.new("Part")
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = "rbxassetid://" .. def.mesh
	mesh.TextureId = if def.texture == 0 then "" else "rbxassetid://" .. def.texture
	mesh.VertexColor = def.tint
	mesh.Scale = size / def.native
	mesh.Parent = part
	return finish(part, size, at, Color3.new(1, 1, 1))
end

-- Scenery nobody should bump into, click or pay shadows for.
function Shapes.decor(part: BasePart, shadow: boolean?): BasePart
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = shadow == true
	return part
end

return Shapes
