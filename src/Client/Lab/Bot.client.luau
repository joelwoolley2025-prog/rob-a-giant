--!strict
-- Lab only. Plays the real game through the real client code: bonks him, dodges a bit, robs him, runs it home.
-- "solo" plays like a decent player. "toddler" never dodges and never times anything. "dash" runs the Dream Dash.

while not workspace:GetAttribute("GameReady") do
	if workspace:GetAttribute("LabProbe") then
		return
	end
	task.wait()
end
if not workspace:GetAttribute("LabBot") then
	return
end

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GiantCycle = require(ReplicatedStorage.Shared.Giant.GiantCycle)
local Island = require(ReplicatedStorage.Shared.Island)
local Net = require(ReplicatedStorage.Shared.Net)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local errors: { string } = {}
LogService.MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageError and #errors < 5 then
		table.insert(errors, message)
	end
end)

while not _G.RobAGiant do
	task.wait()
end
local game_ = _G.RobAGiant
local mover, loot, bonk, dangers, interact = game_.mover, game_.loot, game_.bonk, game_.dangers, game_.interact
local me = Players.LocalPlayer
local plan = workspace:GetAttribute("LabBot") :: string
local random = Random.new(me.UserId + os.time())
local FLAT = Vector3.new(1, 0, 1)
-- Where the bot wants to walk, and whether to jump. Roblox's player scripts write the walking direction every frame, and
-- the character reads it before PreSimulation, so it has to be written in between: in PreAnimation. Any later and the bot
-- stands still.
local wish: Vector3? = nil
local hop = false
RunService.PreAnimation:Connect(function()
	local humanoid = mover.humanoid
	if humanoid and wish then
		humanoid:Move(wish, false)
		if hop then
			hop = false
			humanoid.Jump = true
		end
	end
end)

local counts = {
	bonks = {} :: { [string]: number }, perfect = 0, bestChain = 0, banked = 0, hauls = 0, bestHaul = 0, knockouts = {} :: { string }, hits = {} :: { [string]: number },
	flung = 0, dodges = 0, scattered = 0, frames = 0, bought = 0, slow = 0, highest = 0, dash = {} :: { string }, dashNow = "", notes = {} :: { string },
}
local began = os.clock()
local function note(text: string)
	if #counts.notes < 30 then
		table.insert(counts.notes, string.format("%.0fs %s", os.clock() - began, text))
	end
