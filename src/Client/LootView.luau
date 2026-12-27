--!strict
-- Draws every piece of treasure on this client, from the state the server publishes.
-- A stack is worked out from its owner as seen on this screen, so it never lags behind their head.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local GiantGeometry = require(ReplicatedStorage.Shared.Giant.GiantGeometry)
local Goblin = require(script.Parent.Goblin)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Kit = require(script.Parent.Kit)
local Look = require(ReplicatedStorage.Shared.Look)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local Powers = require(ReplicatedStorage.Shared.Powers)
local PropDefs = require(ReplicatedStorage.Shared.PropDefs)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Variants = require(ReplicatedStorage.Shared.Loot.Variants)

local BLEND = 0.3
local LEAP = 18 -- how high banked loot arcs on its way to the display
local HEAD = 2.1 -- from the middle of a person to the bottom of their stack
local SMALL = Config.stack.size
local RIGHT_WAY_UP = CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.rad(90), 0, 0) -- lays an upright mesh on its back

export type View = {
	id: string,
	kind: string,
	node: Instance,
	def: LootDefs.LootDef,
	name: string, -- with its variant in front
	color: Color3, -- of its rarity, or its variant
	worth: number, -- before anyone's bonuses
	tough: number,
	part: BasePart,
	look: CFrame, -- from the space the loot takes up to the mesh inside it
	mesh: SpecialMesh,
	native: Vector3, -- the mesh's scale at full size
	scale: number,
	tint: Vector3,
	tag: BillboardGui,
	topLine: TextLabel,
	tagLine: TextLabel,
	beam: BasePart?,
	state: string,
	owner: number, -- user id, or 0
	key: string, -- changes whenever the loot starts being somewhere new
	shown: CFrame,
	blend: CFrame, -- where it was, relative to where it is now
	blendAt: number,
	blendFor: number,
	fallFrom: Vector3?,
	fallAt: number,
	fallTime: number,
	looseAt: number,
	askedAt: number,
	hitAt: number, -- when it was last bonked, for the shudder
}

type Tower = { lean: Vector3, speed: Vector3, tall: number, count: number }

local me = Players.LocalPlayer

local LootView = {}
LootView.__index = LootView

export type LootView = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	folder: Folder,
	views: { [Instance]: View },
	pet: Goblin.Goblin,
	towers: { [number]: Tower },
	target: string?, -- its label hides behind the prompt
	robbing: boolean, -- he is down, and it is all there for the taking
	onPlinth: ((View, Vector3) -> ())?,
}, LootView))

function LootView.new(body: GiantBody.GiantBody): LootView
	local folder = Instance.new("Folder")
	folder.Name = "LootView"
	folder.Parent = workspace
	local self = setmetatable({
		body = body, folder = folder, views = {}, pet = Goblin.new(folder), towers = {}, target = nil, robbing = false, onPlinth = nil,
	}, LootView)
	local source = ReplicatedStorage:WaitForChild("Loot")
	source.ChildAdded:Connect(function(node)
		self:add(node)
	end)
	source.ChildRemoved:Connect(function(node)
		local view = self.views[node]
		if view then
			view.part:Destroy()
			if view.beam then
				view.beam:Destroy()
			end
			self.views[node] = nil
		end
	end)
	for _, node in source:GetChildren() do
		self:add(node)
	end
	return self
end

-- Rarity, name, value: three fat lines floating over everything worth taking.
local function label(part: BasePart, def: LootDefs.LootDef, rarity: Look.Rarity, name: string, special: boolean): (BillboardGui, TextLabel, TextLabel)
	local big = 1 + rarity.order * 0.12
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(8 * big, 3.9 * big)
	gui.StudsOffsetWorldSpace = Vector3.new(0, math.max(def.size.X, def.size.Y, def.size.Z) * 0.5 + 1.9 * big, 0)
	gui.AlwaysOnTop = rarity.order >= 5 -- the rest hide behind the giant, or the screen is all labels
	gui.LightInfluence = 0
	gui.DistanceLowerLimit = 34 -- stops it filling the screen when you stand next to it
	gui.MaxDistance = if rarity.order >= 6 then 900 elseif rarity.order >= 5 then 240 else 85 + rarity.order * 12
	if special then
		gui.MaxDistance = math.max(gui.MaxDistance, 200)
	end
	local lines = {
		{ string.upper(rarity.name), rarity.color, 0, 0.27 }, { name, Color3.new(1, 1, 1), 0.26, 0.4 }, { "", Look.GOLD, 0.66, 0.32 },
	}
	local first: TextLabel, last: TextLabel
	for index, line in lines do
		last = Kit.text(gui, line[1] :: string, 20, line[2] :: Color3, {
			Position = UDim2.fromScale(0, line[3] :: number), Size = UDim2.fromScale(1, line[4] :: number), TextScaled = true,
		})
		if index == 1 then
			first = last
		end
	end
	gui.Adornee = part
	gui.Parent = part
	return gui, first, last
