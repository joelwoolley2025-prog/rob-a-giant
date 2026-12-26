--!strict
-- What he does once he is on his feet: looks for thieves and throws things at them.
-- The server picks who and where, and tells everyone in time to see it coming. Each player's own game decides whether
-- they were hit, the same way it does for stomps and fleas. Also pays for getting out of his fist.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clench = require(ReplicatedStorage.Shared.Giant.Clench)
local Config = require(ReplicatedStorage.Shared.Config)
local Dreams = require(ReplicatedStorage.Shared.Dreams)
local Island = require(ReplicatedStorage.Shared.Island)
local JobService = require(script.Parent.JobService)
local Levels = require(ReplicatedStorage.Shared.Levels)
local LootService = require(script.Parent.LootService)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerState = require(script.Parent.PlayerState)
local RiderRelay = require(script.Parent.RiderRelay)
local SleepService = require(script.Parent.SleepService)

local H, G = Config.hunt, Config.grab
local FLAT = Vector3.new(1, 0, 1)
local PALM = Vector3.new(0, 6, -20)

local HuntService = {}

local random = Random.new()
local thrown = 0
local aimedAt: { [Player]: number } = {} -- when the last boulder meant for this player lands
local caught: { [Player]: boolean } = {}
local paid: { [Player]: boolean } = {}

-- On the ground or in the air, outside the camp's light. Anyone on his body is dealt with by the shaking.
local function prey(): (Player?, Vector3)
	local list: { { player: Player, at: Vector3, want: number } } = {}
	local total = 0
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or RiderRelay.placeOf(player) or player:GetAttribute("Dashing") or not player:GetAttribute("Loaded") then
			continue
		end
		if ((root.Position - Island.BANK) * FLAT).Magnitude < Config.flea.safe then
			continue
		end
		local want = if LootService.holding(player) then H.carrier else 1
		total += want
		-- His aim leads you, so running in a straight line is the one thing that never works.
		local off = Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)) * H.miss
		local at = root.Position + root.AssemblyLinearVelocity * Vector3.new(1, 0.8, 1) * H.lead + off
		table.insert(list, { player = player, at = Vector3.new(at.X, math.max(1, at.Y), at.Z), want = want })
	end
	local pick = random:NextNumber() * total
	for _, each in list do
		pick -= each.want
		if pick <= 0 then
			return each.player, each.at
		end
	end
	return nil, Vector3.zero
end

local function hunt()
	while SleepService.phase() == "Awake" do
		local tau = SleepService.awakeFor()
		if tau > Config.cycle.awake - H.rest then
			return
		elseif tau < H.from then
			task.wait(0.2)
			continue
		end
		local target, at = prey()
		if target then
			thrown += 1
			local lands = workspace:GetServerTimeNow() + H.flight
			aimedAt[target] = os.clock() + H.flight
			Net.event("Effect"):FireAllClients("boulder", {
				id = thrown, who = target.UserId, from = SleepService.bones().HandR * Vector3.new(0, 0, -20), at = at, lands = lands,
			})
		end
		task.wait(math.max(H.gapLeast, H.gap - H.gapPerPlayer * (#Players:GetPlayers() - 1)) / Dreams.now().hunt)
	end
end

-- Remember who was in a hand as it shut: only they can claim to have got out of it.
local function watchFists()
	table.clear(caught)
	table.clear(paid)
	while SleepService.phase() == "Awake" and SleepService.awakeFor() < G.catches + 0.6 do
		local bones = SleepService.bones()
		for _, player in Players:GetPlayers() do
			local at = PlayerState.position(player)
			if at then
				for _, hand in { "HandL", "HandR" } do
					local inside = bones[hand]:PointToObjectSpace(at)
					caught[player] = caught[player] or Clench.inside(inside - PALM * 0.2)
				end
			end
		end
		task.wait(0.1)
	end
end

function HuntService.start()
	SleepService.onPhase(function(phase)
		if phase == "Awake" then
			task.spawn(watchFists)
			hunt()
		end
	end)
	Net.event("Escaped").OnServerEvent:Connect(function(player: Player)
		if not caught[player] or paid[player] or not PlayerState.allow(player, "escaped", 1) then
			return
		end
		local tau = SleepService.awakeFor()
		if tau < 1 or tau > G.opens[2] + 1 then
			return -- nobody gets out faster than the wriggles take
		end
		paid[player] = true
		local need = Levels.need(Levels.of(player))
		local coins, xp = math.round(need * G.coins), math.round(need * G.xp)
		PlayerState.pay(player, coins)
		PlayerState.addXp(player, xp)
		JobService.report(player, "escape", 1)
		Net.event("Effect"):FireClient(player, "escaped", { coins = coins, xp = xp })
	end)
	Net.event("Dodged").OnServerEvent:Connect(function(player: Player)
		local due = aimedAt[player]
		if due and math.abs(os.clock() - due) < 1.2 and PlayerState.allow(player, "dodged", 0.5) then
			aimedAt[player] = nil
			JobService.report(player, "dodge", 1)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		aimedAt[player], caught[player], paid[player] = nil, nil, nil
	end)
end

return HuntService
