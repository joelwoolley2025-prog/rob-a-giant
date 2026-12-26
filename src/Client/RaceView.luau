--!strict
-- The race, the dream and the to-do list as everyone sees them: who is ahead, who wears the crown, and what tonight is like.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CampView = require(script.Parent.CampView)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Juice = require(script.Parent.Juice)
local Look = require(ReplicatedStorage.Shared.Look)
local Net = require(ReplicatedStorage.Shared.Net)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local UP = Vector3.yAxis
local rgb = Color3.fromRGB

local me = Players.LocalPlayer

local RaceView = {}

export type Place = { player: Player, points: number }

-- Everyone with points tonight, best first.
function RaceView.standings(): { Place }
	local list = {}
	for _, player in Players:GetPlayers() do
		local points = player:GetAttribute("Night") :: number? or 0
		if points > 0 then
			table.insert(list, { player = player, points = points })
		end
	end
	table.sort(list, function(a, b)
		if a.points ~= b.points then
			return a.points > b.points
		end
		return (a.player:GetAttribute("NightAt") :: number? or 0) < (b.player:GetAttribute("NightAt") :: number? or 0)
	end)
	return list
end

-- A little gold crown for whoever won last night
type Crown = { parts: { BasePart }, offsets: { CFrame } }
local crowns: { [Player]: Crown } = {}

local function crown(): Crown
	local parts, offsets = {}, {}
	local function add(part: BasePart)
		Shapes.decor(part, true).Parent = workspace
		table.insert(parts, part)
		table.insert(offsets, part.CFrame)
	end
	add(Shapes.rod(Vector3.new(0.55, 1.5, 1.5), CFrame.Angles(0, 0, math.pi / 2), Look.GOLD))
	for index = 0, 5 do
		local turn = CFrame.Angles(0, index / 6 * math.pi * 2, 0)
		add(Shapes.box(Vector3.new(0.34, 0.8, 0.22), turn * CFrame.new(0, 0.5, -0.66), Look.GOLD))
		add(Shapes.blob(Vector3.one * 0.34, turn * CFrame.new(0, 0.98, -0.66), if index % 2 == 0 then rgb(255, 92, 120) else rgb(96, 214, 255), Enum.Material.Neon))
	end
	return { parts = parts, offsets = offsets }
end

local function uncrown(player: Player)
	local mine = crowns[player]
	if mine then
		crowns[player] = nil
		for _, part in mine.parts do
			part:Destroy()
		end
	end
end

local lastPlace = 0
local since = 0
function RaceView.update(dt: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		if player:GetAttribute("Crowned") and head then
			local mine = crowns[player]
			if not mine then
				mine = crown()
				crowns[player] = mine
			end
			local at = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.75 + math.sin(os.clock() * 2) * 0.08, 0)
			local frames = table.create(#mine.parts)
			for index, offset in mine.offsets do
				frames[index] = at * offset
			end
			workspace:BulkMoveTo(mine.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		else
			uncrown(player)
		end
	end
	since += dt
	if since < 0.25 then
		return
	end
	since = 0
	local list = RaceView.standings()
	local place, points = 0, 0
	for index, each in list do
		if each.player == me then
			place, points = index, each.points
		end
	end
	Hud.race(place, points, #list)
	if place == 1 and lastPlace > 1 then
		Hud.popup("YOU TOOK THE LEAD!", Hud.GOLD, 54)
		Fx.play("win", 1.3, 0.7)
	elseif place == 2 and lastPlace == 1 then
		Hud.popup(list[1].player.DisplayName .. " overtook you!", Hud.CORAL, 40)
		Fx.play("bell", 0.8, 0.7)
	end
	lastPlace = place
	local lines = {}
	for index = 1, math.min(5, #list) do
		table.insert(lines, string.format("%d. %s  %d", index, list[index].player.DisplayName, list[index].points))
	end
	CampView.standings(if #lines > 0 then table.concat(lines, "\n") else "Nobody yet.\nBank something!")
end

local function announce()
	local dream = Dreams.now()
	Hud.toast(dream.prop, dream.name, dream.blurb, Look.RARITY.Epic, 7)
	if dream.key ~= "Quiet" then
		Hud.popup(string.upper(dream.name) .. "!", dream.color, 64)
		Fx.play("bell", 0.7, 0.7)
		Fx.chime(2, 5)
	end
end

local reactions: { [string]: (any) -> () } = {
	raceEnd = function(data)
		task.wait(1.6)
		local podium = data.podium
		local first = podium[1]
		for place, each in podium do
			if each.id ~= me.UserId then
				continue
			end
			if place == 1 and #podium > 1 then
				Hud.popup("YOU WON THE NIGHT!", Hud.GOLD, 84)
				Fx.play("win", 0.9, 1)
				local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					Juice.burst("confetti", root.Position + UP * 4, 90)
				end
			elseif each.record then
				Hud.popup("NEW BEST NIGHT: " .. each.points .. " POINTS!", Hud.GOLD, 56)
				Fx.play("win", 1.1, 0.9)
			else
				Hud.popup(string.format("You came %s with %d points", if place == 2 then "2nd" elseif place == 3 then "3rd" else place .. "th", each.points), Look.CREAM, 40)
			end
			if each.prize > 0 then
				Hud.toast("Coin", "Prize: " .. Look.short(each.prize) .. " coins", "for tonight's heist", Look.RARITY.Legendary, 5)
			end
		end
		if first.id ~= me.UserId and #podium > 1 then
			Hud.toast("Gem", first.name .. " won the night", first.points .. " points. Beat them tonight!", Look.RARITY.Legendary, 6)
		end
	end,
	job = function(data)
		for _, job in Jobs.list do
			if job.key == data.key then
				local words = Jobs.words(job, data.goal)
				if data.done >= data.goal then
					Hud.popup("JOB DONE!", Look.GREEN, 58)
					Hud.toast(job.prop, words, string.format("+%s coins  +%s XP", Look.short(data.coins), Look.short(data.xp)), Look.RARITY.Uncommon, 5)
					Fx.play("purse", 1.1, 0.8)
					Fx.chime(3, 4)
				else
					Hud.toast(job.prop, words, string.format("%d of %d", data.done, data.goal), Look.RARITY.Common, 2)
				end
			end
		end
	end,
	jobsDone = function(data)
		task.wait(1.2)
		Hud.popup("ALL JOBS DONE!", Hud.GOLD, 74)
		Hud.toast("Jewel", "Master Thief Kit", string.format("Every boost for %d minutes", data.minutes), Look.RARITY.Mythic, 6)
		Fx.play("win", 1, 1)
	end,
	escaped = function(data)
		task.wait(0.6)
		Hud.toast("Button", "Slipped his grip!", string.format("+%s coins  +%s XP", Look.short(data.coins), Look.short(data.xp)), Look.RARITY.Rare, 4)
	end,
}

function RaceView.start()
	Net.event("Effect").OnClientEvent:Connect(function(kind: string, data: any)
		local react = reactions[kind]
		if react then
			react(data)
		end
	end)
	Players.PlayerRemoving:Connect(uncrown)
	ReplicatedStorage:GetAttributeChangedSignal("Dream"):Connect(function()
		task.wait(5) -- after the results
		announce()
	end)
end

return RaceView
