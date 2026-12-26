--!strict
-- Passes each rider's place on the giant to the other players. Checked and rate-limited, never trusted for gameplay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GiantPose = require(ReplicatedStorage.Shared.Giant.GiantPose)
local Net = require(ReplicatedStorage.Shared.Net)

local MIN_GAP = 1 / 40
local MAX_OFFSET = 160 -- no point on a bone is further than this from the bone's origin

local RiderRelay = {}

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
		for _, other in Players:GetPlayers() do
			if other ~= player then
				remote:FireClient(other, player, bone, position, look)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSeen[player] = nil
	end)
end

return RiderRelay