end

-- What a piece would take this player to crack, said in bonks.
local function paint(view: View, crack: number, robbing: boolean)
	local bonks = math.ceil(view.tough * (1 - crack) / Upgrades.power(me))
	local hard = view.state == "Stuck" and bonks > 25
	view.mesh.VertexColor = view.tint * (if hard and view.kind ~= "Jewel" then 0.7 else 1) -- the Jewel always shines
	view.topLine.TextColor3 = if hard then Look.GREY else view.color
	view.tagLine.Text = Look.short(view.worth) .. " coins" .. (if view.state == "Stuck" and robbing then string.format("  %d bonk%s", bonks, if bonks == 1 then "" else "s") else "")
	view.tagLine.TextColor3 = if hard then Look.CORAL else Look.GOLD
end

function LootView.add(self: LootView, node: Instance)
	local kind = node:GetAttribute("Kind") :: string
	local def = LootDefs.all[kind]
	local prop = PropDefs[kind]
	local rarity = Look.RARITY[def.rarity]
	local variant = node:GetAttribute("Variant") :: string?
	local special = Variants.get(variant)
	local size = if prop.flat then Vector3.new(def.size.X, def.size.Z, def.size.Y) else def.size
	local part = Shapes.decor(Shapes.prop(kind, size, CFrame.identity), true)
	part.Name = node.Name
	if special then
		-- Golden, Dreaming and Cursed pieces glow, so you can pick one out from the far side of the giant.
		Juice.twinkle(part, special.color, 9, 9)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = special.color, 26, 1.6
		light.Parent = part
	elseif rarity.order >= 3 then
		Juice.twinkle(part, rarity.color, rarity.order - 1, rarity.order * 1.6)
	end
	local beam: BasePart? = nil
	if rarity.order >= 5 then
		-- A column of light you can see from the other side of the island
		local wide = if rarity.order >= 6 then 7 else 3
		local made = Shapes.decor(Shapes.rod(Vector3.new(260, wide, wide), CFrame.identity, rarity.color, Enum.Material.Neon))
		made.Transparency = 0.78
		made.Parent = self.folder
		beam = made
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = rarity.color, 34, 1.2
		light.Parent = part
	end
	part.Parent = self.folder
	local name = if special then special.name .. " " .. def.name else def.name
	local tag, topLine, tagLine = label(part, def, rarity, name, special ~= nil)
	local from = node:GetAttribute("From") :: Vector3?
	local mesh = part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh
	self.views[node] = {
		id = node.Name, kind = kind, node = node, def = def, name = name, color = if special then special.color else rarity.color,
		worth = if kind == "Change" then (LootDefs.change(Upgrades.power(me))) else (LootDefs.worth(kind, variant)),
		tough = LootDefs.tough(kind, variant),
		part = part, look = if prop.flat then RIGHT_WAY_UP else CFrame.identity,
		mesh = mesh, native = mesh.Scale, scale = 1, tint = if special then prop.tint * special.tint else prop.tint,
		tag = tag, topLine = topLine, tagLine = tagLine, beam = beam,
		state = "", owner = 0, key = "",
		shown = if from then CFrame.new(from) else CFrame.identity, blend = CFrame.identity, blendAt = 0, blendFor = BLEND,
		fallFrom = from, fallAt = 0, fallTime = 0, looseAt = 0, askedAt = 0, hitAt = 0,
	}
end

local function rootOf(userId: number): BasePart?
	local who = Players:GetPlayerByUserId(userId)
	local character = who and who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- How tall this player's stack is in studs, how full it is (0 to 1), and how many are in it.
function LootView.mine(self: LootView): (number, number, number)
	local tower = self.towers[me.UserId]
	if not tower or tower.count == 0 then
		return 0, 0, 0
	end
	return tower.tall, math.min(1, tower.count / math.max(1, Upgrades.stack(me))), tower.count
end

function LootView.carrying(self: LootView, player: Player): boolean
	local tower = self.towers[player.UserId]
	return tower ~= nil and tower.count > 0
end

-- On show: standing up, slowly turning, facing whoever walks past.
local function onDisplay(view: View, slot: number, now: number): CFrame
	local tall = view.look:VectorToObjectSpace(view.def.size):Abs().Y
	local turn = CFrame.Angles(0, math.pi + math.sin(now * 0.6 + slot) * 0.5, 0)
	return CFrame.new(Island.plinth(slot) + Vector3.new(0, tall / 2 + 0.3, 0)) * turn * view.look:Inverse()
end

