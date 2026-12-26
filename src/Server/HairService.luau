--!strict
-- The deliberate wake. Tickle its toe or pull its nose hair on the beat until the giant can't sleep any more.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Beat = require(ReplicatedStorage.Shared.Beat)
local Config = require(ReplicatedStorage.Shared.Config)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local Net = require(ReplicatedStorage.Shared.Net)
local LootService = require(script.Parent.LootService)
local PlayerState = require(script.Parent.PlayerState)
local SleepService = require(script.Parent.SleepService)

local HairService = {}

local progress = 0
local waking = false
local pulls: { [Player]: number } = {}
local lastBeat = 0

-- One person can wake it for a few friends. A full server has to agree.
local function pullersNeeded(): number
	local count = #Players:GetPlayers()
	return if count <= 3 then 1 elseif count <= 7 then 2 else 3
end

local function set(value: number)
	progress = math.clamp(value, 0, 1)
	ReplicatedStorage:SetAttribute("Hair", math.round(progress * 100))
	ReplicatedStorage:SetAttribute("HairNeeds", pullersNeeded())
end

local function reached(position: Vector3): GiantTypes.Waker?
	local bones = SleepService.bones()
	for _, waker in SleepService.giant().wakers do
		if (position - bones[waker.bone] * waker.at).Magnitude <= Config.hair.reach + 7 then
			return waker
		end
	end
	return nil
end

function HairService.start()
	set(0)
	Net.event("Hair").OnServerEvent:Connect(function(player: Player, pressedAt: any)
		local at = LootService.pressTime(pressedAt)
		if not at or waking or SleepService.phase() == "Awake" or not PlayerState.allow(player, "hair", 0.25) then
			return
		end
		if SleepService.sleptFor() < Config.hair.lockedFor then
			return
		end
		local position = PlayerState.position(player)
		local waker = position and reached(position)
		if not waker then
			return
		end
		local hit, beat = Beat.heaveHit(SleepService.giant().snorePeriod, at)
		if not hit then
			set(progress - 0.08)
			return
		end
		pulls[player] = beat
		local together = 0
		for _, theirs in pulls do
			if theirs == beat then
				together += 1
			end
		end
		if together < pullersNeeded() or beat == lastBeat then
			Net.event("Effect"):FireAllClients("hairWait", { who = player.UserId })
			return
		end
		lastBeat = beat
		set(progress + Config.hair.perBeat)
		Net.event("Effect"):FireAllClients("hairPull", { progress = progress, key = waker.key })
		if progress >= 0.99 then
			waking = true
			Net.event("Effect"):FireAllClients("wakeWarning", { who = player.UserId, key = waker.key })
			task.wait(Config.hair.warning)
			Net.event("Effect"):FireAllClients("wakeUp", { key = waker.key })
			SleepService.wake(waker.key)
			waking = false
			set(0)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pulls[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if progress > 0 and not waking then
				set(progress - Config.hair.decay)
			end
		end
	end)
end

return HairService
