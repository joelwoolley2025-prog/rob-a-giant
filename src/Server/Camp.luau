--!strict
-- The camp at the giant's feet, in grey. Built from code because parts are not in Git.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)

local Camp = {}

Camp.BANK = Vector3.new(0, 0.5, -205)
Camp.RADIUS = 15
Camp.PAD = Vector3.new(34, 0.5, -205)

local function block(parent: Instance, name: string, size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = at
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.Parent = parent
	return part
end

function Camp.start()
	local model = Instance.new("Model")
	model.Name = "Camp"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local grey, dark = Color3.fromRGB(140, 140, 146), Color3.fromRGB(96, 98, 106)

	block(model, "Bank", Vector3.new(1, Camp.RADIUS * 2, Camp.RADIUS * 2), CFrame.new(Camp.BANK) * flat, Color3.fromRGB(255, 244, 220), Enum.PartType.Cylinder)
	local column = block(model, "BankLight", Vector3.new(220, 5, 5), CFrame.new(Camp.BANK + Vector3.new(0, 110, 0)) * flat, Color3.fromRGB(255, 244, 220), Enum.PartType.Cylinder)
	column.Material = Enum.Material.Neon
	column.Transparency = 0.8
	column.CanCollide = false
	column.CanQuery = false
	column.CastShadow = false
	block(model, "StrengthPad", Vector3.new(1, 13, 13), CFrame.new(Camp.PAD) * flat, dark, Enum.PartType.Cylinder)
	block(model, "Weight", Vector3.new(9, 1.2, 1.2), CFrame.new(Camp.PAD + Vector3.new(0, 4, -8)), grey)
	for _, x in { -4.5, 4.5 } do
		block(model, "WeightEnd", Vector3.new(1.6, 4, 4), CFrame.new(Camp.PAD + Vector3.new(x, 4, -8)), dark, Enum.PartType.Cylinder)
	end
	block(model, "Shelf", Vector3.new(96, 2, 34), CFrame.new(0, 0.6, -244), grey)
	for _, spot in { Vector3.new(-40, 0, -196), Vector3.new(-52, 0, -216), Vector3.new(58, 0, -190) } do
		block(model, "Tent", Vector3.new(14, 9, 14), CFrame.new(spot + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, spot.X, 0), dark)
	end
	model.Parent = workspace

	Net.event("Buy").OnServerEvent:Connect(function(player: Player)
		local position = PlayerState.position(player)
		if not PlayerState.allow(player, "buy", 0.25) or not position or (position - Camp.PAD).Magnitude > 16 then
			return
		end
		if PlayerState.buyStrength(player) then
			Net.event("Effect"):FireClient(player, "bought", { strength = PlayerState.strength(player) })
		end
	end)
end

return Camp
