--!strict
-- Every remote in the game, in one list. The server creates them; clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RELIABLE = { "PryStart", "PryEnd", "Grab", "Drop", "Heave", "Hair", "Buy", "TryBoost", "Knocked", "Escaped", "Dodged", "DashStart", "DashCheck", "DashLeave", "Effect", "LabPlace", "LabReport" }
local UNRELIABLE = { "RiderState", "LabSteer" }

local folder: Folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in RELIABLE do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in UNRELIABLE do
		local remote = Instance.new("UnreliableRemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

local Net = {}

function Net.event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Net.unreliable(name: string): UnreliableRemoteEvent
	return folder:WaitForChild(name) :: UnreliableRemoteEvent
end

function Net.isFiniteVector(value: any): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	local magnitude = value.Magnitude
	return magnitude == magnitude and magnitude < 1e6
end

function Net.isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < 1e12
end

return Net
