--!strict
-- What he does and why. He is awake and hunting until the DIZZY bar fills; then he falls over, gets robbed, and gets up
-- angrier. The server picks who, what and where, and publishes it in time to be seen coming. Each player's own game
-- decides whether they were hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BonkMath = require(ReplicatedStorage.Shared.BonkMath)
local Config = require(ReplicatedStorage.Shared.Config)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local GiantActs = require(ReplicatedStorage.Shared.Giant.GiantActs)
local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Island = require(ReplicatedStorage.Shared.Island)
local Net = require(ReplicatedStorage.Shared.Net)
local RiderRelay = require(script.Parent.RiderRelay)

type Act = GiantTypes.Act
type Boulder = { at: Vector3, lands: number, goes: number, low: boolean }

local FLAT = Vector3.new(1, 0, 1)
local LEAD = 0.08 -- an act starts this long after it is published
local FAR = 38 -- how far he shifts his feet while winding up a blow

local GiantBrain = {}

local def: GiantTypes.GiantDef
local cycle: GiantTypes.Cycle = GiantCycle.DEFAULT
local random = Random.new()
local stage, knockouts = 1, 0
local nightEnds = 0
local dizzy, quarter = 0, 0
local lastBonk = 0
local floored = false -- the bar filled and he is on his way down
local gave: { [Player]: number } = {} -- who made him how dizzy
local riding: { [Player]: number } = {} -- since when
local touched: { [Player]: number } = {} -- when they last bonked him
local lastShake, lastAct = 0, ""
local thrown = 0
local boulders: { [number]: Boulder } = {}
local swings: { [string]: Vector3 } = {} -- where each blow lands, seen from his feet
local forced: string? = nil
local hurried = false -- a test wants him up now

local phaseListeners: { (phase: string, reason: string) -> () } = {}
local nightListeners: { () -> () } = {}
local dropListeners: { (who: Player?) -> () } = {}
local floorListeners: { (by: Player?, shares: { [Player]: number }) -> () } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

function GiantBrain.phase(): string
	return cycle.phase
end

function GiantBrain.stage(): number
	return stage
end

function GiantBrain.isUp(): boolean
	return cycle.phase == "Awake"
end

-- Flat on his back with his treasure showing.
function GiantBrain.isDown(): boolean
	return cycle.phase ~= "Awake" and cycle.act.kind == "Rest"
end

function GiantBrain.bones(): GiantTypes.Bones
	return GiantPose.evaluate(def, cycle, now())
end

function GiantBrain.giant(): GiantTypes.GiantDef
	return def
end

function GiantBrain.onPhase(listener: (string, string) -> ())
	table.insert(phaseListeners, listener)
end

-- A night is over and the next one is about to begin.
function GiantBrain.onNight(listener: () -> ())
	table.insert(nightListeners, listener)
end

-- He has been knocked about enough to drop something. `who` did it.
function GiantBrain.onDrop(listener: (Player?) -> ())
	table.insert(dropListeners, listener)
end

function GiantBrain.onKnockout(listener: (Player?, { [Player]: number }) -> ())
	table.insert(floorListeners, listener)
end

-- Where a player is, using their place on him when they are on him.
function GiantBrain.position(player: Player): Vector3?
	local place = RiderRelay.placeOf(player)
	if place then
		return GiantBrain.bones()[place.bone] * place.position
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- Acts --------------------------------------------------------------------------------------------------------------------
local function enter(phase: string, duration: number, reason: string)
	cycle = table.clone(cycle)
	cycle.phase, cycle.start, cycle.duration, cycle.stage = phase, now(), duration, stage
	GiantCycle.write(cycle)
	for _, listener in phaseListeners do
		task.spawn(listener, phase, reason)
	end
end

