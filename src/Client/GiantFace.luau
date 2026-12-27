--!strict
-- The giant's face: eyelids, wandering eyes, a snoring mouth, a snot bubble that swells with every breath while he is out
-- cold, and a nose that goes red and throbs when it is begging to be bonked.

local GiantBody = require(script.Parent.GiantBody)

local GiantFace = {}
GiantFace.__index = GiantFace

export type GiantFace = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	rest: { [string]: CFrame }, -- where each piece belongs
	size: { [string]: Vector3 },
	lids: { [number]: number }, -- 0 shut, 1 wide open
	look: Vector3,
	bubble: number,
	scowl: number,
}, GiantFace))

local SIDES = { -1, 1 }
local EYE = Vector3.new(13, 38, -20) -- middle of an eyeball, in head space

function GiantFace.new(body: GiantBody.GiantBody): GiantFace
	local rest, size = {}, {}
	for tag, index in body.tagged do
		rest[tag] = body.offsets[index]
		size[tag] = body.parts[index].Size
	end
	return setmetatable({ body = body, rest = rest, size = size, lids = { [-1] = 0, [1] = 0 }, look = Vector3.zero, bubble = 0, scowl = 0 }, GiantFace)
end

local function put(self: GiantFace, tag: string, offset: CFrame)
	local index = self.body.tagged[tag]
	if index then
		self.body.offsets[index] = self.rest[tag] * offset
	end
end

local function resize(self: GiantFace, tag: string, size: Vector3)
	local index = self.body.tagged[tag]
	if index then
		self.body.parts[index].Size = size
	end
end

-- `breath` runs 0 to 1 with the snore. `watch` is what he stares at while awake. `dizzy` is 0 to 1: his eyes start to roll.
function GiantFace.update(self: GiantFace, dt: number, breath: number, phase: string, up: boolean, watch: Vector3?, dizzy: number)
	local now = os.clock()
	local stirring = phase == "Stirring"
	self.scowl += ((if up then 1 else 0) - self.scowl) * math.min(1, dt * 5)
	local scowl = self.scowl
	for _, side in SIDES do
		-- Awake: wide open with quick blinks. Stirring: one eye peeks.
		local want = 0
		if up then
			want = if (now * 0.35 + 0.2) % 1 < 0.045 then 0 else 1
		elseif stirring and side == -1 then
			want = if math.noise(now * 0.9, 3) > 0.08 then 0.45 else 0
		end
		local open = self.lids[side]
		open += (want - open) * math.min(1, dt * (if want > open then 9 else 16))
		self.lids[side] = open
		put(self, "Lid" .. side, CFrame.new(0, 11 * open, 5.5 * open))
		put(self, "Lash" .. side, CFrame.new(0, 11 * open, 1.6 * open) * CFrame.Angles(0, 0, side * 0.38 * scowl))
		for index = 0, 2 do
			-- Brows bob with the snore, and slam down towards the nose in a scowl.
			put(self, "Brow" .. side .. index, CFrame.new(0, breath * 0.8 * (1 - scowl) - (8.5 - index * 4) * scowl, -3 * scowl) * CFrame.Angles(0, 0, side * 0.4 * scowl))
		end
	end

	local aim = Vector3.zero
	if up and watch then
		local seen = self.body.bones.Head:PointToObjectSpace(watch) - Vector3.new(0, 38, -20)
		if seen.Magnitude > 1 then
			aim = Vector3.new(math.clamp(seen.X / seen.Magnitude, -0.42, 0.42), math.clamp(seen.Y / seen.Magnitude, -0.42, 0.3), 0)
		end
	end
	self.look = self.look:Lerp(aim, math.min(1, dt * 5))
	local giddy = math.clamp((dizzy - 0.45) * 1.8, 0, 1)
	for _, side in SIDES do
		-- Roll each eye about its own middle, so the iris always sits on the eyeball. Dizzy eyes go round, one each way.
		local spin = now * 9 * side
		local look = self.look:Lerp(Vector3.new(math.cos(spin) * 0.42, math.sin(spin) * 0.42, 0), giddy)
		local roll = CFrame.lookAt(Vector3.zero, Vector3.new(look.X, look.Y, -1))
		local eye = CFrame.new(side * EYE.X, EYE.Y, EYE.Z)
		for _, piece in { "Iris", "Pupil", "Glint" } do
			local rest = self.rest[piece .. side]
			if rest then
				put(self, piece .. side, rest:Inverse() * eye * roll * eye:Inverse() * rest)
			end
		end
	end

	local gape = if up then 1.6 + math.sin(now * 9) * 0.25 elseif phase == "Awake" then 0.3 else 0.35 + breath * 1.15
	resize(self, "Mouth", self.size.Mouth * Vector3.new(1 - gape * 0.08, gape, 1))
	resize(self, "Tongue", self.size.Tongue * Vector3.new(1, math.min(gape, 1.3), 1))

	-- The nose swells and glows once he is up: the juiciest target on him.
	local index = self.body.tagged.Nose
	if index then
		local throb = if up then 1.22 + math.sin(now * 6) * 0.09 else 1
		self.body.parts[index].Size = self.size.Nose * throb
		self.body.parts[index].Color = if up then Color3.fromRGB(255, 92, 84):Lerp(Color3.fromRGB(255, 150, 120), 0.5 + math.sin(now * 6) * 0.5) else Color3.fromRGB(246, 132, 108)
	end

	-- The bubble shrinks away as it stirs and is gone while it stands.
	local full = if phase == "Asleep" then 1 elseif stirring then 0.45 else 0
	self.bubble += (full - self.bubble) * math.min(1, dt * 6)
	local wide = math.max(0.05, self.bubble * (2 + 15 * breath * breath))
	local wobble = 1 + math.sin(now * 7) * 0.03
	resize(self, "Bubble", Vector3.new(wide * wobble, wide / wobble, wide))
	put(self, "Bubble", CFrame.new(-wide * 0.3, -wide * 0.12, -wide * 0.42))
	resize(self, "Shine", Vector3.new(wide * 0.16, wide * 0.22, wide * 0.1))
	put(self, "Shine", CFrame.new(-wide * 0.3, -wide * 0.12, -wide * 0.42) * CFrame.new(-wide * 0.2, wide * 0.24, -wide * 0.36))
end

return GiantFace
