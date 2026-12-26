--!strict
-- Owns every piece of loot: where it is, who carries it, when it comes loose and who gets paid.
-- Clients only ask. State is replicated as attributes, so late joiners see the same thing as everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Beat = require(ReplicatedStorage.Shared.Beat)
local Config = require(ReplicatedStorage.Shared.Config)
local GiantGeometry = require(ReplicatedStorage.Shared.Giant.GiantGeometry)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local Island = require(ReplicatedStorage.Shared.Island)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local MossbackLoot = require(ReplicatedStorage.Shared.Giant.MossbackLoot)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local SleepService = require(script.Parent.SleepService)

local TILT_LIMIT = math.cos(math.rad(52)) -- loose loot falls off anything steeper
local TIMESTAMP_SLACK = 0.7 -- oldest press time we accept, to allow for a slow connection

type Loot = {
	id: string,
	kind: string,
	def: LootDefs.LootDef,
	state: string, -- "Stuck" | "Loose" | "Carried" | "Banked"
	bone: string, -- "" means the ground
	at: CFrame, -- relative to the bone, or in the world
	carriers: { string }, -- user ids, lead first; "g<id>" is that player's goblin
	pried: number,
	aloneSince: number,
	streak: number,
	lastBeat: number,
	pulls: { [string]: number }, -- carrier to the beat they last heaved on
	node: Configuration,
}

local LootService = {}

local folder: Folder
local loots: { [string]: Loot } = {}
local carrying: { [Player]: Loot } = {}
local prying: { [Player]: { loot: Loot, since: number } } = {}
local spotFrames: { [string]: { bone: string, at: CFrame } } = {}
local bankAt = Vector3.zero
local bankRadius = 0
local bankedCount = 0
local changeCount = 0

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

local function create(id: string, kind: string, state: string, bone: string, at: CFrame, from: Vector3?): Loot
	local node = Instance.new("Configuration")
	node.Name = id
	node:SetAttribute("Kind", kind)
	if from then
		node:SetAttribute("From", from)
	end
	local loot: Loot = {
		id = id, kind = kind, def = LootDefs[kind], state = state, bone = bone, at = at, carriers = {},
		pried = 0, aloneSince = 0, streak = 0, lastBeat = 0, pulls = {}, node = node,
	}
	loots[id] = loot
	publish(loot)
	node.Parent = folder
	return loot
end

local function remove(loot: Loot)
	loots[loot.id] = nil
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
	publish(loot)
	if loudness > 0 then
		SleepService.addNoise(Config.noise.dropPerWeight * loot.def.weight * math.clamp(fall / 18, 0.25, 2.2) * loudness)
	end
end

local function syncCarriers(loot: Loot)
	loot.aloneSince = os.clock()
	loot.pulls = {}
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
		settle(loot, (from or worldFrame(loot).Position) + Vector3.new(0, 3, 0), PlayerState.loudness(player))
	else
		syncCarriers(loot)
	end
