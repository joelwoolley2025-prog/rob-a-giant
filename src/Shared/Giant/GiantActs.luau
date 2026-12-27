--!strict
-- Everything he can do, as poses over time. Each act is a pure function of (act, server time), so the server and every
-- screen agree on where his hands and feet are without any of it being sent.

local GiantTypes = require(script.Parent.GiantTypes)

type Pose = GiantTypes.Pose
type GiantDef = GiantTypes.GiantDef
type Act = GiantTypes.Act

-- `wind` is wind-up: it shrinks as he gets angrier. `hold` never changes. `move` is how far from `from` to `to` he has got.
type Step = { pose: string, wind: number, hold: number, move: number? }

-- A moment when something of his meets the ground. `where` is on the ground, in the world.
export type Hit = { at: number, kind: string, where: Vector3, index: number }

local function step(pose: string, wind: number, hold: number, move: number?): Step
	return { pose = pose, wind = wind, hold = hold, move = move }
end

local STEPS: { [string]: { Step } } = {
	Rise = { step("@rest", 0, 0), step("Lean", 0, 0.9), step("Crouch", 0, 1.1), step("Stand", 0, 1.2) },
	Stomp = { step("Stand", 0, 0), step("Stomp", 1.25, 0, 1), step("StompDown", 0, 0.2), step("StompDown", 0, 0.4), step("Stand", 0, 0.7) },
	Slam = { step("Stand", 0, 0), step("SlamUp", 1.3, 0, 1), step("SlamDown", 0, 0.3), step("SlamDown", 0, 3.4), step("Stand", 0, 1.1) },
	Throw = { step("Stand", 0, 0), step("ThrowBack", 0.95, 0, 1), step("ThrowOut", 0, 0.28), step("ThrowOut", 0, 0.25), step("Stand", 0, 0.7) },
	Shake = { step("Stand", 0, 0), step("Hug", 1.4, 0, 1), step("Hug", 0, 1.4), step("Stand", 0, 0.6) },
	Leap = { step("Stand", 0, 0), step("Coil", 1.3, 0), step("Tuck", 0, 0.5, 0.5), step("Coil", 0, 0.45, 1), step("Winded", 0, 0.5), step("Winded", 0, 1.9), step("Stand", 0, 0.9) },
	SwatHigh = { step("Stand", 0, 0), step("SwatHighBack", 1.15, 0, 1), step("SwatHighIn", 0, 0.3), step("SwatHighIn", 0, 0.25), step("Stand", 0, 0.7) },
	SwatLow = { step("Stand", 0, 0), step("SwatLowBack", 1.15, 0, 1), step("SwatLowIn", 0, 0.3), step("SwatLowIn", 0, 0.25), step("Stand", 0, 0.7) },
	Laugh = { step("Stand", 0, 0), step("Laugh", 0, 0.5), step("Laugh", 0, 1.5), step("Stand", 0, 0.5) },
	Topple = { step("Stand", 0, 0), step("Wobble", 0, 0.5, 0.25), step("~Wobble", 0, 0.55, 0.55), step("Wobble", 0, 0.55, 0.9), step("@rest", 0, 0.6, 1), step("@rest", 0, 0.5) },
}

-- Which step ends in something hitting the ground
local IMPACT: { [string]: { step: number, kind: string } } = {
	Stomp = { step = 3, kind = "stomp" }, Slam = { step = 3, kind = "slam" }, Leap = { step = 4, kind = "leap" }, Topple = { step = 5, kind = "topple" },
}

local STRIDE = 27 -- studs his middle moves for each footfall
local FOOTFALL = 0.8 -- seconds each
local LIFT, HOP = 22, 74 -- how high a foot comes up walking, and all of him comes up leaping

local GiantActs = {}

local function ease(x: number): number
	-- Smootherstep: no jump in speed or acceleration at either end, so riders are never kicked.
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end
GiantActs.ease = ease

local function flip(cf: CFrame): CFrame
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end

local MIRROR = Vector3.new(-1, 1, 1)
-- The same pose, left for right.
local function mirrored(pose: Pose): Pose
	return {
		root = flip(pose.root), belly = flip(pose.belly), chest = flip(pose.chest), head = flip(pose.head),
		handL = flip(pose.handR), handR = flip(pose.handL), footL = flip(pose.footR), footR = flip(pose.footL),
		elbowL = pose.elbowR * MIRROR, elbowR = pose.elbowL * MIRROR, kneeL = pose.kneeR * MIRROR, kneeR = pose.kneeL * MIRROR,
	}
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
GiantActs.lerpPose = lerpPose

-- Poses are written around his own origin. This puts one into the world, with his feet at `place`.
local function toWorld(def: GiantDef, pose: Pose, place: CFrame, lift: number): Pose
	local base = place * CFrame.new(def.stance) + Vector3.new(0, lift, 0)
	local turn = place.Rotation
	return {
		root = base * pose.root, belly = pose.belly, chest = pose.chest, head = pose.head,
		handL = base * pose.handL, handR = base * pose.handR, footL = base * pose.footL, footR = base * pose.footR,
		elbowL = turn * pose.elbowL, elbowR = turn * pose.elbowR, kneeL = turn * pose.kneeL, kneeR = turn * pose.kneeR,
	}