-- Every stack: who has what, bottom first, and how far it is leaning. The top swings furthest.
function LootView.balance(self: LootView, dt: number): { [View]: CFrame }
	local stacks: { [number]: { View } } = {}
	for _, view in self.views do
		if view.state == "Carried" and view.owner ~= 0 then
			stacks[view.owner] = stacks[view.owner] or {}
			table.insert(stacks[view.owner], view)
		end
	end
	for owner, tower in self.towers do
		if not stacks[owner] then
			tower.count, tower.tall = 0, 0
		end
	end
	local places: { [View]: CFrame } = {}
	for owner, list in stacks do
		table.sort(list, function(a, b)
			return (a.node:GetAttribute("Index") :: number? or 0) < (b.node:GetAttribute("Index") :: number? or 0)
		end)
		local root = rootOf(owner)
		local tower = self.towers[owner]
		if not tower then
			tower = { lean = Vector3.zero, speed = Vector3.zero, tall = 0, count = 0 }
			self.towers[owner] = tower
		end
		if not root then
			continue
		end
		local speed = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		speed = if speed.Magnitude > 60 then speed.Unit * 60 else speed
		tower.lean += (-speed * 0.012 - tower.lean) * math.min(1, dt * 5)
		local now = os.clock()
		local up = HEAD
		local flat = CFrame.new(root.Position) * CFrame.Angles(0, select(2, root.CFrame:ToOrientation()), 0)
		for index, view in list do
			local tall = view.def.size.Y * SMALL
			local sway = tower.lean * (index ^ 1.25) * 0.5
			local wobble = math.sin(now * 5 + index * 0.6) * 0.05 * index * math.min(1, speed.Magnitude / 16)
			local bob = math.abs(math.sin(now * 9 - index * 0.35)) * 0.22 * math.min(1, speed.Magnitude / 18)
			places[view] = (flat + sway + Vector3.new(0, up + tall / 2 + bob, 0)) * CFrame.new(wobble, 0, 0) * CFrame.Angles(0, index * 0.5, wobble * 0.5)
			up += tall * 0.94
		end
		tower.count, tower.tall = #list, up - HEAD
	end
	return places
end

