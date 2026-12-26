--!strict
-- Passes each rider's place on the giant to the other players. Checked and rate-limited, never trusted for gameplay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local Net = require(ReplicatedStorage.Shared.Net)

local MIN_GAP = 1 / 40
local MAX_OFFSET = 160 -- no point on a bone is further than this from the bone's origin

local FRESH = 2 -- seconds before a silent rider's place stops counting

type Place = { bone: string, position: Vector3, at: number }

local RiderRelay = {}

local places: { [Player]: Place } = {}

-- The player's last reported place on the giant, or nil if they are on the ground.
function RiderRelay.placeOf(player: Player): Place?
	local place = places[player]
	return if place and os.clock() - place.at < FRESH then place else nil
end

function RiderRelay.start()
	local remote = Net.unreliable("RiderState")
	local lastSeen: { [Player]: number } = {}
	remote.OnServerEvent:Connect(function(player: Player, bone: any, position: any, look: any)
		local now = os.clock()
		if now - (lastSeen[player] or 0) < MIN_GAP then
			return
		end
		lastSeen[player] = now
		if type(bone) ~= "number" or bone % 1 ~= 0 or bone < 0 or bone > #GiantPose.BONES then
			return
		end
		if not Net.isFiniteVector(position) or not Net.isFiniteVector(look) then
			return
		end
		if position.Magnitude > MAX_OFFSET or look.Magnitude > 1.1 then
			return
		end
		places[player] = if bone == 0 then nil :: any else { bone = GiantPose.BONES[bone], position = position, at = now }
		for _, other in Players:GetPlayers() do
			if other ~= player then
				remote:FireClient(other, player, bone, position, look)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSeen[player] = nil
		places[player] = nil
	end)
end

return RiderRelay
