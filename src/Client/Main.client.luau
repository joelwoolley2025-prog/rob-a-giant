--!strict
-- Runs the game on this client: poses the giant, moves the player, draws the loot and reacts to what happens.

if not game:IsLoaded() then
	game.Loaded:Wait()
end
while not workspace:GetAttribute("GameReady") do
	if workspace:GetAttribute("LabProbe") then
		return
	end
	task.wait()
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage.Client
local Beat = require(ReplicatedStorage.Shared.Beat)
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(Client.Fx)
local GiantBody = require(Client.GiantBody)
local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local Hud = require(Client.Hud)
local Interact = require(Client.Interact)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local LootView = require(Client.LootView)
local Mossback = require(ReplicatedStorage.Shared.Giant.Mossback)
local Mover = require(Client.Mover)
local Net = require(ReplicatedStorage.Shared.Net)
local RemoteRiders = require(Client.RemoteRiders)

local PAD = Vector3.new(34, 0.5, -205)
local CAMP_SPAWN = CFrame.lookAt(Vector3.new(-14, 4, -222), Vector3.new(0, 60, 0))

local me = Players.LocalPlayer
local serverNow = function(): number
	return workspace:GetServerTimeNow()
end

local body = GiantBody.new(Mossback)
body:apply(GiantPose.evaluate(Mossback, GiantCycle.read(), serverNow()))
Hud.start()
local loot = LootView.new(body)
local mover = Mover.new(body, loot)
local riders = RemoteRiders.new(body)
local interact = Interact.new(body, loot, mover)

if RunService:IsStudio() then
	_G.RobAGiant = { mover = mover, loot = loot, interact = interact } -- for the lab bot
end

local lids: { BasePart } = {}
for _, part in body.parts do
	if string.sub(part.Name, 1, 3) == "Lid" then
		table.insert(lids, part)
	end
end

local function isUp(): boolean
	local cycle = GiantCycle.read()
	return cycle.phase == "Awake" and serverNow() >= cycle.start
end

-- The first thing a new player sees: the whole giant and its crown, then down into its palm.
local revealed = false
local function reveal(behind: CFrame)
	local camera = workspace.CurrentCamera
	if revealed then
		camera.CFrame = behind
		return
	end
	revealed = true
	local from = CFrame.lookAt(Vector3.new(-96, 96, -232), Vector3.new(-6, 112, -20))
	camera.CameraType = Enum.CameraType.Scriptable
	local began = os.clock()
	while os.clock() - began < 3.4 do
		local s = math.clamp((os.clock() - began - 1.2) / 2.2, 0, 1)
		camera.CFrame = from:Lerp(behind, s * s * (3 - 2 * s))
		RunService.PreRender:Wait()
	end
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = behind
end
local function spawnIn()
	local character = me.Character or me.CharacterAdded:Wait()
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Humanoid")
	mover:step(0, isUp())
	if GiantCycle.read().phase == "Awake" then
		mover:place(CAMP_SPAWN)
	else
		-- Start in the open palm, looking up at the whole giant and its crown.
		local spot = Mossback.spawnAt
		local at = body.bones[spot.bone] * spot.at + Vector3.new(0, 3.2, 0)
		local crown = body.bones.Head * Vector3.new(0, 66, 0)
		local flat = (crown - at) * Vector3.new(1, 0, 1)
		mover:place(CFrame.lookAlong(at, flat.Unit))
		local eye = at - flat.Unit * 14 + Vector3.new(0, 4, 0)
		reveal(CFrame.lookAt(eye, eye + flat.Unit * 40 + Vector3.new(0, 16, 0)))
	end
end
me.CharacterAdded:Connect(function()
	task.wait()
	spawnIn()
end)
if me.Character then
	task.spawn(spawnIn)
end

mover.onDown = function(why)
	if why == "return" then
		mover:place(CAMP_SPAWN)
	elseif why == "stomp" then
		Hud.popup("SQUASHED!", Hud.CORAL)
	else
		Hud.popup("SPLAT!", Hud.CORAL)
	end
end

