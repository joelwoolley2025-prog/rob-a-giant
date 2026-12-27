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
local Bonk = require(Client.Bonk)
local Bonkers = require(Client.Bonkers)
local CampView = require(Client.CampView)
local Config = require(Shared.Config)
local Dangers = require(Client.Dangers)
local DashView = require(Client.DashView)
local Fleas = require(Client.Fleas)
local Fx = require(Client.Fx)
local GiantBody = require(Client.GiantBody)
local GiantCycle = require(Shared.Giant.GiantCycle)
local GiantFace = require(Client.GiantFace)
local GiantPose = require(Shared.Giant.GiantPose)
local GiantTypes = require(Shared.Giant.GiantTypes)
local Hud = require(Client.Hud)
local Interact = require(Client.Interact)
local Island = require(Shared.Island)
local Juice = require(Client.Juice)
local Levels = require(Shared.Levels)
local LootView = require(Client.LootView)
local Moments = require(Client.Moments)
local Mossback = require(Shared.Giant.Mossback)
local MossbackLook = require(Shared.Giant.MossbackLook)
local Mover = require(Client.Mover)
local Panels = require(Client.Panels)
local Poses = require(Client.Poses)
local RaceView = require(Client.RaceView)
local RemoteRiders = require(Client.RemoteRiders)
local Sores = require(Client.Sores)
local Upgrades = require(Shared.Upgrades)
local World = require(Client.World)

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
Bonkers.start()
Sores.start(body)
Bonk.start(body, loot, mover)
Dangers.start(body, mover)
local interact = Interact.new(loot, mover)
interact.onPad = Panels.openShop
interact.onPortal = Panels.openDashes
DashView.start(mover)
RaceView.start()
Moments.start(body, loot, mover)
Fleas.start(mover)

if RunService:IsStudio() then
	_G.RobAGiant = { mover = mover, loot = loot, interact = interact, bonk = Bonk, dangers = Dangers } -- for the lab bot
end

-- Somebody who has played before gets straight back to it: no reveal, no lessons.
local function veteran(): boolean
	return (me:GetAttribute("XP") :: number? or 0) > 0 or Levels.of(me) > 1
end

-- The first thing a new player sees: the whole giant and his crown, then down behind their own back.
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
	local to = CFrame.lookAt(Vector3.new(-40, 60, -226), Vector3.new(-2, 90, -30))
	camera.CameraType = Enum.CameraType.Scriptable
	began = os.clock()
	while os.clock() - began < 2.8 do
		local t = os.clock() - began
		local s = math.clamp((t - 1.1) / 1.7, 0, 1)
		camera.CFrame = from:Lerp(to, t / 2.8):Lerp(behind, s * s * (3 - 2 * s))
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
	mover:step(0, false)
	mover:place(Island.CAMP_SPAWN)
	-- At the edge of the camp, looking straight at him.
	local eye = Island.CAMP_SPAWN * CFrame.new(0, 4.5, 13)
	reveal(CFrame.lookAt(eye.Position, Vector3.new(0, 40, -40)))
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
	elseif why == "flea" then
		Hud.popup("CHOMP!", Hud.CORAL, 66)
	else
		Hud.popup((Dangers.NAMES :: any)[why] or "SPLAT!", Hud.CORAL, 66)
	end
	if why ~= "return" and why ~= "splash" then
		Bonk.reset()
	end
end
mover.onShrug = function()
	Hud.popup("SHRUGGED IT OFF!", Color3.fromRGB(140, 170, 255), 50)
	Fx.play("bell", 1.8, 0.8)
	local root = mover.root
	if root then
		Juice.ring(root.Position, Vector3.yAxis, 26, Color3.fromRGB(140, 170, 255), 0.5)
		Juice.burst("star", root.Position, 14)
	end
end

RunService.PreSimulation:Connect(function(dt)
	local cycle, now = GiantCycle.read(), serverNow()
	body:apply(GiantPose.evaluate(Mossback, cycle, now))
	mover:step(dt, cycle.phase == "Awake")
	if mover.boing then
		World.boing(mover.boing)
		mover.boing = nil
	end
	DashView.step()
	riders:send(dt, mover:bone())
	Fleas.step(dt)

	for _, player in Players:GetPlayers() do
		local mode = if loot:carrying(player) then "Carry" else ""
		if player == me then
			if mover.mode ~= "Free" then
				mode = mover.mode
			elseif os.clock() < mover.dodgeUntil then
				mode = "Dodge"
			end
		end
		Poses.step(player, mode, dt, Bonkers.swinging(player))
	end
end)

local BONKER = Upgrades.list[1]

-- One short line, only when there is something worth saying.
local function helpLine(cycle: GiantTypes.Cycle): string
	local _, load, count = loot:mine()
	local coins = me:GetAttribute("Coins") :: number? or 0
	local new = Moments.banked < 6 and Levels.of(me) < 4
	if not me:GetAttribute("Loaded") then
		return "Fetching your treasure..."
	elseif DashView.on then
		return ""
	elseif me:GetAttribute("Unsaved") and os.clock() % 40 < 8 then
		return "Roblox can't save right now. This visit won't be kept"
	elseif count > 0 and (load >= 1 or (new and count >= 2) or cycle.phase == "Stirring") then
		return if load >= 1 then "Full stack! Run it to the golden light" else "Run it to the golden light! Get hit and you drop it all"
	elseif cycle.phase == "Awake" then
		if Bonk.total < 3 then
			return "Bonk the glowing red bumps on his feet"
		elseif Bonk.best < 4 then
			return "Keep bouncing! Bonk again before you land"
		elseif new and count > 0 then
			return "Bank it now for DOUBLE coins"
		end
	elseif cycle.act.kind == "Rest" and new and count == 0 then
		return "Bonk his treasure loose, then run it to the golden light"
	end
	if Upgrades.level(me, BONKER) < 3 and coins >= (Upgrades.cost(BONKER, Upgrades.level(me, BONKER)) or math.huge) then
		return "You can afford a better bonker! Open Upgrade"
	end
	return ""
