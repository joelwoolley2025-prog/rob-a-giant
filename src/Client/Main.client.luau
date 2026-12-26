--!strict
-- Runs the game on this client: poses the giant, moves the player, draws the loot and keeps the screen up to date.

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
local Shared = ReplicatedStorage.Shared
local CampView = require(Client.CampView)
local DashView = require(Client.DashView)
local Dreams = require(Shared.Dreams)
local Fleas = require(Client.Fleas)
local Fx = require(Client.Fx)
local GiantBody = require(Client.GiantBody)
local GiantCycle = require(Shared.Giant.GiantCycle)
local GiantFace = require(Client.GiantFace)
local GiantPose = require(Shared.Giant.GiantPose)
local Grab = require(Client.Grab)
local Hud = require(Client.Hud)
local Hunt = require(Client.Hunt)
local Interact = require(Client.Interact)
local Island = require(Shared.Island)
local Levels = require(Shared.Levels)
local LootDefs = require(Shared.Loot.LootDefs)
local LootView = require(Client.LootView)
local Moments = require(Client.Moments)
local Mossback = require(Shared.Giant.Mossback)
local MossbackLook = require(Shared.Giant.MossbackLook)
local Mover = require(Client.Mover)
local Panels = require(Client.Panels)
local Poses = require(Client.Poses)
local RaceView = require(Client.RaceView)
local RemoteRiders = require(Client.RemoteRiders)
local Upgrades = require(Shared.Upgrades)
local World = require(Client.World)
local ZoneView = require(Client.ZoneView)

local me = Players.LocalPlayer
local serverNow = function(): number
	return workspace:GetServerTimeNow()
end

World.start()
CampView.start()
local body = GiantBody.new(Mossback, MossbackLook)
local face = GiantFace.new(body)
body:apply(GiantPose.evaluate(Mossback, GiantCycle.read(), serverNow()))
Hud.start()
Panels.start()
local loot = LootView.new(body)
local mover = Mover.new(body, loot)
local riders = RemoteRiders.new(body)
local interact = Interact.new(body, loot, mover)
interact.onPad = Panels.openShop
interact.onPortal = Panels.openDashes
Grab.start(body, mover, loot)
Hunt.start(body, mover)
DashView.start(mover)
RaceView.start()
Moments.start(body, loot, mover)
mover.onBarred = Moments.barred
Fleas.start(mover)
ZoneView.start(body)

if RunService:IsStudio() then
	_G.RobAGiant = { mover = mover, loot = loot, interact = interact, grab = Grab } -- for the lab bot
end

local function isUp(): boolean
	local cycle = GiantCycle.read()
	return cycle.phase == "Awake" and serverNow() >= cycle.start
end

-- Somebody who has played before gets straight back to it: no reveal, no lessons.
local function veteran(): boolean
	return (me:GetAttribute("XP") :: number? or 0) > 0 or Levels.of(me) > 1
end

-- The first thing a new player sees: the whole giant and its crown, then down into its palm.
local revealed = false
local function reveal(behind: CFrame)
	local camera = workspace.CurrentCamera
	local began = os.clock()
	while not me:GetAttribute("Loaded") and os.clock() - began < 4 do
		camera.CFrame = behind
		RunService.PreRender:Wait()
	end
	if veteran() then
		revealed, mover.learning = true, false
	end
	if revealed then
		camera.CFrame = behind
		return
	end
	revealed = true
	local from = CFrame.lookAt(Vector3.new(-84, 92, -262), Vector3.new(-4, 104, -30))
	local to = CFrame.lookAt(Vector3.new(-66, 112, -214), Vector3.new(-6, 118, -30))
	camera.CameraType = Enum.CameraType.Scriptable
	began = os.clock()
	while os.clock() - began < 3.6 do
		local t = os.clock() - began
		local s = math.clamp((t - 1.5) / 2.1, 0, 1)
		camera.CFrame = from:Lerp(to, t / 3.6):Lerp(behind, s * s * (3 - 2 * s))
		RunService.PreRender:Wait()
	end
	camera.CameraType = Enum.CameraType.Custom
	-- The camera script snaps to its own default tilt on its first frames; hold ours until it takes over from there.
	for _ = 1, 4 do
		camera.CFrame = behind
		RunService.PreRender:Wait()
	end
	camera.CFrame = behind
end

