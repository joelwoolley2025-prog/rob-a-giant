--!strict
-- Ray and distance maths against the giant's boxes. Lets the server know the giant's surface without owning any parts.

local GiantTypes = require(script.Parent.GiantTypes)

type GiantDef = GiantTypes.GiantDef
type Bones = GiantTypes.Bones

local GiantGeometry = {}

export type Hit = { distance: number, position: Vector3, normal: Vector3, bone: string, part: string }

function GiantGeometry.raycast(def: GiantDef, bones: Bones, origin: Vector3, direction: Vector3, reach: number): Hit?
	local best: Hit? = nil
	for _, part in def.parts do
		if part.solid == false then
			continue
		end
		local cf = bones[part.bone] * part.offset
		local o, d, half = cf:PointToObjectSpace(origin), cf:VectorToObjectSpace(direction), part.size / 2
		local enter, leave, axis = -math.huge, math.huge, Vector3.yAxis
		local missed = false
		for _, unit in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
			local oo, dd, hh = o:Dot(unit), d:Dot(unit), half:Dot(unit)
			if math.abs(dd) < 1e-6 then
				if math.abs(oo) > hh then
					missed = true
					break
				end
			else
				local a, b = (-hh - oo) / dd, (hh - oo) / dd
				local near, far = math.min(a, b), math.max(a, b)
				if near > enter then
					enter, axis = near, unit * -math.sign(dd)
				end
				leave = math.min(leave, far)
			end
		end
		if missed or enter > leave or enter < 0 or enter > reach then
			continue
		end
		if not best or enter < best.distance then
			best = {
				distance = enter, position = origin + direction * enter,
				normal = cf:VectorToWorldSpace(axis), bone = part.bone, part = part.name,
			}
		end
	end
	return best
end

-- Distance from a point to the surface of a box. Zero inside it.
function GiantGeometry.boxDistance(cf: CFrame, size: Vector3, point: Vector3): number
	local p = cf:PointToObjectSpace(point):Abs() - size / 2
	return p:Max(Vector3.zero).Magnitude
end

-- A frame sitting on a surface, with +Y along the surface normal.
function GiantGeometry.onSurface(position: Vector3, normal: Vector3): CFrame
	local side = if math.abs(normal.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis:Cross(normal).Unit
	side = (side - normal * side:Dot(normal)).Unit
	return CFrame.fromMatrix(position, side, normal, side:Cross(normal))
end

return GiantGeometry
