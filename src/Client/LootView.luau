--!strict
-- Draws every piece of loot on this client, from the state the server publishes.
-- Carried loot is worked out from the lead carrier as seen on this screen, so it never lags behind their hands.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CarryMath = require(ReplicatedStorage.Shared.Loot.CarryMath)
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local GiantGeometry = require(ReplicatedStorage.Shared.Giant.GiantGeometry)
local Goblin = require(script.Parent.Goblin)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Kit = require(script.Parent.Kit)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Look = require(ReplicatedStorage.Shared.Look)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)
local PropDefs = require(ReplicatedStorage.Shared.PropDefs)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Variants = require(ReplicatedStorage.Shared.Loot.Variants)

local BLEND = 0.35
local LEAP = 16 -- how high banked loot arcs on its way to the display
local RIGHT_WAY_UP = CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.rad(90), 0, 0) -- lays an upright mesh on its back

export type View = {
	id: string,
	kind: string,
	node: Instance,
	def: LootDefs.LootDef,
	name: string, -- with its variant in front
	color: Color3, -- of its rarity, or its variant
	weight: number,
	worth: number, -- before anyone's bonuses
	locked: boolean, -- out of this player's league
	part: BasePart,
	look: CFrame, -- from the space the loot takes up to the mesh inside it
	mesh: SpecialMesh,
	tint: Vector3,
	tag: BillboardGui,
	topLine: TextLabel,
	tagLine: TextLabel,
	beam: BasePart?,
	state: string,
	key: string, -- changes whenever the loot starts being somewhere new
	carriers: { string },
	shown: CFrame,
	blend: CFrame, -- where it was, relative to where it is now
	blendAt: number,
	blendFor: number,
	fallFrom: Vector3?,
	fallAt: number,
	fallTime: number,
	goblins: { [string]: Goblin.Goblin },
}

local me = Players.LocalPlayer

local LootView = {}
LootView.__index = LootView

export type LootView = typeof(setmetatable({} :: {
	body: GiantBody.GiantBody,
	folder: Folder,
	views: { [Instance]: View },
	pet: Goblin.Goblin,
	prying: string?,
	pryGlow: number,
	climbing: boolean, -- this player is on a wall, so what they hold goes on their back
	strain: number, -- 0 to 1 while hauling something heavy
	target: string?, -- its label hides behind the prompt
	onPlinth: ((View, Vector3) -> ())?,
}, LootView))