local function begin(kind: string, pace: number, from: CFrame, to: CFrame, side: number, lasts: number?, rest: string?)
	cycle = table.clone(cycle)
	cycle.prev = cycle.act
	cycle.act = {
		kind = kind, start = now() + LEAD, pace = pace, from = from, to = to, side = side, rest = rest or cycle.act.rest,
		lasts = lasts or (if kind == "Walk" then GiantActs.walkTime(from, to, pace) else GiantActs.length(kind, pace)),
	}
	GiantCycle.write(cycle)
end

-- Waits for an act to finish. False if he was knocked out in the middle of it.
local function finish(early: number?): boolean
	local act = cycle.act
	while now() < act.start + act.lasts - (early or 0) do
		if floored then
			return false
		end
		RunService.Heartbeat:Wait()
	end
	return not floored
end

local function here(): CFrame
	return cycle.act.to
end

-- Inside the ring he is allowed to stand in: clear of the camp, and of the sea when he sits down.
local function arena(at: Vector3): Vector3
	local middle, reach = Config.brain.arena[1] :: Vector3, Config.brain.arena[2] :: number
	local out = (at - middle) * FLAT
	return middle + (if out.Magnitude > reach then out.Unit * reach else out)
end

-- A place to stand from which `offset` (seen from his feet) lands on `target`, without shuffling too far.
local function aimed(target: Vector3, offset: Vector3, most: number): CFrame
	local from = here().Position
	local gap = (target - from) * FLAT
	local look = if gap.Magnitude > 1 then gap.Unit else here().LookVector
	local turn = CFrame.lookAlong(Vector3.zero, look)
	-- His blows land off to one side, so turn a little further to bring the hand itself onto the target.
	local swerve = math.atan2(offset.X, math.max(-offset.Z, 1))
	turn *= CFrame.Angles(0, swerve, 0)
	local want = (target - turn * offset) * FLAT
	local shift = want - from * FLAT
	if shift.Magnitude > most then
		want = from * FLAT + shift.Unit * most
	end
	return turn + arena(want)
end

local function angleTo(target: Vector3): number
	local gap = (target - here().Position) * FLAT
	return if gap.Magnitude < 1 then 0 else math.deg(here().LookVector:Angle(gap.Unit))
end

-- Prey ----------------------------------------------------------------------------------------------------------------------
type Prey = { player: Player, at: Vector3, want: number, low: boolean }

-- Everyone out in the open. The taller your stack, the more he wants you.
local function prey(): { Prey }
	local list: { Prey } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or RiderRelay.placeOf(player) or player:GetAttribute("Dashing") or not player:GetAttribute("Loaded") then
			continue
		end
		if ((root.Position - Island.BANK) * FLAT).Magnitude < Config.hit.safe then
			continue
		end
		local stack = player:GetAttribute("Stack") :: number? or 0
		local at = root.Position + root.AssemblyLinearVelocity * FLAT * 0.5
		table.insert(list, { player = player, at = at, want = 1 + stack * 1.5, low = root.Position.Y < 14 })
	end
	return list
end

local function pick(list: { Prey }): Prey?
	local total = 0
	for _, each in list do
		total += each.want
	end
	local at = random:NextNumber() * total
	for _, each in list do
		at -= each.want
		if at <= 0 then
			return each
		end
	end
	return list[1]
end

-- Somebody has been sitting on him, or bouncing all over him, for longer than he can stand.
local function pestered(): boolean
	local function onHim(player: Player): boolean
		return RiderRelay.placeOf(player) ~= nil or os.clock() - (touched[player] or 0) < 2.4
	end
	for player in riding do
		if not player.Parent or not onHim(player) then
			riding[player] = nil
		end
	end
	local worst = 0
	for _, player in Players:GetPlayers() do
		if onHim(player) then
			riding[player] = riding[player] or os.clock()
			worst = math.max(worst, os.clock() - riding[player])
		end
	end
	return worst > Config.brain.rider[stage]
end