-- Things that happen at set moments of the wake
local lastTau = -1
local function wakeMoments(tau: number)
	local root = mover.root
	for _, at in Mossback.stomps do
		if lastTau < at and tau >= at then
			local foot = body.bones.FootR.Position
			local gap = root and ((root.Position - foot) * Vector3.new(1, 0, 1)).Magnitude or 999
			Fx.play("boom", 0.55, math.clamp(1.8 - gap / 200, 0.3, 1.6))
			Fx.shake(math.clamp(1.25 - gap / 260, 0.25, 1))
			if root and root.Position.Y < 9 and mover:bone() == nil then
				if gap < Config.stomp.knock then
					mover:knockDown("stomp")
				elseif gap < Config.stomp.near then
					Hud.popup("CLOSE!", Hud.GOLD, 56)
					mover:throw(((root.Position - foot) * Vector3.new(1, 0, 1)).Unit * 24 + Vector3.new(0, 44, 0), 0.4, false)
				end
			end
		end
	end
	if lastTau < 0 and tau >= 0 then
		Hud.popup("IT'S AWAKE!", Hud.CORAL, 60)
		Fx.play("boom", 0.4, 1.6)
	elseif lastTau < Mossback.wake[4].at and tau >= Mossback.wake[4].at then
		Hud.popup("Bank now: double pay!", Hud.GOLD, 44)
	end
	if tau > 0 and tau < 10 then
		Fx.shake(0.3)
	end
	lastTau = tau
end

RunService.PreSimulation:Connect(function(dt)
	body:apply(GiantPose.evaluate(Mossback, GiantCycle.read(), serverNow()))
	mover:step(dt, isUp())
	riders:send(dt, mover:bone())
end)

local lastBeat = 0
local banked = 0

local function helpLine(up: boolean, phase: string): string
	local held = loot:mine()
	local coins = me:GetAttribute("Coins") :: number? or 0
	if phase == "Awake" then
		return if held then "Get it to the light for double pay" elseif up then "The Crown Jewel is loose. Watch the feet!" else ""
	elseif held then
		if banked == 0 then
			local high = mover.root and mover.root.Position.Y > 25
			return if high then "Jump off! Glide to the light" else "Carry it to the light"
		end
		return if held.def.weight >= 2 then "Press HEAVE when the ring closes" else ""
	elseif banked == 0 then
		return if interact.target then "Hold, then let go when the ring closes" else "Take the big gold coin"
	elseif coins >= (me:GetAttribute("StrengthCost") :: number? or math.huge) and coins < 400 then
		return "Buy strength at the round pad by the light"
	elseif banked < 3 then
		return "Walk into any part of the giant to climb it"
	elseif banked < 6 then
		return "Feeling brave? Pull its nose hair on the beat"
	end
	return ""
end

RunService.PreRender:Connect(function(dt)
	riders:render()
	loot:render()
	local cycle = GiantCycle.read()
	local now = serverNow()
	local up = isUp()
	local slept = now - (ReplicatedStorage:GetAttribute("SleptAt") :: number? or now)
	interact:update(up, slept, PAD)

	-- Snore, and a soft tick on the half beat for anyone hauling
	local period = Mossback.snorePeriod
	local rising = (now % period) / period < 0.6
	Fx.snore(GiantPose.breath(Mossback, now), rising, if cycle.phase == "Awake" then 0 elseif cycle.phase == "Stirring" then 0.35 else 0.55)
	local beat = math.floor((now - 0.6 * period) / (period / 2))
	if beat ~= lastBeat then
		lastBeat = beat
		if beat % 2 == 0 and cycle.phase ~= "Awake" then
			Fx.play("land", 0.4, 0.9)
		else
			Fx.play("land", 0.75, if loot:mine() or interact.atHair then 0.7 else 0.12)
		end
	end

	if cycle.phase == "Awake" then
		wakeMoments(now - cycle.start)
	else
		lastTau = -1
	end
	local open = if up then 1 else 0
	local twitch = if cycle.phase == "Stirring" and math.noise(now * 3) > 0.15 then 1 else 0
	for index, lid in lids do
		lid.Transparency = if index == 1 then math.max(open, twitch) else open
	end

	-- Step back far enough to see over whatever you are carrying.
	local held = loot:mine()
	local wide = if held then 13 + math.max(held.def.size.X, held.def.size.Z) * 1.1 else 0.5
	me.CameraMinZoomDistance = if held then math.max(me.CameraMinZoomDistance, 8) + (wide - math.max(me.CameraMinZoomDistance, 8)) * math.min(1, dt * 5) else 0.5

	Hud.noise(ReplicatedStorage:GetAttribute("Noise") :: number? or 0, cycle.phase, up)
	Hud.coins(me:GetAttribute("Coins") :: number? or 0)
	Hud.grip(mover.grip, mover.grip < 99)
	if RunService:IsStudio() then
		me:SetAttribute("LabMode", mover.mode .. " " .. (mover:bone() or "-") .. " " .. math.round(mover.grip))
	end
	Hud.hint(helpLine(up, cycle.phase))
	Hud.update(dt)
	Fx.update(dt, mover.humanoid)
end)

