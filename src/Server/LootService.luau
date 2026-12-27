--!strict
-- Owns every piece of treasure: where it is, whose head it is on, when it cracks loose and who gets paid.
-- Clients only ask. State is replicated as attributes, so late joiners see the same thing as everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dreams = require(Shared.Dreams)
local FleaService = require(script.Parent.FleaService)
local GiantBrain = require(script.Parent.GiantBrain)
local GiantCycle = require(Shared.Giant.GiantCycle)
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
local Powers = require(Shared.Powers)
local RaceService = require(script.Parent.RaceService)
local Upgrades = require(Shared.Upgrades)
local Variants = require(Shared.Loot.Variants)

local TILT_LIMIT = math.cos(math.rad(52)) -- loose loot falls off anything steeper
local TICK = 0.1
local WINDFALL = 12 -- most a piece can pay, in ordinary pieces from the richest part you could rob yourself
local FLAT = Vector3.new(1, 0, 1)

type Loot = {
	id: string,
	kind: string,
	variant: string?,
	def: LootDefs.LootDef,
	tough: number,
	cracked: number, -- how much of that has gone
	spot: string?, -- the spot it is stuck in
	state: string, -- "Stuck" | "Loose" | "Carried" | "Banked"
	bone: string, -- "" means the ground
	at: CFrame, -- relative to the bone, or in the world
	owner: Player?,
	looseSince: number,
	dropped: Player?, -- whoever had it last can't snatch it straight back
	node: Configuration,
}

local LootService = {}

local folder: Folder
local random = Random.new()
local loots: { [string]: Loot } = {}
local stacks: { [Player]: { Loot } } = {}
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
	node:SetAttribute("Crack", math.min(1, loot.cracked / loot.tough))
	node:SetAttribute("Owner", if loot.owner then loot.owner.UserId else 0)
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
		id = id, kind = kind, variant = variant, def = LootDefs.all[kind], tough = LootDefs.tough(kind, variant), cracked = 0,
		spot = nil, state = state, bone = bone, at = at, owner = nil, looseSince = os.clock(), dropped = nil, node = node,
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
	loot.node:Destroy()
end

local function worldFrame(loot: Loot): CFrame
	return if loot.bone == "" then loot.at else GiantBrain.bones()[loot.bone] * loot.at
end

