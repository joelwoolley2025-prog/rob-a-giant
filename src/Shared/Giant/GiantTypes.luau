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

-- A step in a sequence. Negative times count back from the end of the phase.
-- "@rest" is the pose the giant fell asleep in, "@next" the one it settles into.
export type Key = { at: number, pose: string }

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

export type Waker = { key: string, name: string, bone: string, at: Vector3 }

export type GiantDef = {
	id: string,
	displayName: string,
	origin: CFrame,
	skeleton: Skeleton,
	poses: { [string]: Pose },
	restPoses: { string },
	wake: { Key },
	stomps: { number }, -- seconds into the wake when a foot lands
	shakes: { number }, -- seconds into the wake when it shakes itself like a wet dog
	wakers: { Waker }, -- ticklish places: anyone brave enough can wake it here, on the beat
	spawnAt: { bone: string, at: Vector3 },
	snorePeriod: number,
	parts: { PartDef },
}

-- Everything needed to know where the giant is at any server time.
export type Cycle = {
	phase: string, -- "Asleep" | "Stirring" | "Awake"
	start: number,
	duration: number,
	rest: string,
	next: string,
	stir: number, -- how unsettled it was (0 to 1) when this phase began
}

export type Bones = { [string]: CFrame }

return {}