-- Throwing ---------------------------------------------------------------------------------------------------------------------
local function lob()
	local list = prey()
	if #list == 0 then
		return
	end
	local hand = GiantBrain.bones()[if cycle.act.side > 0 then "HandR" else "HandL"] * Vector3.new(0, 6, -20)
	local B = Config.boulder
	for index = 1, B.count[stage] + Dreams.now().boulders do
		local target = pick(list)
		local root = target and target.player.Character and target.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not target or not root then
			continue
		end
		-- He leads you, so running in a straight line is the one thing that never works.
		local miss = if index == 1 then B.miss else B.miss * 3.5
		local off = Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)) * miss
		local at = root.Position + root.AssemblyLinearVelocity * FLAT * B.lead + off
		at = Island.ashore(at, 8)
		thrown += 1
		local flight = B.flight + (index - 1) * 0.3
		local lands = now() + flight
		boulders[thrown] = { at = Vector3.new(at.X, 5, at.Z), lands = lands, goes = lands + B.rests, low = true }
		Net.event("Effect"):FireAllClients("boulder", {
			id = thrown, who = if index == 1 then target.player.UserId else 0, from = hand, at = Vector3.new(at.X, 0.6, at.Z), lands = lands, flight = flight,
		})
	end
end

-- Somebody bonks a boulder back where it came from. True if it was there to be bonked.
function GiantBrain.sendBack(id: number, player: Player): boolean
	local rock = boulders[id]
	local t = now()
	if not rock or t < rock.lands - 0.35 or t > rock.goes or cycle.phase ~= "Awake" then
		return false
	end
	boulders[id] = nil
	local flight = 0.85
	Net.event("Effect"):FireAllClients("boulderBack", { id = id, who = player.UserId, from = rock.at, lands = t + flight, flight = flight })
	task.delay(flight, function()
		GiantBrain.daze(player, Config.dizzy.boulder)
	end)
	return true
end

function GiantBrain.boulderAt(id: number): Vector3?
	local rock = boulders[id]
	return rock and rock.at
end

-- Choosing --------------------------------------------------------------------------------------------------------------------------
local function walkTowards(target: Vector3, stop: number, pace: number)
	local from = here().Position
	local gap = (target - from) * FLAT
	local look = if gap.Magnitude > 1 then gap.Unit else here().LookVector
	local far = math.clamp(gap.Magnitude - stop, 0, 90)
	local to = CFrame.lookAlong(Vector3.zero, look) + arena(from + look * far)
	begin("Walk", pace, here(), to, if random:NextNumber() < 0.5 then 1 else -1)
end

