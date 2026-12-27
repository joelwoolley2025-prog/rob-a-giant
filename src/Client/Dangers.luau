--!strict
-- Everything he does that can hurt you, seen coming: a ring on the ground that closes as the blow falls, the wave that
-- runs out from it, and boulders. This screen decides whether its own player was hit, so nobody is ever hit by something
-- they had already dodged.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantActs = require(ReplicatedStorage.Shared.Giant.GiantActs)
local GiantBody = require(script.Parent.GiantBody)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Hud = require(script.Parent.Hud)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Look = require(ReplicatedStorage.Shared.Look)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local World = require(script.Parent.World)

local H, B = Config.hit, Config.boulder
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
local rgb = Color3.fromRGB
local WARN = 1.5 -- seconds of warning the rings give, when there is that much

type Warning = { hit: GiantActs.Hit, radius: number, from: number, edge: CylinderHandleAdornment, fill: CylinderHandleAdornment }
type Wave = { at: Vector3, born: number, reach: number, was: number, hoop: CylinderHandleAdornment, foam: CylinderHandleAdornment }
export type Boulder = {
	id: number, part: BasePart, moss: BasePart, edge: CylinderHandleAdornment, fill: CylinderHandleAdornment, glow: Highlight,
	from: Vector3, at: Vector3, lands: number, flight: number, mine: boolean, spin: CFrame, landed: boolean, goes: number,
	back: { from: Vector3, lands: number, flight: number, who: number }?,
}

local me = Players.LocalPlayer

local Dangers = {}
Dangers.boulders = {} :: { [number]: Boulder }

local body: GiantBody.GiantBody
local mover: Mover.Mover
local folder: Folder
local warnings: { Warning } = {}
local waves: { Wave } = {}
local lastAct = -1
type Swat = { from: number, ends: number, began: number, side: string, hit: boolean }
local swat: Swat? = nil
local handParts: { [string]: { { part: BasePart, color: Color3 } } } = { L = {}, R = {} }
local shakeAt = 0
local shakeEnds = 0
local shaken = true

local NAMES = { stomp = "SQUASHED!", step = "KICKED!", slam = "FLATTENED!", leap = "PANCAKED!", wave = "WHOOPS!", boulder = "BONKED!", swat = "SWATTED!" }
Dangers.NAMES = NAMES

local function hoop(at: Vector3, color: Color3, tall: number?): CylinderHandleAdornment
	local made = Juice.hoop()
	made.CFrame = CFrame.lookAt(at, at + UP, Vector3.xAxis)
	made.Color3, made.Transparency, made.Visible = color, 0.15, true
	made.Height = tall or 0.4
	return made
end

-- How far this player is from a spot on the ground, or nil if nothing on the ground can touch them.
local function gapTo(at: Vector3): number?
	local root = mover.root
	if not root or mover.mode == "Down" or mover.dashing or mover:bone() ~= nil then
		return nil
	end
	if ((root.Position - Island.BANK) * FLAT).Magnitude < H.safe then
		return nil
	end
	return ((root.Position - at) * FLAT).Magnitude
end

local function close()
	Hud.popup("CLOSE!", Hud.GOLD, 56)
	Fx.play("bell", 1.3, 0.6)
	World.gasp()
end

-- How much of a bang something is from here
local function loudness(at: Vector3, reach: number): number
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / reach, 0, 1)
end

local function wave(at: Vector3, reach: number)
	table.insert(waves, { at = at, born = os.clock(), reach = reach, was = 0, hoop = hoop(at + UP * 1.4, rgb(255, 176, 92), 2.8), foam = hoop(at + UP * 3, rgb(255, 244, 214), 0.5) })
end

