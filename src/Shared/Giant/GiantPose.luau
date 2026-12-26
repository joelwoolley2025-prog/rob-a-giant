--!strict
-- Where every bone is, as a pure function of (giant data, cycle, server time).
-- Server and clients all call this, so the giant never has to be replicated part by part.

local GiantTypes = require(script.Parent.GiantTypes)

type Pose = GiantTypes.Pose
type GiantDef = GiantTypes.GiantDef
type Cycle = GiantTypes.Cycle
type Bones = GiantTypes.Bones
type Key = GiantTypes.Key

local GiantPose = {}

GiantPose.BONES = {
	"Pelvis", "Belly", "Chest", "Head",
	"UpperArmL", "ForeArmL", "HandL",
	"UpperArmR", "ForeArmR", "HandR",
	"ThighL", "ShinL", "FootL",
	"ThighR", "ShinR", "FootR",
}

local BONE_INDEX: { [string]: number } = {}
for index, name in GiantPose.BONES do
	BONE_INDEX[name] = index
end
GiantPose.BONE_INDEX = BONE_INDEX

local function ease(x: number): number
	-- Smootherstep: no jump in speed or acceleration at either end, so riders are never kicked.
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local function lerpPose(a: Pose, b: Pose, alpha: number): Pose
	if alpha <= 0 then
		return a
	elseif alpha >= 1 then
		return b
	end
	return {
		root = a.root:Lerp(b.root, alpha),
		belly = a.belly:Lerp(b.belly, alpha),
		chest = a.chest:Lerp(b.chest, alpha),
		head = a.head:Lerp(b.head, alpha),
		handL = a.handL:Lerp(b.handL, alpha),
		handR = a.handR:Lerp(b.handR, alpha),
		footL = a.footL:Lerp(b.footL, alpha),
		footR = a.footR:Lerp(b.footR, alpha),
		elbowL = a.elbowL:Lerp(b.elbowL, alpha),
		elbowR = a.elbowR:Lerp(b.elbowR, alpha),
		kneeL = a.kneeL:Lerp(b.kneeL, alpha),
		kneeR = a.kneeR:Lerp(b.kneeR, alpha),
	}
end

-- Bone frame at `from`, running along its own -Y towards `to`, hinged about `hinge`.
local function boneFrame(from: Vector3, to: Vector3, hinge: Vector3): CFrame
	local up = (from - to).Unit
	local right = (hinge - up * hinge:Dot(up)).Unit
	return CFrame.fromMatrix(from, right, up, right:Cross(up))
end

local function solveLimb(from: Vector3, target: CFrame, upper: number, lower: number, bend: Vector3): (CFrame, CFrame, CFrame)
	local offset = target.Position - from
	local reach = math.clamp(offset.Magnitude, math.abs(upper - lower) + 0.5, upper + lower - 0.05)
	local dir = offset.Unit
	local side = bend - dir * bend:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else dir:Cross(Vector3.xAxis).Unit
	local along = (upper * upper - lower * lower + reach * reach) / (2 * reach)
	local out = math.sqrt(math.max(0, upper * upper - along * along))
	local joint = from + dir * along + side * out
	local tip = from + dir * reach
	local hinge = side:Cross(dir)
	return boneFrame(from, joint, hinge), boneFrame(joint, tip, hinge), CFrame.new(tip) * target.Rotation
end