local function choose()
	local annoyed = pestered()
	local pace = Config.brain.pace[stage] * Dreams.now().pace
	local side = if random:NextNumber() < 0.5 then 1 else -1
	local kind = forced
	forced = nil
	local target = pick(prey())
	if not kind then
		if annoyed and os.clock() - lastShake > Config.brain.shakeRest then
			kind = "Shake"
		elseif not target then
			-- Everybody is at camp, or bouncing about on him where he can't reach.
			local bothered = next(riding) ~= nil
			kind = if bothered then "Swat" elseif random:NextNumber() < 0.3 then "Laugh" else "Wander"
		else
			local far = ((target.at - here().Position) * FLAT).Magnitude
			local options: { [string]: number } = {
				Stomp = if far < 100 then 3 else 0,
				Slam = if far > 45 and far < 190 then 3.6 else 0.3,
				Throw = if far > 160 then 4.5 elseif far > 60 then 1.8 else 0.3,
				Leap = if stage >= 3 and far > 50 then 1.8 else 0,
				Swat = if next(riding) then 4 else 0,
				Walk = if far > 130 then 3 elseif angleTo(target.at) > 100 then 2.5 else 0.5,
			}
			local total = 0
			for name, weight in options do
				options[name] = weight * (if name == lastAct then 0.3 else 1)
				total += options[name]
			end
			local at = random:NextNumber() * total
			for name, weight in options do
				at -= weight
				if at <= 0 then
					kind = name
					break
				end
			end
		end
	end
	kind = kind or "Walk"
	if kind == "Swat" then
		-- High or low, wherever the pest is; and he uses the hand on the other side, so it comes right across him.
		local pest = next(riding)
		local at = pest and GiantBrain.position(pest)
		local up = if at then GiantBrain.bones().Pelvis:PointToObjectSpace(at) else Vector3.new(0, 80, 0)
		side = if up.X >= 0 then -1 else 1
		kind = if lastAct == "Swat" and random:NextNumber() < 0.45 then "Wander" elseif up.Y > 74 then "SwatHigh" else "SwatLow"
		lastAct = "Swat"
	end
	lastAct = if string.sub(kind :: string, 1, 4) == "Swat" then "Swat" else kind :: string
	local aim = if target then target.at else here().Position + here().LookVector * 90

	if kind == "Walk" then
		walkTowards(aim, 74, pace)
	elseif kind == "Wander" then
		walkTowards(Vector3.new(random:NextNumber(-56, 56), 0, random:NextNumber(-84, 28)), 0, pace)
	elseif kind == "Stomp" or kind == "Slam" then
		-- Use whichever side is nearer.
		side = if here():PointToObjectSpace(aim).X >= 0 then 1 else -1
		local offset = swings[kind :: string] * Vector3.new(side, 1, 1)
		begin(kind :: string, pace, here(), aimed(aim, offset, FAR), side)
	elseif kind == "Leap" then
		local to = aimed(aim, Vector3.zero, 120)
		begin("Leap", pace, here(), to, side)
	elseif kind == "Throw" then
		begin("Throw", pace, here(), aimed(aim, Vector3.new(0, 0, -((aim - here().Position) * FLAT).Magnitude), 4), side)
		local act = cycle.act
		task.delay(GiantActs.impact("Throw", pace) + LEAD, function()
			if cycle.act == act and not floored then
				lob()
			end
		end)
	else
		if kind == "Shake" then
			lastShake = os.clock()
			table.clear(riding)
		end
		begin(kind :: string, pace, here(), here(), side)
	end
end

