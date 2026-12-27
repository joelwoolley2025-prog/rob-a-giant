--!strict
-- Every number worth tuning. M4 lets live configs override these; the values here are the safe defaults.

return {
	night = {
		seconds = 420, -- a night ends at the first knockout after this
		stages = 5, -- or when he has been knocked out this many times
		first = 32, -- he starts a new server flat on his back, so the first thing anyone does is rob him
		results = 5, -- between the last robbing and the next night's first
	},
	down = {
		base = 29, -- seconds he stays down
		perStage = 2, -- better treasure, longer to grab it
		stirs = 5, -- of which he spends the last few waking up
	},
	dizzy = {
		-- The bar measures skill, not power: how strong you are changes your coins, never how fast he falls.
		base = 38, -- for one player at rage 1. A plain bonk is worth 1
		perPlayer = 0.55, -- how much each extra player adds
		perStage = 0.22,
		perfect = 1.5, -- times
		nose = 4,
		crown = 2.5,
		boulder = 7, -- his own boulder in his face
		perCombo = 0.07, -- each link in the chain, up to the cap
		comboCap = 11,
		drops = 0.25, -- he drops treasure every time the bar passes another quarter
	},
	bonk = {
		reach = 34, -- lock-on distance from the ground
		airReach = 66,
		gap = 0.3, -- least seconds between two bonks. Shorter than the wait for PERFECT, so mashing never earns one
		numb = 5, -- the same spot can't be hit again by you for this long
		bounce = 98, -- speed upwards after a hit
		perfectBounce = 114,
		lootBounce = 88, -- lower, so you can hit the same piece again quickly
		window = 0.12, -- either side of the top of the bounce
		fly = 215, -- studs a second towards the target
		slack = 46, -- how far from the target the server lets a bonk land
		coins = 1.6, -- per bonk, times your power and the spot's worth
		xp = 0.7,
		coinsPerCombo = 0.1,
		points = 1, -- heist points
		keeps = 2.8, -- seconds a chain survives between bonks
	},
	brain = {
		-- From rage 1 to 5
		gap = { 1.5, 1.15, 0.85, 0.6, 0.4 }, -- standing about between acts
		pace = { 1, 0.9, 0.8, 0.7, 0.62 }, -- wind-ups, and how long each footfall takes
		arena = { Vector3.new(0, 0, -28), 56 }, -- he keeps his feet inside this circle
		rider = { 7, 5.5, 4.5, 3.5, 3 }, -- seconds he puts up with somebody on him before he shakes them off
		shakeRest = 8, -- and at least this long between shakes
	},
	hit = {
		step = 27, -- how near a footfall catches you
		stomp = 42,
		slam = 36,
		leap = 66,
		swat = 25, -- from the middle of his palm, in the air or on him
		close = 16, -- this much further away is a near miss
		waveSpeed = 92, -- the ring that runs out along the ground: jump it
		waveReach = { stomp = 150, slam = 96, leap = 210 },
		waveHigh = 3.4, -- feet higher than this clear it
		safe = 46, -- the camp's light: nothing gets in here
		floored = 1.15, -- seconds on your back
		grace = 2.2, -- after getting up
	},
	boulder = {
		flight = 1.75,
		radius = 12,
		near = 21,
		miss = 7,
		lead = 0.9,
		rests = 7, -- seconds it lies there, ready to be bonked back
		count = { 1, 2, 2, 3, 4 },
	},
	shake = { grip = 30, warning = 1.4 },
	stack = {
		pays = { 1, 1.15, 1.35, 1.6, 1.9, 2.2, 2.5, 2.8, 3.1, 3.4, 3.7, 4 }, -- times, for banking this many at once
		slows = 0.3, -- share of your speed a full stack costs
		size = 0.52, -- how big a piece looks on your head
		pickup = 8,
		mine = 1.4, -- seconds before you can pick up something you just dropped
		upBonus = 2, -- banking while he is on his feet
	},
	loot = {
		refill = 7, -- seconds before a robbed spot fills again while he is down
		loose = 70, -- seconds before anything left on the ground is tidied away
	},
	pay = {
		setBonus = 0.1, -- more coins for ever, for each part of the giant you have found everything from
		jewelBonus = 0.25, -- and for each Crown Jewel you have ever banked
		levelCoins = 2, -- for reaching a level, in ordinary treasures
		knockout = 3, -- for helping to floor him, in ordinary treasures
	},
	flea = {
		pace = 1.08, -- times the speed set for each zone
		wakes = 1.6, -- seconds between the pop and the chase
		lasts = 20,
		bite = 4.2, -- this close counts
		safe = 46, -- they won't come nearer to the bank than this
		losesYou = 230,
	},
	move = {
		walk = 22,
		climb = 17,
		gripClimb = 11, -- grip lost per second while moving on a wall
		gripHold = 3,
		gripRegain = 60,
		gripReady = 45, -- after slipping off, how much you need back before climbing again
		topSpeed = 230, -- nothing in the game throws you faster than this
		topFall = 420,
		worldEdge = 1500, -- further from the giant than this, you are put back at camp
		knockSpeed = 1e9, -- falling never hurts
		glideFall = 13,
		glideFallPerLoad = 11, -- with a full stack
		glideSpeed = 42,
		dodgeSpeed = 92,
		dodgeFor = 0.26,
		dodgeSafe = 0.42,
		dodgeWait = 1.5,
		mushroom = 172, -- speed upwards off a bouncy mushroom
	},
	race = {
		points = 10, -- for an ordinary piece; rarer ones are worth as many times more as their XP is
		prizes = { 14, 8, 5 }, -- coins for the podium, in ordinary treasures
		best = 5, -- for beating your own best night
		knockout = 25, -- for the bonk that floors him
	},
	jobs = {
		count = 3,
		coins = 5, -- each, in ordinary treasures
		xp = 0.15, -- times what your level needs
		allMinutes = 3, -- of every boost, for finishing the lot
	},
	dash = {
		limit = 100,
		speed = 22, -- everybody runs at the same speed in a dream
		rest = 75, -- seconds between paid runs
		coins = { Bronze = 4, Silver = 7, Gold = 11 }, -- in ordinary treasures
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