local function land(warning: Warning)
	local hit = warning.hit
	local at, kind = hit.where, hit.kind
	local near = loudness(at, 330)
	if kind == "step" then
		Fx.play("boom", 1.3, 0.75 * near)
		Fx.shake(0.42 * near)
		Juice.burst("dust", at + UP * 2, 18)
		Juice.ring(at, UP, H.step * 2.4, rgb(255, 226, 190), 0.45)
	else
		Fx.play("boom", if kind == "leap" then 0.6 else 0.8, 1.7 * near)
		Fx.play("crash", 0.85, 1.1 * near)
		Fx.shake(math.max(0.35, near))
		Fx.punch(-5 * near)
		Juice.burst("bigdust", at + UP * 3, if kind == "leap" then 40 else 24)
		Juice.burst("chips", at + UP * 3, 24)
		Juice.ring(at + UP, UP, warning.radius * 3, Color3.new(1, 1, 1), 0.5)
		if kind ~= "topple" then
			wave(at, (H.waveReach :: any)[kind])
		end
	end
	local root = mover.root
	local gap = gapTo(at)
	if not root or not gap or root.Position.Y > 17 then
		return
	end
	if kind == "topple" then
		if gap < 150 then
			mover:throw(UP * 56 + (root.Position - at) * FLAT * 0.12, 0.35, false) -- the whole island jumps
		end
	elseif gap < warning.radius then
		mover:hurt(kind, at)
	elseif gap < warning.radius + H.close and kind ~= "step" then
		close()
	end
end

local function watch(act: GiantTypes.Act)
	for index = #warnings, 1, -1 do
		-- Whatever he was about to do, he isn't doing it any more.
		local old = table.remove(warnings, index) :: Warning
		old.edge:Destroy()
		old.fill:Destroy()
	end
	local now = workspace:GetServerTimeNow()
	for _, hit in GiantActs.hits(body.def, act, GiantPose.solve) do
		if hit.at < now - 0.1 then
			continue
		end
		local radius = if hit.kind == "topple" then 70 else (H :: any)[hit.kind]
		local color = if hit.kind == "topple" then Look.GOLD else Look.CORAL
		table.insert(warnings, {
			hit = hit, radius = radius, from = math.max(act.start, hit.at - (if hit.kind == "step" then 0.75 else WARN)),
			edge = hoop(hit.where, color), fill = hoop(hit.where, color),
		})
	end
	if string.sub(act.kind, 1, 4) == "Swat" then
		local root = mover.root
		swat = { from = act.start + GiantActs.length(act.kind, act.pace) - 1.25, ends = act.start + GiantActs.length(act.kind, act.pace) - 0.85, side = if act.side > 0 then "R" else "L", began = act.start, hit = false }
		if root and root.Position.Y > 24 and (root.Position - body.bones.Belly.Position).Magnitude < 210 then
			Hud.popup("SWAT! DODGE!", Hud.CORAL, 50)
			Fx.play("whoosh", 0.5, 1)
		end
	end
	if act.kind == "Shake" then
		shakeAt, shaken = act.start + GiantActs.length("Shake", act.pace) - 2, false
		shakeEnds = shakeAt + 1.3
		local root = mover.root
		if root and root.Position.Y > 24 and (root.Position - body.bones.Belly.Position).Magnitude < 230 then
			Hud.popup("HE'S GOING TO SHAKE! LET GO OR GRAB A WALL!", Hud.CORAL, 44)
			Fx.play("creak", 0.6, 1)
		end
	end
end

-- In the middle of a shake there is no hitting him: anyone who tries is flung.
function Dangers.shaking(): boolean
	local now = workspace:GetServerTimeNow()
	return now >= shakeAt and now < shakeEnds
end

Dangers.flung = 0 -- for the lab
function Dangers.fling()
	local root = mover.root
	if root then
		Dangers.flung += 1
		local out = (root.Position - body.bones.Pelvis.Position) * FLAT
		local away = if out.Magnitude > 1 then out.Unit else -Vector3.zAxis
		Hud.popup("SHAKEN OFF!", Hud.CORAL, 60)
		Fx.play("doll", 1, 0.8)
		mover:throw(away * 74 + UP * 52, 0.8, true)
	end