-- Your stack ---------------------------------------------------------------------------------------------------------------
local function restack(player: Player)
	local stack = stacks[player] or {}
	for index, loot in stack do
		loot.node:SetAttribute("Index", index)
	end
	player:SetAttribute("Stack", #stack)
end

local function take(player: Player, loot: Loot)
	local stack = stacks[player] or {}
	stacks[player] = stack
	table.insert(stack, loot)
	loot.state, loot.bone, loot.owner, loot.spot = "Carried", "", player, nil
	loot.node:SetAttribute("Index", #stack)
	publish(loot)
	player:SetAttribute("Stack", #stack)
end

local function room(player: Player): boolean
	return #(stacks[player] or {}) < Upgrades.stack(player)
end

-- Lets loot fall from a point until it lands on the giant or the ground.
local function settle(loot: Loot, from: Vector3)
	from = Island.ashore(from, 8)
	local bones = GiantBrain.bones()
	local half = loot.def.size.Y / 2
	local hit = if from.Y > 12 then GiantGeometry.raycast(GiantBrain.giant(), bones, from + Vector3.yAxis, Vector3.new(0, -1, 0), 600) else nil
	if hit and GiantBrain.isDown() and hit.position.Y > 0 and hit.normal.Y > TILT_LIMIT then
		local frame = GiantGeometry.onSurface(hit.position, hit.normal) * CFrame.new(0, half, 0)
		loot.bone, loot.at = hit.bone, bones[hit.bone]:ToObjectSpace(frame)
	else
		loot.bone, loot.at = "", CFrame.new(from.X, half, from.Z)
	end
	loot.state, loot.owner = "Loose", nil
	loot.looseSince = os.clock()
	publish(loot)
end

-- Knocked flat: the whole stack goes flying, and anybody may have it.
function LootService.scatter(player: Player)
	local stack = stacks[player]
	if not stack or #stack == 0 then
		return
	end
	stacks[player] = {}
	player:SetAttribute("Stack", 0)
	local at = PlayerState.position(player) or Vector3.new(0, 3, -120)
	for index, loot in stack do
		local angle = index / #stack * math.pi * 2 + random:NextNumber(-0.4, 0.4)
		local far = random:NextNumber(9, 19)
		loot.dropped = player
		settle(loot, Vector3.new(at.X + math.cos(angle) * far, 4, at.Z + math.sin(angle) * far))
	end
	effect("scatter", { who = player.UserId, count = #stack })
end

-- Puts the top piece down.
local function drop(player: Player)
	local stack = stacks[player]
	local loot = stack and table.remove(stack)
	if loot then
		loot.dropped = player
		settle(loot, (PlayerState.position(player) or worldFrame(loot).Position) + Vector3.new(0, 2, 0))
		restack(player)
	end
end

local function near(player: Player, loot: Loot, reach: number): boolean
	local position = PlayerState.position(player)
	return position ~= nil and GiantGeometry.boxDistance(worldFrame(loot), loot.def.size, position) <= reach
end

-- A bonk on something stuck. Says how worthwhile the hit was, or nil if there was nothing there.
function LootService.crack(player: Player, id: any, perfect: boolean): number?
	local loot = type(id) == "string" and loots[id]
	if not loot or loot.state ~= "Stuck" or not GiantBrain.isDown() or not near(player, loot, Config.bonk.slack) then
		return nil
	end
	loot.cracked += Upgrades.power(player) * (if perfect then 2 else 1)
	local free = loot.cracked >= loot.tough
	if free then
		local frame = worldFrame(loot)
		if loot.spot then
			refillAt[loot.spot] = if loot.kind == "Jewel" then math.huge else os.clock() + Config.loot.refill
			inSpot[loot.spot], loot.spot = nil, nil
		end
		if room(player) then
			take(player, loot)
		else
			settle(loot, frame.Position + frame.UpVector * 5)
		end
		FleaService.wake(loot.id, loot.def, loot.variant, frame.Position, player)
	else
		publish(loot)
	end
	effect("crack", { id = loot.id, who = player.UserId, free = free, full = free and loot.owner == nil })
	return Levels.order(loot.def.zone)
end

local function onGrab(player: Player, id: any)
	local loot = type(id) == "string" and loots[id]
	if not loot or loot.state ~= "Loose" or not PlayerState.allow(player, "grab", 0.05) or not room(player) then
		return
	end
	if loot.dropped == player and os.clock() - loot.looseSince < Config.stack.mine then
		return
	end
	if near(player, loot, Config.stack.pickup + 16) then
		take(player, loot)
		effect("grabbed", { id = loot.id, who = player.UserId })
	end
end

-- Banking ----------------------------------------------------------------------------------------------------------------------
local function bank(player: Player)
	local stack = stacks[player]
	stacks[player] = {}
	player:SetAttribute("Stack", 0)
	local up = GiantBrain.isUp()
	local dream = Dreams.now()
	local count = #stack
	local haul = Config.stack.pays[math.min(count, #Config.stack.pays)]
	local scale = haul * (if up then Config.stack.upBonus else 1)
	local power = Upgrades.power(player)
	local reach = Levels.reach(power)
	local most = WINDFALL * LootDefs.all[LootDefs.inZone(reach.key)[1]].value
	local bonus = (player:GetAttribute("PayBonus") :: number? or 1) * Powers.times(player, "Coins")
	local luck = Powers.total(player, "Luck") / 100

	local coins, xp, points = 0, 0, 0
	local pieces = {}
	for _, loot in stack do
		local value, gained = LootDefs.worth(loot.kind, loot.variant)
		if loot.kind == "Change" then
			value, gained = LootDefs.change(power)
		end
		local special = Variants.get(loot.variant)
		local rare = if loot.kind == "Change" then 0.5 else loot.def.xp / Levels.zone(loot.def.zone).xp * (if special then special.xp else 1)
		local lucky = random:NextNumber() < luck
		value = math.min(value, most)
		gained = math.min(gained, WINDFALL * reach.xp)
		local paid = math.round(value * scale * dream.pay * bonus * (if lucky then 2 else 1))
		coins += paid
		xp += gained * (if up then Config.stack.upBonus else 1) * dream.xp
		points += Config.race.points * rare * (if up then 2 else 1)
		local first, set, star = false, false, nil :: number?
		if loot.kind ~= "Change" then
			local before = Powers.stars(Powers.found(player, loot.kind))
			first, set = PlayerState.banked(player, loot.kind, value)
			local after = Powers.stars(Powers.found(player, loot.kind))
			star = if after > before then after else nil
			-- The first treasure anyone finds goes straight on, so its power is felt at once.
			if first and #Powers.worn(player) < Levels.slots(Levels.of(player)) then
				PlayerState.wear(player, loot.kind)
			end
		end
		bankedCount += 1
		loots[loot.id] = nil
		loot.state, loot.owner, loot.bone = "Banked", nil, ""
		loot.node:SetAttribute("Slot", bankedCount)
		publish(loot)
		table.insert(pieces, { id = loot.id, kind = loot.kind, variant = loot.variant, coins = paid, first = first, set = set, star = star, lucky = lucky })
	end
	coins, xp, points = math.round(coins), math.max(1, math.round(xp)), math.round(points)
	PlayerState.pay(player, coins)
	RaceService.add(player, points)
	effect("bank", { who = player.UserId, pieces = pieces, coins = coins, xp = xp, points = points, haul = haul, up = up })
	PlayerState.addXp(player, xp)

	JobService.report(player, "bank", count)
	JobService.report(player, "stack", count, true)
	for _, piece in pieces do
		if Look.RARITY[LootDefs.all[piece.kind].rarity].order >= 3 then
			JobService.report(player, "rare", 1)
		end
		if piece.variant then
			JobService.report(player, "special", 1)
		end
	end
	if up then
		JobService.report(player, "awake", count)
	end
	FleaService.leave(player)
	task.delay(2, function()
		-- The camp shows the latest haul. Older pieces make room.
		for _, node in folder:GetChildren() do
			if (node:GetAttribute("Slot") :: number? or math.huge) <= bankedCount - Island.SHELF_SLOTS then
				node:Destroy()
			end
		end
	end)
end

-- New treasure -------------------------------------------------------------------------------------------------------------------
local function fill(spot: MossbackLoot.Spot)
	local rage = GiantBrain.stage() - 1
	local kind = spot.kind or LootDefs.pick(spot.zone, random, 1 + 0.3 * rage)
	local variant = if spot.kind then nil else Variants.roll(random, Dreams.now().luck * (1 + 0.4 * rage))
	local def = LootDefs.all[kind]
	local surface = surfaces[spot.id]
	local loot = create(spot.id, kind, variant, "Stuck", surface.bone, surface.at * CFrame.new(0, def.size.Y * def.proud, 0))
	loot.spot, inSpot[spot.id] = spot.id, loot
end

-- He has just hit the ground: everything on him is fresh.
function LootService.refill()
	for _, loot in table.clone(loots) do
		if loot.state == "Stuck" then
			remove(loot)
		end
	end
	table.clear(refillAt)
	for _, spot in MossbackLoot do
		fill(spot)
	end
end

-- Something falls out of his pockets and bounces across the grass. Everybody nearby gets something they could have cracked.
local function shed(count: number)
	local bones = GiantBrain.bones()
	local from = bones.Belly * Vector3.new(0, 14, -44)
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("Loaded") or player:GetAttribute("Dashing") then
			continue
		end
		local zone = Levels.reach(Upgrades.power(player))
		local at = PlayerState.position(player) or from
		for _ = 1, count do
			local kind = if random:NextNumber() < 0.45 then "Change" else LootDefs.pick(zone.key, random, 1)
			local variant = if kind == "Change" then nil else Variants.roll(random, Dreams.now().luck)
			local angle, far = random:NextNumber(0, math.pi * 2), random:NextNumber(20, 52)
			local rest = Island.ashore(Vector3.new(at.X + math.cos(angle) * far, LootDefs.all[kind].size.Y / 2, at.Z + math.sin(angle) * far), 12)
			create("Shed", kind, variant, "Loose", "", CFrame.new(rest) * CFrame.Angles(0, angle, 0), from)
		end
	end
	effect("shed", { from = from })
end

local function tick()
	local now = os.clock()
	for player, stack in stacks do
		if #stack == 0 then
			continue
		end
		local at = PlayerState.position(player)
		if at and ((at - bankAt) * FLAT).Magnitude < bankRadius and at.Y < bankAt.Y + 14 then
			bank(player)
		end
	end
	local up = GiantBrain.isUp()
	local bones = GiantBrain.bones()
	for _, loot in table.clone(loots) do
		if loot.state ~= "Loose" then
			continue
		end
		if now - loot.looseSince > Config.loot.loose then
			remove(loot)
		elseif loot.bone ~= "" and up then
			-- He is getting up, and it slides off him.
			settle(loot, (bones[loot.bone] * loot.at).Position + Vector3.new(random:NextNumber(-20, 20), 0, -30))
			loot.bone, loot.at = "", CFrame.new(loot.at.X, loot.def.size.Y / 2, loot.at.Z)
			publish(loot)
		end
	end
	if GiantBrain.isDown() then
		for _, spot in MossbackLoot do
			if not inSpot[spot.id] and now >= (refillAt[spot.id] or 0) then
				fill(spot)
			end
		end
	end
	FleaService.tick()
end

-- For tests: a ready-made stack.
function LootService.gift(player: Player, count: number)
	for index = 1, count do
		take(player, create("Gift", LootDefs.book[(index * 7 - 1) % #LootDefs.book + 1], nil, "Loose", "", CFrame.new(0, 4, -120)))
	end
end

function LootService.start(campAt: Vector3, campRadius: number)
	bankAt, bankRadius = campAt, campRadius
	folder = Instance.new("Folder")
	folder.Name = "Loot"
	folder.Parent = ReplicatedStorage

	-- Find each spot once, on the pose the spots were written for.
	local giant = GiantBrain.giant()
	local slump = GiantPose.evaluate(giant, GiantCycle.DEFAULT, 0)
	for _, spot in MossbackLoot do
		local hit = GiantGeometry.raycast(giant, slump, spot.from, spot.toward, 400)
		assert(hit, "No surface under loot spot " .. spot.id)
		surfaces[spot.id] = { bone = hit.bone, at = slump[hit.bone]:ToObjectSpace(GiantGeometry.onSurface(hit.position, hit.normal)) }
	end
	LootService.refill()

	Net.event("Grab").OnServerEvent:Connect(onGrab)
	Net.event("Drop").OnServerEvent:Connect(function(player)
		if PlayerState.allow(player, "drop", 0.15) then
			drop(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		LootService.scatter(player)
		stacks[player] = nil
	end)
	GiantBrain.onPhase(function(_, reason)
		if reason == "landed" then
			LootService.refill()
		end
	end)
	GiantBrain.onDrop(function()
		shed(math.round(2 * Dreams.now().drops))
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			tick()
		end
	end)
end

return LootService
