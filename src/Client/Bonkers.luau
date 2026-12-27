--!strict
-- What everyone swings. Built from the player's Bonker level, held in the right hand, bigger and sillier as it grows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(ReplicatedStorage.Shared.Look)
local PropDefs = require(ReplicatedStorage.Shared.PropDefs)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local rgb = Color3.fromRGB
local WOOD, WOOD_LIGHT, IRON = rgb(150, 92, 54), rgb(222, 164, 104), rgb(96, 102, 128)

type Held = { look: string, parts: { BasePart }, offsets: { CFrame }, swungAt: number }

local Bonkers = {}

local held: { [Player]: Held } = {}
local folder: Folder

local LYING = CFrame.Angles(0, 0, math.rad(90)) -- a rod's length runs along X; this stands it up

-- Everything is drawn along +Y: the hand is at the origin, the business end at the top.
local function build(weapon: Upgrades.Weapon): Held
	local parts, offsets = {}, {}
	local function add(part: BasePart)
		Shapes.decor(part, true).Parent = folder
		table.insert(parts, part)
		table.insert(offsets, part.CFrame)
	end
	local function handle(long: number, wide: number, color: Color3)
		add(Shapes.rod(Vector3.new(long, wide, wide), CFrame.new(0, long / 2 - 0.8, 0) * LYING, color))
	end
	if weapon.look == "spoon" then
		handle(4.4, 0.42, WOOD_LIGHT)
		add(Shapes.blob(Vector3.new(1.7, 2.1, 0.7), CFrame.new(0, 4.3, 0), WOOD_LIGHT))
		add(Shapes.blob(Vector3.new(1.15, 1.5, 0.5), CFrame.new(0, 4.35, -0.18), WOOD))
	elseif weapon.look == "pan" then
		handle(3.4, 0.5, rgb(52, 46, 66))
		add(Shapes.rod(Vector3.new(0.55, 3.6, 3.6), CFrame.new(0, 4.3, 0) * CFrame.Angles(0, math.rad(90), 0), IRON))
		add(Shapes.rod(Vector3.new(0.3, 3, 3), CFrame.new(0, 4.3, -0.22) * CFrame.Angles(0, math.rad(90), 0), rgb(58, 60, 82)))
	elseif weapon.look == "mallet" then
		handle(5, 0.5, rgb(255, 214, 92))
		add(Shapes.rod(Vector3.new(4.2, 2.6, 2.6), CFrame.new(0, 4.8, 0) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 84, 104)))
		for _, side in { -1, 1 } do
			add(Shapes.rod(Vector3.new(0.5, 3, 3), CFrame.new(0, 4.8, side * 1.9) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 214, 92)))
		end
	elseif weapon.look == "anvil" then
		handle(5.4, 0.6, WOOD)
		add(Shapes.box(Vector3.new(2.4, 1.3, 5.2), CFrame.new(0, 5.8, 0), IRON))
		add(Shapes.box(Vector3.new(1.7, 1.2, 2.2), CFrame.new(0, 4.8, 0), rgb(76, 82, 106)))
		add(Shapes.box(Vector3.new(2.4, 0.8, 3.4), CFrame.new(0, 4.1, 0), IRON))
	elseif weapon.look == "star" then
		handle(5.4, 0.55, rgb(186, 120, 255))
		for index = 0, 2 do
			add(Shapes.box(Vector3.new(3.1, 3.1, 1.5), CFrame.new(0, 5.7, 0) * CFrame.Angles(0, 0, math.rad(index * 30)), Look.GOLD, Enum.Material.Neon))
		end
		add(Shapes.blob(Vector3.one * 2.4, CFrame.new(0, 5.7, 0), rgb(255, 246, 200), Enum.Material.Neon))
	else
		local name = weapon.prop or "Drumstick"
		local native = PropDefs[name].native
		local size = native * (5.4 / native.Y)
		handle(1.8, 0.5, WOOD)
		add(Shapes.prop(name, size, CFrame.new(0, 3.3, 0)))
	end
	return { look = weapon.look .. (weapon.prop or ""), parts = parts, offsets = offsets, swungAt = -1 }
end

local function clear(player: Player)
	local mine = held[player]
	if mine then
		held[player] = nil
		for _, part in mine.parts do
			part:Destroy()
		end
	end
end

function Bonkers.swing(player: Player)
	local mine = held[player]
	if mine then
		mine.swungAt = os.clock()
	end
end

-- 0 while still, rising to 1 as the swing comes through. For the arms.
function Bonkers.swinging(player: Player): number
	local mine = held[player]
	local s = if mine then (os.clock() - mine.swungAt) / 0.28 else 1
	return if s >= 0 and s < 1 then 1 - s else 0
end

function Bonkers.start()
	folder = Instance.new("Folder")
	folder.Name = "Bonkers"
	folder.Parent = workspace
	Players.PlayerRemoving:Connect(clear)
end

function Bonkers.render()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hand = character and character:FindFirstChild("RightHand") :: BasePart?
		if not hand or player:GetAttribute("Dashing") then
			clear(player)
			continue
		end
		local weapon = Upgrades.weapon(player:GetAttribute("PowerLevel") :: number? or 1)
		local mine = held[player]
		if not mine or mine.look ~= weapon.look .. (weapon.prop or "") then
			clear(player)
			mine = build(weapon)
			held[player] = mine
		end
		-- Resting over the shoulder; brought down in front when it swings.
		local grip = hand.CFrame * CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-80), 0, 0)
		local frames = table.create(#mine.parts)
		for index, offset in mine.offsets do
			frames[index] = grip * offset
		end
		workspace:BulkMoveTo(mine.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Bonkers
