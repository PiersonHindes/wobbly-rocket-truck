--!strict
-- Settings that both the server and the client can read.
return {
	GameName = "My Roblox Game",
	StartingCoins = 0,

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

	-- What the server allows before it puts a bulldozer back.
	DriveCheck = {
		Interval = 0.2, -- seconds between checks
		SpeedLeeway = 1.3, -- 1.3 = up to 30% over top speed is fine
		LagSeconds = 1.5, -- travel that may arrive in one burst after lag
		MaxHeight = 25,
		MinHeight = -10,
		FlippedSeconds = 2,
	},
}
