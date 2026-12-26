--!strict
-- Draws every piece of loot on this client, from the state the server publishes.
-- Carried loot is worked out from the lead carrier as seen on this screen, so it never lags behind their hands.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CarryMath = require(ReplicatedStorage.Shared.Loot.CarryMath)
local Fx = require(script.Parent.Fx)
local GiantBody = require(script.Parent.GiantBody)
local GiantGeometry = require(ReplicatedStorage.Shared.Giant.GiantGeometry)
local Goblin = require(script.Parent.Goblin)
local LootDefs = require(ReplicatedStorage.Shared.Loot.LootDefs)

local BLEND = 0.35
local SHELF = Vector3.new(-40, 1.6, -234)

export type View = {
	id: string,
	node: Instance,
	def: LootDefs.LootDef,
	part: BasePart,
	state: string,
	key: string, -- changes whenever the loot starts being somewhere new
	carriers: { string },
	shown: CFrame,
	blend: CFrame, -- where it was, relative to where it is now
	blendAt: number,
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
}, LootView))

function LootView.new(body: GiantBody.GiantBody): LootView
	local folder = Instance.new("Folder")
	folder.Name = "LootView"
	folder.Parent = workspace
	local self = setmetatable({
		body = body, folder = folder, views = {}, pet = Goblin.new(folder), prying = nil, pryGlow = 0, climbing = false,
	}, LootView)
	local source = ReplicatedStorage:WaitForChild("Loot")
	source.ChildAdded:Connect(function(node)
		self:add(node)
	end)
	source.ChildRemoved:Connect(function(node)
		local view = self.views[node]
		if view then
			view.part:Destroy()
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

function LootView.add(self: LootView, node: Instance)
	local kind = node:GetAttribute("Kind") :: string
	local def = LootDefs[kind]
	local part = Instance.new("Part")
	part.Name = node.Name
	part.Size = def.size
	part.Shape = def.shape or Enum.PartType.Block
	part.Color = def.color
	part.Material = if def.awakeOnly then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	if def.awakeOnly then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = def.color, 26, 1
		light.Parent = part
	end
	part.Parent = self.folder
	local from = node:GetAttribute("From") :: Vector3?
	self.views[node] = {
		id = node.Name, node = node, def = def, part = part, state = "", key = "", carriers = {},
		shown = if from then CFrame.new(from) else CFrame.identity, blend = CFrame.identity, blendAt = 0,
		fallFrom = from, fallAt = 0, fallTime = 0, goblins = {},
	}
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

function LootView.strength(_self: LootView, view: View): number
	local total = 0
	for _, id in view.carriers do
		if string.sub(id, 1, 1) == "g" then
			total += 1
		else
			local who = Players:GetPlayerByUserId(tonumber(id) :: number)
			total += who and (who:GetAttribute("Strength") :: number?) or 1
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

local function shelfPlace(slot: number, size: Vector3): CFrame
	local index = (slot - 1) % 18
	return CFrame.new(SHELF + Vector3.new((index % 6) * 16, size.Y / 2, -(index // 6) * 11))
end

local glowing: View? = nil -- the piece lit up by a pry, so it can be put back afterwards

function LootView.render(self: LootView)
	local now = os.clock()
	local petBusy = false
	for node, view in self.views do
		local state = node:GetAttribute("State") :: string
		local bone = node:GetAttribute("Bone") :: string
		local at = node:GetAttribute("At") :: CFrame
		local carried = node:GetAttribute("Carriers") :: string
		local key = state .. bone .. carried
		local wasState = view.state
		view.state = state
		view.carriers = if carried ~= "" then string.split(carried, ",") else {}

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
						goblin:show(frame.Rotation + spot, (view.shown.Position - target.Position).Magnitude > 0.02)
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
			target = shelfPlace(node:GetAttribute("Slot") :: number? or 1, view.def.size)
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
				view.blend, view.blendAt = target:ToObjectSpace(view.shown), now
				if state == "Banked" and wasState ~= "Banked" then
					task.delay(BLEND, Fx.play, "boom", 1.5, 0.5)
				end
			end
		end

		local cf = target
		if view.fallFrom and state == "Loose" then
			local s = (now - view.fallAt) / view.fallTime
			if s >= 1 then
				local gap = (workspace.CurrentCamera.CFrame.Position - target.Position).Magnitude
				Fx.play("land", 0.7, math.clamp(1.4 - gap / 160, 0, 1))
				view.fallFrom = nil
			else
				local from = view.fallFrom
				local flat = from:Lerp(target.Position, s)
				cf = CFrame.new(flat.X, from.Y + (target.Y - from.Y) * s * s, flat.Z)
					* target.Rotation * CFrame.Angles((1 - s) * 5, 0, (1 - s) * 3)
			end
		else
			view.fallFrom = nil
			local s = (now - view.blendAt) / BLEND
			if s < 1 then
				local eased = 1 - (1 - s) ^ 3
				cf = target * view.blend:Lerp(CFrame.identity, eased)
			end
		end

		if self.prying == view.id and state == "Stuck" then
			-- Strain: it rattles harder and glows brighter as the snore comes up to its peak.
			local power = 0.05 + 0.18 * self.pryGlow
			cf *= CFrame.new(math.noise(now * 30, 1) * power, self.pryGlow * 0.5, math.noise(now * 30, 5) * power)
			view.part.Color = view.def.color:Lerp(Color3.new(1, 1, 1), self.pryGlow * 0.7)
			view.part.Material = Enum.Material.Neon
			glowing = view
		elseif glowing == view then
			glowing = nil
			view.part.Color = view.def.color
			view.part.Material = if view.def.awakeOnly then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
		view.shown = cf
		view.part.CFrame = cf
		-- See through your own haul when it gets between you and the camera.
		local close = state == "Carried" and table.find(view.carriers, tostring(me.UserId)) ~= nil
			and (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude < view.def.size.Magnitude * 1.6
		view.part.Transparency += ((if close then 0.55 else 0) - view.part.Transparency) * 0.15
	end

	-- Your goblin trots along behind you when it has nothing to carry.
	local root = rootOf(tostring(me.UserId))
	if root then
		local rest = root.CFrame * CFrame.new(3.2, 0, 2.6)
		local gap = (rest.Position - self.pet.at.Position).Magnitude
		local alpha = if gap > 60 then 1 else 0.12
		self.pet:show(self.pet.at:Lerp(rest, alpha), gap > 1)
		for _, part in self.pet.model:GetChildren() do
			if part:IsA("BasePart") then
				part.Transparency = if petBusy then 1 else 0
			end
		end
	end
end

-- The closest thing this player could act on, measured to its surface.
function LootView.nearest(self: LootView, from: Vector3, reach: number): (View?, number)
	local best: View?, bestDistance = nil, reach
	for _, view in self.views do
		if view.state == "Banked" or view.state == "" or table.find(view.carriers, tostring(me.UserId)) then
			continue
		end
		if view.state == "Carried" and view.def.weight < 2 then
			continue
		end
		local distance = GiantGeometry.boxDistance(view.part.CFrame, view.def.size, from)
		if distance < bestDistance then
			best, bestDistance = view, distance
		end
	end
	return best, bestDistance
end

return LootView