local function solve(def: GiantDef, pose: Pose): Bones
	local s = def.skeleton
	local mirror = Vector3.new(-1, 1, 1)
	local origin = def.origin
	local pelvis = origin * pose.root
	local belly = pelvis * CFrame.new(s.bellyAt) * pose.belly
	local chest = belly * CFrame.new(s.chestAt) * pose.chest
	local head = chest * CFrame.new(s.headAt) * pose.head
	local rot = origin.Rotation

	local upperArmL, foreArmL, handL =
		solveLimb(chest * s.shoulder, origin * pose.handL, s.upperArm, s.foreArm, rot * pose.elbowL)
	local upperArmR, foreArmR, handR =
		solveLimb(chest * (s.shoulder * mirror), origin * pose.handR, s.upperArm, s.foreArm, rot * pose.elbowR)
	local thighL, shinL, footL =
		solveLimb(pelvis * s.hip, origin * pose.footL, s.thigh, s.shin, rot * pose.kneeL)
	local thighR, shinR, footR =
		solveLimb(pelvis * (s.hip * mirror), origin * pose.footR, s.thigh, s.shin, rot * pose.kneeR)

	return {
		Pelvis = pelvis, Belly = belly, Chest = chest, Head = head,
		UpperArmL = upperArmL, ForeArmL = foreArmL, HandL = handL,
		UpperArmR = upperArmR, ForeArmR = foreArmR, HandR = handR,
		ThighL = thighL, ShinL = shinL, FootL = footL,
		ThighR = thighR, ShinR = shinR, FootR = footR,
	}
end

local function resolve(def: GiantDef, cycle: Cycle, name: string): Pose
	local key = if name == "@rest" then cycle.rest elseif name == "@next" then cycle.next else name
	return assert(def.poses[key], "Unknown pose " .. key)
end

local function keyTime(key: Key, duration: number): number
	return if key.at < 0 then duration + key.at else key.at
end

-- 0 to 1 through one breath. In is slow, out is quicker, like a snore.
function GiantPose.breath(def: GiantDef, t: number): number
	local phase = (t % def.snorePeriod) / def.snorePeriod
	return if phase < 0.6 then ease(phase / 0.6) else 1 - ease((phase - 0.6) / 0.4)
end

-- How unsettled it is right now, 0 to 1. Grows while stirring, fades in any other phase.
function GiantPose.stirAmount(cycle: Cycle, tau: number): number
	local since = math.max(tau, 0)
	return ease(if cycle.phase == "Stirring" then cycle.stir + since / 4 else cycle.stir - since / 1.5)
end

function GiantPose.evaluate(def: GiantDef, cycle: Cycle, t: number): Bones
	local tau = t - cycle.start
	local pose: Pose
	local breathing = 1

	if cycle.phase == "Awake" then
		local keys = def.wake
		local clamped = math.clamp(tau, 0, cycle.duration)
		pose = resolve(def, cycle, keys[#keys].pose)
		for index = 1, #keys - 1 do
			local from, to = keys[index], keys[index + 1]
			local t0, t1 = keyTime(from, cycle.duration), keyTime(to, cycle.duration)
			if clamped < t1 then
				pose = lerpPose(resolve(def, cycle, from.pose), resolve(def, cycle, to.pose), ease((clamped - t0) / (t1 - t0)))
				break
			end
		end
		-- Breathing fades down as it rises and back up as it settles, so phases join without a jump.
		local edge = math.min(clamped, cycle.duration - clamped)
		breathing = 1 - 0.7 * ease(edge / 2)
	else
		pose = def.poses[cycle.rest]
	end

	local b = GiantPose.breath(def, t) * breathing
	local posed = table.clone(pose)
	posed.belly = pose.belly * CFrame.Angles(math.rad(1.6 * b), 0, 0)
	posed.chest = pose.chest * CFrame.new(0, 1.6 * b, 0) * CFrame.Angles(math.rad(1.2 * b), 0, 0)
	posed.head = pose.head * CFrame.Angles(math.rad(-2.2 * b), 0, 0)

	local stir = GiantPose.stirAmount(cycle, tau)
	if stir > 0 then
		-- Small uneasy movements. They run on the shared clock, so changing phase never makes them jump.
		posed.head = posed.head * CFrame.Angles(0, math.rad(7 * stir * math.sin(t * 1.3)), math.rad(3 * stir * math.sin(t * 2.1)))
		posed.handL = pose.handL * CFrame.Angles(math.rad(4 * stir * math.sin(t * 2.4)), 0, math.rad(5 * stir * math.sin(t * 1.7)))
		posed.handR = pose.handR * CFrame.new(0, 2 * stir * math.abs(math.sin(t * 1.5)), 0)
	end

	return solve(def, posed)
end

return GiantPose
