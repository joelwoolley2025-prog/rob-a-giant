--!strict
-- Lab only. Plays the real game through the real client code: goes to loot, pries on the beat, glides home, banks.
-- It is placed next to its target instead of climbing there; climbing is tested separately.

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
local Beat = require(ReplicatedStorage.Shared.Beat)
local Net = require(ReplicatedStorage.Shared.Net)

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
local mover, loot, interact, grab = game_.mover, game_.loot, game_.interact, game_.grab
local me = Players.LocalPlayer
local plan = workspace:GetAttribute("LabBot") :: string -- "solo" takes different loot, "crew" shares one piece
local random = Random.new(me.UserId)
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

local counts = { walked = 0, pry = 0, bank = 0, helped = 0, heave = 0, worstGap = 0, frames = 0, downs = 0, stuck = 0, grabbed = 0, escaped = 0, flicked = 0, boulders = 0, dash = {} :: { string }, dashNow = "", modes = {} :: { string }, bites = 0, chased = 0, closest = 999, gapNotes = {} :: { string } }
local began = os.clock()
local wasDown = false

Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "bank" and table.find(data.who, me.UserId) then
		counts.bank += 1
	elseif kind == "heave" then
		counts.heave += 1
	end
end)

-- How often the fleas gave chase, how near they came, and how often they won.
local Fleas = require(ReplicatedStorage.Client.Fleas)
local running = false
local down = mover.onDown
mover.onDown = function(why: string)
	counts.bites += if why == "flea" then 1 else 0
	counts.boulders += if why == "boulder" then 1 else 0
	counts.flicked += if why == "flick" then 1 else 0
	down(why)
end
RunService.PostSimulation:Connect(function()
	if Fleas.chasing() ~= running then
		running = not running
		counts.chased += if running then 1 else 0
	end
	counts.closest = math.min(counts.closest, Fleas.gap)
end)

-- PreAnimation comes straight after drawing, so this compares what was actually on screen.
RunService.PreAnimation:Connect(function()
	counts.frames += 1
	local label = mover.mode
	if #counts.modes < 40 and not string.find(counts.modes[#counts.modes] or "", label .. "$") then
		table.insert(counts.modes, string.format("%.1f %s", os.clock() - began, label))
	end
	if (mover.mode == "Down") ~= wasDown then
		wasDown = not wasDown
		counts.downs += if wasDown then 1 else 0
	end
	-- Loot must sit where its lead's hands are, on every screen.
	for _, view in loot.views do
		if view.state == "Carried" and os.clock() - view.blendAt > 0.6 and not loot.climbing then
			local frame = loot:carryFrame(view)
			if frame then
				local gap = ((view.shown.Position - frame.Position) * Vector3.new(1, 0, 1)).Magnitude
				if gap > counts.worstGap then
					counts.worstGap = gap
					if gap > 3 and #counts.gapNotes < 6 then
						table.insert(counts.gapNotes, string.format("%.1fs %s gap %.0f carriers %s mode %s part (%.0f %.0f %.0f) frame (%.0f %.0f %.0f) blend %.1fs ago", os.clock() - began, view.id, gap,
							table.concat(view.carriers, "+"), mover.mode, view.shown.Position.X, view.shown.Position.Y, view.shown.Position.Z, frame.X, frame.Y, frame.Z, os.clock() - view.blendAt))
					end
				end
			end
		end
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
	local near = ""
	for _, other in Players:GetPlayers() do
		local body = other ~= me and other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if body then
			local rel = root.CFrame:PointToObjectSpace(body.Position)
			near ..= string.format(" %s(%.1f %.1f %.1f)", other.Name, rel.X, rel.Y, rel.Z)
		end
	end
	local held, slot = loot:mine()
	table.insert(recent, string.format("%.2f at(%.0f %.0f %.0f) v(%.0f %.0f %.0f) %s bone %s slot %d%s", os.clock() - began,
		root.Position.X, root.Position.Y, root.Position.Z, v.X, v.Y, v.Z, mover.mode, mover:bone() or "-", if held then slot else 0, near))
	if #recent > 10 then
		table.remove(recent, 1)
	end
	if v.Magnitude > 260 then
		flight = table.clone(recent)
		local names = {}
		for _, part in workspace:GetPartsInPart(root) do
			table.insert(names, part:GetFullName())
		end
		table.insert(flight, "inside: " .. table.concat(names, ", "))
	end
end)

local function untilBeat(split: number)
	local wait = Beat.untilNext(4.8, workspace:GetServerTimeNow(), split)
	if wait < 0.6 then
		wait += 4.8 / split
	end
	task.wait(wait)
end

