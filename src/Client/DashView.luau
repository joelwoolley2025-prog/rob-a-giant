--!strict
-- The Dream Dash as the runner sees it: builds the clouds, works their tricks, and puts you back at the last gate if you fall.
-- Only the runner's own game has the clouds. The server keeps the time and checks the gates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Dash = require(ReplicatedStorage.Shared.Dash)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Island = require(ReplicatedStorage.Shared.Island)
local Juice = require(script.Parent.Juice)
local Look = require(ReplicatedStorage.Shared.Look)
local Mover = require(script.Parent.Mover)
local Net = require(ReplicatedStorage.Shared.Net)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local D = Config.dash
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
local rgb = Color3.fromRGB
local COLORS = {
	cloud = rgb(250, 240, 255), blink = rgb(132, 214, 255), bounce = rgb(255, 140, 196),
	crumble = rgb(255, 196, 120), sweep = rgb(196, 160, 255), gate = rgb(255, 250, 232),
}
local MEDALS = { Gold = Look.GOLD, Silver = rgb(214, 226, 244), Bronze = rgb(236, 158, 96) }

type Cloud = { step: Dash.Step, deck: BasePart, puffs: { BasePart }, bar: BasePart?, stoodAt: number, goneUntil: number }

local me = Players.LocalPlayer

local DashView = {}
DashView.on = false

local mover: Mover.Mover
local folder: Folder? = nil
local course: Dash.Course? = nil
local clouds: { Cloud } = {}
local gate, began, askedAt = 1, 0, 0
local counted = 3
local flags: { { BasePart } } = {}

local function build(made: Dash.Course)
	local into = Instance.new("Folder")
	into.Name = "DreamDash"
	local random = Random.new(made.tier)
	table.clear(clouds)
	table.clear(flags)
	for _, step in made.steps do
		local color = (COLORS :: any)[step.kind] :: Color3
		local deck = Shapes.box(step.size, CFrame.new(step.at - UP * step.size.Y / 2), color)
		deck.Name = step.kind
		deck.CastShadow = false
		deck.Parent = into
		local puffs = {}
		for index = 1, 5 do
			local angle = index / 5 * math.pi * 2 + random:NextNumber(0, 1)
			local size = step.size.X * random:NextNumber(0.42, 0.62)
			local at = step.at + Vector3.new(math.cos(angle) * step.size.X * 0.36, -2.6 - random:NextNumber(0, 1.6), math.sin(angle) * step.size.Z * 0.36)
			local puff = Shapes.decor(Shapes.blob(Vector3.new(size, size * 0.62, size), CFrame.new(at), color:Lerp(rgb(214, 190, 255), 0.35)))
			puff.Parent = into
			table.insert(puffs, puff)
		end
		local bar: BasePart? = nil
		if step.kind == "sweep" then
			local made_ = Shapes.decor(Shapes.box(Vector3.new(step.size.X, 1.8, 1.8), CFrame.new(step.at + UP * 1.6), Look.CORAL, Enum.Material.Neon))
			made_.Parent = into
			bar = made_
			Shapes.decor(Shapes.rod(Vector3.new(4, 3, 3), CFrame.new(step.at + UP * 1.6) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 72, 190))).Parent = into
		elseif step.kind == "bounce" then
			Shapes.decor(Shapes.blob(Vector3.new(step.size.X * 0.7, 1.6, step.size.X * 0.7), CFrame.new(step.at + UP * 0.2), rgb(255, 214, 236))).Parent = into
		elseif step.gate > 0 then
			-- An arch to run through, gold at the end
			local last = step.gate == #made.gates
			local paint = if last then Look.GOLD else rgb(130, 226, 255)
			local pieces = {}
			for _, side in { -1, 1 } do
				table.insert(pieces, Shapes.decor(Shapes.rod(Vector3.new(13, 1.5, 1.5), CFrame.new(step.at + Vector3.new(0, 6.5, side * 6.4)) * CFrame.Angles(0, 0, math.pi / 2), paint, Enum.Material.Neon)))
			end
			table.insert(pieces, Shapes.decor(Shapes.box(Vector3.new(2.2, 2.6, 16), CFrame.new(step.at + UP * 13.5), paint, Enum.Material.Neon)))
			for _, piece in pieces do
				piece.Parent = into
			end
			flags[step.gate] = pieces
			if last then
				Juice.twinkle(deck, Look.GOLD, 16, 10)
			end
		end
		table.insert(clouds, { step = step, deck = deck, puffs = puffs, bar = bar, stoodAt = 0, goneUntil = 0 })
	end
	into.Parent = workspace
	folder = into
