--!strict
-- The big golden padlocks hanging on every part of the giant you can't rob yet. The next one to open is the largest,
-- so there is always something to look up at. They burst when you reach the level.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local Juice = require(script.Parent.Juice)
local Kit = require(script.Parent.Kit)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Look = require(ReplicatedStorage.Shared.Look)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local LOCK = Vector3.new(7.06, 10, 3.56)

type Sign = { zone: Levels.Zone, part: BasePart, mesh: SpecialMesh, native: Vector3, gui: BillboardGui, word: TextLabel, open: boolean, size: number }

local me = Players.LocalPlayer

local ZoneView = {}

local signs: { Sign } = {}
local body: GiantBody.GiantBody
local ready = false

function ZoneView.start(giant: GiantBody.GiantBody)
	body = giant
	local folder = Instance.new("Folder")
	folder.Name = "ZoneView"
	for _, zone in Levels.zones do
		if zone.level <= 1 then
			continue
		end
		local part = Shapes.decor(Shapes.prop("Padlock", LOCK, CFrame.identity), false)
		part.Name = zone.key
		part.Transparency = 1
		local mesh = part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh
		local gui = Instance.new("BillboardGui")
		gui.AlwaysOnTop, gui.LightInfluence, gui.MaxDistance, gui.Enabled = true, 0, 620, false
		gui.DistanceLowerLimit = 60 -- stays a sensible size up close
		Kit.text(gui, string.upper(zone.name), 20, zone.color, { Size = UDim2.fromScale(1, 0.52), TextScaled = true })
		local word = Kit.text(gui, "LEVEL " .. zone.level, 20, Color3.new(1, 1, 1), { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.46), TextScaled = true })
		gui.Adornee, gui.Parent = part, part
		part.Parent = folder
		table.insert(signs, { zone = zone, part = part, mesh = mesh, native = mesh.Scale, gui = gui, word = word, open = false, size = 0 })
	end
	folder.Parent = workspace
end

function ZoneView.update(dt: number)
	if not me:GetAttribute("Loaded") then
		return
	end
	local level = Levels.of(me)
	local coming = Levels.nextZone(level)
	local now = os.clock()
	for index, sign in signs do
		local open = level >= sign.zone.level
		local next_ = coming == sign.zone
		if open and not sign.open then
			sign.open = true
			if ready then
				-- It bursts open where everyone looking up can see it.
				local at = sign.part.Position
				Juice.burst("confetti", at, 70)
				Juice.burst("sparkle", at, 60, sign.zone.color)
				Juice.ring(at, sign.part.CFrame.LookVector, 90, sign.zone.color, 0.9)
				Fx.play("boom", 1.4, 0.8)
				Fx.play("win", 0.9, 0.9)
			end
		end
		-- The next lock is big and swings; the ones after it wait their turn.
		local want = if open then 0 elseif next_ then 2 + math.sin(now * 2.2) * 0.12 else 0.95
		sign.size += (want - sign.size) * math.min(1, dt * 6)
		local shown = sign.size > 0.05
		sign.part.Transparency = if shown then 0 else 1
		sign.gui.Enabled = shown and not open
		if not shown then
			continue
		end
		local frame = body.bones[sign.zone.sign.bone] * sign.zone.sign.at
		local swing = math.sin(now * (if next_ then 2.6 else 1.3) + index) * (if next_ then 0.16 else 0.07)
		sign.part.CFrame = CFrame.new(frame + Vector3.new(0, math.sin(now * 1.6 + index) * 0.7, 0)) * CFrame.Angles(0, swing, swing * 0.6)
		sign.mesh.Scale = sign.native * sign.size
		local wide = if next_ then 30 else 15
		sign.gui.Size = UDim2.fromScale(wide, wide * 0.36)
		sign.gui.StudsOffsetWorldSpace = Vector3.new(0, 5.2 * sign.size + wide * 0.2, 0)
		sign.word.TextColor3 = if next_ then Look.GOLD else Color3.new(1, 1, 1)
	end
	ready = true
end

return ZoneView