end

local mirrorCache: { [Pose]: Pose } = {}
local function named(def: GiantDef, act: Act, name: string): Pose
	local swap = false
	if string.sub(name, 1, 1) == "~" then
		name, swap = string.sub(name, 2), true
	end
	if name == "@rest" then
		return def.poses[act.rest]
	end
	local pose = assert(def.poses[name], "Unknown pose " .. name)
	if (act.side < 0) ~= swap then
		local made = mirrorCache[pose]
		if not made then
			made = mirrored(pose)
			mirrorCache[pose] = made
		end
		return made
	end
	return pose
end

local function stepEnds(kind: string, pace: number): { number }
	local ends, at = {}, 0
	for index, each in STEPS[kind] do
		at += each.wind * pace + each.hold
		ends[index] = at
	end
	return ends
end

-- How long an act takes from start to finish.
function GiantActs.length(kind: string, pace: number): number
	local ends = stepEnds(kind, pace)
	return ends[#ends]
end

-- When the impact, or the throw, comes.
function GiantActs.impact(kind: string, pace: number): number
	local spec = IMPACT[kind]
	return stepEnds(kind, pace)[if spec then spec.step else 3]
end

-- Seconds a walk between two places takes.
function GiantActs.walkTime(from: CFrame, to: CFrame, pace: number): number
	local far = (to.Position - from.Position).Magnitude
	local turn = math.acos(math.clamp(from.LookVector:Dot(to.LookVector), -1, 1))
	return math.max(2, math.ceil(math.max(far / STRIDE, turn / 0.6)) + 1) * FOOTFALL * pace
end

-- Between two places: he turns to face where he is going early on.
local function placeAt(act: Act, share: number): CFrame
	if share <= 0 then
		return act.from
	elseif share >= 1 then
		return act.to
	end
	local turn = act.from.Rotation:Lerp(act.to.Rotation, ease(math.min(1, share * 1.4)))
	return turn + act.from.Position:Lerp(act.to.Position, share)
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Where his feet are right now, near enough to start something else from.
function GiantActs.placeNow(act: Act, t: number): CFrame
	local share = (t - act.start) / math.max(act.lasts, 1e-3)
	if act.kind ~= "Walk" then
		local ends = STEPS[act.kind] and stepEnds(act.kind, act.pace)
		share = if ends then (t - act.start) / ends[if act.kind == "Leap" then 4 elseif act.kind == "Topple" then 5 else 2] else 1
	end
	return placeAt(act, smooth(share))
end

-- Walking ----------------------------------------------------------------------------------------------------------------
local function footfalls(act: Act): number
	return math.max(2, math.round(act.lasts / (FOOTFALL * act.pace)))
end

-- How far along the path the foot lands on footfall `index`. The last two land side by side at the end.
local function landing(index: number, count: number): number
	return if index < 1 then 0 elseif index >= count - 1 then 1 else smooth((index + 0.5) / count)
end

-- 1 for his right foot. Feet take turns; `side` says which goes first.
local function footOf(act: Act, index: number): number
	return if index % 2 == 1 then act.side else -act.side
end

local function footFrame(def: GiantDef, act: Act, share: number, side: number): CFrame
	local stand = def.poses.Stand
	return placeAt(act, share) * CFrame.new(def.stance) * (if side > 0 then stand.footR else stand.footL)
end

local function walk(def: GiantDef, act: Act, tau: number): Pose
	local count = footfalls(act)
	local along = math.clamp(tau / act.lasts, 0, 1) * count
	local done = math.min(math.floor(along), count - 1)
	local s = along - done
	local swinging = footOf(act, done + 1)
	local place = placeAt(act, smooth(along / count))
	local pose = toWorld(def, def.poses.Stand, place, 0)
	local planted = footFrame(def, act, landing(done, count), -swinging)
	local lifted = footFrame(def, act, landing(done - 1, count), swinging):Lerp(footFrame(def, act, landing(done + 1, count), swinging), ease(s))
	-- Heel first: the toes come up, then slap down.
	lifted = (lifted + Vector3.new(0, LIFT * math.sin(math.pi * math.min(1, s * 1.06)), 0)) * CFrame.Angles(math.rad(16 * math.sin(math.pi * s)), 0, 0)
	pose.footR, pose.footL = if swinging > 0 then lifted else planted, if swinging > 0 then planted else lifted
	-- He rolls his weight over the standing foot and sinks at every landing.
	local sway = math.sin(math.pi * s) * -swinging
	local fade = math.min(1, along, count - along)
	pose.root *= CFrame.new(sway * 7 * fade, (math.sin(math.pi * s) * 5 - 5) * fade, 0) * CFrame.Angles(math.rad(-5 * fade), math.rad(-5 * sway * fade), math.rad(-3.5 * sway * fade))
	local swing = math.cos(math.pi * s) * swinging * fade
	pose.handR *= CFrame.new(0, 0, swing * 26)
	pose.handL *= CFrame.new(0, 0, -swing * 26)
	return pose
end

-- Any act ------------------------------------------------------------------------------------------------------------------
function GiantActs.pose(def: GiantDef, act: Act, t: number): Pose
	local tau = t - act.start
	if act.kind == "Rest" then
		return toWorld(def, def.poses[act.rest], act.to, 0)
	elseif act.kind == "Walk" then
		return walk(def, act, tau)
	elseif act.kind == "Idle" then
		-- Shifting his weight, looking about for somebody to be cross with
		local pose = toWorld(def, def.poses.Stand, act.to, 0)
		pose.root *= CFrame.new(math.sin(t * 1.1) * 3, math.sin(t * 2.2) * 1.5 - 1.5, 0)
		pose.head *= CFrame.Angles(0, math.sin(t * 0.8) * 0.3, 0)
		return pose
	end

	local steps = STEPS[act.kind]
	local ends = stepEnds(act.kind, act.pace)
	local clamped = math.clamp(tau, 0, ends[#ends])
	local index = #steps
	for at = 2, #steps do
		if clamped < ends[at] then
			index = at
			break
		end
	end
	local before, after = steps[index - 1], steps[index]
	local length = math.max(ends[index] - ends[index - 1], 1e-3)
	local s = math.clamp((clamped - ends[index - 1]) / length, 0, 1)
	-- Blows speed up all the way to the ground; everything else starts and stops gently.
	local impact = IMPACT[act.kind]
	local alpha = if impact and impact.step == index then s * s else ease(s)
	local pose = lerpPose(named(def, act, before.pose), named(def, act, after.pose), alpha)
	local function moved(at: number): number
		for back = at, 1, -1 do
			if steps[back].move then
				return steps[back].move :: number
			end
		end
		return 0
	end
	local share = moved(index - 1) + (moved(index) - moved(index - 1)) * (if act.kind == "Leap" then s else ease(s))

	local lift = 0
	if act.kind == "Leap" then
		local up = (clamped - ends[2]) / (ends[4] - ends[2])
		lift = if up > 0 and up < 1 then HOP * 4 * up * (1 - up) else 0
	end
	local world = toWorld(def, pose, placeAt(act, share), lift)

	if act.kind == "Shake" and index >= 3 then
		local power = math.min(1, (clamped - ends[2]) * 4) * (if index > 3 then 1 - ease(s) else 1)
		world.root *= CFrame.Angles(0, math.rad(17 * power * math.sin(t * 21)), math.rad(5 * power * math.sin(t * 27)))
		world.head *= CFrame.Angles(0, math.rad(-22 * power * math.sin(t * 21 + 0.7)), 0)
	elseif act.kind == "Shake" then
		world.root *= CFrame.new(math.noise(t * 14, 1) * 2 * s, 0, math.noise(t * 14, 5) * 2 * s)
	elseif act.kind == "Slam" and index == 4 then
		-- His fist is stuck in the ground. He tugs at it.
		local tug = math.max(0, math.sin((clamped - ends[3]) * 5.2)) * math.min(1, (clamped - ends[3]) * 2)
		world.root *= CFrame.new(0, 5 * tug, 4 * tug)
		world.head *= CFrame.Angles(0, math.rad(9 * math.sin(t * 9)) * tug, 0)
	elseif act.kind == "Laugh" and index == 3 then
		local ha = math.abs(math.sin(t * 9))
		world.root *= CFrame.new(0, 3 * ha, 0)
		world.chest *= CFrame.Angles(math.rad(5 * ha), 0, 0)
	elseif act.kind == "Topple" and index <= 4 then
		world.head *= CFrame.Angles(0, 0, math.rad(12 * math.sin(t * 8)))
	end
	return world
end

-- What will hit the ground during this act, and exactly where and when. `solve` turns a pose into bones.
function GiantActs.hits(def: GiantDef, act: Act, solve: (GiantDef, Pose) -> GiantTypes.Bones): { Hit }
	local list: { Hit } = {}
	local function flat(at: Vector3): Vector3
		return Vector3.new(at.X, 0.5, at.Z)
	end
	if act.kind == "Walk" then
		local count = footfalls(act)
		for index = 1, count do
			local foot = footFrame(def, act, landing(index, count), footOf(act, index))
			table.insert(list, { at = act.start + act.lasts * index / count, kind = "step", where = flat(foot * Vector3.new(0, 0, -16)), index = index })
		end
		return list
	end
	local impact = IMPACT[act.kind]
	if impact then
		local at = act.start + stepEnds(act.kind, act.pace)[impact.step]
		local bones = solve(def, GiantActs.pose(def, act, at))
		local where = act.to.Position
		if impact.kind == "stomp" then
			where = bones[if act.side > 0 then "FootR" else "FootL"] * Vector3.new(0, 0, -16)
		elseif impact.kind == "slam" then
			where = bones[if act.side > 0 then "HandR" else "HandL"] * Vector3.new(0, 0, -22)
		end
		table.insert(list, { at = at, kind = impact.kind, where = flat(where), index = 1 })
	end
	return list
end

return GiantActs
