--!strict
-- Every number worth tuning. M4 lets live configs override these; the values here are the safe defaults.

return {
	cycle = {
		maxSleep = 240, -- the giant wakes by now even if everyone is silent
		awake = 50,
		hush = 1.2, -- the beat of silence before it moves
		stirAt = 65,
		calmAt = 45,
		stirBeforeTimer = 20,
	},
	noise = {
		decay = 0.7, -- per second
		pry = { perfect = 1, good = 6, bad = 20 },
		dropPerWeight = 5,
		heave = 0.6,
		heaveMiss = 3,
		crash = 10, -- a player hitting the ground hard
		drag = 2, -- per second, hauling something heavier than you can lift, for each time over
	},
	pry = {
		-- Seconds either side of the beat, for ordinary loot. Rarer loot shrinks both; see LootDefs.
		perfect = 0.13,
		good = 0.34,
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
		pace = 1.08, -- times the speed set for each zone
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
		gripClimb = 13.5, -- grip lost per second while moving on a wall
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
	-- The fist. Standing in a hand when he wakes means being caught in it.
	grab = {
		shuts = { -1.05, -0.45 }, -- seconds from when he starts to rise; the hush comes first
		catches = 0.4, -- until this long after, his fingers still snatch at anyone close
		opens = { 9, 10.2 }, -- whoever is still inside by the first of these is flicked away
		beat = 0.95, -- seconds between wriggles
		beatPerLevel = 0.008, -- he squeezes faster the better a thief you are
		beatLeast = 0.64,
		window = 0.15,
		pulls = 5, -- good wriggles to get out; strength brings it down
		pullsLeast = 3,
		coins = 0.9, -- for getting out, times the XP your level needs
		xp = 0.18,
	},
	-- Once he is up he hunts: boulders for anyone on the ground or in the air, a shake for anyone on his body.
	hunt = {
		from = 6.5, -- seconds after he starts to rise
		rest = 9, -- stops this long before he settles
		gap = 3.1, -- between boulders, with one player about
		gapPerPlayer = 0.3,
		gapLeast = 1.4,
		flight = 1.7,
		radius = 11,
		near = 21,
		miss = 9, -- how far off his aim can be
		lead = 1.1, -- seconds ahead of you he aims
		carrier = 3, -- how much more he wants somebody with their arms full
		shakeWarning = 1.7,
		shakeGrip = 32,
	},
	race = {
		points = 10, -- for an ordinary piece; rarer ones are worth as many times more as their XP is
		prizes = { 1, 0.5, 0.25 }, -- coins for the podium, times the XP your level needs
		best = 0.4, -- for beating your own best night
	},
	jobs = {
		count = 3,
		coins = 1, -- each, times the XP your level needs
		xp = 0.15,
		allMinutes = 3, -- of every boost, for finishing the lot
	},
	dash = {
		limit = 100,
		speed = 22, -- everybody runs at the same speed in a dream
		rest = 75, -- seconds between paid runs
		coins = { Bronze = 0.8, Silver = 1.4, Gold = 2.2 },
		xp = { Bronze = 0.12, Silver = 0.2, Gold = 0.3 },
		points = { Bronze = 15, Silver = 25, Gold = 40 },
		perTier = 0.3, -- more pay for each tier deeper
		reach = 13,
	},
	income = {
		pieces = 8, -- your best banked pieces keep earning
		share = 0.0012, -- of their value, every second
	},
}
