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
local mover, loot, interact = game_.mover, game_.loot, game_.interact
local me = Players.LocalPlayer
local plan = workspace:GetAttribute("LabBot") :: string -- "solo" takes different loot, "crew" shares one piece
local random = Random.new(me.UserId)
local counts = { pry = 0, bank = 0, helped = 0, heave = 0, worstGap = 0, frames = 0, downs = 0, gapNotes = {} :: { string } }
local began = os.clock()

Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "bank" and table.find(data.who, me.UserId) then
		counts.bank += 1
	elseif kind == "heave" then
		counts.heave += 1
	end
end)

-- PreAnimation comes straight after drawing, so this compares what was actually on screen.
RunService.PreAnimation:Connect(function()
	counts.frames += 1
	if mover.mode == "Down" then
		counts.downs += 1
	end
	-- Loot must sit where its lead's hands are, on every screen.
	for _, view in loot.views do
		if view.state == "Carried" and os.clock() - view.blendAt > 0.6 and not loot.climbing then
			local frame = loot:carryFrame(view)
			if frame then
				local gap = ((view.part.Position - frame.Position) * Vector3.new(1, 0, 1)).Magnitude
				if gap > counts.worstGap then
					counts.worstGap = gap
					if gap > 3 and #counts.gapNotes < 6 then
						table.insert(counts.gapNotes, string.format("%.1fs %s gap %.0f carriers %s mode %s part (%.0f %.0f %.0f) frame (%.0f %.0f %.0f) blend %.1fs ago", os.clock() - began, view.id, gap,
							table.concat(view.carriers, "+"), mover.mode, view.part.Position.X, view.part.Position.Y, view.part.Position.Z, frame.X, frame.Y, frame.Z, os.clock() - view.blendAt))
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
	while os.clock() < stop and not done() do
		local root, humanoid = mover.root, mover.humanoid
		if root and humanoid then
			local away = (to - root.Position) * Vector3.new(1, 0, 1)
			humanoid:Move(if away.Magnitude > 2 then away.Unit else Vector3.zero, false)
			if os.clock() - lastJump > 0.3 then
				lastJump = os.clock()
				mover:jump()
			end
			local held = loot:mine()
			if held and held.def.weight >= 2 and Beat.heaveHit(4.8, workspace:GetServerTimeNow()) then
				interact:pull()
				task.wait(0.35)
			end
		end
		RunService.PreSimulation:Wait()
	end
end

task.spawn(function()
	task.wait(6)
	while true do
		task.wait(0.3)
		if mover.mode == "Down" or not mover.root then
			continue
		end
		local wanted: any = nil
		if plan == "crew" then
			-- Everyone goes for the same heavy piece.
			for _, view in loot.views do
				if view.def.weight >= 2 and not view.def.awakeOnly and view.state == "Carried" and #view.carriers < 4 then
					wanted = view
					break
				end
			end
		end
		if not wanted then
			local list = {}
			for _, view in loot.views do
				if (view.state == "Stuck" or view.state == "Loose") and not (view.def.awakeOnly and not interact.up)
					and (plan ~= "crew" or view.def.weight >= 2) then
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
		mover:place(CFrame.new(wanted.part.Position + wanted.part.CFrame.UpVector * 4 + Vector3.new(0, 3, 0)))
		task.wait(0.4)
		local tries = 0
		while wanted.state == "Stuck" and tries < 6 and not loot:mine() do
			tries += 1
			mover:place(CFrame.new(wanted.part.Position + wanted.part.CFrame.UpVector * 4 + Vector3.new(0, 2, 0)))
			interact.target = wanted
			interact:use()
			counts.pry += 1
			-- Hold still beside it, wherever the giant moves it.
			local hold = RunService.PreSimulation:Connect(function()
				if mover.root and mover.mode ~= "Down" then
					mover:place(CFrame.new(wanted.part.Position + wanted.part.CFrame.UpVector * 3 + Vector3.new(0, 1, 0)))
				end
			end)
			untilBeat(1)
			interact:stopPry(true)
			hold:Disconnect()
			task.wait(0.5)
		end
		if not loot:mine() and (wanted.state == "Loose" or (wanted.state == "Carried" and wanted.def.weight >= 2)) then
			local lead = wanted.part.Position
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
		name = me.Name, coins = me:GetAttribute("Coins"), counts = counts, errors = errors, flight = flight, capped = mover.capped,
		fps = counts.frames / (os.clock() - began),
	})
end)
