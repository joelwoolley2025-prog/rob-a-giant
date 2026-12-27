--!strict
-- Referees the Dream Dash. The clouds only exist on the runner's own screen, but the course is worked out here too, so the
-- server knows where every gate is, checks each one is reached in order and no faster than anyone can run, and keeps the time.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Dash = require(ReplicatedStorage.Shared.Dash)
local Island = require(ReplicatedStorage.Shared.Island)
local JobService = require(script.Parent.JobService)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local RaceService = require(script.Parent.RaceService)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local D = Config.dash
local FASTEST = 1.9 -- times running speed, to allow for bounces, diagonal shortcuts and a slow connection

type Run = { course: Dash.Course, began: number, gate: number, gateAt: number }

local DashService = {}

local runs: { [Player]: Run } = {}
local restUntil: { [Player]: number } = {}
local record: { [number]: { name: string, time: number } } = {} -- today's best on this server, by tier
local recordDay = 0

local function publish(tier: number)
	local best = record[tier]
	ReplicatedStorage:SetAttribute("DashBest" .. tier, if best then string.format("%.2f|%s", best.time, best.name) else nil)
end

local function stop(player: Player)
	runs[player] = nil
	player:SetAttribute("Dashing", nil)
end

local function finish(player: Player, run: Run)
	local seconds = workspace:GetServerTimeNow() - run.began
	local tier = run.course.tier
	local medal = Dash.medal(run.course, seconds)
	stop(player)
	local paid = os.clock() >= (restUntil[player] or 0)
	local coins, xp = 0, 0
	if paid then
		restUntil[player] = os.clock() + D.rest
		local need = Levels.need(Levels.of(player)) * (1 + D.perTier * (tier - 1))
		coins, xp = math.round(Upgrades.wage(player) * (1 + D.perTier * (tier - 1)) * (D.coins :: any)[medal]), math.round(need * (D.xp :: any)[medal])
		PlayerState.pay(player, coins)
		PlayerState.addXp(player, xp)
		RaceService.add(player, (D.points :: any)[medal])
	end
	JobService.report(player, "dash", 1)
	local deepest = player:GetAttribute("DashTier") :: number? or 1
	local opened = medal ~= "Bronze" and tier == deepest and tier < Dash.TIERS
	if opened then
		player:SetAttribute("DashTier", tier + 1)
	end
	if recordDay ~= Dash.today() then
		recordDay = Dash.today()
		table.clear(record)
		for each = 1, Dash.TIERS do
			publish(each)
		end
	end
	local best = record[tier]
	local fastest = not best or seconds < best.time
	if fastest then
		record[tier] = { name = player.DisplayName, time = seconds }
		publish(tier)
	end
	Net.event("Effect"):FireAllClients("dashEnd", {
		who = player.UserId, tier = tier, time = seconds, medal = medal, coins = coins, xp = xp, paid = paid, opened = opened, fastest = fastest,
	})
end

function DashService.start()
	Net.event("DashStart").OnServerEvent:Connect(function(player: Player, tier: any)
		if runs[player] or not PlayerState.allow(player, "dash", 1) or (player:GetAttribute("Stack") :: number? or 0) > 0 then
			return
		end
		local deepest = player:GetAttribute("DashTier") :: number? or 1
		if type(tier) ~= "number" or tier % 1 ~= 0 or tier < 1 or tier > math.min(deepest, Dash.TIERS) then
			return
		end
		local at = PlayerState.position(player)
		if not at or (at - Island.PORTAL).Magnitude > 26 then
			return
		end
		local now = workspace:GetServerTimeNow()
		local day = Dash.today()
		runs[player] = { course = Dash.course(tier, day), began = now + 2.4, gate = 1, gateAt = now + 2.4 }
		player:SetAttribute("Dashing", tier)
		Net.event("Effect"):FireClient(player, "dashStart", { tier = tier, day = day, began = now + 2.4 })
	end)
	Net.event("DashCheck").OnServerEvent:Connect(function(player: Player, gate: any)
		local run = runs[player]
		if not run or gate ~= run.gate + 1 or not PlayerState.allow(player, "dashCheck", 0.1) then
			return
		end
		local course = run.course
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - course.gates[gate]).Magnitude > D.reach + 14 then
			return
		end
		local now = workspace:GetServerTimeNow()
		local far = (course.gates[gate] - course.gates[run.gate]).Magnitude
		if now - run.gateAt < far / (D.speed * FASTEST) then
			return
		end
		run.gate, run.gateAt = gate, now
		if gate == #course.gates then
			finish(player, run)
		else
			Net.event("Effect"):FireClient(player, "dashGate", { gate = gate, of = #course.gates })
		end
	end)
	Net.event("DashLeave").OnServerEvent:Connect(function(player: Player)
		stop(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		runs[player], restUntil[player] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for player, run in runs do
				if workspace:GetServerTimeNow() - run.began > D.limit then
					stop(player)
					Net.event("Effect"):FireClient(player, "dashOver", {})
				end
			end
		end
	end)
end

return DashService