function LootView.render(self: LootView, dt: number)
	local now = os.clock()
	local camera = workspace.CurrentCamera.CFrame.Position
	for node, view in self.views do
		view.state = node:GetAttribute("State") :: string
		view.owner = node:GetAttribute("Owner") :: number? or 0
	end
	local places = self:balance(dt)
	for node, view in self.views do
		local state = view.state
		local bone = node:GetAttribute("Bone") :: string
		local at = node:GetAttribute("At") :: CFrame
		local key = state .. bone .. view.owner .. (if state == "Loose" then tostring(at.Position) else "")
		local wasBanked = string.sub(view.key, 1, 6) == "Banked"

		local target: CFrame
		if state == "Carried" then
			target = places[view] or view.shown
		elseif state == "Banked" then
			target = onDisplay(view, node:GetAttribute("Slot") :: number? or 1, now)
		else
			local boneFrame = self.body.bones[bone]
			target = if bone ~= "" and boneFrame then boneFrame * at else at
		end

		if key ~= view.key then
			local first = view.key == ""
			view.key = key
			if state == "Loose" and (not first or view.fallFrom) then
				view.fallFrom = view.fallFrom or view.shown.Position
				view.fallAt, view.looseAt = now, now
				view.fallTime = math.clamp(0.35 + (view.shown.Position - target.Position).Magnitude / 130, 0.4, 1.5)
			elseif not first then
				view.blend, view.blendAt, view.blendFor = target:ToObjectSpace(view.shown), now, BLEND
				if state == "Banked" and not wasBanked then
					-- One after another, like dealing cards.
					local wait = ((node:GetAttribute("Index") :: number? or 1) - 1) * 0.13
					view.blendAt, view.blendFor = now + wait, 0.62
					view.tag.MaxDistance = 60
					task.delay(wait + view.blendFor, function()
						local foot = Island.plinth(node:GetAttribute("Slot") :: number? or 1)
						if self.onPlinth then
							self.onPlinth(view, foot)
						end
					end)
				end
			elseif state == "Banked" then
				view.tag.MaxDistance = 60
			end
		end

		local cf = target
		if view.fallFrom and state == "Loose" then
			local s = (now - view.fallAt) / view.fallTime
			if s >= 1 then
				local gap = (camera - target.Position).Magnitude
				Fx.play("land", 0.8, math.clamp(1 - gap / 140, 0, 0.8))
				if gap < 160 then
					Juice.burst("dust", target.Position - Vector3.new(0, view.def.size.Y / 2, 0), 7)
				end
				view.fallFrom = nil
			else
				-- Lobbed: up, over and down, tumbling.
				local from = view.fallFrom
				cf = target.Rotation * CFrame.Angles((1 - s) * 7, 0, (1 - s) * 5) + from:Lerp(target.Position, s) + Vector3.new(0, 4 * 15 * s * (1 - s), 0)
			end
		else
			view.fallFrom = nil
			local s = math.max(0, (now - view.blendAt) / view.blendFor)
			if s < 1 then
				if state == "Banked" then
					-- Leap onto the plinth and slam down.
					cf = target * view.blend:Lerp(CFrame.identity, s) + Vector3.new(0, 4 * LEAP * s * (1 - s), 0)
				else
					cf = target * view.blend:Lerp(CFrame.identity, 1 - (1 - s) ^ 3)
				end
			end
		end

		local shudder = math.max(0, 1 - (now - view.hitAt) * 4)
		if shudder > 0 and state == "Stuck" then
			cf *= CFrame.new(math.sin(now * 70) * 0.5 * shudder, 0.5 * shudder, 0) * CFrame.Angles(math.sin(now * 60) * 0.16 * shudder, 0, math.cos(now * 66) * 0.16 * shudder)
		end
		-- Loose treasure bobs and turns, asking to be taken.
		if state == "Loose" and not view.fallFrom then
			cf = CFrame.new(0, 0.6 + math.sin(now * 3 + view.looseAt) * 0.5, 0) * cf * CFrame.Angles(0, now * 1.4, 0)
		end
		view.shown = cf
		local wantScale = if state == "Carried" then SMALL else 1
		if math.abs(view.scale - wantScale) > 0.004 then
			view.scale += (wantScale - view.scale) * math.min(1, dt * 10)
			view.mesh.Scale = view.native * view.scale
		end
		view.part.CFrame = cf * view.look
		local free = state == "Stuck" or state == "Loose"
		-- Nothing comes off him while he is up, so only the best of it is worth advertising.
		view.tag.Enabled = self.target ~= view.id and state ~= "Carried" and (state ~= "Stuck" or self.robbing or view.beam ~= nil)
		if view.beam then
			view.beam.CFrame = CFrame.new(cf.Position + Vector3.new(0, 130, 0)) * CFrame.Angles(0, 0, math.rad(90))
			view.beam.Transparency = if free then 0.78 + math.sin(now * 2) * 0.05 else 1
		end
		-- See through your own stack when it gets between you and the camera.
		local close = state == "Carried" and view.owner == me.UserId and (camera - cf.Position).Magnitude < 9
		view.part.Transparency += ((if close then 0.6 else 0) - view.part.Transparency) * 0.15
	end

	-- Your goblin trots along beside you.
	local root = rootOf(me.UserId)
	if root then
		-- On your right as you see it, a step ahead, so it is never between you and the camera.
		local ahead = (root.Position - camera) * Vector3.new(1, 0, 1)
		ahead = if ahead.Magnitude > 0.5 then ahead.Unit else root.CFrame.LookVector
		local rest = root.CFrame.Rotation + root.Position + ahead * 0.5 + ahead:Cross(Vector3.yAxis) * 8
		local gap = (rest.Position - self.pet.at.Position).Magnitude
		local alpha = if gap > 60 then 1 else 0.12
		self.pet:show(self.pet.at:Lerp(rest, alpha), gap > 1, false)
	end
end

-- Prices and bonk counts. A few times a second is plenty.
function LootView.reprice(self: LootView)
	for node, view in self.views do
		if view.state == "Stuck" or view.state == "Loose" then
			paint(view, node:GetAttribute("Crack") :: number? or 0, self.robbing)
		elseif view.state == "Banked" then
			local earns = view.worth * Config.income.share
			view.tagLine.Text = "+" .. (if earns < 10 then string.format("%.1f", earns) else Look.short(earns)) .. "/s"
			view.tagLine.TextColor3 = Color3.fromRGB(150, 246, 108)
		end
	end
end

function LootView.find(self: LootView, id: string): View?
	for _, view in self.views do
		if view.id == id then
			return view
		end
	end
	return nil
end

-- Loose pieces close enough to pick up, that haven't just been asked for.
function LootView.within(self: LootView, from: Vector3, reach: number): { View }
	local now = os.clock()
	local list = {}
	for _, view in self.views do
		if view.state == "Loose" and now - view.looseAt > 0.45 and now - view.askedAt > 0.4
			and GiantGeometry.boxDistance(view.shown, view.def.size, from) < reach then
			view.askedAt = now
			table.insert(list, view)
		end
	end
	return list
end

-- What wearing this would do, for the label that greets a new find.
function LootView.power(kind: string): string
	return Powers.words(kind, math.max(1, Powers.stars(Powers.found(me, kind))))
end

return LootView
