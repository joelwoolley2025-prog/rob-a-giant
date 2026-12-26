--!strict
-- How this player moves: riding, climbing any wall of the giant, gliding, carrying and being knocked flat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CarryMath = require(ReplicatedStorage.Shared.Loot.CarryMath)
local Config = require(ReplicatedStorage.Shared.Config)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local Glider = require(script.Parent.Glider)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Levels = require(ReplicatedStorage.Shared.Levels)
local LootView = require(script.Parent.LootView)
local Net = require(ReplicatedStorage.Shared.Net)
local Rider = require(script.Parent.Rider)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local M = Config.move
local UP = Vector3.yAxis
local WALL_GAP = 1.4 -- from the wall to the middle of the character
local TURN_RATE = 6 -- radians a second, while gliding

local player = Players.LocalPlayer

local Mover = {}
Mover.__index = Mover

export type Mover = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	loot: LootView.LootView,
	rider: Rider.Rider,
	params: RaycastParams,
	ground: RaycastParams,
	glideFlat: Vector3,
	glideY: number, -- height last frame
	glideStall: number, -- seconds without going up or down
	mode: string, -- "Free" | "Climb" | "Glide" | "Thrown" | "Down" | "Held"
	humanoid: Humanoid?,
	root: BasePart?,
	grip: number,
	slipped: boolean, -- ran out of grip, must touch down first
	wallBone: string,
	wallAt: Vector3, -- in bone space
	wallNormal: Vector3, -- in bone space
	airFor: number,
	fastest: number, -- fastest fall since leaving the ground
	downUntil: number,
	downReturns: boolean,
	thrownUntil: number,
	thrownGlides: boolean,
	capped: number, -- how often the speed limit had to step in
	kite: Glider.Glider,
	awake: boolean,
	learning: boolean, -- until the first bank, the glider opens by itself
	onDown: ((string) -> ())?,
	refusedAt: number,
	dashing: boolean, -- off in a dream, where nothing about the giant applies
	shrugFor: number, -- seconds spent standing somewhere that isn't open yet
	onBarred: ((Levels.Zone) -> ())?,
}, Mover))

function Mover.new(body: GiantBody.GiantBody, loot: LootView.LootView): Mover
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { body.folder }

	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude

	local self = setmetatable({
		body = body, loot = loot, rider = Rider.new(body), params = params,
		ground = ground, glideFlat = Vector3.zero, glideY = 0, glideStall = 0, mode = "Free",
		humanoid = nil, root = nil, grip = 100, slipped = false, wallBone = "", wallAt = Vector3.zero,
		wallNormal = Vector3.zAxis, airFor = 0, fastest = 0, downUntil = 0, downReturns = false, thrownUntil = 0, thrownGlides = false, capped = 0, kite = Glider.new(workspace),
		awake = false, learning = true, onDown = nil, refusedAt = 0, dashing = false, shrugFor = 0, onBarred = nil,
	}, Mover)
	UserInputService.JumpRequest:Connect(function()
		self:jump()
	end)
	return self
end

function Mover.bone(self: Mover): string?
	return if self.mode == "Climb" or self.mode == "Held" then self.wallBone else self.rider.bone
end

function Mover.jump(self: Mover)
	local root = self.root
	if not root then
		return
	end
	if self.mode == "Climb" then
		local normal = self.body.bones[self.wallBone]:VectorToWorldSpace(self.wallNormal)
		self:letGo()
		root.AssemblyLinearVelocity = normal * 34 + UP * 46
		Fx.play("swish", 1.2, 0.5)
	elseif self.mode == "Free" and not self.dashing and self.airFor > 0.35 and root.AssemblyLinearVelocity.Y < 0 then
		self:openGlider()
	end
end

function Mover.letGo(self: Mover)
	local humanoid = self.humanoid
	self.mode = "Free"
	self.airFor = 0.2
	self.fastest = 0
	self.rider:attach(nil)
	if humanoid then
		humanoid.PlatformStand = false
	end
end

-- Puts the character somewhere new and at rest.
function Mover.place(self: Mover, at: CFrame)
	local root, humanoid = self.root, self.humanoid
	if root and humanoid then
		humanoid.PlatformStand = false
		root.CFrame = at
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		self.mode, self.airFor, self.fastest, self.slipped = "Free", 0, 0, false
		self.rider:attach(nil)
	end
end

-- Caught in a fist: `at` is the place in the hand, in bone space.
function Mover.hold(self: Mover, bone: string, at: Vector3)
	local humanoid = self.humanoid
	if humanoid then
		self:letGo()
		self.mode, self.wallBone, self.wallAt = "Held", bone, at
		humanoid.PlatformStand = true
	end
