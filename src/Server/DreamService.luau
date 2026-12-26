--!strict
-- Chooses what he dreams about each night, and tells everyone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local SleepService = require(script.Parent.SleepService)

local DreamService = {}

local random = Random.new()
local GRAVITY = workspace.Gravity

local function set(key: string)
	ReplicatedStorage:SetAttribute("Dream", key)
	workspace.Gravity = GRAVITY * Dreams.now().gravity
end

-- Has to be listening before the loot is, because the dream decides what a new night's loot is like.
function DreamService.start()
	set("Quiet") -- a new server starts plainly, so new players learn the ordinary rules first
	SleepService.onPhase(function(phase)
		if phase == "Asleep" and SleepService.sleptFor() < 1 then
			set(Dreams.pick(random, Dreams.now().key))
		end
	end)
end

return DreamService
