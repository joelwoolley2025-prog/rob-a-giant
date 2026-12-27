--!strict
-- Chooses each night's twist, and tells everyone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local GiantBrain = require(script.Parent.GiantBrain)

local DreamService = {}

local random = Random.new()
local GRAVITY = workspace.Gravity

local function set(key: string)
	ReplicatedStorage:SetAttribute("Dream", key)
	workspace.Gravity = GRAVITY * Dreams.now().gravity
end

function DreamService.start()
	set("Quiet") -- a new server starts plainly, so new players learn the ordinary rules first
	GiantBrain.onNight(function()
		set(Dreams.pick(random, Dreams.now().key))
	end)
end

return DreamService