end
LootService.release = release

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
	if not near(player, loot, Config.pry.reach) then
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
		SleepService.addNoise(Config.noise.pry.good * PlayerState.loudness(player))
		effect("stuckFast", { id = loot.id, who = player.UserId })
		return
	end
	local grade = Beat.pryGrade(SleepService.giant().snorePeriod, at)
	loot.pried += Config.pry.gain[grade]
	SleepService.addNoise(Config.noise.pry[grade] * PlayerState.loudness(player))
	local free = loot.pried >= loot.def.tough
	effect("pry", { id = loot.id, who = player.UserId, grade = grade, free = free })
	if free then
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
	if loot.state ~= "Loose" and not (loot.state == "Carried" and #humans(loot) < Config.carry.maxCarriers) then
		return
	end
	if loot.state == "Carried" and loot.def.weight < 2 then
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
end

local function onHeave(player: Player, pressedAt: any)
	local loot = carrying[player]
	local at = pressTime(pressedAt)
	if not loot or not at or loot.def.weight < 2 or not PlayerState.allow(player, "heave", 0.25) then
		return
	end
	local hit, beat = Beat.heaveHit(SleepService.giant().snorePeriod, at)
	if not hit then
		loot.streak = 0
		SleepService.addNoise(Config.noise.heaveMiss * PlayerState.loudness(player))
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
	local each = math.round(loot.def.value * (if up then Config.carry.awakeBonus else 1)
		* (1 + Config.carry.crewBonus * (#crew - 1)))
	local ids, firsts = {}, {}
	for _, player in crew do
		carrying[player] = nil
		PlayerState.pay(player, each)
		if PlayerState.banked(player, loot.kind, loot.def.value) then
			table.insert(firsts, player.UserId)
		end
		table.insert(ids, player.UserId)
	end
	bankedCount += 1
	loot.state, loot.carriers, loot.bone = "Banked", {}, ""
	loot.node:SetAttribute("Slot", bankedCount)
	publish(loot)
	effect("bank", { id = loot.id, kind = loot.kind, who = ids, firsts = firsts, each = each, double = up })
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
			local at = PlayerState.position(lead)
			if at and ((at - bankAt) * Vector3.new(1, 0, 1)).Magnitude < bankRadius and at.Y < bankAt.Y + 12 then
				bank(loot)
			elseif #crew == 1 and #loot.carriers == 1 and loot.def.weight > PlayerState.strength(lead)
				and now - loot.aloneSince > Config.carry.goblinAfter then
				table.insert(loot.carriers, "g" .. lead.UserId)
				publish(loot)
				effect("goblin", { who = lead.UserId })
			end
		elseif loot.state == "Loose" and loot.bone ~= "" and up then
			if (bones[loot.bone] * loot.at).UpVector.Y < TILT_LIMIT then
				local frame = bones[loot.bone] * loot.at
				settle(loot, frame.Position + frame.UpVector * (loot.def.size.Y + 4) + Vector3.new(0, 0, -14), 0)
			end
		end
	end
end

-- Puts back whatever was taken, ready for the next sleep.
function LootService.refill()
	for _, loot in table.clone(loots) do
		if loot.kind == "Change" and loot.state == "Loose" then
			remove(loot)
		end
	end
	for _, spot in MossbackLoot do
		local existing = loots[spot.id]
		if existing and existing.state == "Loose" then
			remove(existing)
			existing = nil
		end
		if existing and existing.state == "Stuck" then
			existing.pried = 0
			publish(existing)
		elseif not existing then
			local frame = spotFrames[spot.id]
			create(spot.id, spot.kind, "Stuck", frame.bone, frame.at)
		elseif existing.state == "Carried" then
			-- Still on its way home: give the spot a fresh piece under a new name.
			loots[spot.id] = nil
			existing.id = spot.id .. "_" .. tostring(math.floor(os.clock()))
			existing.node.Name = existing.id
			loots[existing.id] = existing
			local frame = spotFrames[spot.id]
			create(spot.id, spot.kind, "Stuck", frame.bone, frame.at)
		end
	end
end

-- Standing up empties its pockets onto the ground in front of it.
function LootService.dropChange()
	local bones = SleepService.bones()
	for index = 1, 5 do
		changeCount += 1
		local from = bones.Belly * Vector3.new(24, 14, -52)
		local angle = math.rad(-160 + index * 27)
		local spread = 26 + index * 7
		local rest = Vector3.new(from.X + math.cos(angle) * spread, LootDefs.Change.size.Y / 2, from.Z + math.sin(angle) * spread)
		create("Change" .. changeCount, "Change", "Loose", "", CFrame.new(rest), from)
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
		local sunk = LootDefs[spot.kind].size.Y * LootDefs[spot.kind].proud
		local frame = GiantGeometry.onSurface(hit.position, hit.normal) * CFrame.new(0, sunk, 0)
		spotFrames[spot.id] = { bone = hit.bone, at = slump[hit.bone]:ToObjectSpace(frame) }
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
			task.wait(0.15)
			tick()
		end
	end)
end

return LootService