end

-- He shakes like a wet dog. Hang on to a wall or you are off.
local function shake()
	Fx.play("roar", 1.5, 0.6)
	Juice.burst("leaves", body.bones.Chest * Vector3.new(0, 30, -34), 50)
	Juice.burst("leaves", body.bones.Head * Vector3.new(0, 20, -30), 40)
	local root = mover.root
	if not root or not mover:bone() or mover.mode == "Down" then
		return
	end
	Fx.shake(1)
	if mover.mode == "Climb" then
		mover.grip = math.max(0, mover.grip - Config.shake.grip)
		Hud.popup("HELD ON!", Hud.GOLD, 54)
		Fx.play("squeak", 1.1, 0.8)
	else
		Dangers.fling()
	end
end

-- His open hand goes red while he winds up, then comes across. It gets you in the air, on him, anywhere but in a dodge.
local function drawSwat(now: number)
	local blow = swat
	if not blow then
		return
	end
	local over = now > blow.ends
	for _, each in handParts[blow.side] do
		each.part.Color = if over then each.color else each.color:Lerp(rgb(255, 40, 60), 0.45 + 0.4 * math.sin(now * 22))
	end
	if over then
		swat = nil
		return
	end
	local root = mover.root
	if now < blow.from or blow.hit or not root or mover.dashing or mover.mode == "Down" then
		return
	end
	local palm = body.bones["Hand" .. blow.side] * Vector3.new(0, 4, -26)
	local gap = (root.Position - palm).Magnitude
	if gap < H.swat then
		blow.hit = true
		if mover:hurt("swat", palm + (palm - body.bones.Chest.Position) * FLAT) then
			Fx.play("crash", 1.3, 0.8)
		elseif os.clock() < mover.safeUntil then
			close()
		end
	end
end

-- Boulders ------------------------------------------------------------------------------------------------------------------
local function addBoulder(data: any)
	local mine = data.who == me.UserId
	local part = Shapes.decor(Shapes.blob(Vector3.new(12, 10.5, 11.5), CFrame.new(data.from), rgb(132, 122, 158)), true)
	local moss = Shapes.decor(Shapes.blob(Vector3.new(10.5, 5, 10), CFrame.new(data.from), Look.MOSS_LIGHT), false)
	part.Parent, moss.Parent = folder, folder
	local glow = Instance.new("Highlight")
	glow.FillColor, glow.FillTransparency, glow.OutlineColor = Look.GOLD, 0.75, Look.GOLD
	glow.Enabled, glow.Adornee, glow.Parent = false, part, part
	Dangers.boulders[data.id] = {
		id = data.id, part = part, moss = moss, edge = hoop(data.at, Look.CORAL), fill = hoop(data.at, Look.CORAL), glow = glow,
		from = data.from, at = data.at, lands = data.lands, flight = data.flight, mine = mine,
		spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0), landed = false, goes = data.lands + B.rests, back = nil,
	}
	Fx.play("whoosh", 0.6, if mine then 1 else 0.4)
	if mine then
		Hud.popup("LOOK OUT!", Hud.CORAL, 52)
		Fx.play("bell", 1.7, 0.6)
	end
end

local function dropBoulder(rock: Boulder)
	Dangers.boulders[rock.id] = nil
	rock.part:Destroy()
	rock.moss:Destroy()
	rock.edge:Destroy()
	rock.fill:Destroy()
end

local function landBoulder(rock: Boulder)
	rock.landed = true
	rock.edge.Visible, rock.fill.Visible = false, false
	rock.glow.Enabled = true
	local near = loudness(rock.at, 260)
	Fx.play("boom", 1.1, 1.2 * near)
	Fx.play("crash", 1.2, 0.8 * near)
	Fx.shake(0.7 * near)
	Juice.burst("dust", rock.at + UP * 2, 22)
	Juice.burst("chips", rock.at + UP * 3, 20)
	Juice.ring(rock.at + UP * 0.4, UP, 60, rgb(255, 226, 190), 0.5)
	local root, gap = mover.root, gapTo(rock.at)
	if root and gap and root.Position.Y < 17 then
		if gap < B.radius then
			mover:hurt("boulder", rock.at)
		elseif gap < B.near then
			close()
		end
	end
