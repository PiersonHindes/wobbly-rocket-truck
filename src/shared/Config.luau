--!strict
-- Settings that both the server and the client can read.
-- Maps are in Maps/, trucks in Trucks.luau and shop items in Items.luau.
return {
	GameName = "Wobbly Rocket Truck",

	-- Speeds are in studs per second. A walking player does 16.
	-- How fast and strong each player's bulldozer is comes from Upgrades.luau.
	Bulldozer = {
		ReverseSpeed = 36,
		TurnSpeed = 165, -- degrees per second
		TurnEaseIn = 0.22, -- seconds of holding to reach full turning; higher = gentler taps
		TurnEaseOut = 0.12, -- seconds to straighten up after letting go
		Acceleration = 95, -- how quickly it reaches top speed, and brakes
		SideGrip = 170, -- higher = less sliding sideways in turns
		TurnPower = 900, -- higher = turns start and stop more sharply
	},

	-- A burst of speed that also hits harder. How good it is comes from Upgrades.luau.
	Boost = {
		ViewKick = 9, -- how much wider the view gets, in degrees, so it feels fast
		BlockSeconds = 0.19, -- each block you smash is worth this many seconds of recharging
	},

	Round = {
		ResultSeconds = 7, -- how long the result shows before the vote
		VoteSeconds = 10, -- how long everyone has to pick the next map
		VoteEarlySeconds = 2, -- the vote ends this soon after the last person has picked
		FirstMap = "ToyTown", -- a new server starts here
	},

	Difficulty = {
		-- For everyone. These two are the quickest way to make the whole game harder or easier.
		Pace = 1.15, -- truck speed. Roads get longer to match, so races still last about a minute
		Gaps = 0.8, -- space between buildings; lower = closer together

		-- More players get a harder map. Each player after the first adds this much.
		MostPlayers = 8,
		CloserBuildings = 0.035, -- share taken off the gaps between buildings
		TruckPace = 0.012, -- share added to the truck's speed
		Tough = 0.06, -- added to the chance of picking a tough kind of building
		Pairs = 0.075, -- added to the chance of two buildings side by side
	},

	-- Rainy races. Only maps with CanRain get them.
	-- To make it rain every time while testing in Studio, tick ForceRain on Workspace (see README).
	Rain = {
		Chance = 1 / 6, -- how often it rains on a map that can have rain
		SideGrip = 0.7, -- share of the grip a bulldozer needs to turn without sliding; lower = more slippery
		TruckWider = 1.25, -- the truck's swerves are this much wider, as far as the road allows
		TruckSlide = 0.25, -- share of each swerve it runs on past the end, before sliding back
		MostSlide = 4, -- but never more than this many studs
		TailSwing = 14, -- how far its back end swings out, in degrees
	},

	Parking = {
		Lanes = { -21, -10, 10, 21 }, -- leaves the middle clear for the truck
		FirstRow = 28, -- studs along the road
		RowGap = 18,
	},

	Coins = {
		BlocksPerCoin = 4, -- one coin for this many blocks you smash
		TeamBlocksPerCoin = 10, -- everyone gets one for this many blocks the team smashes
		MostTeamCoins = 100,
		Distance = 60, -- for the whole road; you get the share of it the truck covered
		Win = 200, -- reaching the finish is meant to be hard, so it pays well
		PerHeart = 25, -- for each heart left, if the truck makes it
		HelpDistance = 60, -- drive this many studs in a round to share the team's coins
	},

	-- What the server allows before it puts a bulldozer back.
	DriveCheck = {
		SpeedLeeway = 1.3, -- 1.3 = up to 30% over top speed is fine
		LagSeconds = 1.5, -- travel that may arrive in one burst after lag
		MaxHeight = 25,
		MinHeight = -10,
		MaxOffRoad = 45, -- further than this past the pavement puts you back by the road
		FlippedSeconds = 2,
	},

	Camera = {
		Distance = 62, -- how far behind the bulldozer
		Height = 44,
		LookAhead = 6, -- aims this far in front of the bulldozer
		SwingSpeed = 5, -- higher = swings round behind you faster
		BlockerFade = 0.75, -- how see-through a building in the way becomes
	},

	Smashing = {
		CollapseAt = 0.45, -- the whole building falls once this share of its bottom blocks is gone
		CollapseGap = 0.04, -- seconds between blocks in a collapse
		CollapseSeconds = 1.3, -- big buildings fall faster, so none takes longer than this
		FallDelay = 0.12, -- how long a block hangs after losing its support
		-- Smashing slows you down smoothly, like ploughing into something heavy.
		LoadPerBlock = 0.13, -- how much each block weighs you down, as a share of your speed
		MostLoad = 0.55, -- ordinary buildings never slow you more than this
		LoadFade = 1.9, -- how quickly that weight goes again, per second
		SlowEase = 11, -- higher = slows down more suddenly
		RecoverEase = 7, -- higher = picks up speed again more quickly
		SlowGrip = 2.4, -- how much harder the brakes work while ploughing
		ToughCrawl = 20, -- speed while pushing through a tough wall
		SuperToughCrawl = 13,
		HotelCrawl = 8,
		HotelCushion = 18, -- starts slowing this many studs before a Puppy Hotel
		PushDepth = 4, -- how far a tough wall buckles before it breaks
		DriverReach = 0.4, -- how far ahead of the bulldozer blocks break
		ServerReach = 1, -- a little more generous, to allow for lag
		HitSeconds = 0.22, -- pushing on a tough block hits it again this often
		ServerHitSeconds = 0.17, -- a little quicker, to allow for lag
		BoostPower = 3, -- a boosted hit does this many times your usual damage
		GuessSeconds = 2, -- how long the server has to agree with a hit
	},

	Rubble = {
		MaxPieces = 230, -- never more than this on screen
		MaxSlabs = 45, -- big pieces of wall and roof in the air at once
		PiecesPerBlock = 8,
		MaxPileParts = 190, -- rubble left lying in the road
		PiecesPerPile = 18,
		Lifetime = 3,
		ShrinkTime = 0.5,
		Spread = 4, -- how hard pieces fly apart
	},
}
