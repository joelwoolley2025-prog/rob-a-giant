--!strict
-- Tonight's heist: everyone on the server races for the most points before he settles again.
-- Points come from how rare a piece is, not how high up it was, so a new thief can beat an old hand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local SleepService = require(script.Parent.SleepService)

local RaceService = {}

local function read(player: Player, name: string): number
	return player:GetAttribute(name) :: number? or 0
end

function RaceService.add(player: Player, points: number)
	player:SetAttribute("Night", read(player, "Night") + math.max(0, math.round(points)))
	player:SetAttribute("NightAt", os.clock()) -- whoever got there first wins a tie
end

local function standings(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if read(player, "Night") > 0 then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a, b)
		local pa, pb = read(a, "Night"), read(b, "Night")
		return if pa ~= pb then pa > pb else read(a, "NightAt") < read(b, "NightAt")
	end)
	return list
end

local function finish()
	local list = standings()
	local podium = {}
	for place, player in list do
		local points = read(player, "Night")
		local need = Levels.need(Levels.of(player))
		-- The podium only pays when there was somebody to beat.
		local prize = if #list > 1 then need * (Config.race.prizes[place] or 0) else 0
		local record = points > read(player, "BestNight")
		if record then
			if read(player, "BestNight") > 0 then
				prize += need * Config.race.best
			end
			player:SetAttribute("BestNight", points)
		end
		prize = math.round(prize)
		if prize > 0 then
			PlayerState.pay(player, prize)
		end
		if place == 1 and #list > 1 then
			player:SetAttribute("Wins", read(player, "Wins") + 1)
		end
		table.insert(podium, { id = player.UserId, name = player.DisplayName, points = points, prize = prize, record = record })
	end
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Crowned", if #list > 1 and player == list[1] then true else nil)
		player:SetAttribute("Night", 0)
	end
	if #podium > 0 then
		Net.event("Effect"):FireAllClients("raceEnd", { podium = podium })
	end
end

-- The list Roblox shows in the corner.
local function board(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, pair in { { "Heist", "Night" }, { "Level", "Level" }, { "Wins", "Wins" } } do
		local value = Instance.new("IntValue")
		value.Name = pair[1]
		value.Value = read(player, pair[2])
		value.Parent = stats
		player:GetAttributeChangedSignal(pair[2]):Connect(function()
			value.Value = read(player, pair[2])
		end)
	end
	stats.Parent = player
end

function RaceService.start()
	Players.PlayerAdded:Connect(board)
	for _, player in Players:GetPlayers() do
		board(player)
	end
	SleepService.onPhase(function(phase)
		if phase == "Asleep" and SleepService.sleptFor() < 1 then
			finish()
		end
	end)
end

return RaceService