end

-- Straight back where it came from
local function sendBack(data: any)
	local rock = Dangers.boulders[data.id]
	if rock then
		rock.back = { from = data.from, lands = data.lands, flight = data.flight, who = data.who }
		rock.glow.Enabled = false
		rock.edge.Visible, rock.fill.Visible = false, false
		Fx.play("whoosh", 1.2, 1)
	end
end

local function drawBoulders(now: number)
	for _, rock in Dangers.boulders do
		local back = rock.back
		if back then
			local s = 1 - (back.lands - now) / back.flight
			local nose = body.bones.Head * Vector3.new(0, 26, -46)
			if s >= 1 then
				Fx.play("boom", 1.2, 1.4 * loudness(nose, 500))
				Fx.play("doll", 0.6, 0.9)
				Fx.shake(0.5)
				Juice.burst("chips", nose, 40)
				Juice.burst("star", nose, 30)
				Juice.ring(nose, body.bones.Head.LookVector, 90, Look.GOLD, 0.6)
				Juice.float(nose + UP * 22, "BULLSEYE!", Look.GOLD, 9, 20, 1.6)
				if back.who == me.UserId then
					Hud.popup("BULLSEYE!", Hud.GOLD, 74)
					Fx.chime(4, 6)
				end
				dropBoulder(rock)
				continue
			end
			s = math.max(0, s)
			local at = back.from:Lerp(nose, s) + UP * (4 * 26 * s * (1 - s))
			rock.part.CFrame = CFrame.new(at) * rock.spin * CFrame.Angles(s * 16, s * 7, 0)
			rock.moss.CFrame = rock.part.CFrame * CFrame.new(0, 3.4, 0)
			continue
		end
		if now > rock.goes then
			Juice.burst("dust", rock.at + UP * 4, 14)
			dropBoulder(rock)
			continue
		end
		local s = 1 - (rock.lands - now) / rock.flight
		if s >= 1 then
			if not rock.landed then
				landBoulder(rock)
			end
			-- Rocking on the spot, begging to be hit
			local rest = CFrame.new(rock.at + UP * 4.6) * rock.spin.Rotation * CFrame.Angles(math.sin(now * 5) * 0.06, 0, math.cos(now * 4) * 0.06)
			rock.part.CFrame = rest
			rock.moss.CFrame = rest * CFrame.new(0, 3.4, 0)
			rock.glow.FillTransparency = if rock.goes - now < 1.5 and now % 0.2 < 0.1 then 1 else 0.7 + math.sin(now * 8) * 0.15
			continue
		end
		s = math.max(0, s)
		-- Up in a high lob, down on the ring. The inner ring closes in as it falls.
		local turn = CFrame.new(rock.from:Lerp(rock.at + UP * 4, s) + UP * (4 * 62 * s * (1 - s))) * rock.spin * CFrame.Angles(s * 9, s * 4, 0)
		rock.part.CFrame = turn
		rock.moss.CFrame = turn * CFrame.new(0, 3.4, 0)
		rock.edge.Radius, rock.edge.InnerRadius = B.radius, B.radius - 0.9
		local inner = B.radius * (1 - s)
		rock.fill.Radius, rock.fill.InnerRadius = inner + 0.7, inner
		rock.edge.Transparency = if now % 0.24 < 0.12 then 0.05 else 0.35
	end
end

