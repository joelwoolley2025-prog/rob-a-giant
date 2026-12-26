--!strict
-- The giant's fleas. Prying something good loose wakes the ones living under it, and they chase whoever carries it.
-- The server decides when they wake, who they are after and when they give up. Every screen hops them along for itself,
-- and the player being chased is the one who says "ouch", so nobody is ever bitten by a flea they couldn't see coming.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local Dreams = require(Shared.Dreams)
local Levels = require(Shared.Levels)
local LootDefs = require(Shared.Loot.LootDefs)
local Look = require(Shared.Look)
local Variants = require(Shared.Loot.Variants)

type Swarm = { node: Configuration, ends: number }

local MOST = 6

local FleaService = {}

local folder = Instance.new("Folder")
folder.Name = "Fleas"
folder.Parent = ReplicatedStorage
local swarms: { [string]: Swarm } = {} -- by loot id

-- How many live under a piece: none under ordinary things, more under the good stuff.
local function living(def: LootDefs.LootDef, variant: string?): number
	local special = Variants.get(variant)
	return math.clamp(Look.RARITY[def.rarity].order - 1 + (if special then special.fleas else 0) + Dreams.now().fleas, 0, MOST)
end

function FleaService.wake(id: string, def: LootDefs.LootDef, variant: string?, at: Vector3, thief: Player)
	local zone = Levels.zone(def.zone)
	local count = living(def, variant)
	if zone.flea <= 0 or count <= 0 or Boosts.on(thief, "Spray") then
		return
	end
	FleaService.calm(id)
	local node = Instance.new("Configuration")
	node.Name = id
	node:SetAttribute("Count", count)
	node:SetAttribute("From", at)
	node:SetAttribute("Born", workspace:GetServerTimeNow())
	node:SetAttribute("Speed", zone.flea * Config.flea.pace)
	node:SetAttribute("Target", thief.UserId)
	swarms[id] = { node = node, ends = os.clock() + Config.flea.wakes + Config.flea.lasts }
	node.Parent = folder
end

-- They follow the loot, not the player. With nobody carrying it, they mill about and wait.
function FleaService.follow(id: string, thief: Player?)
	local swarm = swarms[id]
	if swarm then
		swarm.node:SetAttribute("Target", if thief and not Boosts.on(thief, "Spray") then thief.UserId else 0)
	end
end

function FleaService.calm(id: string)
	local swarm = swarms[id]
	if swarm then
		swarms[id] = nil
		swarm.node:Destroy()
	end
end

function FleaService.tick()
	local now = os.clock()
	for id, swarm in swarms do
		if now > swarm.ends then
			FleaService.calm(id)
		end
	end
end

return FleaService
