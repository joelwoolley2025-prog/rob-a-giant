--!strict
-- Keeps each player's progress between visits.
-- * One server at a time: loading a save puts this server's lock on it, and saving checks the lock is still ours.
-- * A save that failed to load is never written over. That player gets a fresh, temporary profile and is told so.
-- * Every write goes through UpdateAsync on one key, so progress and purchases are always saved together.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

export type Data = {
	version: number,
	coins: number,
	xp: number, -- towards the next level
	level: number,
	upgrades: { [string]: number },
	found: { [string]: number },
	best: { number }, -- values of the banked pieces that keep earning
	boosts: { [string]: number }, -- seconds left
	dash: number, -- the deepest dream open to them
	bestNight: number, -- most heist points in one night
	wins: number, -- nights won
	worn: string, -- kinds of treasure whose powers are on, oldest first
	receipts: { string }, -- purchases already handed over, newest last
}

export type Profile = { data: Data, saved: boolean, reason: string? }

-- Anything with an UpdateAsync will do, so tests can use a table instead of the real thing.
type Store = { UpdateAsync: (any, string, (any) -> any) -> any }

local VERSION = 1
local AUTOSAVE = 90
local LOCK_LASTS = 300 -- a lock nobody has refreshed for this long belongs to a server that died
local TRIES = 5
local KEEP_RECEIPTS = 60

local SaveService = {}

local store: Store? = nil
local session = HttpService:GenerateGUID(false)
local profiles: { [Player]: Profile } = {}
local busy: { [Player]: boolean } = {}
local nextSave: { [Player]: number } = {}
local closing = false

local function fresh(): Data
	return { version = VERSION, coins = 0, xp = 0, level = 1, upgrades = {}, found = {}, best = {}, boosts = {}, dash = 1, bestNight = 0, wins = 0, worn = "", receipts = {} }
end

-- Fills in whatever an older save didn't have. Later versions convert old fields here.
local function upgrade(data: any): Data
	for key, value in fresh() :: any do
		if type(data[key]) ~= type(value) then
			data[key] = value
		end
	end
	data.version = VERSION
	return data
end

local function keyOf(player: Player): string
	return "User_" .. player.UserId
end

-- Tries a few times, waiting longer each time. Gives up at once if Studio simply isn't allowed to use data stores.
local function attempt(work: () -> any): (boolean, any)
	local result: any
	for try = 1, TRIES do
		local ok, value = pcall(work)
		if ok then
			return true, value
		end
		result = value
		if string.find(string.lower(tostring(value)), "studio", 1, true) then
			break
		end
		if try < TRIES and not closing then
			task.wait(math.min(16, 2 ^ try) * (0.75 + math.random() * 0.5))
		end
	end
	return false, result
end

function SaveService.load(player: Player): Profile
	local profile: Profile = { data = fresh(), saved = false, reason = "offline" }
	local source = store
	if source then
		local began = os.clock()
		while player.Parent do
			local data: any, taken = nil, false
			local ok, problem = attempt(function()
				data, taken = nil, false
				return source:UpdateAsync(keyOf(player), function(old: any)
					local value = if type(old) == "table" then old else { data = fresh() }
					local lock = value.lock
					if lock and lock.id ~= session and os.time() - lock.at < LOCK_LASTS then
						taken = true
						return nil -- another server is still finishing with it
					end
					value.data = upgrade(value.data or {})
					value.lock = { id = session, at = os.time() }
					data = value.data
					return value, { player.UserId }
				end)
			end)
			if ok and data then
				profile = { data = data, saved = true, reason = nil }
				break
			elseif ok and taken and os.clock() - began < 40 then
				task.wait(4)
			else
				profile.reason = if ok then "busy" else tostring(problem)
				break
			end
		end
	end
	if player.Parent then
		profiles[player] = profile
	elseif profile.saved then
		-- Left while it was loading: let go of it again.
		profiles[player] = profile
		SaveService.save(player, true)
	end
	return profile
end

function SaveService.profile(player: Player): Profile?
	return profiles[player]
end

-- Writes this player's progress. `leaving` also hands the save back, so their next server can have it.
function SaveService.save(player: Player, leaving: boolean?): boolean
	local profile = profiles[player]
	local source = store
	if not profile or not profile.saved or not source then
		if leaving then
			profiles[player] = nil
		end
		return false
	end
	while busy[player] do
		task.wait(0.1) -- one write at a time, in order
	end
	if profiles[player] ~= profile then
		return false
	end
	busy[player] = true
	local lost = false
	local ok, problem = attempt(function()
		lost = false
		return source:UpdateAsync(keyOf(player), function(old: any)
			if type(old) ~= "table" or not old.lock or old.lock.id ~= session then
				lost = true
				return nil -- somebody else has it now: theirs is newer than ours
			end
			old.data = profile.data
			old.lock = if leaving then nil else { id = session, at = os.time() }
			return old, { player.UserId }
		end)
	end)
	busy[player] = nil
	if lost then
		profile.saved = false
		profile.reason = "moved"
	elseif not ok then
		warn("Could not save " .. player.UserId .. ": " .. tostring(problem))
	end
	if leaving then
		profiles[player] = nil
	end
	return ok and not lost
end

-- Remembers a purchase so it can never be handed over twice.
function SaveService.remember(data: Data, receipt: string)
	table.insert(data.receipts, receipt)
	if #data.receipts > KEEP_RECEIPTS then
		table.remove(data.receipts, 1)
	end
end

-- `beforeSave` is called just before each write, to copy live values into the profile.
function SaveService.start(beforeSave: (Player, Profile) -> (), testStore: Store?)
	if testStore then
		store = testStore
	else
		local ok, real = pcall(function()
			return DataStoreService:GetDataStore("Players")
		end)
		store = if ok then real :: any else nil
	end
	local function write(player: Player, leaving: boolean?): boolean
		local profile = profiles[player]
		if profile then
			beforeSave(player, profile)
		end
		return SaveService.save(player, leaving)
	end
	SaveService.write = write
	Players.PlayerRemoving:Connect(function(player)
		write(player, true)
	end)
	game:BindToClose(function()
		closing = true
		local left = 0
		for player in profiles do
			left += 1
			task.spawn(function()
				write(player, true)
				left -= 1
			end)
		end
		local began = os.clock()
		while left > 0 and os.clock() - began < (if RunService:IsStudio() then 3 else 25) do
			task.wait()
		end
	end)
	task.spawn(function()
		-- Everyone's save gets its own turn, spread over the interval.
		while not closing do
			task.wait(5)
			for player, profile in table.clone(profiles) do
				local due = nextSave[player]
				if profile.saved and (not due or os.clock() >= due) then
					nextSave[player] = os.clock() + AUTOSAVE * (0.6 + math.random() * 0.6)
					if due then
						task.spawn(write, player)
					end
				end
			end
			for player in nextSave do
				if not profiles[player] then
					nextSave[player] = nil
				end
			end
		end
	end)
end

-- Replaced by start(); copies live values in, then saves.
SaveService.write = function(_player: Player, _leaving: boolean?): boolean
	return false
end

return SaveService