function LootView.new(body: GiantBody.GiantBody): LootView
	local folder = Instance.new("Folder")
	folder.Name = "LootView"
	folder.Parent = workspace
	local self = setmetatable({
		body = body, folder = folder, views = {}, pet = Goblin.new(folder), prying = nil, pryGlow = 0, climbing = false,
		strain = 0, target = nil, onPlinth = nil,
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
			for _, goblin in view.goblins do
				goblin:destroy()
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

-- Loot you can't take yet is drawn in shadow, with the level it wants instead of a price.
local function paint(view: View)
	view.mesh.VertexColor = view.tint * (if view.locked and view.kind ~= "Jewel" then 0.6 else 1) -- the Jewel always shines
	view.topLine.TextColor3 = if view.locked then Look.GREY else view.color
	view.tagLine.Text = if view.locked then "NEEDS LEVEL " .. view.def.level else Look.short(view.worth) .. " coins"
	view.tagLine.TextColor3 = if view.locked then Look.CORAL else Look.GOLD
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
	local view: View = {
		id = node.Name, kind = kind, node = node, def = def, name = name, color = if special then special.color else rarity.color,
		weight = LootDefs.weight(kind, variant), worth = if kind == "Change" then (LootDefs.change(Levels.of(me))) else (LootDefs.worth(kind, variant)), locked = false,
		part = part, look = if prop.flat then RIGHT_WAY_UP else CFrame.identity,
		mesh = part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh, tint = if special then prop.tint * special.tint else prop.tint,
		tag = tag, topLine = topLine, tagLine = tagLine, beam = beam,
		state = "", key = "", carriers = {},
		shown = if from then CFrame.new(from) else CFrame.identity, blend = CFrame.identity, blendAt = 0, blendFor = BLEND,
		fallFrom = from, fallAt = 0, fallTime = 0, goblins = {},
	}
	paint(view)
	self.views[node] = view
end

local function rootOf(id: string): BasePart?
	local who = Players:GetPlayerByUserId(tonumber(id) :: number)
	local character = who and who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- What this player is holding, and their place in the carry.
function LootView.mine(self: LootView): (View?, number)
	local id = tostring(me.UserId)
	for _, view in self.views do
		if view.state == "Carried" then
			local index = table.find(view.carriers, id)
			if index then
				return view, index
			end
		end
	end
	return nil, 0
end

-- Everyone with something over their head, for posing their arms.
function LootView.carriers(self: LootView): { [string]: View }
	local list = {}
	for _, view in self.views do
		if view.state == "Carried" then
			for _, id in view.carriers do
				list[id] = view
			end
		end
	end
	return list
end

function LootView.strength(_self: LootView, view: View): number
	local total = 0
	for _, id in view.carriers do
		if string.sub(id, 1, 1) == "g" then
			total += Config.carry.goblinStrength
		else
			local who = Players:GetPlayerByUserId(tonumber(id) :: number)
			total += if who then Upgrades.strength(who) else 1
		end
	end
	return total
end

-- The frame carriers stand in, from the lead as seen here.
function LootView.carryFrame(_self: LootView, view: View): (CFrame?, { Vector3 })
	local slots = CarryMath.slots(#view.carriers, view.def.size)
	local lead = view.carriers[1] and rootOf(view.carriers[1])
	return lead and CarryMath.frame(lead.CFrame, slots), slots
end

-- On show: standing up, slowly turning, facing whoever walks past.
local function onDisplay(view: View, slot: number, now: number): CFrame
	local tall = view.look:VectorToObjectSpace(view.def.size):Abs().Y
	local turn = CFrame.Angles(0, math.pi + math.sin(now * 0.6 + slot) * 0.5, 0)
	return CFrame.new(Island.plinth(slot) + Vector3.new(0, tall / 2 + 0.3, 0)) * turn * view.look:Inverse()
end

local glowing: View? = nil -- the piece lit up by a pry, so it can be put back afterwards

function LootView.render(self: LootView)
	local now = os.clock()
	local camera = workspace.CurrentCamera.CFrame.Position
	local petBusy = false
	local level = Levels.of(me)
	for node, view in self.views do
		local state = node:GetAttribute("State") :: string
		local bone = node:GetAttribute("Bone") :: string
		local at = node:GetAttribute("At") :: CFrame
		local carried = node:GetAttribute("Carriers") :: string
		local key = state .. bone .. carried
		local wasState = view.state
		view.state = state
		view.carriers = if carried ~= "" then string.split(carried, ",") else {}
		local locked = level < view.def.level and (state == "Stuck" or state == "Loose")
		if locked ~= view.locked then
			view.locked = locked
			paint(view)
		end

		local target: CFrame
		if state == "Carried" then
			local frame, slots = self:carryFrame(view)
			if not frame then
				target = view.shown
			else
				target = CarryMath.lootCFrame(frame, view.def.size)
				if self.climbing and view.carriers[1] == tostring(me.UserId) then
					local root = rootOf(view.carriers[1]) :: BasePart
					target = root.CFrame * CFrame.new(0, 0.6, 1 + view.def.size.Y / 2) * CFrame.Angles(math.rad(90), 0, 0)
				else
					-- It bounces in your hands as you run.
					local lead = rootOf(view.carriers[1]) :: BasePart
					local speed = (lead.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
					local bounce = math.min(speed / 18, 1)
					target *= CFrame.new(0, math.abs(math.sin(now * 9)) * 0.45 * bounce, 0) * CFrame.Angles(0, 0, math.sin(now * 9) * 0.05 * bounce)
				end
				for index = 2, #view.carriers do
					local id = view.carriers[index]
					local spot = frame * slots[index]
					if string.sub(id, 1, 1) == "g" then
						local goblin = view.goblins[id]
						if not goblin then
							goblin = Goblin.new(self.folder)
							view.goblins[id] = goblin
						end
						goblin:show(frame.Rotation + spot, (view.shown.Position - target.Position).Magnitude > 0.02, true)
						petBusy = petBusy or id == "g" .. me.UserId
					else
						local root = rootOf(id)
						if root then
							root.CFrame = frame.Rotation + spot
						end
					end
				end
			end
		elseif state == "Banked" then
			target = onDisplay(view, node:GetAttribute("Slot") :: number? or 1, now)
		else
			local boneFrame = self.body.bones[bone]
			target = if bone ~= "" and boneFrame then boneFrame * at else at
		end
		for id, goblin in view.goblins do
			if not table.find(view.carriers, id) then
				goblin:destroy()
				view.goblins[id] = nil
			end
		end

		if key ~= view.key then
			local first = view.key == ""
			view.key = key
			if state == "Loose" and (not first or view.fallFrom) then
				view.fallFrom = view.fallFrom or view.shown.Position
				view.fallAt = now
				view.fallTime = math.clamp(math.sqrt(math.max(view.shown.Y - target.Y, 0) / 55), 0.18, 2.4)
			elseif not first then
				view.blend, view.blendAt, view.blendFor = target:ToObjectSpace(view.shown), now, BLEND
				if state == "Banked" and wasState ~= "Banked" then
					view.blendFor = 0.62
					local earns = view.worth * Config.income.share
					view.tagLine.Text = "+" .. (if earns < 10 then string.format("%.1f", earns) else Look.short(earns)) .. "/s"
					view.tagLine.TextColor3 = Color3.fromRGB(150, 246, 108)
					view.tag.MaxDistance = 60
					task.delay(view.blendFor, function()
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
				Fx.play("land", 0.7, math.clamp(1.4 - gap / 160, 0, 1))
				if gap < 220 then
					Juice.burst("dust", target.Position - Vector3.new(0, view.def.size.Y / 2, 0), 10)
				end
				view.fallFrom = nil
			else
				local from = view.fallFrom
				local flat = from:Lerp(target.Position, s)
				cf = CFrame.new(flat.X, from.Y + (target.Y - from.Y) * s * s, flat.Z)
					* target.Rotation * CFrame.Angles((1 - s) * 5, 0, (1 - s) * 3)
			end
		else
			view.fallFrom = nil
			local s = (now - view.blendAt) / view.blendFor
			if s < 1 then
				if state == "Banked" then
					-- Leap onto the plinth and slam down.
					local flat = view.blend:Lerp(CFrame.identity, s)
					cf = target * flat + Vector3.new(0, 4 * LEAP * s * (1 - s), 0)
				else
					cf = target * view.blend:Lerp(CFrame.identity, 1 - (1 - s) ^ 3)
				end
			end
		end

		if self.prying == view.id and state == "Stuck" then
			-- Strain: it rattles harder and glows brighter as the snore comes up to its peak.
			local power = 0.06 + 0.26 * self.pryGlow
			cf *= CFrame.new(math.noise(now * 30, 1) * power, self.pryGlow * 0.9, math.noise(now * 30, 5) * power)
				* CFrame.Angles(math.noise(now * 26, 9) * power * 0.5, 0, math.noise(now * 26, 14) * power * 0.5)
			view.mesh.VertexColor = view.tint * (1 + self.pryGlow * 0.9)
			glowing = view
		elseif glowing == view then
			glowing = nil
			paint(view)
		end
		view.shown = cf
		view.part.CFrame = cf * view.look
		local free = state == "Stuck" or state == "Loose"
		view.tag.Enabled = self.target ~= view.id and state ~= "Carried"
		if view.beam then
			view.beam.CFrame = CFrame.new(cf.Position + Vector3.new(0, 130, 0)) * CFrame.Angles(0, 0, math.rad(90))
			view.beam.Transparency = if free then 0.78 + math.sin(now * 2) * 0.05 else 1
		end
		-- See through your own haul when it gets between you and the camera.
		local close = state == "Carried" and table.find(view.carriers, tostring(me.UserId)) ~= nil
			and (camera - cf.Position).Magnitude < view.def.size.Magnitude * 1.6
		view.part.Transparency += ((if close then 0.55 else 0) - view.part.Transparency) * 0.15
	end

	-- Your goblin trots along behind you when it has nothing to carry.
	local root = rootOf(tostring(me.UserId))
	if root then
		-- On your right as you see it, a step ahead, so it is never between you and the camera.
		local ahead = (root.Position - camera) * Vector3.new(1, 0, 1)
		ahead = if ahead.Magnitude > 0.5 then ahead.Unit else root.CFrame.LookVector
		local rest = root.CFrame.Rotation + root.Position + ahead * 0.5 + ahead:Cross(Vector3.yAxis) * 8
		local gap = (rest.Position - self.pet.at.Position).Magnitude
		local alpha = if gap > 60 then 1 else 0.12
		self.pet:show(self.pet.at:Lerp(rest, alpha), gap > 1, false)
		self.pet:hide(petBusy)
	end
end

-- The closest thing this player could act on, measured to its surface. Something they can't take yet only counts if
-- there is nothing better in reach.
function LootView.nearest(self: LootView, from: Vector3, reach: number): (View?, number)
	local best: View?, bestDistance = nil, reach
	local shut: View?, shutDistance = nil, reach
	for _, view in self.views do
		if view.state == "Banked" or view.state == "" or table.find(view.carriers, tostring(me.UserId)) then
			continue
		end
		if view.state == "Carried" and view.weight < 2 then
			continue
		end
		local distance = GiantGeometry.boxDistance(view.shown, view.def.size, from)
		if view.locked then
			if distance < shutDistance then
				shut, shutDistance = view, distance
			end
		elseif distance < bestDistance then
			best, bestDistance = view, distance
		end
	end
	if best then
		return best, bestDistance
	end
	return shut, shutDistance
end

return LootView
