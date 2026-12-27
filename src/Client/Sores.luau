--!strict
-- The places on him that hurt: throbbing red bumps you can bonk. One you have just hit goes numb and shrinks away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantBody = require(script.Parent.GiantBody)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local rgb = Color3.fromRGB
local HOT, HALO = rgb(255, 74, 92), rgb(255, 196, 92)

export type Spot = { sore: GiantTypes.Sore, bump: BasePart, halo: BasePart, frame: CFrame, size: number, numbUntil: number, hitAt: number, native: number }

local Sores = {}
Sores.spots = {} :: { [string]: Spot }

local body: GiantBody.GiantBody

function Sores.start(giant: GiantBody.GiantBody)
	body = giant
	local folder = Instance.new("Folder")
	folder.Name = "Sores"
	folder.Parent = workspace
	for _, sore in giant.def.sores do
		local big = if sore.key == "Nose" then 0 elseif sore.key == "Crown" then 7 else 6.4
		local bump = Shapes.decor(Shapes.blob(Vector3.one, CFrame.identity, HOT, Enum.Material.Neon))
		local halo = Shapes.decor(Shapes.blob(Vector3.one, CFrame.identity, HALO))
		halo.Transparency = 0.45
		bump.Parent, halo.Parent = folder, folder
		-- +Y points out of him.
		local side = if math.abs(sore.out.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis:Cross(sore.out).Unit
		local frame = CFrame.fromMatrix(sore.at, side, sore.out, side:Cross(sore.out))
		Sores.spots[sore.key] = { sore = sore, bump = bump, halo = halo, frame = frame, size = 0, numbUntil = 0, hitAt = 0, native = big }
	end
end

-- Where a spot is in the world, and which way it faces.
function Sores.place(key: string): (Vector3, Vector3)
	local sore = Sores.spots[key].sore
	local bone = body.bones[sore.bone]
	return bone * sore.at, bone:VectorToWorldSpace(sore.out)
end

function Sores.update(dt: number, on: boolean)
	local now = os.clock()
	local parts, frames = {}, {}
	for _, spot in Sores.spots do
		local want = if on and now >= spot.numbUntil then 1 else 0
		spot.size += (want - spot.size) * math.min(1, dt * 9)
		local throb = 1 + math.sin(now * 6 + spot.sore.at.X) * 0.09
		-- Squashed flat when it is hit, then it springs back
		local hit = math.max(0, 1 - (now - spot.hitAt) * 5)
		local wide = spot.native * spot.size * throb * (1 + hit * 0.8)
		local shown = wide > 0.2
		spot.bump.Transparency, spot.halo.Transparency = if shown then 0 else 1, if shown then 0.45 else 1
		if shown then
			spot.bump.Size = Vector3.new(wide, wide * 0.6 * (1 - hit * 0.7), wide)
			spot.halo.Size = Vector3.new(wide * 1.45, wide * 0.22, wide * 1.45)
			local at = body.bones[spot.sore.bone] * spot.frame
			table.insert(parts, spot.bump)
			table.insert(frames, at)
			table.insert(parts, spot.halo)
			table.insert(frames, at)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Sores