local function spawnIn()
	local character = me.Character or me.CharacterAdded:Wait()
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Humanoid")
	mover:step(0, isUp())
	if GiantCycle.read().phase == "Awake" then
		mover:place(Island.CAMP_SPAWN)
	else
		-- Start in the open palm, looking up at the whole giant and its crown.
		local spot = Mossback.spawnAt
		local at = body.bones[spot.bone] * spot.at + Vector3.new(0, 3.2, 0)
		local crown = body.bones.Head * Vector3.new(0, 66, 0)
		local flat = (crown - at) * Vector3.new(1, 0, 1)
		at += flat.Unit:Cross(Vector3.yAxis) * 4.5 -- a step to the right, so you aren't standing in front of the coin
		mover:place(CFrame.lookAlong(at, flat.Unit))
		-- Low enough to keep the crown in frame.
		local eye = at - flat.Unit * 12.5 + Vector3.new(0, 1.5, 0)
		reveal(CFrame.lookAt(eye, eye + flat.Unit * 40 + Vector3.new(0, 1.5, 0)))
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
		mover:place(Island.CAMP_SPAWN)
	elseif why == "splash" then
		Hud.popup("SPLASH!", Color3.fromRGB(150, 226, 255), 50)
	elseif why == "stomp" then
		Hud.popup("SQUASHED!", Hud.CORAL, 56)
	elseif why == "boulder" then
		Hud.popup("BONKED!", Hud.CORAL, 66)
	elseif why == "flick" then
		return
	elseif why == "flea" then
		Hud.popup("CHOMP!", Hud.CORAL, 66)
	else
		Hud.popup("SPLAT!", Hud.CORAL, 56)
	end
end

RunService.PreSimulation:Connect(function(dt)
	local cycle, now = GiantCycle.read(), serverNow()
	Grab.fingers(cycle, now)
	body:apply(GiantPose.evaluate(Mossback, cycle, now))
	mover:step(dt, isUp())
	Grab.step(cycle, now)
	DashView.step()
	riders:send(dt, mover:bone())
	Fleas.step(dt)

	local carriers = loot:carriers()
	for _, player in Players:GetPlayers() do
		local mode = if carriers[tostring(player.UserId)] then "Carry" else ""
		if player == me then
			if mover.mode ~= "Free" then
				mode = mover.mode
			elseif interact.pryView then
				mode = "Pry"
			end
		end
		Poses.step(player, mode, dt, loot.pryGlow)
	end
end)

local STRENGTH = Upgrades.list[1]

-- The first of the open zones this player has never robbed, highest first.
local function freshZone(): Levels.Zone?
	local level = Levels.of(me)
	for index = #Levels.zones, 2, -1 do
		local zone = Levels.zones[index]
		if zone.level <= level then
			for _, kind in LootDefs.inZone(zone.key) do
				if me:GetAttribute("Found_" .. kind) then
					return nil
				end
			end
			return zone
		end
	end
	return nil
end

-- One short line, only when there is something worth saying.
local function helpLine(phase: string): string
	local held = loot:mine()
	local coins = me:GetAttribute("Coins") :: number? or 0
	if not me:GetAttribute("Loaded") then
		return "Fetching your treasure..."
	elseif DashView.on then
		return ""
	elseif Fleas.chasing() then
		return if mover.mode == "Glide" then "Keep going! They can't enter the camp" else "Fleas! Jump, glide, get to the light!"
	elseif phase == "Awake" then
		return ""
	elseif phase == "Stirring" and (mover:bone() == "HandL" or mover:bone() == "HandR") then
		return "Get off his hand before he wakes!"
	elseif me:GetAttribute("Unsaved") and os.clock() % 40 < 8 then
		return "Roblox can't save right now. This visit won't be kept"
	elseif held then
		if not veteran() and Moments.banked == 0 then
			local high = mover.root and mover.root.Position.Y > 25
			return if high then "Jump off! Glide to the golden light" else "Carry it to the golden light"
		elseif held.weight > loot:strength(held) then
			return if held.weight >= 2 then "Too heavy! HEAVE when the ring closes" else "Too heavy! Get stronger"
		end
		return ""
	elseif interact.pryView then
		return if Moments.banked < 3 and Levels.of(me) < 3 then "Let go when the ring closes" else ""
	elseif not veteran() then
		return if interact.target then "Hold, then let go when the ring closes" else "Grab the big gold coin!"
	elseif Upgrades.level(me, STRENGTH) == 1 and coins >= STRENGTH.cost then
		return "Open Upgrade and get stronger!"
	end
	local fresh = freshZone()
	if fresh then
		return string.format("%s: open! Go and rob %s", string.upper(fresh.name), if string.sub(fresh.name, -1) == "s" then "them" else "it")
	elseif Levels.of(me) < 3 then
		return "Steal from his hands to level up"
	elseif not Moments.sawWake and Moments.banked >= 5 then
		return "Feeling brave? Tickle his toe on the beat"
	end
	return ""
