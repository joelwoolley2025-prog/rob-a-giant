--!strict
-- Where carriers stand under a piece of loot, and how fast they move it. Shared so every screen agrees.

local CarryMath = {}

local HEADROOM = 2.4 -- from a carrier's root to the underside of the loot

-- Slot 1 is the lead, at the front. Offsets are from the middle of the loot, at root height.
function CarryMath.slots(count: number, size: Vector3): { Vector3 }
	local r = math.clamp(math.max(size.X, size.Z) * 0.4, 1.8, 7)
	if count <= 1 then
		return { Vector3.zero }
	elseif count == 2 then
		return { Vector3.new(0, 0, -r), Vector3.new(0, 0, r) }
	elseif count == 3 then
		return { Vector3.new(0, 0, -r), Vector3.new(-r, 0, r * 0.6), Vector3.new(r, 0, r * 0.6) }
	end
	return { Vector3.new(-r * 0.8, 0, -r), Vector3.new(r * 0.8, 0, -r), Vector3.new(-r * 0.8, 0, r), Vector3.new(r * 0.8, 0, r) }
end

-- The upright frame under the loot, worked out from the lead carrier alone.
function CarryMath.frame(leadRoot: CFrame, slots: { Vector3 }): CFrame
	local look = leadRoot.LookVector * Vector3.new(1, 0, 1)
	local upright = if look.Magnitude > 0.05
		then CFrame.lookAlong(leadRoot.Position, look.Unit)
		else CFrame.new(leadRoot.Position)
	return upright * CFrame.new(-slots[1])
end

function CarryMath.lootCFrame(frame: CFrame, size: Vector3): CFrame
	return frame * CFrame.new(0, HEADROOM + size.Y / 2, 0)
end

-- Share of normal walking speed. Too heavy is slow, never stuck; matching the weight is nearly full speed.
function CarryMath.pace(weight: number, strength: number): number
	return math.clamp(0.92 * strength / math.max(weight, 0.1), 0.22, 0.92)
end

return CarryMath
