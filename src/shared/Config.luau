--!strict
-- Settings that both the server and the client can read.
-- Maps are in Maps/, trucks in Trucks.luau and shop items in Items.luau.
return {
	GameName = "Wobbly Rocket Truck",

	-- Speeds are in studs per second. A walking player does 16.
	Bulldozer = {
		ForwardSpeed = 40,
		ReverseSpeed = 25,
		TurnSpeed = 145, -- degrees per second
		TurnEaseIn = 0.22, -- seconds of holding to reach full turning; higher = gentler taps
		TurnEaseOut = 0.12, -- seconds to straighten up after letting go
		Acceleration = 65, -- how quickly it reaches top speed, and brakes
		SideGrip = 170, -- higher = less sliding sideways in turns
		TurnPower = 900, -- higher = turns start and stop more sharply
	},

	-- A burst of speed that also hits harder. Everyone gets the same one.
	Boost = {
		Speed = 64,
		Seconds = 2.5,
		RechargeSeconds = 9,
		PerBlock = 0.025, -- share of a full charge you gain for each block you smash
	},

	Round = {
		ResultSeconds = 7, -- how long the result shows before the vote
		VoteSeconds = 10, -- how long everyone has to pick the next map
		VoteEarlySeconds = 2, -- the vote ends this soon after the last person has picked
		FirstMap = "ToyTown", -- a new server starts here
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
		Win = 40,
		PerHeart = 8, -- for each heart left, if the truck makes it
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
		CollapseAt = 0.6, -- the whole building falls once this share of its bottom blocks is gone
		CollapseGap = 0.04, -- seconds between blocks in a collapse
		CollapseSeconds = 1.3, -- big buildings fall faster, so none takes longer than this
		FallDelay = 0.12, -- how long a block hangs after losing its support
		SlowPerBlock = 0.18, -- share of speed lost per block hit
		SlowestSpeed = 12, -- smashing never slows you below this
		DriverReach = 0.4, -- how far ahead of the bulldozer blocks break
		ServerReach = 1, -- a little more generous, to allow for lag
		HitSeconds = 0.35, -- pushing on a tough block hits it again this often
		ServerHitSeconds = 0.28, -- a little quicker, to allow for lag
		BoostPower = 3, -- a boosted hit counts as this many
		GuessSeconds = 2, -- how long the server has to agree with a hit
	},

	Rubble = {
		MaxPieces = 150, -- never more than this on screen
		PiecesPerBlock = 6,
		Lifetime = 2.6,
		ShrinkTime = 0.5,
		Spread = 4, -- how hard pieces fly apart
	},
}