end

-- Back to the last gate, facing the way to go.
local function reset()
	local now = course
	if not now then
		return
	end
	local at = now.gates[gate]
	local ahead = now.gates[math.min(gate + 1, #now.gates)] - at
	for _, cloud in clouds do
		if cloud.step.gate == gate then
			local index = table.find(clouds, cloud) :: number
			local following = clouds[index + 1]
			ahead = if following then following.step.at - at else ahead
		end
	end
	local look = ahead * FLAT
	mover:place(CFrame.lookAlong(at + UP * 3.4, if look.Magnitude > 0.1 then look.Unit else Vector3.xAxis))
end

local function close()
	DashView.on = false
	course = nil
	mover.dashing = false
	Hud.clock(nil)
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(clouds)
	mover:place(Island.CAMP_SPAWN)
end

local function start(data: any)
	local made = Dash.course(data.tier, data.day)
	course, gate, began, counted = made, 1, data.began, 3
	build(made)
	DashView.on, mover.dashing = true, true
	reset()
	Hud.popup(string.upper(made.name), rgb(214, 180, 255), 70)
	Fx.play("bell", 0.8, 0.8)
	Fx.play("whoosh", 0.7, 1)
end

local function finish(data: any)
	if data.who ~= me.UserId then
		if data.fastest or data.medal == "Gold" then
			local who = Players:GetPlayerByUserId(data.who)
			Hud.toast("MoonRing", (if who then who.DisplayName else "Someone") .. string.format(": %.1fs", data.time), Dash.name(data.tier) .. (if data.fastest then ", fastest today!" else ", gold!"), Look.RARITY.Epic)
		end
		return
	end
	local paint = (MEDALS :: any)[data.medal]
	Hud.clock(string.format("%.2f", data.time), string.upper(data.medal) .. " MEDAL", paint)
	Hud.popup(string.upper(data.medal) .. "!", paint, 96)
	Fx.play("win", if data.medal == "Gold" then 1.1 else 0.95, 1)
	Fx.chime(2, 6)
	local root = mover.root
	if root then
		Juice.burst("confetti", root.Position + UP * 5, 90)
		Juice.ring(root.Position - UP * 2, UP, 50, paint, 0.8)
	end
	task.wait(1)
	if data.paid then
		Hud.popup("+" .. Look.short(data.coins) .. " coins  +" .. Look.short(data.xp) .. " XP", Look.GOLD, 46)
	else
		Hud.popup("Rewards are still resting. Nice run!", Look.CREAM, 34)
	end
	if data.fastest then
		Hud.toast("MoonRing", "Fastest today!", string.format("%s in %.2fs", Dash.name(data.tier), data.time), Look.RARITY.Legendary, 5)
	end
	if data.opened then
		task.wait(0.8)
		Hud.toast("Amethyst", "Deeper dream open!", Dash.name(data.tier + 1), Look.RARITY.Mythic, 6)
	end
	task.wait(1.4)
	close()
end

function DashView.start(player: Mover.Mover)
	mover = player
	Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "dashStart" then
			start(data)
		elseif kind == "dashGate" and DashView.on then
			gate = data.gate
			Hud.popup("GATE " .. (gate - 1) .. " / " .. (data.of - 1), rgb(130, 226, 255), 44)
			Fx.chime(gate, 4)
			for _, piece in flags[gate] or {} do
				piece.Color = Look.GREEN
			end
		elseif kind == "dashEnd" then
			finish(data)
		elseif kind == "dashOver" and DashView.on then
			Hud.popup("You woke up!", Hud.CORAL, 60)
			close()
		end
	end)
end

function DashView.leave()
	if DashView.on and workspace:GetServerTimeNow() > began then
		Net.event("DashLeave"):FireServer()
		close()
	end
end

-- Which cloud is underfoot
local function under(root: BasePart, cloud: Cloud): boolean
	local gap = root.Position - cloud.step.at
	return gap.Y > 1 and gap.Y < 4.4 and math.abs(gap.X) < cloud.step.size.X / 2 + 0.6 and math.abs(gap.Z) < cloud.step.size.Z / 2 + 0.6
end

function DashView.step()
	local now = course
	if not now or not DashView.on then
		return
	end
	local clock = workspace:GetServerTimeNow()
	local root, humanoid = mover.root, mover.humanoid
	local gone = os.clock()
	for _, cloud in clouds do
		local step, deck = cloud.step, cloud.deck
		local here, clear = true, 0
		if step.kind == "blink" then
			local solid, going = Dash.solid(step, clock)
			here, clear = solid, if solid then going * 0.5 else 0.88
		elseif step.kind == "crumble" then
			if cloud.goneUntil > gone then
				here, clear = false, 1
			elseif cloud.stoodAt > 0 then
				local s = (gone - cloud.stoodAt) / Dash.CRUMBLE
				clear = s * 0.55
				deck.CFrame = CFrame.new(step.at - UP * step.size.Y / 2 + Vector3.new(math.noise(gone * 30, 1), 0, math.noise(gone * 30, 7)) * 0.4 * s)
				if s >= 1 then
					cloud.stoodAt, cloud.goneUntil = 0, gone + 2.4
					Juice.burst("dust", step.at, 14)
					Fx.play("crash", 1.8, 0.35)
				end
			end
			if root and cloud.stoodAt == 0 and here and under(root, cloud) then
				cloud.stoodAt = gone
				Fx.play("creak", 1.8, 0.4)
			end
		end
		if step.kind == "blink" or step.kind == "crumble" then
			deck.CanCollide = here
			deck.Transparency = clear
			for _, puff in cloud.puffs do
				puff.Transparency = clear
			end
		end
		local bar = cloud.bar
		if bar then
			local frame = CFrame.new(step.at + UP * 1.6) * CFrame.Angles(0, Dash.sweep(step, clock), 0)
			bar.CFrame = frame
			if root and mover.mode == "Free" then
				local at = frame:PointToObjectSpace(root.Position - UP * 2.6)
				if math.abs(at.X) < step.size.X / 2 and math.abs(at.Z) < 1.7 and at.Y < 1.3 and at.Y > -3 then
					Hud.popup("BONK!", Hud.CORAL, 56)
					Fx.play("doll", 1.2, 0.9)
					Fx.shake(0.6)
					mover:throw(frame.LookVector * -math.sign(if at.Z == 0 then 1 else at.Z) * 24 + UP * 30, 0.35, false)
				end
			end
		elseif step.kind == "bounce" and root and humanoid and mover.mode == "Free" and under(root, cloud) and root.AssemblyLinearVelocity.Y < 6 then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity * FLAT + UP * Dash.BOUNCE * math.sqrt(Dreams.now().gravity)
			Fx.play("jump", 1.5, 1)
			Fx.play("pop", 1.4, 0.5)
			Juice.ring(step.at, UP, 26, COLORS.bounce)
		end
	end

	local left = began - clock
	if left > 0 then
		reset() -- held at the start until the count is done
		local count = math.ceil(left / 0.8)
		if count < counted + 1 and count ~= counted then
			counted = count
			Hud.popup(tostring(count), Look.CREAM, 90)
			Fx.play("tick", 0.9, 1)
		end
		Hud.clock("0.00", now.name, Look.CREAM)
		return
	elseif counted > 0 then
		counted = 0
		Hud.popup("GO!", Look.GREEN, 104)
		Fx.play("bell", 1.4, 0.9)
	end

	if gate < #now.gates then
		local spent = clock - began
		local medal = Dash.medal(now, spent)
		local target = if medal == "Gold" then now.gold elseif medal == "Silver" then now.silver else D.limit
		Hud.clock(string.format("%.2f", spent), string.format("%s until %ds", medal, target), (MEDALS :: any)[medal])
	end
	if not root then
		return
	end
	if root.Position.Y < now.gates[gate].Y - 36 then
		Hud.popup("Oops!", Hud.CORAL, 48)
		Fx.play("squeal", 1.4, 0.6)
		reset()
	elseif gate < #now.gates and (root.Position - now.gates[gate + 1]).Magnitude < D.reach and os.clock() - askedAt > 0.2 then
		askedAt = os.clock()
		Net.event("DashCheck"):FireServer(gate + 1)
	end
end

return DashView
