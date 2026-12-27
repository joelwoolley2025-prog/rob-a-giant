--!strict
-- The giant's fleas. Cracking something good loose wakes the ones living under it, and they chase whoever took it.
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

type Swarm = { node: Configuration, ends: number, thief: Player }

local MOST = 6

local FleaService = {}

local folder = Instance.new("Folder")
folder.Name = "Fleas"
folder.Parent = ReplicatedStorage
local swarms: { [string]: Swarm } = {} -- by loot id

-- How many live under a piece: none under ordinary things, more under the good stuff.
local function living(def: LootDefs.LootDef, variant: string?): number
	local special = Variants.get(variant)
	return math.clamp(Look.RARITY[def.rarity].order - 2 + (if special then special.fleas else 0) + Dreams.now().fleas, 0, MOST)
end

local function calm(id: string)
	local swarm = swarms[id]
	if swarm then
		swarms[id] = nil
		swarm.node:Destroy()
	end
end

function FleaService.wake(id: string, def: LootDefs.LootDef, variant: string?, at: Vector3, thief: Player)
	local zone = Levels.zone(def.zone)
	local count = living(def, variant)
	if zone.flea <= 0 or count <= 0 or Boosts.on(thief, "Spray") then
		return
	end
	for _, swarm in swarms do
		if swarm.thief == thief then
			return -- one lot at a time is plenty
		end
	end
	calm(id)
	local node = Instance.new("Configuration")
	node.Name = id
	node:SetAttribute("Count", count)
	node:SetAttribute("From", at)
	node:SetAttribute("Born", workspace:GetServerTimeNow())
	node:SetAttribute("Speed", zone.flea * Config.flea.pace)
	node:SetAttribute("Target", thief.UserId)
	swarms[id] = { node = node, ends = os.clock() + Config.flea.wakes + Config.flea.lasts, thief = thief }
	node.Parent = folder
end

-- Squashed one. True if there was one to squash.
function FleaService.bonked(id: string): boolean
	local swarm = swarms[id]
	if not swarm then
		return false
	end
	local left = (swarm.node:GetAttribute("Count") :: number) - 1
	swarm.node:SetAttribute("Count", left)
	if left <= 0 then
		calm(id)
	end
	return true
end

-- Safe at camp, or already bitten: they lose interest.
function FleaService.leave(thief: Player)
	for id, swarm in swarms do
		if swarm.thief == thief then
			calm(id)
		end
	end
end

function FleaService.tick()
	local now = os.clock()
	for id, swarm in swarms do
		if now > swarm.ends or not swarm.thief.Parent then
			calm(id)
		end
	end
end

return FleaService
