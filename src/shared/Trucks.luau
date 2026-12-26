--!strict
-- Every truck that can turn up. One is picked at random each round.
-- To add one: copy an entry here, then give it a look in src/server/TruckModel.luau.

export type Truck = {
	Id: string,
	Name: string,
	Tagline: string,
	Speed: number, -- studs per second
	Hearts: number, -- it loses one for each building it hits
	ExtraWait: number, -- added to the map's head start
	HitSize: Vector3, -- a touch narrower than it looks, so near misses count as misses
	Wobble: number, -- how far it leans from side to side, in degrees
	-- How it swerves
	WeaveWidth: number, -- the furthest it goes to each side
	SwerveMin: number, -- each swerve takes a random distance between these two
	SwerveMax: number,
	SwerveChange: number, -- and always moves at least this far sideways
}

local list: { Truck } = {
	{
		Id = "RocketTruck",
		Name = "Rocket Truck",
		Tagline = "Homemade. Mostly glue.",
		Speed = 53,
		Hearts = 3,
		ExtraWait = 0,
		HitSize = Vector3.new(6.4, 7, 21),
		Wobble = 2.5,
		WeaveWidth = 14,
		SwerveMin = 56,
		SwerveMax = 106,
		SwerveChange = 10,
	},
	{
		Id = "Tanker",
		Name = "Fizz Tanker",
		Tagline = "Big, slow and very shaken up.",
		Speed = 46,
		Hearts = 5,
		ExtraWait = 0,
		HitSize = Vector3.new(8.4, 7, 25),
		Wobble = 1.5,
		WeaveWidth = 12,
		SwerveMin = 94,
		SwerveMax = 150,
		SwerveChange = 8,
	},
	{
		Id = "IceCreamVan",
		Name = "Ice Cream Van",
		Tagline = "Tiny, fast and melting.",
		Speed = 57,
		Hearts = 2,
		ExtraWait = 1.5,
		HitSize = Vector3.new(5.4, 7, 14),
		Wobble = 4.5,
		WeaveWidth = 13,
		SwerveMin = 48,
		SwerveMax = 78,
		SwerveChange = 9,
	},
	{
		Id = "DoubleRocket",
		Name = "Double Rocket",
		Tagline = "Two rockets. Twice the bad idea.",
		Speed = 50,
		Hearts = 4,
		ExtraWait = 1.5,
		HitSize = Vector3.new(6.4, 7, 31),
		Wobble = 2,
		WeaveWidth = 17,
		SwerveMin = 94,
		SwerveMax = 144,
		SwerveChange = 14,
	},
}

local Trucks = {}

Trucks.List = list

local byId: { [string]: Truck } = {}
for _, truck in list do
	byId[truck.Id] = truck
end

-- Unknown names give the first truck, so nothing breaks halfway through an update.
function Trucks.get(id: unknown): Truck
	return if type(id) == "string" and byId[id] then byId[id] else list[1]
end

return Trucks