-- Dizzy -------------------------------------------------------------------------------------------------------------------------------
local function crowd(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		count += if player:GetAttribute("Loaded") and not player:GetAttribute("Dashing") then 1 else 0
	end
	return math.max(1, count)
end

local function publishDizzy()
	ReplicatedStorage:SetAttribute("Dizzy", math.round(dizzy * 1000) / 10)
end

function GiantBrain.daze(player: Player?, amount: number)
	if cycle.phase ~= "Awake" or floored then
		return
	end
	dizzy = math.min(1, dizzy + amount / BonkMath.bar(crowd(), stage))
	lastBonk = os.clock()
	if player then
		gave[player] = (gave[player] or 0) + amount
		touched[player] = os.clock()
	end
	local reached = math.floor(dizzy / Config.dizzy.drops)
	if reached > quarter and dizzy < 1 then
		quarter = reached
		for _, listener in dropListeners do
			task.spawn(listener, player)
		end
	end
	publishDizzy()
	if dizzy >= 1 then
		floored = true
		for _, listener in floorListeners do
			task.spawn(listener, player, table.clone(gave))
		end
	end
end

-- The night -------------------------------------------------------------------------------------------------------------------------------
local function lie()
	local stirs = Config.down.stirs
	local ends = cycle.start + cycle.duration
	while now() < ends - stirs and not hurried do
		RunService.Heartbeat:Wait()
	end
	ends = math.min(ends, now() + stirs)
	enter("Stirring", stirs, "stirring")
	while now() < ends and not hurried do
		RunService.Heartbeat:Wait()
	end
end

local function fall()
	local t = now()
	local from = GiantActs.placeNow(cycle.act, t)
	local rests = def.restPoses
	local rest = rests[random:NextInteger(1, #rests)]
	local to = from.Rotation + arena(from.Position)
	begin("Topple", 1, from, to, if random:NextNumber() < 0.5 then 1 else -1, nil, rest)
	local seconds = GiantActs.impact("Topple", 1) + Config.down.base + Config.down.perStage * (stage - 1)
	enter("Asleep", seconds, "knockout")
	local act = cycle.act
	while now() < act.start + act.lasts do
		RunService.Heartbeat:Wait()
	end
	begin("Rest", 1, to, to, 1, 1e9)
	-- Same phase, but now there is something to rob.
	for _, listener in phaseListeners do
		task.spawn(listener, "Asleep", "landed")
	end
end

local function newNight()
	stage, knockouts = 1, 0
	nightEnds = now() + Config.night.seconds
	ReplicatedStorage:SetAttribute("NightEnds", nightEnds)
	for _, listener in nightListeners do
		task.spawn(listener)
	end
end

local function rise()
	dizzy, quarter, floored = 0, 0, false
	table.clear(gave)
	table.clear(riding)
	lastBonk, hurried = os.clock(), false
	publishDizzy()
	begin("Rise", 1, here(), here(), 1)
	enter("Awake", 1e9, "up")
end

local function live()
	lie()
	while true do
		rise()
		if finish() then
			while not floored do
				choose()
				if not finish() then
					break
				end
				begin("Idle", 1, here(), here(), 1, Config.brain.gap[stage] * Dreams.now().pace)
				if not finish() then
					break
				end
			end
		end
		fall()
		knockouts += 1
		ReplicatedStorage:SetAttribute("Knockouts", knockouts)
		lie()
		if knockouts >= Config.night.stages or now() >= nightEnds then
			newNight()
			ReplicatedStorage:SetAttribute("Knockouts", 0)
		else
			stage = math.min(Config.night.stages, stage + 1)
		end
	end
end

-- For tests: get up now, do this next, or fall over now.
function GiantBrain.getUp()
	hurried = true
end

function GiantBrain.force(kind: string)
	forced = kind
end

function GiantBrain.lastRound()
	nightEnds = 0
end

function GiantBrain.setStage(value: number)
	stage = math.clamp(value, 1, Config.night.stages)
end

function GiantBrain.knockOver()
	GiantBrain.daze(nil, 1e6)
end

function GiantBrain.start(giant: GiantTypes.GiantDef)
	def = giant
	local home = GiantCycle.HOME.to
	for _, kind in { "Stomp", "Slam" } do
		local act: Act = { kind = kind, start = 0, lasts = 10, pace = 1, from = CFrame.identity, to = CFrame.identity, rest = "Slump", side = 1 }
		swings[kind] = GiantActs.hits(def, act, GiantPose.solve)[1].where * FLAT
	end
	cycle = {
		phase = "Asleep", start = now(), duration = Config.night.first, stage = 1,
		act = { kind = "Rest", start = now(), lasts = 1e9, pace = 1, from = home, to = home, rest = "Slump", side = 1 },
		prev = GiantCycle.HOME,
	}
	GiantCycle.write(cycle)
	nightEnds = now() + Config.night.seconds
	ReplicatedStorage:SetAttribute("NightEnds", nightEnds)
	ReplicatedStorage:SetAttribute("Knockouts", 0)
	publishDizzy()
	Players.PlayerRemoving:Connect(function(player)
		gave[player], riding[player], touched[player] = nil, nil, nil
	end)
	task.spawn(live)
	-- Left alone, his head clears. Slowly.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if cycle.phase == "Awake" and not floored and dizzy > 0 and os.clock() - lastBonk > 12 then
				dizzy = math.max(0, dizzy - 0.012)
				publishDizzy()
			end
			for id, rock in boulders do
				if now() > rock.goes then
					boulders[id] = nil
				end
			end
		end
	end)
end

return GiantBrain