end

-- Flings the character for a moment. Humanoids brake hard in the air, so they are switched off while it lasts.
function Mover.throw(self: Mover, velocity: Vector3, seconds: number, thenGlide: boolean)
	local root, humanoid = self.root, self.humanoid
	if root and humanoid and self.mode ~= "Down" then
		self:letGo()
		self.mode = "Thrown"
		self.thrownUntil, self.thrownGlides = os.clock() + seconds, thenGlide
		humanoid.PlatformStand = true
		root.CFrame += UP * 2
		root.AssemblyLinearVelocity = velocity
	end
end

function Mover.knockDown(self: Mover, why: string)
	local root, humanoid = self.root, self.humanoid
	if self.mode == "Down" or not root or not humanoid then
		return
	end
	self:letGo()
	self.mode = "Down"
	self.downReturns = self.awake
	self.downUntil = os.clock() + (if self.awake then M.downAwake else M.downAsleep)
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = Vector3.new(math.random(-18, 18), 42, math.random(-18, 18))
	root.AssemblyAngularVelocity = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9))
	Fx.play("doll", 1.1, 0.9)
	Fx.play("land", 0.6, 1)
	Fx.shake(0.7)
	Juice.burst("star", root.Position + UP * 2, 12)
	Juice.burst("dust", root.Position - UP * 2, 16)
	Net.event("Knocked"):FireServer()
	if self.onDown then
		self.onDown(why)
	end
end

-- Says no, once in a while: this part of the giant isn't open to you yet.
function Mover.refuse(self: Mover, key: string)
	if os.clock() - self.refusedAt > 1.8 then
		self.refusedAt = os.clock()
		if self.onBarred then
			self.onBarred(Levels.zone(key))
		end
	end
end

-- The bone behind a surface, if this player is allowed to hold on to it.
function Mover.holds(self: Mover, hit: RaycastResult?): string?
	local bone = hit and self.body.boneOf[hit.Instance]
	local key = if hit and bone then hit.Instance:GetAttribute("Zone") :: string? else nil
	if key and Levels.barred(player, key) then
		self:refuse(key)
		return nil
	end
	return bone
end

-- Standing where you don't belong yet: the giant's skin crawls and you are flicked off, glider open.
function Mover.unwelcome(self: Mover, dt: number, root: BasePart)
	local part = self.rider.part
	local key = part and part:GetAttribute("Zone") :: string?
	if not key or not Levels.barred(player, key) then
		self.shrugFor = 0
		return
	end
	self.shrugFor += dt
	if self.shrugFor > M.shrugAfter then
		self.shrugFor = 0
		self:refuse(key)
		local out = (root.Position - self.body.bones.Pelvis.Position) * Vector3.new(1, 0, 1)
		local away = if out.Z < -4 or out.Magnitude < 1 then Vector3.new(math.clamp(out.X / 60, -1, 1), 0, -1).Unit else out.Unit
		Fx.play("whoosh", 0.8, 0.9)
		Fx.shake(0.5)
		Juice.burst("dust", root.Position - UP * 2, 16)
		self:throw(away * 62 + UP * 58, 0.55, true)
	end
end

-- Stick controls for a wall: forward is up, whatever way the camera leans.
local function wallInput(humanoid: Humanoid, right: Vector3): (number, number)
	local camera = workspace.CurrentCamera.CFrame
	local flatLook = camera.LookVector * Vector3.new(1, 0, 1)
	local move = humanoid.MoveDirection
	if flatLook.Magnitude < 0.01 or move.Magnitude < 0.05 then
		return 0, 0
	end
	local side = move:Dot(camera.RightVector)
	return move:Dot(flatLook.Unit), if camera.RightVector:Dot(right) < 0 then -side else side
end

function Mover.tryClimb(self: Mover, root: BasePart, humanoid: Humanoid): boolean
	local push = humanoid.MoveDirection
	local held = self.loot:mine()
	if push.Magnitude < 0.3 or self.slipped or self.grip < 8 or (held and held.weight >= 2) then
		return false
	end
	local hit = workspace:Raycast(root.Position, push.Unit * 2.8, self.params)
	if not hit or hit.Normal.Y > 0.72 or hit.Normal.Y < -0.6 or push.Unit:Dot(hit.Normal) > -0.35 then
		return false
	end
	local bone = self:holds(hit)
	if not bone then
		return false
	end
	local frame = self.body.bones[bone]
	self.mode = "Climb"
	self.wallBone = bone
	self.wallAt = frame:PointToObjectSpace(hit.Position + hit.Normal * WALL_GAP)
	self.wallNormal = frame:VectorToObjectSpace(hit.Normal)
	humanoid.PlatformStand = true
	Fx.play("land", 1.6, 0.5)
	Juice.burst("dust", hit.Position, 4)
	return true
