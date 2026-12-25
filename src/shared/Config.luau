--!strict
-- Settings that both the server and the client can read.
return {
	GameName = "My Roblox Game",

	-- The street runs along Z. Players start at the +Z end and drive towards -Z.
	Street = {
		Length = 450,
		Width = 52,
		PavementWidth = 10,
	},

	-- Speeds are in studs per second. A walking player does 16.
	Bulldozer = {
		ForwardSpeed = 32,
		ReverseSpeed = 20,
		TurnSpeed = 110, -- degrees per second
		TurnEaseIn = 0.4, -- seconds of holding to reach full turning; higher = gentler taps
		TurnEaseOut = 0.12, -- seconds to straighten up after letting go
		Acceleration = 45, -- how quickly it reaches top speed, and brakes
		SideGrip = 120, -- higher = less sliding sideways in turns
		TurnPower = 900, -- higher = turns start and stop more sharply
	},

	Truck = {
		Speed = 30, -- studs per second
		StartDelay = 10, -- seconds before it sets off
		Hearts = 3, -- it loses one for each building it hits
		StartZ = 232,
		FinishZ = -210,
		WeaveWidth = 12, -- how far it swerves to each side
		WeaveLength = 150, -- studs driven for one full left-and-right swerve
		StraightStart = 50, -- drives straight this far first, past the parked bulldozers
	},

	-- What the server allows before it puts a bulldozer back.
	DriveCheck = {
		SpeedLeeway = 1.3, -- 1.3 = up to 30% over top speed is fine
		LagSeconds = 1.5, -- travel that may arrive in one burst after lag
		MaxHeight = 25,
		MinHeight = -10,
		FlippedSeconds = 2,
	},

	Smashing = {
		CollapseAt = 0.6, -- the whole building falls once this share of its bottom blocks is gone
		CollapseGap = 0.04, -- seconds between blocks in a collapse
		FallDelay = 0.12, -- how long a block hangs after losing its support
		SlowPerBlock = 0.18, -- share of speed lost per block hit
		SlowestSpeed = 12, -- smashing never slows you below this
		DriverReach = 0.4, -- how far ahead of the bulldozer blocks break
		ServerReach = 1, -- a little more generous, to allow for lag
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
