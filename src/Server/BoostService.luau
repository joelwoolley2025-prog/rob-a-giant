--!strict
-- Hands over boosts bought with Robux. A purchase is only confirmed to Roblox once it is safely in the player's save,
-- together with its receipt number. If anything goes wrong before that, Roblox asks again later and nothing is lost;
-- if it goes wrong after, the receipt number stops it being handed over twice.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local SaveService = require(script.Parent.SaveService)

local BoostService = {}

type Receipt = { PlayerId: number, ProductId: number, PurchaseId: string }

local function give(player: Player, boost: Boosts.Boost)
	PlayerState.boost(player, boost, boost.minutes)
	Net.event("Effect"):FireClient(player, "boost", { key = boost.key })
end

function BoostService.process(receipt: Receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local profile = player and SaveService.profile(player)
	if not player or not profile or not profile.saved or not player:GetAttribute("Loaded") then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not table.find(profile.data.receipts, receipt.PurchaseId) then
		local boost = Boosts.fromProduct(receipt.ProductId)
		if not boost then
			warn("No boost is set up for product " .. receipt.ProductId)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		SaveService.remember(profile.data, receipt.PurchaseId)
		give(player, boost)
	end
	return if SaveService.write(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function BoostService.start()
	MarketplaceService.ProcessReceipt = BoostService.process :: any
	-- In Studio there is nothing to buy, so the button simply hands the boost over for testing.
	Net.event("TryBoost").OnServerEvent:Connect(function(player: Player, key: any)
		local boost = Boosts.get(key)
		if RunService:IsStudio() and boost and PlayerState.allow(player, "boost", 0.3) then
			give(player, boost)
		end
	end)
end

return BoostService
