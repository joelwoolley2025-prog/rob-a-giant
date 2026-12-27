--!strict
-- Gives every player three small jobs a night, counts them off and pays for them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local GiantBrain = require(script.Parent.GiantBrain)
local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local J = Config.jobs

local JobService = {}

local random = Random.new()

local function deal(player: Player)
	local level = Levels.of(player)
	local drawn = Jobs.draw(level, J.count, random)
	for index = 1, J.count do
		local job = drawn[index]
		player:SetAttribute("Job" .. index, if job then Jobs.pack(job.key, 0, Jobs.goal(job, level)) else nil)
	end
end

-- `best` is for jobs about how much at once: the count is the highest so far, not a running total.
function JobService.report(player: Player, what: string, amount: number, best: boolean?)
	local finished, open = false, 0
	for index = 1, J.count do
		local job, done, goal = Jobs.read(player, index)
		if not job then
			continue
		end
		local reached = if best then math.max(done, amount) else done + amount
		if job.key == what and done < goal and reached > done then
			done = math.min(goal, reached)
			player:SetAttribute("Job" .. index, Jobs.pack(job.key, done, goal))
			local coins, xp = 0, 0
			if done >= goal then
				finished = true
				local need = Levels.need(Levels.of(player))
				coins, xp = math.round(Upgrades.wage(player) * J.coins), math.round(need * J.xp)
				PlayerState.pay(player, coins)
				PlayerState.addXp(player, xp)
			end
			Net.event("Effect"):FireClient(player, "job", { key = job.key, done = done, goal = goal, coins = coins, xp = xp })
		end
		open += if done < goal then 1 else 0
	end
	if finished and open == 0 then
		local kit = Boosts.get("Kit")
		if kit then
			PlayerState.boost(player, kit, J.allMinutes)
			Net.event("Effect"):FireClient(player, "jobsDone", { minutes = J.allMinutes })
		end
	end
end

function JobService.start()
	local function added(player: Player)
		while player.Parent and not player:GetAttribute("Loaded") do
			task.wait(0.1)
		end
		if player.Parent then
			deal(player)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, player in Players:GetPlayers() do
		task.spawn(added, player)
	end
	GiantBrain.onNight(function()
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("Loaded") then
				deal(player)
			end
		end
	end)
end

return JobService
