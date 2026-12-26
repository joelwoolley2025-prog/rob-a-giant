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
		decay = 1.1, -- per second
		pry = { perfect = 1, good = 4, bad = 12 },
		dropPerWeight = 3.5,
		heave = 0.6,
		heaveMiss = 2.5,
		crash = 7, -- a player hitting the ground hard
	},
	pry = {
		perfect = 0.2, -- seconds either side of the snore
		good = 0.5,
		minHold = 0.45,
		reach = 9.5,
		gain = { perfect = 2, good = 1, bad = 0.5 },
	},
	heave = {
		window = 0.3,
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
		gripClimb = 11, -- grip lost per second while moving on a wall
		gripHold = 2.5,
		gripRegain = 45,
		gripReady = 55, -- after slipping off, how much you need back before climbing again
		topSpeed = 170, -- nothing in the game throws you faster than this
		topFall = 420,
		worldEdge = 1500, -- further from the giant than this, you are put back at camp
		knockSpeed = 125,
		glideFall = 13,
		glideFallPerWeight = 5,
		glideSpeed = 36,
		downAsleep = 1.8,
		downAwake = 3,
	},
	stomp = {
		knock = 62,
		near = 88,
	},
	income = {
		pieces = 8, -- your best banked pieces keep earning
		share = 0.005, -- of their value, every second
	},
}