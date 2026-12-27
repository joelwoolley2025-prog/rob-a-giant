--!strict
-- Draws and runs the fleas that chase whoever robbed their home. The server says when they wake, who they want and when
-- they give up. Each screen hops them along for itself, and only the player being chased decides that they were caught.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Mover = require(script.Parent.Mover)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local F = Config.flea
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
local SIZE = Vector3.new(3.4, 4.5, 3.6)
local HOP, HIGH = 0.42, 3.4 -- seconds a hop takes, and how high it goes
local IN_AIR = 1.35 -- they spring further after someone who is flying

type Flea = { part: BasePart, at: Vector3, phase: number, side: Vector3, facing: Vector3, landed: number }
type Swarm = { node: Instance, fleas: { Flea }, lost: boolean, warned: boolean, hunting: boolean }

local me = Players.LocalPlayer

local Fleas = {}
Fleas.gap = math.huge -- how close the nearest one after this player is

local folder: Folder
local mover: Mover.Mover
local swarms: { [Instance]: Swarm } = {}

local function add(node: Instance)
	local from = node:GetAttribute("From") :: Vector3
	local fleas = {}
	local count = node:GetAttribute("Count") :: number
	for index = 1, count do
		local angle = index / count * math.pi * 2
		local side = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (if count > 1 then 2.6 + count * 0.35 else 0)
		local part = Shapes.decor(Shapes.prop("Flea", SIZE, CFrame.new(from)), true)
		part.Parent = folder
		table.insert(fleas, { part = part, at = from, phase = index * 0.37, side = side, facing = -Vector3.zAxis, landed = 0 })
	end
	swarms[node] = { node = node, fleas = fleas, lost = false, warned = false, hunting = false }
	Juice.burst("chips", from, 20)
end

local function remove(node: Instance)
	local swarm = swarms[node]
	if swarm then
		swarms[node] = nil
		for _, flea in swarm.fleas do
			if flea.part.Transparency < 1 then
				Juice.burst("dust", flea.part.Position, 5)
			end
			flea.part:Destroy()
		end
	end
end

function Fleas.start(player: Mover.Mover)
	mover = player
	folder = Instance.new("Folder")
	folder.Name = "FleaView"
	folder.Parent = workspace
	local source = ReplicatedStorage:WaitForChild("Fleas")
	source.ChildAdded:Connect(add)
	source.ChildRemoved:Connect(remove)
	for _, node in source:GetChildren() do
		add(node)
	end
end

local function rootOf(userId: number): BasePart?
	local who = Players:GetPlayerByUserId(userId)
	local character = who and who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The camp's lanterns keep them off: they stop at the edge of the light.
local function keepOut(at: Vector3): Vector3
	local out = (at - Island.BANK) * FLAT
	if out.Magnitude < F.safe and out.Magnitude > 0.01 then
		local edge = Island.BANK * FLAT + out.Unit * F.safe
		return Vector3.new(edge.X, at.Y, edge.Z)
	end
	return at
end

function Fleas.step(dt: number)
	local clock = workspace:GetServerTimeNow()
	local now = os.clock()
	Fleas.gap = math.huge
	for node, swarm in swarms do
		local target = node:GetAttribute("Target") :: number
		local born = node:GetAttribute("Born") :: number
		local speed = node:GetAttribute("Speed") :: number
		local mine = target == me.UserId
		local root = if target ~= 0 then rootOf(target) else nil
		local who = if target ~= 0 then Players:GetPlayerByUserId(target) else nil
		if who and Boosts.on(who, "Spray") then
			root = nil
		end
		local awake = clock - born >= F.wakes
		if mine and not swarm.warned then
			swarm.warned = true
			Hud.popup("FLEAS! BONK THEM!", Hud.CORAL, 50)
			Fx.play("squeak", 1.7, 0.8)
			Fx.play("bell", 1.6, 0.6)
		end
		if awake and not swarm.hunting then
			swarm.hunting = true
			if mine then
				Fx.play("doll", 1.7, 0.7)
			end
		end

		-- Squashed: whichever is nearest its victim goes pop.
		local left = node:GetAttribute("Count") :: number
		while #swarm.fleas > left and #swarm.fleas > 0 do
			local flat = table.remove(swarm.fleas) :: Flea
			Juice.burst("star", flat.part.Position, 12)
			Juice.burst("splash", flat.part.Position, 10)
			Fx.play("squeak", 0.6, 0.8)
			flat.part:Destroy()
		end

		local flying = root ~= nil and root.AssemblyLinearVelocity.Y < -4 and mine and mover.mode == "Glide"
		local pace = speed * (if flying then IN_AIR else 1)
		for _, flea in swarm.fleas do
			local to: Vector3? = if root and awake and not swarm.lost then root.Position - UP * 1.4 else nil
			if to then
				local gap = to - flea.at
				if mine then
					Fleas.gap = math.min(Fleas.gap, gap.Magnitude)
				end
				-- Fan out on the way in, close up for the bite.
				local aim = gap + flea.side * math.clamp(gap.Magnitude / 14, 0, 1)
				if aim.Magnitude > 0.1 then
					flea.at = keepOut(flea.at + aim.Unit * math.min(pace * dt, aim.Magnitude))
					local face = aim * FLAT
					flea.facing = if face.Magnitude > 0.1 then flea.facing:Lerp(face.Unit, math.min(1, dt * 9)) else flea.facing
				end
				if mine and gap.Magnitude > F.losesYou then
					swarm.lost = true
					Hud.popup("You lost the fleas!", Hud.GOLD, 36)
				elseif mine and gap.Magnitude < F.bite and mover.mode ~= "Down" and mover:hurt("flea", flea.at) then
					swarm.lost = true
					Fx.play("squeak", 0.8, 1)
				end
			end
			local s = (now / HOP + flea.phase) % 1
			local hop = 4 * s * (1 - s)
			local high = if awake then HIGH else HIGH * 0.5
			if s < flea.landed and mine and to then
				Juice.burst("dust", flea.at - UP, 2)
				local near = math.clamp(1 - (flea.at - workspace.CurrentCamera.CFrame.Position).Magnitude / 70, 0, 1)
				Fx.play("swish", 1.9, 0.35 * near)
			end
			flea.landed = s
			-- Long and thin in the air, squashed flat as it lands.
			local stretch = 0.78 + hop * 0.4
			local mesh = flea.part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh
			mesh.Scale = Vector3.new(1 / math.sqrt(stretch), stretch, 1 / math.sqrt(stretch)) * 0.9
			local side = if to then Vector3.zero else flea.side
			flea.part.CFrame = CFrame.lookAlong(flea.at + side + UP * (hop * high + 1), if flea.facing.Magnitude > 0.05 then flea.facing else -Vector3.zAxis)
			flea.part.Transparency = if swarm.lost then 1 else 0
		end
	end
end

-- The ones close enough to bonk.
function Fleas.near(from: Vector3, reach: number): { { id: string, part: BasePart } }
	local list = {}
	for node, swarm in swarms do
		if swarm.hunting and not swarm.lost then
			for _, flea in swarm.fleas do
				if (flea.at - from).Magnitude < reach * 0.6 then
					table.insert(list, { id = node.Name, part = flea.part })
				end
			end
		end
	end
	return list
end

-- Whether this player should be running right now.
function Fleas.chasing(): boolean
	return Fleas.gap < F.losesYou
end

return Fleas