local function drive(to: Vector3, seconds: number, done: () -> boolean)
	local stop = os.clock() + seconds
	local lastJump = 0
	local stuckAt, stuckFor = Vector3.zero, os.clock()
	while os.clock() < stop and not done() do
		local root, humanoid = mover.root, mover.humanoid
		if root and humanoid then
			local at = root.Position
			-- The boots stand between the giant and the camp. Go out to the side, then down past them, then in.
			-- Turning in too early sends it back out again, and it dithers on the line with a heavy piece.
			local beside = at.Y < 26 and at.Z > -168
			local goal = to
			if beside then
				local side = if at.X < 0 then -1 else 1
				goal = if math.abs(at.X) < 78 then Vector3.new(side * 88, 0, math.min(at.Z, -120)) else Vector3.new(side * 84, 0, -176)
			end
			local away = (goal - at) * Vector3.new(1, 0, 1)
			if away.Magnitude > 2 then
				-- Look where it is going: on a wall, forward means up.
				workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position - away.Unit * 16 + Vector3.new(0, 7, 0), root.Position)
			end
			wish = if away.Magnitude > 2 then away.Unit else Vector3.zero
			counts.walked += if humanoid.MoveDirection.Magnitude > 0.5 then 1 else 0
			-- It can only walk straight, so lift it over whatever a person would jump or climb.
			if (root.Position - stuckAt).Magnitude > 3 then
				stuckAt, stuckFor = root.Position, os.clock()
			elseif os.clock() - stuckFor > 1.2 and mover.mode ~= "Down" and mover.mode ~= "Held" then
				counts.stuck += 1
				stuckFor = os.clock()
				mover:place(root.CFrame + Vector3.new(0, 14, 0))
			end
			if os.clock() - lastJump > 0.3 then
				lastJump = os.clock()
				mover:jump()
			end
			local held = loot:mine()
			if held and held.weight >= 2 and Beat.heaveHit(4.8, workspace:GetServerTimeNow()) then
				interact:pull()
				task.wait(0.35)
			end
		end
		RunService.PreSimulation:Wait()
	end
	wish = nil
end

-- Caught in a fist: press on the squeeze, a little late now and then, like a person would.
Net.event("Effect").OnClientEvent:Connect(function(kind: string)
	if kind == "escaped" then
		counts.escaped += 1
	end
end)
task.spawn(function()
	local was = false
	while true do
		task.wait()
		if grab.held ~= was then
			was = grab.held
			counts.grabbed += if was then 1 else 0
		end
		if grab.held and plan ~= "limp" then
			local _, hot = grab.ring()
			if hot and random:NextNumber() < 0.8 then
				interact:use()
				task.wait(0.4)
			end
		end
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

task.spawn(function()
	task.wait(6)
	if plan == "dash" then
		for _, tier in string.split(workspace:GetAttribute("LabTiers") :: string? or "1", ",") do
			runDash(tonumber(tier) :: number)
		end
		return
	elseif plan == "limp" then
		-- Wait to be flicked and put back at camp, then go and stand on a shoulder until he shakes.
		while counts.flicked == 0 do
			task.wait(0.1)
		end
		task.wait(5)
		local body = mover.body
		for _ = 1, 12 do
			if mover.mode == "Free" then
				mover:place(CFrame.new(body.bones.Chest * Vector3.new(-56, 64, 0)))
			end
			task.wait(1)
		end
		return
	end
	while true do
		task.wait(0.3)
		if mover.mode == "Down" or mover.mode == "Held" or not mover.root then
			continue
		end
		local wanted: any = nil
		if plan == "crew" then
			-- Everyone goes for the same heavy piece.
			for _, view in loot.views do
				if view.weight >= 2 and not view.def.awakeOnly and view.state == "Carried" and #view.carriers < 4 then
					wanted = view
					break
				end
			end
		end
		if not wanted then
			local list = {}
			for _, view in loot.views do
				if (view.state == "Stuck" or view.state == "Loose") and not view.locked and not (view.def.awakeOnly and not interact.up)
					and (plan ~= "crew" or view.weight >= 2) then
					table.insert(list, view)
				end
			end
			table.sort(list, function(a, b)
				return a.id < b.id
			end)
			wanted = if plan == "crew" then list[1] else list[random:NextInteger(1, math.max(1, #list))]
		end
		if not wanted then
			continue
		end
		mover:place(CFrame.new(wanted.shown.Position + wanted.shown.UpVector * 4 + Vector3.new(0, 3, 0)))
		task.wait(0.4)
		local tries = 0
		while wanted.state == "Stuck" and tries < 6 and not loot:mine() and mover.mode ~= "Held" do
			tries += 1
			mover:place(CFrame.new(wanted.shown.Position + wanted.shown.UpVector * 4 + Vector3.new(0, 2, 0)))
			interact.target = wanted
			interact:use()
			counts.pry += 1
			-- Hold still beside it, wherever the giant moves it.
			local hold = RunService.PreSimulation:Connect(function()
				if mover.root and mover.mode ~= "Down" and mover.mode ~= "Held" then
					mover:place(CFrame.new(wanted.shown.Position + wanted.shown.UpVector * 3 + Vector3.new(0, 1, 0)))
				end
			end)
			untilBeat(2)
			interact:stopPry(true)
			hold:Disconnect()
			task.wait(0.5)
		end
		if not loot:mine() and (wanted.state == "Loose" or (wanted.state == "Carried" and wanted.weight >= 2)) then
			local lead = wanted.shown.Position
			mover:place(CFrame.new(lead + Vector3.new(3, 0, 3)))
			Net.event("Grab"):FireServer(wanted.id)
			task.wait(0.6)
			if loot:mine() then
				counts.helped += 1
			end
		end
		if loot:mine() then
			drive(Vector3.new(0, 0, -205), 40, function()
				return loot:mine() == nil
			end)
		end
	end
end)

Net.event("LabPlace").OnClientEvent:Connect(function()
	Net.event("LabReport"):FireServer({
		name = me.Name, coins = me:GetAttribute("Coins"), level = me:GetAttribute("Level"), xp = me:GetAttribute("XP"), counts = counts, errors = errors, flight = flight, capped = mover.capped,
		fps = counts.frames / (os.clock() - began),
	})
end)
