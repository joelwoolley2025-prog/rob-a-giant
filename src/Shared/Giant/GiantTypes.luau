--!strict
-- Data shapes for a giant. A new giant is a new data module, not new code.

export type Vec3 = Vector3

-- One posed body. Hands and feet are targets; the limbs between are solved to reach them.
export type Pose = {
	root: CFrame, -- pelvis base, relative to the giant's origin on the ground
	belly: CFrame, -- each spine rotation is relative to the bone below it
	chest: CFrame,
	head: CFrame,
	handL: CFrame, -- wrist, palm faces +Y, fingers point -Z
	handR: CFrame,
	footL: CFrame, -- ankle, sole faces -Y, toes point -Z
	footR: CFrame,
	elbowL: Vector3, -- direction each joint bends towards
	elbowR: Vector3,
	kneeL: Vector3,
	kneeR: Vector3,
}

export type PartDef = {
	name: string,
	bone: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	hidden: boolean?, -- climbed on but not drawn, because the look draws something rounder there
	zone: string?,
	solid: boolean?, -- defaults to true
}

-- Decoration: moves with its bone, but nothing ever touches it.
export type DressDef = {
	kind: string, -- a Shapes function: "box", "sharp", "blob", "rod", "wedge" or "prop"
	bone: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	prop: string?,
	tag: string?, -- lets the face find the piece again
	clear: number?, -- transparency
	shadow: boolean?,
}

export type Skeleton = {
	bellyAt: Vector3,
	chestAt: Vector3,
	headAt: Vector3,
	shoulder: Vector3, -- left side; the right side mirrors X
	upperArm: number,
	foreArm: number,
	hip: Vector3,
	thigh: number,
	shin: number,
}

-- Somewhere that hurts. `out` is the way it faces, in bone space.
export type Sore = { key: string, name: string, bone: string, at: Vector3, out: Vector3, worth: number }

export type GiantDef = {
	id: string,
	displayName: string,
	skeleton: Skeleton,
	poses: { [string]: Pose },
	restPoses: { string }, -- how he can lie when he has been knocked down
	stance: Vector3, -- from the middle of his feet to the origin his poses are written around
	sores: { Sore },
	snorePeriod: number,
	parts: { PartDef },
}

-- One thing he does, from start to finish. `from` and `to` are where his feet are, on the ground, facing -Z.
export type Act = {
	kind: string, -- a key of GiantActs
	start: number,
	lasts: number,
	pace: number, -- multiplies every wind-up: below 1 is quicker
	from: CFrame,
	to: CFrame,
	rest: string, -- the pose he lies in, for the acts that lie down or get up
	side: number, -- -1 for his left hand, 1 for his right
}

-- Everything needed to know where the giant is at any server time.
export type Cycle = {
	phase: string, -- "Awake" on his feet | "Asleep" knocked out | "Stirring" about to get up
	start: number,
	duration: number,
	stage: number, -- how angry he is, 1 to 5
	act: Act,
	prev: Act, -- what he was doing before, so one act can melt into the next
}

export type Bones = { [string]: CFrame }

return {}
