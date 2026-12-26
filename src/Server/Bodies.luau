--!strict
-- Players pass through each other. On a narrow giant, bumping bodies shove friends off ledges and drag shared hauls aside.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local GROUP = "Players"

local Bodies = {}

local function ghost(thing: Instance)
	if thing:IsA("BasePart") then
		thing.CollisionGroup = GROUP
	end
end

local function dress(character: Model)
	character.DescendantAdded:Connect(ghost)
	for _, thing in character:GetDescendants() do
		ghost(thing)
	end
end

function Bodies.start()
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	local function added(player: Player)
		player.CharacterAdded:Connect(dress)
		if player.Character then
			dress(player.Character)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, player in Players:GetPlayers() do
		added(player)
	end
end

return Bodies