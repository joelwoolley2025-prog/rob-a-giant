--!strict
-- The deliberate wake. Pull the nose hair on the beat until the giant sneezes itself awake.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Beat = require(ReplicatedStorage.Shared.Beat)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local LootService = require(script.Parent.LootService)
local PlayerState = require(script.Parent.PlayerState)
local SleepService = require(script.Parent.SleepService)

local HairService = {}

local progress = 0
local sneezing = false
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

function HairService.start()
	set(0)
	Net.event("Hair").OnServerEvent:Connect(function(player: Player, pressedAt: any)
		local at = LootService.pressTime(pressedAt)
		if not at or sneezing or SleepService.phase() == "Awake" or not PlayerState.allow(player, "hair", 0.25) then
			return
		end
		if SleepService.sleptFor() < Config.hair.lockedFor then
			return
		end
		local giant = SleepService.giant()
		local position = PlayerState.position(player)
		if not position or (position - SleepService.bones()[giant.hair.bone] * giant.hair.at).Magnitude > Config.hair.reach + 7 then
			return
		end
		local hit, beat = Beat.heaveHit(giant.snorePeriod, at)
		if not hit then
			set(progress - 0.08)
			Net.event("Effect"):FireAllClients("hairMiss", { who = player.UserId })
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
		Net.event("Effect"):FireAllClients("hairPull", { progress = progress })
		if progress >= 0.99 then
			sneezing = true
			Net.event("Effect"):FireAllClients("sneezeWarning", { who = player.UserId, seconds = Config.hair.warning })
			task.wait(Config.hair.warning)
			Net.event("Effect"):FireAllClients("sneeze", {})
			SleepService.wake("sneeze")
			sneezing = false
			set(0)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pulls[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if progress > 0 and not sneezing then
				set(progress - Config.hair.decay)
			end
		end
	end)
end

return HairService
