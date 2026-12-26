--!strict
-- Every number worth tuning. M4 lets live configs override these; the values here are the safe defaults.

return {
	cycle = {
		maxSleep = 300, -- the giant wakes by now even if everyone is silent
		awake = 50,
		hush = 1.2, -- the beat of silence before it moves
		stirAt = 70,
		calmAt = 50,
		stirBeforeTimer = 20,
	},
	noise = {
		decay = 0.9, -- per second
		pry = { perfect = 1, good = 5, bad = 16 },
		dropPerWeight = 4,
		heave = 0.6,
		heaveMiss = 3,
		crash = 8, -- a player hitting the ground hard
		drag = 1.6, -- per second, hauling something heavier than you can lift, for each time over
	},
	pry = {
		-- Seconds either side of the beat, for ordinary loot. Rarer loot shrinks both; see LootDefs.
		perfect = 0.16,
		good = 0.42,
		minHold = 0.45,
		reach = 9.5,
		gain = { perfect = 2, good = 1, bad = -1 }, -- a bad pull lets the piece settle back in
	},
	heave = {
		window = 0.26,
		boost = 1.9,
		lasts = 1.7,
	},
	carry = {
		maxCarriers = 4,
		grabReach = 9.5,
		goblinAfter = 1.2,
		goblinStrength = 1,
		crewBonus = 0.1, -- extra per additional player, and everyone is paid in full
		awakeBonus = 2,
	},
	loot = {
		refill = 26, -- seconds before a robbed spot has something in it again
		refillSpread = 14,
	},
	pay = {
		setBonus = 0.1, -- more coins for ever, for each part of the giant you have found everything from
		jewelBonus = 0.25, -- and for each Crown Jewel you have ever banked
		levelCoins = 1.6, -- coins for reaching a level, times the XP it took
	},
	flea = {
		wakes = 2, -- seconds between the pop and the chase
		lasts = 24,
		bite = 4.2, -- this close counts
		safe = 46, -- they won't come nearer to the bank than this
		losesYou = 230,
	},
	hair = {
		lockedFor = 60, -- seconds into each sleep before it can be pulled
		perBeat = 0.25,
		decay = 0.03,
		warning = 3,
		reach = 11,
	},
	move = {
		walk = 18,
		climb = 15,
		gripClimb = 12, -- grip lost per second while moving on a wall
		gripHold = 3,
		gripRegain = 45,
		gripReady = 55, -- after slipping off, how much you need back before climbing again
		topSpeed = 170, -- nothing in the game throws you faster than this
		topFall = 420,
		worldEdge = 1500, -- further from the giant than this, you are put back at camp
		knockSpeed = 125,
		glideFall = 13,
		glideFallPerLoad = 16, -- for each time over half your strength the loot is
		glideSpeed = 36,
		shrugAfter = 1, -- standing on a part you haven't opened for this long gets you thrown off
		downAsleep = 1.8,
		downAwake = 3,
	},
	stomp = {
		knock = 62,
		near = 88,
	},
	income = {
		pieces = 8, -- your best banked pieces keep earning
		share = 0.0012, -- of their value, every second
	},
}
