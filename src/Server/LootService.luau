--!strict
-- Owns every piece of loot: where it is, who carries it, when it comes loose and who gets paid.
-- Clients only ask. State is replicated as attributes, so late joiners see the same thing as everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Beat = require(Shared.Beat)
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local Dreams = require(Shared.Dreams)
local FleaService = require(script.Parent.FleaService)
local GiantGeometry = require(Shared.Giant.GiantGeometry)
local GiantPose = require(Shared.Giant.GiantPose)
local Island = require(Shared.Island)
local JobService = require(script.Parent.JobService)
local Levels = require(Shared.Levels)
local Look = require(Shared.Look)
local LootDefs = require(Shared.Loot.LootDefs)
local MossbackLoot = require(Shared.Giant.MossbackLoot)
local Net = require(Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local RaceService = require(script.Parent.RaceService)
local SleepService = require(script.Parent.SleepService)
local Upgrades = require(Shared.Upgrades)
local Variants = require(Shared.Loot.Variants)

local TILT_LIMIT = math.cos(math.rad(52)) -- loose loot falls off anything steeper
local TIMESTAMP_SLACK = 0.7 -- oldest press time we accept, to allow for a slow connection
local ABANDONED = 100 -- seconds before dropped loot is tidied away
local TICK = 0.15

type Loot = {
	id: string,
	kind: string,
	variant: string?,
	def: LootDefs.LootDef,
	weight: number,
	spot: string?, -- the spot it is stuck in
	state: string, -- "Stuck" | "Loose" | "Carried" | "Banked"
	bone: string, -- "" means the ground
	at: CFrame, -- relative to the bone, or in the world
	carriers: { string }, -- user ids, lead first; "g<id>" is that player's goblin
	pried: number,
	aloneSince: number,
	looseSince: number,
	streak: number,
	lastBeat: number,
	pulls: { [string]: number }, -- carrier to the beat they last heaved on
	node: Configuration,
}

local LootService = {}

local folder: Folder
local random = Random.new()
local loots: { [string]: Loot } = {}
local carrying: { [Player]: Loot } = {}
local prying: { [Player]: { loot: Loot, since: number } } = {}
local surfaces: { [string]: { bone: string, at: CFrame } } = {} -- +Y points out of the giant
local inSpot: { [string]: Loot } = {}
local refillAt: { [string]: number } = {}
local bankAt = Vector3.zero
local bankRadius = 0
local bankedCount = 0
local made = 0

local function effect(kind: string, data: { [string]: any })
	Net.event("Effect"):FireAllClients(kind, data)
end

local function publish(loot: Loot)
	local node = loot.node
	node:SetAttribute("State", loot.state)
	node:SetAttribute("Bone", loot.bone)
	node:SetAttribute("At", loot.at)
	node:SetAttribute("Pried", loot.pried)
	node:SetAttribute("Carriers", table.concat(loot.carriers, ","))
end

local function create(name: string, kind: string, variant: string?, state: string, bone: string, at: CFrame, from: Vector3?): Loot
	made += 1
	local id = name .. made
	local node = Instance.new("Configuration")
	node.Name = id
	node:SetAttribute("Kind", kind)
	if variant then
		node:SetAttribute("Variant", variant)
	end
	if from then
		node:SetAttribute("From", from)
	end
	local loot: Loot = {
		id = id, kind = kind, variant = variant, def = LootDefs.all[kind], weight = LootDefs.weight(kind, variant), spot = nil,
		state = state, bone = bone, at = at, carriers = {}, pried = 0, aloneSince = 0, looseSince = os.clock(),
		streak = 0, lastBeat = 0, pulls = {}, node = node,
	}
	loots[id] = loot
	publish(loot)
	node.Parent = folder
	return loot
end

local function remove(loot: Loot)
	loots[loot.id] = nil
	if loot.spot then
		inSpot[loot.spot] = nil
	end
	FleaService.calm(loot.id)
	loot.node:Destroy()
end

local function worldFrame(loot: Loot): CFrame
	return if loot.bone == "" then loot.at else SleepService.bones()[loot.bone] * loot.at
end

local function humans(loot: Loot): { Player }
	local list = {}
	for _, id in loot.carriers do
		local player = if string.sub(id, 1, 1) ~= "g" then Players:GetPlayerByUserId(tonumber(id) :: number) else nil
		if player then
			table.insert(list, player)
		end
	end
	return list
end

-- What everyone under it can lift together, goblins included.
local function lift(loot: Loot, crew: { Player }): number
	local total = (#loot.carriers - #crew) * Config.carry.goblinStrength
	for _, player in crew do
		total += Upgrades.strength(player)
	end
	return total
end

-- Lets loot fall from a point until it lands on the giant or the ground, and makes the noise that deserves.
local function settle(loot: Loot, from: Vector3, loudness: number)
	from = Island.ashore(from, 8)
	local bones = SleepService.bones()
	local half = loot.def.size.Y / 2
	local hit = GiantGeometry.raycast(SleepService.giant(), bones, from + Vector3.yAxis, Vector3.new(0, -1, 0), 600)
	local fall: number
	if hit and hit.position.Y > 0 and hit.normal.Y > TILT_LIMIT then
		local frame = GiantGeometry.onSurface(hit.position, hit.normal) * CFrame.new(0, half, 0)
		loot.bone, loot.at = hit.bone, bones[hit.bone]:ToObjectSpace(frame)
		fall = from.Y - hit.position.Y
	else
		loot.bone, loot.at = "", CFrame.new(from.X, half, from.Z)
		if hit and hit.position.Y > 0 then
			-- Landed on something steep: it slides off away from the giant.
			local out = hit.normal * Vector3.new(1, 0, 1)
			local rest = hit.position + (if out.Magnitude > 0.01 then out.Unit else Vector3.new(0, 0, -1)) * 24
			loot.at = CFrame.new(Island.ashore(Vector3.new(rest.X, half, rest.Z), 8))
		end
		fall = from.Y
	end
	loot.state = "Loose"
	loot.carriers = {}
	loot.streak = 0
	loot.looseSince = os.clock()
	publish(loot)
	if loudness > 0 then
		SleepService.addNoise(Config.noise.dropPerWeight * loot.weight * math.clamp(fall / 18, 0.25, 2.2) * loudness)
	end
end

local function syncCarriers(loot: Loot)
	loot.aloneSince = os.clock()
	loot.pulls = {}
	FleaService.follow(loot.id, humans(loot)[1])
	publish(loot)
end

local function release(player: Player)
	local loot = carrying[player]
	if not loot then
		return
	end
	carrying[player] = nil
	local from = PlayerState.position(player)
	local index = table.find(loot.carriers, tostring(player.UserId))
	if index then
		table.remove(loot.carriers, index)
	end
	local goblin = table.find(loot.carriers, "g" .. player.UserId)
	if goblin then
		table.remove(loot.carriers, goblin)
	end
	if #humans(loot) == 0 then
		settle(loot, (from or worldFrame(loot).Position) + Vector3.new(0, 3, 0), Upgrades.loudness(player))
		FleaService.follow(loot.id, nil)
	else
		syncCarriers(loot)
	end
end
LootService.release = release

-- What this player has a hand on, if anything.
function LootService.holding(player: Player): Loot?
	return carrying[player]
end

-- Knocked flat: whatever was chasing this player has had its fun.
function LootService.knocked(player: Player)
	local loot = carrying[player]
	if loot then
		FleaService.calm(loot.id)
	end
	release(player)
end

local function take(player: Player, loot: Loot)
	for index = #loot.carriers, 1, -1 do
		if string.sub(loot.carriers[index], 1, 1) == "g" then
			table.remove(loot.carriers, index) -- people replace goblins
		end
	end
	loot.state = "Carried"
	loot.bone = ""
	table.insert(loot.carriers, tostring(player.UserId))
	carrying[player] = loot
	syncCarriers(loot)
end

local function near(player: Player, loot: Loot, reach: number): boolean
	local position = PlayerState.position(player)
	if not position then
		return false
	end
	local frame = worldFrame(loot)
	if loot.state == "Carried" then
		local lead = humans(loot)[1]
		local leadAt = lead and PlayerState.position(lead)
		if not leadAt then
			return false
		end
		frame = CFrame.new(leadAt)
	end
	-- Some slack for a player who was moving while their request travelled.
	return GiantGeometry.boxDistance(frame, loot.def.size, position) <= reach + 7
end

local function pressTime(value: any): number?
	if not Net.isFiniteNumber(value) then
		return nil
	end
	local now = workspace:GetServerTimeNow()
	return if value <= now + 0.1 and value >= now - TIMESTAMP_SLACK then value else nil
end
LootService.pressTime = pressTime

local function onPryStart(player: Player, id: any)
	local loot = type(id) == "string" and loots[id]
	if not loot or loot.state ~= "Stuck" or carrying[player] or not PlayerState.allow(player, "pry", 0.15) then
		return
	end
	if Levels.of(player) < loot.def.level or not near(player, loot, Config.pry.reach) then
		return
	end
	prying[player] = { loot = loot, since = os.clock() }
end

local function onPryEnd(player: Player, pressedAt: any)
	local work = prying[player]
	prying[player] = nil
	local at = pressTime(pressedAt)
	if not work or not at or work.loot.state ~= "Stuck" or os.clock() - work.since < Config.pry.minHold * 0.6 then
		return
	end
	local loot = work.loot
	if not near(player, loot, Config.pry.reach) then
		return
	end
	if loot.def.awakeOnly and not SleepService.isUp() then
		SleepService.addNoise(Config.noise.pry.good * Upgrades.loudness(player))
		return
	end
	local grade = Beat.pryGrade(SleepService.giant().snorePeriod, at, loot.def.window * Boosts.ease(player) * Dreams.now().window)
	loot.pried = math.max(0, loot.pried + Config.pry.gain[grade])
	SleepService.addNoise(Config.noise.pry[grade] * Upgrades.loudness(player))
	local free = loot.pried >= loot.def.tough
	effect("pry", { id = loot.id, who = player.UserId, grade = grade, free = free })
	if grade == "perfect" then
		JobService.report(player, "perfect", 1)
	end
	if free then
		local from = worldFrame(loot).Position
		local spot = loot.spot
		if spot then
			loot.spot, inSpot[spot] = nil, nil
			refillAt[spot] = if loot.kind == "Jewel" then math.huge -- one each night
				elseif spot == "PalmCoin" then os.clock() + 8
				else os.clock() + Config.loot.refill + random:NextNumber() * Config.loot.refillSpread
		end
		FleaService.wake(loot.id, loot.def, loot.variant, from, player)
		take(player, loot)
	else
		publish(loot)
	end
end

local function onGrab(player: Player, id: any)
	local loot = type(id) == "string" and loots[id]
	if not loot or carrying[player] or not PlayerState.allow(player, "grab", 0.2) then
		return
	end
	if loot.state == "Loose" then
		if Levels.of(player) < loot.def.level then
			return
		end
	elseif loot.state ~= "Carried" or #humans(loot) >= Config.carry.maxCarriers or loot.weight < 2 then
		return -- small pieces are a one-person job
	end
	if near(player, loot, Config.carry.grabReach) then
		take(player, loot)
	end
end

local function heaved(loot: Loot, beat: number)
	loot.streak = if beat - loot.lastBeat == 1 then loot.streak + 1 else 1
	loot.lastBeat = beat
	loot.node:SetAttribute("HeaveUntil", workspace:GetServerTimeNow() + Config.heave.lasts)
	SleepService.addNoise(Config.noise.heave)
	effect("heave", { id = loot.id, streak = loot.streak })
	for _, player in humans(loot) do
		JobService.report(player, "heave", 1)
	end
end

local function onHeave(player: Player, pressedAt: any)
	local loot = carrying[player]
	local at = pressTime(pressedAt)
	if not loot or not at or loot.weight < 2 or not PlayerState.allow(player, "heave", 0.25) then
		return
	end
	local hit, beat = Beat.heaveHit(SleepService.giant().snorePeriod, at)
	if not hit then
		loot.streak = 0
		SleepService.addNoise(Config.noise.heaveMiss * Upgrades.loudness(player))
		effect("heaveMiss", { id = loot.id, who = player.UserId })
		return
	end
	loot.pulls[tostring(player.UserId)] = beat
	if loot.lastBeat == beat then
		return
	end
	for _, other in humans(loot) do
		if loot.pulls[tostring(other.UserId)] ~= beat then
			return -- goblins are always on the beat, people have to press
		end
	end
	heaved(loot, beat)
end

local function bank(loot: Loot)
	local crew = humans(loot)
	local up = SleepService.isUp()
	local dream = Dreams.now()
	local scale = (if up then Config.carry.awakeBonus else 1) * (1 + Config.carry.crewBonus * (#crew - 1))
	-- Heist points: how special the piece is, whoever banks it and whichever part of him it came from.
	local special = Variants.get(loot.variant)
	local rare = if loot.kind == "Change" then 0.5 else loot.def.xp / Levels.zone(loot.def.zone).xp * (if special then special.xp else 1)
	local points = math.round(Config.race.points * rare * (if up then Config.carry.awakeBonus else 1))
	local ids, pay = {}, {}
	for _, player in crew do
		carrying[player] = nil
		local level = Levels.of(player)
		local value, xp = LootDefs.worth(loot.kind, loot.variant)
		local share = Levels.helperShare(level, loot.def.level, xp)
		if loot.kind == "Change" then
			value, xp = LootDefs.change(level)
		end
		local coins = math.round(value * share * scale * dream.pay * (player:GetAttribute("PayBonus") :: number? or 1))
		local gained = math.max(1, math.round(xp * share * scale * dream.xp))
		PlayerState.pay(player, coins)
		local first, set = PlayerState.banked(player, loot.kind, value * share)
		PlayerState.addXp(player, gained)
		RaceService.add(player, points)
		pay[tostring(player.UserId)] = { coins = coins, xp = gained, points = points, first = first, set = set, helped = share < 1 }
		table.insert(ids, player.UserId)
	end
	for _, player in crew do
		JobService.report(player, "bank", 1)
		if Look.RARITY[loot.def.rarity].order >= 3 then
			JobService.report(player, "rare", 1)
		end
		if up then
			JobService.report(player, "awake", 1)
		end
		if special then
			JobService.report(player, "special", 1)
		end
	end
	bankedCount += 1
	loot.state, loot.carriers, loot.bone = "Banked", {}, ""
	loot.node:SetAttribute("Slot", bankedCount)
	publish(loot)
	FleaService.calm(loot.id)
	effect("bank", { id = loot.id, kind = loot.kind, variant = loot.variant, who = ids, pay = pay, double = up })
	task.delay(1, function()
		-- The camp shows the latest haul. Older pieces make room.
		loots[loot.id] = nil
		for _, node in folder:GetChildren() do
			if (node:GetAttribute("Slot") :: number? or math.huge) <= bankedCount - Island.SHELF_SLOTS then
				node:Destroy()
			end
		end
	end)
end

-- Puts something new in an empty spot.
local function fill(spot: MossbackLoot.Spot)
	local kind = spot.kind or LootDefs.pick(spot.zone, random)
	local variant = if spot.kind then nil else Variants.roll(random, Dreams.now().luck)
	local def = LootDefs.all[kind]
	local surface = surfaces[spot.id]
	local loot = create(spot.id, kind, variant, "Stuck", surface.bone, surface.at * CFrame.new(0, def.size.Y * def.proud, 0))
	loot.spot, inSpot[spot.id] = spot.id, loot
end

local function tick()
	local now = os.clock()
	local bones = SleepService.bones()
	local up = SleepService.isUp()
	for _, loot in table.clone(loots) do
		if loot.state == "Carried" then
			local crew = humans(loot)
			local lead = crew[1]
			if not lead then
				settle(loot, worldFrame(loot).Position, 1)
				continue
			end
			local over = loot.weight / lift(loot, crew) - 1
			local at = PlayerState.position(lead)
			if at and ((at - bankAt) * Vector3.new(1, 0, 1)).Magnitude < bankRadius and at.Y < bankAt.Y + 12 then
				bank(loot)
			elseif over > 0.01 then
				-- Too heavy: it scrapes and bumps along, and somebody might come and help.
				SleepService.addNoise(Config.noise.drag * math.min(over, 3) * TICK * Upgrades.loudness(lead))
				if #crew == 1 and #loot.carriers == 1 and now - loot.aloneSince > Config.carry.goblinAfter then
					table.insert(loot.carriers, "g" .. lead.UserId)
					publish(loot)
					effect("goblin", { who = lead.UserId })
				end
			end
		elseif loot.state == "Loose" then
			if now - loot.looseSince > ABANDONED then
				remove(loot)
			elseif loot.bone ~= "" and up and (bones[loot.bone] * loot.at).UpVector.Y < TILT_LIMIT then
				local frame = bones[loot.bone] * loot.at
				settle(loot, frame.Position + frame.UpVector * (loot.def.size.Y + 4) + Vector3.new(0, 0, -14), 0)
			end
		end
	end
	for _, spot in MossbackLoot do
		if not inSpot[spot.id] and now >= (refillAt[spot.id] or 0) then
			fill(spot)
		end
	end
	FleaService.tick()
end

-- A new night: everything still stuck is swapped for something fresh.
function LootService.refill()
	for _, loot in table.clone(loots) do
		if loot.state == "Loose" or loot.state == "Stuck" then
			remove(loot)
		end
	end
	for _, spot in MossbackLoot do
		fill(spot)
	end
end

-- Standing up empties its pockets onto the ground in front of it.
function LootService.dropChange()
	local bones = SleepService.bones()
	for index = 1, 6 do
		local from = bones.Belly * Vector3.new(24, 14, -52)
		local angle = math.rad(-170 + index * 25)
		local spread = 26 + index * 7
		local rest = Vector3.new(from.X + math.cos(angle) * spread, LootDefs.all.Change.size.Y / 2, from.Z + math.sin(angle) * spread)
		create("Change", "Change", nil, "Loose", "", CFrame.new(rest), from)
	end
end

function LootService.start(campAt: Vector3, campRadius: number)
	bankAt, bankRadius = campAt, campRadius
	folder = Instance.new("Folder")
	folder.Name = "Loot"
	folder.Parent = ReplicatedStorage

	-- Find each spot once, on the pose the spots were written for.
	local giant = SleepService.giant()
	local slump = GiantPose.evaluate(giant, { phase = "Asleep", start = 0, duration = 1e9, rest = "Slump", next = "Slump", stir = 0 }, 0)
	for _, spot in MossbackLoot do
		local hit = GiantGeometry.raycast(giant, slump, spot.from, spot.toward, 400)
		assert(hit, "No surface under loot spot " .. spot.id)
		surfaces[spot.id] = { bone = hit.bone, at = slump[hit.bone]:ToObjectSpace(GiantGeometry.onSurface(hit.position, hit.normal)) }
	end
	LootService.refill()

	Net.event("PryStart").OnServerEvent:Connect(onPryStart)
	Net.event("PryEnd").OnServerEvent:Connect(onPryEnd)
	Net.event("Grab").OnServerEvent:Connect(onGrab)
	Net.event("Heave").OnServerEvent:Connect(onHeave)
	Net.event("Drop").OnServerEvent:Connect(function(player)
		if PlayerState.allow(player, "drop", 0.2) then
			release(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		prying[player] = nil
		release(player)
	end)
	SleepService.onPhase(function(phase)
		if phase == "Asleep" and SleepService.sleptFor() < 1 then
			LootService.refill()
		elseif phase == "Awake" then
			task.wait(Config.cycle.hush + 9)
			if SleepService.isUp() then
				LootService.dropChange()
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			tick()
		end
	end)
end

return LootService