end
local function boardPrice()
	local level = Upgrades.level(me, BONKER)
	local cost = Upgrades.cost(BONKER, level)
	CampView.price(level, cost, cost ~= nil and (me:GetAttribute("Coins") :: number? or 0) >= cost)
end
me.AttributeChanged:Connect(boardPrice)
boardPrice()

-- Out cold, he snores: a long breath in, then a sigh and a puff of Zs.
local lastBeat, lastBreath = 0, 0
local function snore(now: number, cycle: GiantTypes.Cycle)
	local period = Mossback.snorePeriod
	local loud = if cycle.act.kind ~= "Rest" then 0 elseif cycle.phase == "Stirring" then 0.6 else 1
	local breath = math.floor(now / period)
	if breath ~= lastBreath then
		lastBreath = breath
		if loud > 0 then
			Fx.inhale(period * 0.6, loud)
		end
	end
	local beat = math.floor((now - 0.6 * period) / period)
	if beat ~= lastBeat then
		lastBeat = beat
		if loud > 0 then
			Fx.exhale(loud)
			Moments.zzz()
		end
	end
end

local lastPrice = 0
RunService.PreRender:Connect(function(dt)
	local cycle = GiantCycle.read()
	local now = serverNow()
	local up = cycle.phase == "Awake"
	local rage = (cycle.stage - 1) / 4
	local dizzy = (ReplicatedStorage:GetAttribute("Dizzy") :: number? or 0) / 100
	riders:render()
	loot.robbing = cycle.act.kind == "Rest"
	loot:render(dt)
	if os.clock() - lastPrice > 0.25 then
		lastPrice = os.clock()
		loot:reprice()
	end
	Dangers.update(cycle)
	Sores.update(dt, up and cycle.act.kind ~= "Topple")
	interact:update(cycle)
	Bonkers.render()

	local left = cycle.start + cycle.duration - now -- until he gets up; the stirring is part of it
	snore(now, cycle)
	Fx.music(if up and cycle.stage >= 4 then "Furious" elseif cycle.phase == "Stirring" then "Stirring" else "Asleep")
	Fx.hurry(cycle.phase == "Asleep" and cycle.act.kind == "Rest")
	RaceView.update(dt)
	local at = mover.root and mover.root.Position
	face:update(dt, GiantPose.breath(Mossback, now), if cycle.act.kind == "Topple" then "Awake" else cycle.phase, up or cycle.act.kind == "Topple", at, if up then dizzy elseif cycle.act.kind == "Topple" then 1 else 0)
	World.update(dt, if DashView.on then "Dream" elseif up then "Awake" else "Asleep", rage)

	-- Step back far enough to see over whatever is on your head.
	local tall, _, count = loot:mine()
	local zoom = math.max(me.CameraMinZoomDistance, 8)
	local wide = 13 + tall * 0.7
	me.CameraMinZoomDistance = if count > 0 then zoom + (wide - zoom) * math.min(1, dt * 5) else 0.5
	CampView.update(if count > 0 then 1 else 0, at)

	Hud.giant(cycle.phase, cycle.act.kind == "Rest", dizzy, left, Config.down.base + Config.down.perStage * (cycle.stage - 1), cycle.stage, dt)
	Hud.coins(me:GetAttribute("Coins") :: number? or 0, me:GetAttribute("Income") :: number? or 0)
	Hud.level(Levels.of(me), me:GetAttribute("XP") :: number? or 0, dt)
	Hud.boosts()
	Hud.grip(mover.grip, mover.mode == "Climb" and mover.grip < 99)
	if RunService:IsStudio() then
		me:SetAttribute("LabMode", mover.mode .. " " .. (mover:bone() or "-") .. " " .. math.round(mover.grip))
	end
	Hud.hint(helpLine(cycle))
	Hud.update(dt)
	Fx.update(dt, mover.humanoid, if mover.mode == "Glide" then 1 elseif mover.mode == "Thrown" or mover.mode == "Strike" then 0.7 else 0)
end)

-- Only the changes that matter are announced; the rest speak for themselves.
local lastPhase, wasDown = GiantCycle.read().phase, GiantCycle.read().act.kind == "Rest"
ReplicatedStorage:GetAttributeChangedSignal("GiantCycle"):Connect(function()
	local cycle = GiantCycle.read()
	local down = cycle.act.kind == "Rest"
	if down and not wasDown then
		Moments.landed()
	end
	wasDown = down
	if cycle.phase ~= lastPhase then
		lastPhase = cycle.phase
		if cycle.phase == "Stirring" then
			Moments.stirring()
		elseif cycle.phase == "Awake" then
			Moments.up(cycle.stage)
		end
	end
end)
