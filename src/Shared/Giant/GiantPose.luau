--!strict
-- Where every bone is, as a pure function of (giant data, cycle, server time). GiantActs says what the pose is.
-- Server and clients all call this, so the giant never has to be replicated part by part.

local GiantActs = require(script.Parent.GiantActs)
local GiantTypes = require(script.Parent.GiantTypes)

local ease = GiantActs.ease

type Pose = GiantTypes.Pose
type GiantDef = GiantTypes.GiantDef
type Cycle = GiantTypes.Cycle
type Act = GiantTypes.Act
type Bones = GiantTypes.Bones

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

-- `pose` is already in the world.
local function solve(def: GiantDef, pose: Pose): Bones
	local s = def.skeleton
	local mirror = Vector3.new(-1, 1, 1)
	local pelvis = pose.root
	local belly = pelvis * CFrame.new(s.bellyAt) * pose.belly
	local chest = belly * CFrame.new(s.chestAt) * pose.chest
	local head = chest * CFrame.new(s.headAt) * pose.head

	local upperArmL, foreArmL, handL = solveLimb(chest * s.shoulder, pose.handL, s.upperArm, s.foreArm, pose.elbowL)
	local upperArmR, foreArmR, handR = solveLimb(chest * (s.shoulder * mirror), pose.handR, s.upperArm, s.foreArm, pose.elbowR)
	local thighL, shinL, footL = solveLimb(pelvis * s.hip, pose.footL, s.thigh, s.shin, pose.kneeL)
	local thighR, shinR, footR = solveLimb(pelvis * (s.hip * mirror), pose.footR, s.thigh, s.shin, pose.kneeR)

	return {
		Pelvis = pelvis, Belly = belly, Chest = chest, Head = head,
		UpperArmL = upperArmL, ForeArmL = foreArmL, HandL = handL,
		UpperArmR = upperArmR, ForeArmR = foreArmR, HandR = handR,
		ThighL = thighL, ShinL = shinL, FootL = footL,
		ThighR = thighR, ShinR = shinR, FootR = footR,
	}
end

GiantPose.solve = solve

-- 0 to 1 through one breath. In is slow, out is quicker, like a snore.
function GiantPose.breath(def: GiantDef, t: number): number
	local phase = (t % def.snorePeriod) / def.snorePeriod
	return if phase < 0.6 then ease(phase / 0.6) else 1 - ease((phase - 0.6) / 0.4)
end

local MELT = 0.4 -- seconds one act takes to melt into the next

local function breathing(act: Act): number
	return if act.kind == "Rest" then 1 else 0.3
end

function GiantPose.evaluate(def: GiantDef, cycle: Cycle, t: number): Bones
	local act, prev = cycle.act, cycle.prev
	local s = (t - act.start) / MELT
	local pose: Pose
	local deep = breathing(act)
	if s < 1 then
		local alpha = ease(s)
		pose = GiantActs.lerpPose(GiantActs.pose(def, prev, t), GiantActs.pose(def, act, t), alpha)
		deep = breathing(prev) + (deep - breathing(prev)) * alpha
	else
		pose = GiantActs.pose(def, act, t)
	end

	local b = GiantPose.breath(def, t) * deep
	local posed = table.clone(pose)
	posed.belly = pose.belly * CFrame.Angles(math.rad(1.6 * b), 0, 0)
	posed.chest = pose.chest * CFrame.new(0, 1.6 * b, 0) * CFrame.Angles(math.rad(1.2 * b), 0, 0)
	posed.head = pose.head * CFrame.Angles(math.rad(-2.2 * b), 0, 0)

	if cycle.phase == "Stirring" then
		-- Small uneasy movements, growing until he gets up.
		local stir = ease((t - cycle.start) / math.max(cycle.duration, 1))
		posed.head *= CFrame.Angles(0, math.rad(9 * stir * math.sin(t * 2.3)), math.rad(4 * stir * math.sin(t * 3.1)))
		posed.handL *= CFrame.Angles(math.rad(5 * stir * math.sin(t * 3.4)), 0, math.rad(6 * stir * math.sin(t * 2.7)))
		posed.handR *= CFrame.new(0, 3 * stir * math.abs(math.sin(t * 2.5)), 0)
	end
	return solve(def, posed)
end

return GiantPose
