--!strict
-- What a bonk is worth. The screen shows the number at once, and the server works out the same one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Dreams = require(script.Parent.Dreams)
local Powers = require(script.Parent.Powers)
local Upgrades = require(script.Parent.Upgrades)

local B, D = Config.bonk, Config.dizzy

local BonkMath = {}

-- `chain` is 1 for the first bonk of a chain.
function BonkMath.coins(player: Player, worth: number, chain: number, perfect: boolean): number
	local coins = B.coins * Upgrades.power(player) * worth * (1 + B.coinsPerCombo * (math.min(chain, 40) - 1)) * (if perfect then 2 else 1)
	return math.max(1, math.round(coins * (player:GetAttribute("PayBonus") :: number? or 1) * Powers.times(player, "Coins") * Dreams.now().pay))
end

function BonkMath.dizzy(player: Player, key: string, chain: number, perfect: boolean): number
	local special = if key == "Nose" then D.nose elseif key == "Crown" then D.crown else 1
	return special * (if perfect then D.perfect else 1) * (1 + D.perCombo * (math.min(chain, D.comboCap) - 1)) * Powers.times(player, "Dizzy")
end

-- Full bar for this many players at this rage.
function BonkMath.bar(players: number, stage: number): number
	return D.base * (1 + D.perPlayer * math.max(0, players - 1)) * (1 + D.perStage * (stage - 1))
end

-- Seconds a chain waits for the next bonk.
function BonkMath.keeps(player: Player): number
	return B.keeps * Powers.times(player, "Chain")
end

function BonkMath.reach(player: Player, inAir: boolean): number
	return (if inAir then B.airReach else B.reach) * (0.6 + 0.4 * Upgrades.spring(player)) * Powers.times(player, "Reach")
end

function BonkMath.stage(): number
	local text = ReplicatedStorage:GetAttribute("GiantCycle") :: string? or ""
	return tonumber(string.split(text, "|")[4]) or 1
end

return BonkMath
