--!strict
-- Runs the giant's night: asleep, stirring, awake, asleep again in a new pose. Owns the shared noise meter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)

local SleepService = {}

local def: GiantTypes.GiantDef
local cycle: GiantTypes.Cycle = GiantCycle.DEFAULT
local noise = 0
local sleptAt, wakeBy = 0, 0
local wakeReason = ""
local restIndex = 1
local listeners: { (phase: string, reason: string) -> () } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function nextRest(): string
	return def.restPoses[restIndex % #def.restPoses + 1]
end

local function enter(phase: string, start: number, duration: number, reason: string)
	local stir = GiantPose.stirAmount(cycle, now() - cycle.start)
	if phase == "Asleep" and cycle.phase == "Awake" then
		restIndex = restIndex % #def.restPoses + 1
		stir = 0
	end
	cycle = {
		phase = phase, start = start, duration = duration,
		rest = def.restPoses[restIndex], next = nextRest(), stir = stir,
	}
	GiantCycle.write(cycle)
	for _, listener in listeners do
		task.spawn(listener, phase, reason)
	end
end

local function fallAsleep()
	noise = 0
	sleptAt = now()
	wakeBy = sleptAt + Config.cycle.maxSleep
	ReplicatedStorage:SetAttribute("SleptAt", sleptAt)
	enter("Asleep", sleptAt, 1e9, "settled")
end

function SleepService.phase(): string
	return cycle.phase
end

-- True once it has actually started to rise, not during the hush before it.
function SleepService.isUp(): boolean
	return cycle.phase == "Awake" and now() >= cycle.start
end

function SleepService.awakeFor(): number
	return if cycle.phase == "Awake" then now() - cycle.start else -1
end

function SleepService.sleptFor(): number
	return now() - sleptAt
end

function SleepService.bones(): GiantTypes.Bones
	return GiantPose.evaluate(def, cycle, now())
end

function SleepService.giant(): GiantTypes.GiantDef
	return def
end

function SleepService.onPhase(listener: (string, string) -> ())
	table.insert(listeners, listener)
end

-- A full server makes more noise than one player, so each player's share shrinks as it fills.
function SleepService.addNoise(amount: number)
	if cycle.phase == "Awake" then
		return
	end
	local crowd = 0.6 + 0.4 * math.max(1, #Players:GetPlayers())
	noise = math.clamp(noise + amount * Dreams.now().noise / crowd, 0, 100)
end

function SleepService.wake(reason: string)
	if cycle.phase == "Awake" then
		return
	end
	wakeReason = reason
	enter("Awake", now() + Config.cycle.hush, Config.cycle.awake, wakeReason)
end

function SleepService.start(giant: GiantTypes.GiantDef)
	def = giant
	fallAsleep()
	local sincePublish = 0
	RunService.Heartbeat:Connect(function(dt)
		local t = now()
		if cycle.phase == "Awake" then
			if t >= cycle.start + cycle.duration then
				fallAsleep()
			end
		else
			noise = math.max(0, noise - Config.noise.decay * dt)
			local timeUp = t >= wakeBy - Config.cycle.stirBeforeTimer
			if noise >= 99.5 then
				SleepService.wake("noise")
			elseif t >= wakeBy then
				SleepService.wake("timer")
			elseif cycle.phase == "Asleep" and (noise >= Config.cycle.stirAt or timeUp) then
				enter("Stirring", t, 1e9, if timeUp then "timer" else "noise")
			elseif cycle.phase == "Stirring" and noise < Config.cycle.calmAt and not timeUp then
				enter("Asleep", t, 1e9, "calmed")
			end
		end
		sincePublish += dt
		if sincePublish >= 0.1 then
			sincePublish = 0
			ReplicatedStorage:SetAttribute("Noise", math.round(if cycle.phase == "Awake" then 100 else noise))
		end
	end)
end

return SleepService