end
local function boardPrice()
	local level = Upgrades.level(me, STRENGTH)
	local cost = Upgrades.cost(STRENGTH, level)
	CampView.price(level, cost, cost ~= nil and (me:GetAttribute("Coins") :: number? or 0) >= cost)
end
me.AttributeChanged:Connect(boardPrice)
boardPrice()

-- One long breath in, up to the beat, then a sigh and a puff of Zs. A soft knock marks the half beat while you need it.
local lastBeat, lastBreath = 0, 0
local function snore(now: number, phase: string)
	local period = Mossback.snorePeriod
	local loud = if phase == "Awake" then 0 elseif phase == "Stirring" then 0.6 else 1
	local breath = math.floor(now / period)
	if breath ~= lastBreath then
		lastBreath = breath
		if loud > 0 then
			Fx.inhale(period * 0.6, loud)
		end
	end
	local beat = math.floor((now - 0.6 * period) / (period / 2))
	if beat ~= lastBeat then
		lastBeat = beat
		if beat % 2 == 0 and loud > 0 then
			Fx.exhale(loud)
			Moments.zzz()
		elseif loot:mine() or interact.waker or interact.pryView then
			Fx.play("land", 0.8, 0.6)
		end
	end
end

RunService.PreRender:Connect(function(dt)
	riders:render()
	loot:render()
	local cycle = GiantCycle.read()
	local now = serverNow()
	local up = isUp()
	interact:update(up, now - (ReplicatedStorage:GetAttribute("SleptAt") :: number? or now), Island.PAD, Island.PORTAL)

	snore(now, cycle.phase)
	Fx.music(cycle.phase, cycle.phase == "Awake" and not up)
	if cycle.phase == "Awake" then
		Moments.wake(now - cycle.start)
	end
	Hunt.update(if cycle.phase == "Awake" then now - cycle.start else nil)
	RaceView.update(dt)
	local at = mover.root and mover.root.Position
	face:update(dt, GiantPose.breath(Mossback, now), cycle.phase, up, at)
	World.update(dt, if DashView.on then "Dream" else cycle.phase)

	-- Step back far enough to see over whatever you are carrying.
	local held = loot:mine()
	local wide = if held then 15 + math.max(held.def.size.X, held.def.size.Z) * 1.1 else 0.5
	local zoom = math.max(me.CameraMinZoomDistance, 8)
	me.CameraMinZoomDistance = if held then zoom + (wide - zoom) * math.min(1, dt * 5) else 0.5
	CampView.update(if held then 1 else 0, at)

	Hud.sleep(ReplicatedStorage:GetAttribute("Noise") :: number? or 0, cycle.phase, up, cycle.start + cycle.duration - now, Dreams.now().name)
	Hud.coins(me:GetAttribute("Coins") :: number? or 0, me:GetAttribute("Income") :: number? or 0)
	Hud.level(Levels.of(me), me:GetAttribute("XP") :: number? or 0, dt)
	Hud.boosts()
	ZoneView.update(dt)
	Hud.grip(mover.grip, mover.grip < 99)
	if RunService:IsStudio() then
		me:SetAttribute("LabMode", mover.mode .. " " .. (mover:bone() or "-") .. " " .. math.round(mover.grip))
	end
	Hud.hint(helpLine(cycle.phase))
	Hud.update(dt)
	Fx.update(dt, mover.humanoid, if mover.mode == "Glide" then 1 elseif mover.mode == "Thrown" then 0.7 else 0)
end)

ReplicatedStorage:GetAttributeChangedSignal("GiantCycle"):Connect(function()
	local phase = GiantCycle.read().phase
	if phase == "Stirring" then
		Moments.stirring()
	elseif phase == "Asleep" then
		Moments.asleep()
	end
end)