local function nameOf(userId: number): string
	local who = Players:GetPlayerByUserId(userId)
	return if who then who.DisplayName else "Someone"
end

local function mineIs(id: string): boolean
	local held = loot:mine()
	return held ~= nil and held.id == id
end

local reactions: { [string]: (any) -> () } = {
	heave = function(data)
		if mineIs(data.id) then
			Hud.popup(if data.streak > 1 then "HEAVE x" .. data.streak else "HEAVE!", Hud.GOLD, 40 + math.min(data.streak, 6) * 3)
			Fx.chime(math.min(data.streak, 6), 2)
			Fx.shake(0.45)
		end
	end,
	bank = function(data)
		local mine = table.find(data.who, me.UserId) ~= nil
		if mine then
			banked += 1
			mover.learning = false
			Hud.popup("+" .. data.each .. (if data.double then " DOUBLE!" else ""), Hud.GOLD, 56)
			if #data.who > 1 then
				Hud.popup("Crew bonus!", Hud.CREAM, 30)
			end
			Fx.chime(math.min(banked, 5), 5)
			Fx.shake(0.5)
		elseif LootDefs[data.kind].value >= 500 then
			Hud.popup(nameOf(data.who[1]) .. " banked " .. LootDefs[data.kind].name, Hud.CREAM, 28)
		end
	end,
	goblin = function(data)
		if data.who == me.UserId then
			Hud.popup("Your goblin helps!", Hud.CREAM, 28)
			Fx.play("squeak", 2.2, 0.4)
		end
	end,
	bought = function(data)
		Hud.popup("Stronger! " .. string.format("%.1f", data.strength), Hud.GOLD, 48)
		Fx.chime(2, 5)
	end,
	hairPull = function(data)
		Hud.popup(if data.progress >= 0.99 then "AH..." else "Ah...", Hud.CREAM, 34 + data.progress * 20)
		Fx.play("ouch", 0.5 + data.progress * 0.3, 0.8)
	end,
	hairWait = function(data)
		if data.who == me.UserId then
			Hud.popup("Pull together, same beat!", Hud.CREAM, 28)
		end
	end,
	sneezeWarning = function(data)
		Hud.popup(nameOf(data.who) .. " is waking the giant!", Hud.CORAL, 40)
		task.wait(1.2)
		Hud.popup("AH... AHH...", Hud.CREAM, 60)
		Fx.shake(0.5)
	end,
	sneeze = function()
		Hud.popup("CHOO!", Hud.GOLD, 90)
		Fx.play("boom", 0.8, 1.6)
		Fx.shake(1)
		local root = mover.root
		if root and mover:bone() == "Head" then
			local head = body.bones.Head
			if head:PointToObjectSpace(root.Position).Z < -14 then
				-- Everyone on the beard gets blown clean off, towards the camp.
				mover:throw(head.LookVector * 95 + Vector3.new(0, 85, 0), 0.8, true)
			end
		end
	end,
}
Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
	local react = reactions[kind]
	if react then
		react(data)
	end
end)

ReplicatedStorage:GetAttributeChangedSignal("GiantCycle"):Connect(function()
	local phase = GiantCycle.read().phase
	if phase == "Stirring" then
		Hud.popup("It's stirring...", Hud.CORAL, 36)
	end
end)