end

function Mover.stickTo(self: Mover, hit: RaycastResult)
	local bone = self.body.boneOf[hit.Instance]
	local frame = self.body.bones[bone]
	self.wallBone = bone
	self.wallAt = frame:PointToObjectSpace(hit.Position + hit.Normal * WALL_GAP)
	self.wallNormal = frame:VectorToObjectSpace(hit.Normal)
end

function Mover.climb(self: Mover, dt: number, root: BasePart, humanoid: Humanoid)
	local frame = self.body.bones[self.wallBone]
	local at, normal = frame * self.wallAt, frame:VectorToWorldSpace(self.wallNormal)
	if math.abs(normal.Y) > 0.92 then
		-- The giant rolled and this wall is now a floor or a ceiling.
		self:letGo()
		if normal.Y > 0 then
			root.CFrame = CFrame.new(at + UP * 2)
		end
		return
	end
	local up = (UP - normal * normal.Y).Unit
	local right = (-normal):Cross(up)
	local rise, side = wallInput(humanoid, right)
	local moving = math.abs(rise) + math.abs(side) > 0.1

	local held = self.loot:mine()
	local drain = (if moving then M.gripClimb else M.gripHold) * (if self.awake then 1.7 else 1)
	self.grip = math.max(0, self.grip - drain * 100 / Upgrades.value(player, "Grip") * dt)
	if self.grip <= 0 then
		self.slipped = true
		Fx.play("squeal", 1.3, 0.8)
		self:letGo()
		root.AssemblyLinearVelocity = normal * 12
		return
	end

	if moving then
		local along = (up * rise + right * side).Unit
		local step = M.climb * Upgrades.value(player, "Speed") / 100 * (if held then 0.75 else 1) * dt
		local blocked = workspace:Raycast(at, along * (1.8 + step), self.params)
		if blocked and self.body.boneOf[blocked.Instance] then
			if not self:holds(blocked) then
				-- Closed: stay where you are.
			elseif blocked.Normal.Y > 0.72 then
				self:letGo()
				root.CFrame = CFrame.lookAlong(blocked.Position + UP * 3, -normal * Vector3.new(1, 0, 1))
				return
			elseif blocked.Normal.Y >= -0.6 then
				self:stickTo(blocked)
			else
				local lip = workspace:Raycast(at + normal * 14 + UP * 4.5, -normal * 14, self.params)
				if lip and self:holds(lip) then
					self:stickTo(lip)
				end
			end
		else
			local to = at + along * step
			local ahead = workspace:Raycast(to + normal * 1.5, -normal * 6, self.params)
			if ahead and self.body.boneOf[ahead.Instance] then
				if self:holds(ahead) then
					self:stickTo(ahead)
				end
			else
				-- Nothing in front: either the top of a ledge or an outside corner.
				local top = if rise > 0.2 then workspace:Raycast(to - normal * 3.4 + UP * 5, -UP * 8, self.params) else nil
				if top and top.Normal.Y > 0.6 and self:holds(top) then
					self:letGo()
					root.CFrame = CFrame.lookAlong(top.Position + UP * 3.1, (-normal * Vector3.new(1, 0, 1)).Unit)
					root.AssemblyLinearVelocity = Vector3.zero
					return
				end
				local corner = workspace:Raycast(to - normal * (WALL_GAP + 1), -along * 5, self.params)
				if corner and self:holds(corner) then
					self:stickTo(corner)
				end
			end
		end
		frame = self.body.bones[self.wallBone]
		at, normal = frame * self.wallAt, frame:VectorToWorldSpace(self.wallNormal)
	end

	if rise < -0.2 and at.Y < 3.2 then
		self:letGo()
		return
	end
	local look = -normal
	root.CFrame = if math.abs(look.Y) < 0.95 then CFrame.lookAlong(at, look) else CFrame.new(at)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

function Mover.openGlider(self: Mover)
	local root, humanoid = self.root, self.humanoid
	if root and humanoid then
		self.mode = "Glide"
		self.rider:attach(nil)
		self.glideFlat = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		self.glideY, self.glideStall = root.Position.Y, 0
		humanoid.PlatformStand = true -- a standing humanoid brakes in the air, which kills the glide
		Fx.play("whoosh", 1.15, 0.8)
		Fx.play("pop", 0.6, 0.35)
		Juice.burst("dust", root.Position + UP * 3, 6)
	end
end