function Dangers.start(giant: GiantBody.GiantBody, player: Mover.Mover)
	body, mover = giant, player
	folder = Instance.new("Folder")
	folder.Name = "Dangers"
	folder.Parent = workspace
	for index, spec in giant.def.parts do
		if string.sub(spec.bone, 1, 4) == "Hand" then
			table.insert(handParts[string.sub(spec.bone, 5)], { part = giant.parts[index], color = spec.color })
		end
	end
	Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "boulder" then
			addBoulder(data)
		elseif kind == "boulderBack" then
			sendBack(data)
		end
	end)
end

-- What is about to happen to somebody standing here: "ring" for a blow, "wave" for something to jump. For the lab bot.
function Dangers.soon(at: Vector3): { string }
	local list = {}
	local now = workspace:GetServerTimeNow()
	for _, warning in warnings do
		if warning.hit.at - now < 0.5 and ((at - warning.hit.where) * FLAT).Magnitude < warning.radius then
			table.insert(list, "ring")
		end
	end
	if swat and not swat.hit and now > swat.from - 0.12 and at.Y > 24 then
		table.insert(list, "ring")
	end
	for _, rock in Dangers.boulders do
		if not rock.landed and rock.lands - now < 0.5 and ((at - rock.at) * FLAT).Magnitude < B.radius then
			table.insert(list, "ring")
		end
	end
	for _, each in waves do
		local ahead = ((at - each.at) * FLAT).Magnitude - (os.clock() - each.born) * H.waveSpeed
		if ahead > 0 and ahead < 22 then
			table.insert(list, "wave")
		end
	end
	return list
end

function Dangers.update(cycle: GiantTypes.Cycle)
	local now = workspace:GetServerTimeNow()
	if cycle.act.start ~= lastAct then
		lastAct = cycle.act.start
		watch(cycle.act)
	end
	for index = #warnings, 1, -1 do
		local warning = warnings[index]
		if now >= warning.hit.at then
			land(warning)
			warning.edge:Destroy()
			warning.fill:Destroy()
			table.remove(warnings, index)
			continue
		end
		local shown = now >= warning.from
		warning.edge.Visible, warning.fill.Visible = shown, shown
		if shown then
			local s = (now - warning.from) / math.max(warning.hit.at - warning.from, 0.01)
			local step = warning.hit.kind == "step"
			warning.edge.Radius, warning.edge.InnerRadius = warning.radius, warning.radius - (if step then 0.8 else 1.6)
			local inner = warning.radius * (1 - s)
			warning.fill.Radius, warning.fill.InnerRadius = inner + (if step then 0.5 else 1.1), inner
			warning.edge.Transparency = if step then 0.45 elseif now % 0.22 < 0.11 then 0.05 else 0.35
			warning.fill.Transparency = if step then 0.5 else 0.2
		end
	end
	for index = #waves, 1, -1 do
		local each = waves[index]
		local reach = (os.clock() - each.born) * H.waveSpeed
		if reach > each.reach then
			each.hoop:Destroy()
			each.foam:Destroy()
			table.remove(waves, index)
			continue
		end
		local faint = 0.1 + 0.7 * (reach / each.reach) ^ 2
		each.hoop.Radius, each.hoop.InnerRadius, each.hoop.Transparency = reach, math.max(0, reach - 2.2), faint
		each.foam.Radius, each.foam.InnerRadius, each.foam.Transparency = reach, math.max(0, reach - 1), faint
		local root, gap = mover.root, gapTo(each.at)
		if root and gap and gap <= reach and gap > each.was then
			-- It has just run under this player. Were their feet off the ground?
			if root.Position.Y - 3 < H.waveHigh then
				if gap > 12 then
					mover:hurt("wave", each.at)
				end
			elseif root.Position.Y < 14 and gap > 20 then
				Juice.float(root.Position + UP * 4, "Jumped it!", Look.GOLD, 1.1, 5, 0.9)
				Fx.play("note", 1.7, 0.6)
			end
		end
		each.was = reach
	end
	if not shaken and now >= shakeAt then
		shaken = true
		if cycle.act.kind == "Shake" then
			shake()
		end
	end
	drawSwat(now)
	drawBoulders(now)
end

return Dangers
