--!strict
-- What being hunted looks like: boulders with a shadow to run out of, and the giant shaking himself like a wet dog.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local Hud = require(script.Parent.Hud)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Look = require(ReplicatedStorage.Shared.Look)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local World = require(script.Parent.World)

local H = Config.hunt
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
local rgb = Color3.fromRGB

type Boulder = { part: BasePart, moss: BasePart, edge: CylinderHandleAdornment, fill: CylinderHandleAdornment, from: Vector3, at: Vector3, lands: number, mine: boolean, spin: CFrame }

local me = Players.LocalPlayer

local Hunt = {}

local body: GiantBody.GiantBody
local mover: Mover.Mover
local folder: Folder
local boulders: { Boulder } = {}
local lastTau = -1
local warned = 0

local function hoop(at: Vector3, color: Color3): CylinderHandleAdornment
	local made = Juice.hoop()
	made.CFrame = CFrame.lookAt(at, at + UP, Vector3.xAxis)
	made.Color3, made.Transparency, made.Visible = color, 0.15, true
	made.Height = 0.4
	return made
end

local function add(data: any)
	local at: Vector3 = data.at
	local ground = if at.Y < 12 then Vector3.new(at.X, 0.6, at.Z) else at
	local mine = data.who == me.UserId
	local part = Shapes.decor(Shapes.blob(Vector3.new(12, 10.5, 11.5), CFrame.new(data.from), rgb(132, 122, 158)), true)
	local moss = Shapes.decor(Shapes.blob(Vector3.new(10.5, 5, 10), CFrame.new(data.from), Look.MOSS_LIGHT), false)
	part.Parent, moss.Parent = folder, folder
	table.insert(boulders, {
		part = part, moss = moss, edge = hoop(ground, Look.CORAL), fill = hoop(ground, Look.CORAL), from = data.from, at = ground,
		lands = data.lands, mine = mine, spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0),
	})
	Fx.play("whoosh", 0.6, if mine then 1 else 0.4)
	if mine then
		Hud.popup("LOOK OUT!", Hud.CORAL, 58)
		Fx.play("bell", 1.7, 0.6)
	end
end

local function land(rock: Boulder)
	local root = mover.root
	local gap = if root then (if rock.at.Y < 12 and root.Position.Y < 16 then ((root.Position - rock.at) * FLAT).Magnitude else (root.Position - rock.at).Magnitude) else 999
	local close = math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - rock.at).Magnitude / 260, 0, 1)
	Fx.play("boom", 1.1, 1.3 * close)
	Fx.play("crash", 1.2, 0.9 * close)
	Fx.shake(0.75 * close)
	Juice.burst("dust", rock.at + UP * 2, 26)
	if gap > 34 then
		Juice.burst("bigdust", rock.at + UP * 2, 5) -- up close it would hide everything
	end
	Juice.burst("chips", rock.at + UP * 3, 26)
	Juice.ring(rock.at + UP * 0.4, UP, 60, rgb(255, 226, 190), 0.5)
	if not root or mover.mode == "Down" or mover.mode == "Held" or mover:bone() ~= nil or mover.dashing or ((root.Position - Island.BANK) * FLAT).Magnitude < Config.flea.safe then
		return
	end
	if gap < H.radius then
		mover:knockDown("boulder")
	elseif gap < H.near or rock.mine then
		if gap < H.near then
			Hud.popup("CLOSE!", Hud.GOLD, 60)
			Fx.play("bell", 1.3, 0.7)
			World.gasp()
		end
		if rock.mine then
			Net.event("Dodged"):FireServer()
		end
	end
end

-- He shakes. Hang on to a wall or you are off.
local function shake()
	Fx.play("roar", 1.5, 0.7)
	Fx.shake(1)
	Juice.burst("leaves", body.bones.Chest * Vector3.new(0, 30, -34), 50)
	Juice.burst("leaves", body.bones.Head * Vector3.new(0, 20, -30), 40)
	local root = mover.root
	local bone = mover:bone()
	if not root or not bone or mover.mode == "Held" or mover.mode == "Down" then
		return
	end
	if mover.mode == "Climb" then
		mover.grip = math.max(0, mover.grip - H.shakeGrip)
		Hud.popup("HELD ON!", Hud.GOLD, 54)
		Fx.play("squeak", 1.1, 0.8)
	else
		local out = (root.Position - body.bones.Pelvis.Position) * FLAT
		local away = if out.Magnitude > 1 then out.Unit else -Vector3.zAxis
		Hud.popup("SHAKEN OFF!", Hud.CORAL, 64)
		mover:throw(away * 74 + UP * 52, 0.9, true)
	end
end

function Hunt.start(giant: GiantBody.GiantBody, player: Mover.Mover)
	body, mover = giant, player
	folder = Instance.new("Folder")
	folder.Name = "Hunt"
	folder.Parent = workspace
	Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "boulder" then
			add(data)
		end
	end)
end

-- `tau` is seconds since he began to rise, or nil while he sleeps.
function Hunt.update(tau: number?)
	local now = workspace:GetServerTimeNow()
	for index = #boulders, 1, -1 do
		local rock = boulders[index]
		local s = 1 - (rock.lands - now) / H.flight
		if s >= 1 then
			land(rock)
			rock.part:Destroy()
			rock.moss:Destroy()
			rock.edge:Destroy()
			rock.fill:Destroy()
			table.remove(boulders, index)
			continue
		end
		s = math.max(0, s)
		-- Up in a high lob, down on the ring. The inner ring closes in as it falls.
		local flat = rock.from:Lerp(rock.at, s)
		local at = flat + UP * (4 * 70 * s * (1 - s))
		local turn = CFrame.new(at) * rock.spin * CFrame.Angles(s * 9, s * 4, 0)
		rock.part.CFrame = turn
		rock.moss.CFrame = turn * CFrame.new(0, 3.4, 0)
		rock.edge.Radius, rock.edge.InnerRadius = H.radius, H.radius - 0.9
		local inner = H.radius * (1 - s)
		rock.fill.Radius, rock.fill.InnerRadius = inner + 0.7, inner
		rock.edge.Transparency = if now % 0.24 < 0.12 then 0.05 else 0.35
	end

	if not tau then
		lastTau = -1
		return
	end
	for _, at in body.def.shakes do
		if lastTau < at - H.shakeWarning and tau >= at - H.shakeWarning then
			warned = at
			if mover:bone() then
				Hud.popup("HE'S GOING TO SHAKE! GRAB A WALL!", Hud.CORAL, 48)
				Fx.play("creak", 0.6, 1)
			end
		elseif lastTau < at and tau >= at then
			shake()
		end
	end
	if warned > 0 and tau < warned then
		Fx.shake(0.3)
	end
	lastTau = tau
end

return Hunt
