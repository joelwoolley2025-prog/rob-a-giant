--!strict
-- Every bonk goes through here: was it really within reach, how long is the chain, and what does it pay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BonkMath = require(ReplicatedStorage.Shared.BonkMath)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local FleaService = require(script.Parent.FleaService)
local GiantBrain = require(script.Parent.GiantBrain)
local GiantTypes = require(ReplicatedStorage.Shared.Giant.GiantTypes)
local JobService = require(script.Parent.JobService)
local Levels = require(ReplicatedStorage.Shared.Levels)
local LootService = require(script.Parent.LootService)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local RaceService = require(script.Parent.RaceService)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local B = Config.bonk

type Chain = { count: number, at: number, numb: { [string]: number } }

local BonkService = {}

local chains: { [Player]: Chain } = {}
local sores: { [string]: GiantTypes.Sore } = {}

local function xpFor(player: Player, worth: number): number
	return math.max(1, math.round(B.xp * worth * (0.6 + Levels.need(Levels.of(player)) * 0.009) * Dreams.now().xp))
end

local function onBonk(player: Player, kind: any, key: any, perfect: any)
	if type(kind) ~= "string" or not PlayerState.allow(player, "bonk", B.gap * 0.7) then
		return
	end
	local now = os.clock()
	local chain = chains[player]
	if not chain then
		chain = { count = 0, at = 0, numb = {} }
		chains[player] = chain
	end
	local at = PlayerState.position(player)
	if not at then
		return
	end
	local great = perfect == true
	local worth = 0
	if kind == "sore" then
		local sore = type(key) == "string" and sores[key]
		if not sore or not GiantBrain.isUp() or now < (chain.numb[key] or 0) then
			return
		end
		if (GiantBrain.bones()[sore.bone] * sore.at - at).Magnitude > B.slack then
			return
		end
		chain.numb[key] = now + B.numb * 0.8
		worth = sore.worth
	elseif kind == "loot" then
		local order = LootService.crack(player, key, great)
		if not order then
			return
		end
		worth = 0.6 + order * 0.2
	elseif kind == "boulder" then
		local rock = if Net.isFiniteNumber(key) then GiantBrain.boulderAt(key) else nil
		if not rock or (rock - at).Magnitude > B.slack or not GiantBrain.sendBack(key, player) then
			return
		end
		worth = 4
		JobService.report(player, "return", 1)
	elseif kind == "flea" then
		if type(key) ~= "string" or not FleaService.bonked(key) then
			return
		end
		worth = 1.5
	else
		return
	end

	chain.count = if now - chain.at > BonkMath.keeps(player) + 0.6 then 1 else chain.count + 1
	chain.at = now
	local count = chain.count
	local coins, xp = BonkMath.coins(player, worth, count, great), xpFor(player, worth)
	PlayerState.pay(player, coins)
	PlayerState.addXp(player, xp)
	RaceService.add(player, B.points * worth)
	if kind == "sore" then
		GiantBrain.daze(player, BonkMath.dizzy(player, key, count, great))
		JobService.report(player, "bonk", 1)
		if key == "Nose" then
			JobService.report(player, "nose", 1)
		end
	end
	if great then
		JobService.report(player, "perfect", 1)
	end
	if count >= 3 then
		JobService.report(player, "chain", count, true)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Net.event("Effect"):FireClient(other, "bonkSeen", { who = player.UserId, kind = kind, key = key, great = great })
		end
	end
end

-- Down he goes. Everyone who helped is paid, and whoever landed the last one gets the credit.
local function onKnockout(by: Player?, gave: { [Player]: number })
	local total, best, most = 0, nil :: Player?, 0
	for player, amount in gave do
		total += amount
		if amount > most then
			best, most = player, amount
		end
	end
	local pay = {}
	for player, amount in gave do
		if player.Parent and amount > total * 0.04 then
			local need = Levels.need(Levels.of(player))
			local coins = math.round(Upgrades.wage(player) * Config.pay.knockout * Dreams.now().pay)
			local xp = math.round(need * 0.1 * Dreams.now().xp)
			PlayerState.pay(player, coins)
			PlayerState.addXp(player, xp)
			JobService.report(player, "knockout", 1)
			pay[tostring(player.UserId)] = { coins = coins, xp = xp, share = amount / total }
		end
	end
	if by and by.Parent then
		RaceService.add(by, Config.race.knockout)
	end
	Net.event("Effect"):FireAllClients("knockout", {
		by = by and by.UserId, best = best and best.UserId, pay = pay, stage = GiantBrain.stage(),
	})
end

function BonkService.start()
	for _, sore in GiantBrain.giant().sores do
		sores[sore.key] = sore
	end
	Net.event("Bonk").OnServerEvent:Connect(onBonk)
	Net.event("Knocked").OnServerEvent:Connect(function(player: Player)
		if PlayerState.allow(player, "knocked", 0.8) then
			local chain = chains[player]
			if chain then
				chain.count = 0
			end
			LootService.scatter(player)
			FleaService.leave(player)
		end
	end)
	GiantBrain.onKnockout(onKnockout)
	Players.PlayerRemoving:Connect(function(player)
		chains[player] = nil
	end)
	-- Boost names live here so a typo fails at start, not in the middle of a night.
	assert(Boosts.get("Slippers") and Boosts.get("Muscle") and Boosts.get("Nimble"))
end

return BonkService
