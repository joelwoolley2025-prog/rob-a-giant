--!strict
-- The thieves' to-do list: three small jobs a night. They point at things a player might not have tried yet.

export type Job = {
	key: string,
	text: string, -- %d is how many
	one: string?, -- how to say it when it is only one
	least: number, -- how many, at level 1
	most: number, -- and for an old hand
	level: number, -- not offered below this
	prop: string,
}

local list: { Job } = {
	{ key = "bank", text = "Bank %d treasures", least = 8, most = 20, level = 1, prop = "Coin" },
	{ key = "bonk", text = "Bonk him %d times", least = 60, most = 150, level = 1, prop = "Drumstick" },
	{ key = "perfect", text = "Land %d PERFECT bonks", least = 12, most = 40, level = 1, prop = "Thimble" },
	{ key = "chain", text = "Make a chain of %d", least = 10, most = 25, level = 1, prop = "Keys" },
	{ key = "nose", text = "Bonk his nose %d times", one = "Bonk him on the NOSE", least = 3, most = 10, level = 1, prop = "Bead" },
	{ key = "return", text = "Bonk back %d boulders", one = "Bonk a boulder back at him", least = 1, most = 5, level = 1, prop = "Marble" },
	{ key = "stack", text = "Bank a stack of %d", least = 3, most = 7, level = 1, prop = "Pouch" },
	{ key = "rare", text = "Bank %d Rare or better", one = "Bank a Rare or better", least = 1, most = 5, level = 2, prop = "Signet" },
	{ key = "awake", text = "Bank %d while he's up", one = "Bank one while he's up", least = 2, most = 6, level = 2, prop = "Watch" },
	{ key = "special", text = "Bank %d glowing treasures", one = "Bank a glowing treasure", least = 1, most = 2, level = 3, prop = "Amethyst" },
	{ key = "knockout", text = "Help knock him out %d times", one = "Help knock him out", least = 2, most = 4, level = 1, prop = "BeltBuckle" },
	{ key = "dash", text = "Finish %d Dream Dashes", one = "Finish a Dream Dash", least = 1, most = 2, level = 1, prop = "MoonRing" },
}

local Jobs = { list = list }

local byKey: { [string]: Job } = {}
for _, job in list do
	byKey[job.key] = job
end

function Jobs.goal(job: Job, level: number): number
	return math.round(job.least + (job.most - job.least) * math.clamp((level - 1) / 24, 0, 1))
end

function Jobs.words(job: Job, goal: number): string
	if goal == 1 and job.one then
		return job.one
	end
	return if string.find(job.text, "%d", 1, true) then string.format(job.text, goal) else job.text
end

-- A job travels as one attribute: "key|done|goal".
function Jobs.pack(key: string, done: number, goal: number): string
	return string.format("%s|%d|%d", key, done, goal)
end

function Jobs.read(player: Player, index: number): (Job?, number, number)
	local text = player:GetAttribute("Job" .. index) :: string?
	if not text then
		return nil, 0, 1
	end
	local fields = string.split(text, "|")
	return byKey[fields[1]], tonumber(fields[2]) or 0, tonumber(fields[3]) or 1
end

-- Different ones each time, all possible at this level.
function Jobs.draw(level: number, count: number, random: Random): { Job }
	local pool = {}
	for _, job in list do
		if level >= job.level then
			table.insert(pool, job)
		end
	end
	random:Shuffle(pool)
	return table.move(pool, 1, math.min(count, #pool), 1, {})
end

return Jobs