function Mover.glide(self: Mover, dt: number, root: BasePart, humanoid: Humanoid)
	local held = self.loot:mine()
	-- Loot well within your strength barely matters. Loot beyond it drags you down.
	local load = if held then held.weight / self.loot:strength(held) else 0
	local fall = (M.glideFall + M.glideFallPerLoad * math.max(0, load - 0.5)) * (0.55 + 0.45 * Dreams.now().gravity)
	local wish = humanoid.MoveDirection
	if wish.Magnitude < 0.1 then
		wish = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	end
	if wish.Magnitude < 0.05 then
		wish = -Vector3.zAxis -- tumbled over: head for the camp
	end
	-- A sea breeze: the further out you drift, the harder it turns you back to the island.
	local out = Island.pastShore(root.Position)
	if out > 30 then
		local home = ((Island.CENTRE - root.Position) * Vector3.new(1, 0, 1)).Unit
		wish = wish.Unit:Lerp(home, math.clamp((out - 30) / 60, 0, 1))
		if wish.Magnitude < 0.05 then
			wish = home
		end
	end
	self.glideFlat = self.glideFlat:Lerp(wish.Unit * M.glideSpeed * Upgrades.value(player, "Glider") / 100, 1 - math.exp(-2.2 * dt))
	root.AssemblyLinearVelocity = self.glideFlat + UP * math.max(root.AssemblyLinearVelocity.Y, -fall)
	root.AssemblyAngularVelocity = Vector3.zero
	-- Turn at a steady rate. Facing the velocity directly would flip you, and your haul, right round in one frame.
	local facing = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	facing = if facing.Magnitude > 0.05 then facing.Unit else wish.Unit
	if self.glideFlat.Magnitude > 1 then
		local turn = facing:Angle(self.glideFlat, UP)
		facing = CFrame.fromAxisAngle(UP, math.clamp(turn, -TURN_RATE * dt, TURN_RATE * dt)) * facing
	end
	root.CFrame = CFrame.lookAlong(root.Position, facing)
	local lean = math.clamp(facing:Cross(self.glideFlat).Y / 40, -0.5, 0.5)
	self.kite:show(root.CFrame * CFrame.new(0, if held then 3.4 + held.def.size.Y + 1.6 else 4.4, 0) * CFrame.Angles(-0.15, 0, lean), dt)

	self.ground.FilterDescendantsInstances = { root.Parent :: Instance }
	local reach = humanoid.HipHeight + root.Size.Y / 2 + 0.8
	-- Hung up on a ledge or against a wall: the ray misses the floor, but we have stopped falling.
	local sinking = math.abs(root.Position.Y - self.glideY) / math.max(dt, 1e-3)
	self.glideY = root.Position.Y
	self.glideStall = if sinking < 2.5 then self.glideStall + dt else 0
	if self.glideStall > 0.3 or (root.AssemblyLinearVelocity.Y <= 0 and workspace:Raycast(root.Position, -UP * reach, self.ground)) then
		self:letGo()
		self:touchDown(root, 1)
	end
end

-- Feet meet the ground: a thump and a puff, bigger for a longer drop.
function Mover.touchDown(_self: Mover, root: BasePart, power: number)
	Fx.play("land", 1.1 - 0.3 * power, 0.35 + 0.4 * power)
	Juice.burst("dust", root.Position - UP * 2.6, math.ceil(5 + 9 * power))
end

-- The sea is bouncy. Nobody swims, nobody drowns, everybody gets lobbed back up the beach.
function Mover.shore(self: Mover, root: BasePart)
	if root.Position.Y < 5 and Island.pastShore(root.Position) > 2 and self.mode ~= "Down" and self.mode ~= "Thrown" then
		local home = ((Island.CENTRE - root.Position) * Vector3.new(1, 0, 1)).Unit
		Juice.burst("splash", root.Position - UP * 2, 26)
		Juice.ring(root.Position - UP * 2.8, UP, 26, Color3.fromRGB(214, 244, 255))
		Fx.play("splash", 1, 0.9)
		self:throw(home * 52 + UP * 62, 0.9, false)
		if self.onDown then
			self.onDown("splash")
		end
	end
end

-- Physics can go wrong when a giant and four people share one spot. Never let it fling anyone out of the world.
function Mover.govern(self: Mover, root: BasePart)
	local v = root.AssemblyLinearVelocity
	local flat = v * Vector3.new(1, 0, 1)
	if not (v.Magnitude < 1e9) then
		root.AssemblyLinearVelocity = Vector3.zero
		self.capped += 1
	elseif flat.Magnitude > M.topSpeed or math.abs(v.Y) > M.topFall then
		flat = if flat.Magnitude > M.topSpeed then flat.Unit * M.topSpeed else flat
		root.AssemblyLinearVelocity = flat + UP * math.clamp(v.Y, -M.topFall, M.topFall)
		self.capped += 1
	end
	if not (root.Position.Magnitude < M.worldEdge) and self.onDown then
		self.onDown("return")
	end