end

Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "bank" and data.who == me.UserId then
		counts.banked += #data.pieces
		counts.hauls += 1
		counts.bestHaul = math.max(counts.bestHaul, #data.pieces)
		note(string.format("banked %d for %d coins", #data.pieces, data.coins))
	elseif kind == "knockout" then
		table.insert(counts.knockouts, string.format("%.0fs rage %d", os.clock() - began, data.stage))
	elseif kind == "scatter" and data.who == me.UserId then
		counts.scattered += data.count
	end
end)
local down = mover.onDown
mover.onDown = function(why: string)
	counts.hits[why] = (counts.hits[why] or 0) + 1
	down(why)
end
RunService.PreAnimation:Connect(function(dt)
	counts.frames += 1
	counts.slow += if dt > 1 / 30 then 1 else 0
	counts.bestChain = math.max(counts.bestChain, bonk.chain)
	if mover.root then
		counts.highest = math.max(counts.highest, mover.root.Position.Y)
	end
end)

-- Flight recorder: if this player is ever flung faster than anything in the game should fling them, keep the lead-up.
local flight: { string } = {}
local recent: { string } = {}
RunService.PostSimulation:Connect(function()
	local root = mover.root :: BasePart?
	if not root or #flight > 0 then
		return
	end
	local v = root.AssemblyLinearVelocity
	table.insert(recent, string.format("%.2f at(%.0f %.0f %.0f) v(%.0f %.0f %.0f) %s bone %s", os.clock() - began,
		root.Position.X, root.Position.Y, root.Position.Z, v.X, v.Y, v.Z, mover.mode, mover:bone() or "-"))
	if #recent > 10 then
		table.remove(recent, 1)
	end
	if v.Magnitude > 460 then
		flight = table.clone(recent)
	end
end)

-- Runs the Dream Dash like a careful player: jumps near each edge, and waits for blinking clouds and sweepers.
local function runDash(tier: number)
	local Dash = require(ReplicatedStorage.Shared.Dash)
	local Island = require(ReplicatedStorage.Shared.Island)
	local course = Dash.course(tier, Dash.today())
	local FLAT = Vector3.new(1, 0, 1)
	local ended: any = nil
	local listening = Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "dashEnd" or kind == "dashOver" then
			ended = data
		end
	end)
	mover:place(CFrame.new(Island.PORTAL + Vector3.new(0, 4, 8)))
	task.wait(1.2)
	Net.event("DashStart"):FireServer(tier)
	task.wait(2.5)
	local on, furthest, falls = 1, 1, 0
	local began_ = os.clock()
	local fellAt: { string } = {}
	while not ended and me:GetAttribute("Dashing") and os.clock() - began_ < 98 do
		local root, humanoid = mover.root, mover.humanoid
		local at = root.Position
		for index, step in course.steps do
			local gap = at - step.at
			if math.abs(gap.X) < step.size.X / 2 + 0.8 and math.abs(gap.Z) < step.size.Z / 2 + 0.8 and gap.Y > 1 and gap.Y < 5 then
				if index < on - 1 then
					falls += 1
					table.insert(fellAt, string.format("%d %s>%s", on, course.steps[on].kind, course.steps[math.min(on + 1, #course.steps)].kind))
				end
				on, furthest = index, math.max(furthest, index)
			end
		end
		counts.dashNow = string.format("%s cloud %d of %d after %ds, falls: %s", course.name, furthest, #course.steps, os.clock() - began_, table.concat(fellAt, ", "))
		local here, following = course.steps[on], course.steps[math.min(on + 1, #course.steps)]
		local away = (following.at - at) * FLAT
		local out = (at - here.at) * FLAT
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
		local edge = math.max(math.abs(out.X), math.abs(out.Z)) / (here.size.X / 2)
		local clock = workspace:GetServerTimeNow()
		local safe = true
		if following.kind == "blink" then
			safe = Dash.solid(following, clock + 0.35) and Dash.solid(following, clock + 1)
		end
		if grounded and not safe and here.kind ~= "crumble" and here.kind ~= "blink" and edge > 0.4 then
			away = Vector3.zero
		end
		wish = if away.Magnitude > 0.8 then away.Unit else Vector3.zero
		local bar = false
		if here.kind == "sweep" then
			local spin = CFrame.new(here.at) * CFrame.Angles(0, Dash.sweep(here, clock + 0.12), 0)
			bar = math.abs(spin:PointToObjectSpace(at).Z) < 5
		end
		if grounded and here.kind ~= "bounce" and away.Magnitude > 0.8 and ((edge > 0.74 and away:Dot(out) > 0) or bar) then
			hop = true
		end
		if away.Magnitude > 1 then
			workspace.CurrentCamera.CFrame = CFrame.lookAt(at - away.Unit * 20 + Vector3.new(0, 9, 0), at + Vector3.new(0, 1, 0))
		end
		RunService.PreSimulation:Wait()
	end
	listening:Disconnect()
	wish = nil
	table.insert(counts.dash, if ended and ended.time then string.format("%s: %s %.1fs, %d falls, %d coins", course.name, ended.medal, ended.time, falls, ended.coins)
		else string.format("%s: did not finish, reached cloud %d of %d (%s), %d falls", course.name, furthest, #course.steps, course.steps[math.min(furthest + 1, #course.steps)].kind, falls))
	task.wait(5)
end

local function face(at: Vector3)
	local root = mover.root
	if root then
		local away = (at - root.Position) * FLAT
		away = if away.Magnitude > 1 then away.Unit else root.CFrame.LookVector
		workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position - away * 17 + Vector3.new(0, 6, 0), root.Position + Vector3.new(0, 5, 0) + away * 10)
	end
end

bonk.onHit = function(kind: string, perfect: boolean)
	counts.bonks[kind] = (counts.bonks[kind] or 0) + 1
	counts.perfect += if perfect then 1 else 0
end

-- The wave about to run underfoot, if there is one.
local lastWave = 0
local function wary()
	local root, humanoid = mover.root, mover.humanoid
	if not root or not humanoid or plan == "toddler" then
		return
	end
	for _, danger in dangers.soon(root.Position) do
		if danger == "wave" and os.clock() - lastWave > 0.4 then
			lastWave = os.clock()
			if random:NextNumber() < 0.8 then
				hop = true
			end
		elseif danger == "ring" and random:NextNumber() < 0.12 then
			if mover:dodge() then
				counts.dodges += 1
			end
		end
	end
end

task.spawn(function()
	task.wait(3)
	if plan == "dash" then
		for _, tier in string.split(workspace:GetAttribute("LabTiers") :: string? or "1", ",") do
			runDash(tonumber(tier) :: number)
		end
		return
	end
	if plan == "watch" then
		mover:place(CFrame.new(46, 4, -128))
		mover.safeUntil = math.huge
		return
	end
	if plan == "golfer" then
		-- Waits where the boulders land, untouchable, and hits every one of them back.
		mover:place(CFrame.new(0, 4, -128))
		mover.safeUntil = math.huge
		while true do
			RunService.PreSimulation:Wait()
			for _, rock in dangers.boulders do
				if rock.landed and not rock.back then
					face(rock.at)
				end
			end
			if bonk.target and bonk.target.kind == "boulder" then
				bonk.press()
			end
		end
	end
	if plan == "dummy" then
		-- Stands about asking for it, in whatever place the next blow is meant for. Picks up what he drops.
		mover:place(CFrame.new(46, 4, -128))
		while true do
			RunService.PreSimulation:Wait()
			local act = GiantCycle.read().act.kind
			local root = mover.root
			if string.sub(act, 1, 4) ~= "Swat" and root and mover.mode ~= "Down" and ((root.Position - Vector3.new(46, 4, -120)) * FLAT).Magnitude > 24 then
				mover:place(CFrame.new(46, 4, -120))
			end
			if string.sub(act, 1, 4) == "Swat" and mover.mode ~= "Down" and os.clock() > mover.safeUntil then
				local at = if act == "SwatHigh" then mover.body.bones.Chest * Vector3.new(0, 30, -90) else mover.body.bones.Pelvis * Vector3.new(0, 20, -84)
				mover:place(CFrame.new(at))
			end
		end
	end
	local home = false
	while true do
		RunService.PreSimulation:Wait()
		local root = mover.root
		if not root or mover.mode == "Down" then
			wish = nil
			continue
		end
		local cycle = GiantCycle.read()
		local _, load, count = loot:mine()
		local left = cycle.start + cycle.duration - workspace:GetServerTimeNow()
		if count == 0 then
			home = false
		elseif load >= 1 or (cycle.phase ~= "Asleep") or left < 11 then
			home = true
		end
		if home then
			face(Island.BANK)
			local way = (Island.BANK - root.Position) * FLAT
			wish = if way.Magnitude > 1 then way.Unit else Vector3.zero
			if root.Position.Y > 20 and mover.mode == "Free" then
				hop = true
				if root.AssemblyLinearVelocity.Y < -8 then
					mover:jump()
				end
			end
			wary()
			continue
		end
		local target = bonk.target
		if target then
			local at = target.at()
			if at then
				-- Hold off for the top of the bounce most of the time, as a person would try to.
				local waiting = plan ~= "toddler" and mover.airFor > 0 and mover.topAt > os.clock() and random:NextNumber() < 0.97
				if not waiting then
					bonk.press()
				end
			end
		end
		-- Head for something worth hitting.
		local goal: Vector3? = nil
		if cycle.phase == "Awake" then
			local best = math.huge
			for _, bone in { "FootL", "FootR" } do
				local at = mover.body.bones[bone] * Vector3.new(0, -10, -56)
				local far = ((at - root.Position) * FLAT).Magnitude
				if far < best then
					goal, best = at, far
				end
			end
		else
			local best = math.huge
			local power = Upgrades.power(me)
			for _, view in loot.views do
				if view.state == "Loose" or (view.state == "Stuck" and cycle.act.kind == "Rest" and view.tough / power < 9) then
					local far = (view.shown.Position - root.Position).Magnitude + view.tough / power * 4
					if far < best then
						goal, best = view.shown.Position, far
					end
				end
			end
		end
		if goal then
			face(goal)
			local way = (goal - root.Position) * FLAT
			wish = if way.Magnitude > 4 then way.Unit else Vector3.zero
			if goal.Y > root.Position.Y + 8 and way.Magnitude < 40 and mover.mode == "Free" then
				hop = true
			end
		else
			wish = Vector3.zero
		end
		wary()
	end
end)

-- Spends its money like anybody would.
task.spawn(function()
	while plan == "solo" or plan == "toddler" do
		task.wait(2)
		for _, upgrade in Upgrades.list do
			local cost = Upgrades.cost(upgrade, Upgrades.level(me, upgrade))
			if cost and (me:GetAttribute("Coins") :: number? or 0) >= cost then
				Net.event("Buy"):FireServer(upgrade.key)
				counts.bought += 1
				break
			end
		end
	end
end)

Net.event("LabPlace").OnClientEvent:Connect(function()
	counts.flung = dangers.flung
	local levels = {}
	for _, upgrade in Upgrades.list do
		levels[upgrade.key] = Upgrades.level(me, upgrade)
	end
	Net.event("LabReport"):FireServer({
		name = me.Name, coins = me:GetAttribute("Coins"), level = me:GetAttribute("Level"), xp = me:GetAttribute("XP"), upgrades = levels, worn = me:GetAttribute("Worn"),
		counts = counts, errors = errors, flight = flight, capped = mover.capped, fps = counts.frames / (os.clock() - began), ready = interact ~= nil,
	})
end)