end

function Mover.step(self: Mover, dt: number, awake: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	self.root, self.awake = root, awake
	if not root or not humanoid or humanoid.Health <= 0 then
		self.humanoid = nil
		return
	end
	if self.humanoid ~= humanoid then
		self.humanoid = humanoid
		self.mode = "Free"
		humanoid.MaxSlopeAngle = 48 -- anything steeper is a slide, or a climb
	end

	self:govern(root)
	if self.mode ~= "Glide" then
		self.kite:hide()
	end
	self.loot.climbing = self.mode == "Climb"
	if not self.dashing then
		self:shore(root)
	end

	if self.mode == "Down" then
		if os.clock() >= self.downUntil then
			humanoid.PlatformStand = false
			self.mode = "Free"
			self.airFor, self.fastest = 0, 0
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.new(root.Position + UP * 1.5) * CFrame.Angles(0, select(2, root.CFrame:ToOrientation()), 0)
			if self.downReturns and self.onDown then
				self.onDown("return")
			end
		end
		return
	elseif self.mode == "Thrown" then
		if os.clock() >= self.thrownUntil then
			self:letGo()
			if self.thrownGlides then
				self:openGlider()
			end
		end
		return
	elseif self.mode == "Climb" then
		self:climb(dt, root, humanoid)
		return
	elseif self.mode == "Held" then
		-- Squirming: pinned to the palm, never quite still.
		local t = os.clock()
		local hand = self.body.bones[self.wallBone]
		root.CFrame = hand * CFrame.new(self.wallAt + Vector3.new(math.noise(t * 5, 1), math.noise(t * 6, 4), 0) * 1.2)
			* CFrame.Angles(0, math.pi, math.noise(t * 7, 9) * 0.5)
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		return
	elseif self.dashing then
		humanoid.WalkSpeed = Config.dash.speed
		self.airFor = if humanoid.FloorMaterial ~= Enum.Material.Air then 0 else self.airFor + dt
		self.fastest, self.grip = 0, 100
		return
	end

	-- Carrying, but not in front: your place is set by whoever leads.
	local held, slot = self.loot:mine()
	if held and slot > 1 then
		if self.mode == "Glide" then
			self:letGo()
		end
		self.rider:step(dt)
		local frame, slots = self.loot:carryFrame(held)
		if frame and slots[slot] then
			local spot = frame * slots[slot]
			local before = root.Position
			root.CFrame = frame.Rotation + spot
			root.AssemblyLinearVelocity = ((spot - before) / math.max(dt, 1e-3)):Min(Vector3.one * 30):Max(Vector3.one * -30) * Vector3.new(1, 0, 1)
		end
		self.fastest = 0
		self.grip = math.min(100, self.grip + M.gripRegain * dt)
		return
	end

	if self.mode == "Glide" then
		self:glide(dt, root, humanoid)
		self:tryClimb(root, humanoid)
		return
	end

	local pace = 1
	if held then
		pace = CarryMath.pace(held.weight, self.loot:strength(held))
		if workspace:GetServerTimeNow() < (held.node:GetAttribute("HeaveUntil") :: number? or 0) then
			pace = math.min(pace * Config.heave.boost, 1.35)
		end
	end
	humanoid.WalkSpeed = M.walk * pace * Upgrades.value(player, "Speed") / 100

	self.rider:step(dt)
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	if grounded then
		self:unwelcome(dt, root)
		if self.mode == "Thrown" then
			return
		end
		if self.fastest > M.knockSpeed then
			self.fastest = 0
			self:knockDown("fall")
			return
		end
		if self.airFor > 0.3 then
			self:touchDown(root, math.clamp(self.fastest / 110, 0, 1))
		end
		self.mode = "Free"
		self.airFor, self.fastest = 0, 0
		self.grip = math.min(100, self.grip + M.gripRegain * dt)
		-- Catch your breath after a slip, or you would hop at the wall forever without getting anywhere.
		if self.grip >= M.gripReady then
			self.slipped = false
		end
	else
		self.airFor += dt
		self.fastest = math.max(self.fastest, -root.AssemblyLinearVelocity.Y)
		if self.learning and root.AssemblyLinearVelocity.Y < -55 then
			self:jump()
		end
	end
	self:tryClimb(root, humanoid)
end

return Mover
