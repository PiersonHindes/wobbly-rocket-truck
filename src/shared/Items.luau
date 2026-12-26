--!strict
-- Everything in the shop. Items only change how things look and sound, never how they play.
-- To add one: copy an entry, give it a new Id, and never change an Id once players own it.
-- Prices are in coins, and coins only come from playing.

local rgb = Color3.fromRGB

export type Slot = "Paint" | "Blade" | "Topper" | "Horn" | "Trail" | "Smash"

export type Item = {
	Id: string,
	Name: string,
	Slot: Slot,
	Price: number, -- 0 = everyone has it from the start
	Icon: string, -- shown in the shop when there is no 3D preview
	Colors: { Color3 }?,
	Material: Enum.Material?,
	Sound: number?, -- horns: a sound id from Roblox's own library
	Pitch: number?,
	Texture: string?, -- trails and smash effects
}

local PUFF = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FLAME = "rbxasset://textures/particles/fire_main.dds"

local RAINBOW = {
	rgb(255, 90, 90),
	rgb(255, 170, 60),
	rgb(255, 230, 80),
	rgb(100, 215, 110),
	rgb(90, 160, 255),
	rgb(190, 110, 245),
}

local list: { Item } = {
	-- Paint: the first colour is the body, the second is the trim. The free one has no colours,
	-- so everyone keeps a different one.
	{ Id = "PlayerPaint", Name = "My Colour", Slot = "Paint", Price = 0, Icon = "🎨" },
	{
		Id = "BubblegumPaint",
		Name = "Bubblegum",
		Slot = "Paint",
		Price = 60,
		Icon = "🎨",
		Colors = { rgb(255, 140, 195), rgb(255, 235, 245) },
	},
	{
		Id = "LimePaint",
		Name = "Zesty Lime",
		Slot = "Paint",
		Price = 90,
		Icon = "🎨",
		Colors = { rgb(165, 230, 60), rgb(60, 110, 50) },
	},
	{
		Id = "BumblebeePaint",
		Name = "Bumblebee",
		Slot = "Paint",
		Price = 180,
		Icon = "🎨",
		Colors = { rgb(255, 205, 40), rgb(35, 35, 40) },
	},
	{
		Id = "MintChocPaint",
		Name = "Mint Choc",
		Slot = "Paint",
		Price = 280,
		Icon = "🎨",
		Colors = { rgb(150, 235, 200), rgb(95, 60, 45) },
	},
	{
		Id = "MidnightPaint",
		Name = "Midnight Neon",
		Slot = "Paint",
		Price = 700,
		Icon = "🎨",
		Colors = { rgb(40, 40, 80), rgb(80, 240, 230) },
	},
	{
		Id = "GoldPaint",
		Name = "Solid Gold",
		Slot = "Paint",
		Price = 2500,
		Icon = "🎨",
		Colors = { rgb(255, 200, 60), rgb(255, 240, 180) },
		Material = Enum.Material.Metal,
	},

	-- Blades: the first colour is the blade, the second is its pattern.
	{ Id = "SteelBlade", Name = "Plain Steel", Slot = "Blade", Price = 0, Icon = "🛠️" },
	{
		Id = "RedBlade",
		Name = "Fire Engine Red",
		Slot = "Blade",
		Price = 70,
		Icon = "🛠️",
		Colors = { rgb(230, 65, 55), rgb(255, 235, 225) },
	},
	{
		Id = "HazardBlade",
		Name = "Hazard Stripes",
		Slot = "Blade",
		Price = 220,
		Icon = "🛠️",
		Colors = { rgb(255, 210, 50), rgb(40, 40, 45) },
	},
	{
		Id = "SharkBlade",
		Name = "Shark Grin",
		Slot = "Blade",
		Price = 550,
		Icon = "🛠️",
		Colors = { rgb(95, 135, 165), rgb(255, 255, 255) },
	},
	{
		Id = "IceBlade",
		Name = "Frozen Blade",
		Slot = "Blade",
		Price = 1000,
		Icon = "🛠️",
		Colors = { rgb(165, 230, 255), rgb(235, 250, 255) },
		Material = Enum.Material.Ice,
	},

	-- Toppers: each has a small model in src/shared/BulldozerLook.luau.
	{ Id = "NoTopper", Name = "Nothing", Slot = "Topper", Price = 0, Icon = "🚜" },
	{ Id = "ConeTopper", Name = "Traffic Cone", Slot = "Topper", Price = 75, Icon = "🚜" },
	{ Id = "PartyTopper", Name = "Party Hat", Slot = "Topper", Price = 160, Icon = "🚜" },
	{ Id = "DuckTopper", Name = "Rubber Duck", Slot = "Topper", Price = 350, Icon = "🚜" },
	{ Id = "CactusTopper", Name = "Pet Cactus", Slot = "Topper", Price = 500, Icon = "🚜" },
	{ Id = "CrownTopper", Name = "Royal Crown", Slot = "Topper", Price = 1200, Icon = "🚜" },
	{ Id = "RocketTopper", Name = "Mini Rocket", Slot = "Topper", Price = 3000, Icon = "🚜" },

	{
		Id = "BeepHorn",
		Name = "Beep Beep",
		Slot = "Horn",
		Price = 0,
		Icon = "🚗",
		Sound = 9114402335,
	},
	{
		Id = "BellHorn",
		Name = "Bicycle Bell",
		Slot = "Horn",
		Price = 50,
		Icon = "🔔",
		Sound = 9125390528,
	},
	{
		Id = "PartyHorn",
		Name = "Party Blower",
		Slot = "Horn",
		Price = 150,
		Icon = "🎉",
		Sound = 9117240797,
	},
	{
		Id = "BullHorn",
		Name = "Grumpy Bull",
		Slot = "Horn",
		Price = 400,
		Icon = "🐮",
		Sound = 9113626093,
	},
	{
		Id = "KlaxonHorn",
		Name = "Submarine",
		Slot = "Horn",
		Price = 650,
		Icon = "🚨",
		Sound = 9119663098,
	},
	{
		Id = "TrainHorn",
		Name = "Steam Train",
		Slot = "Horn",
		Price = 1100,
		Icon = "🚂",
		Sound = 9119627875,
	},

	{
		Id = "DustTrail",
		Name = "Plain Dust",
		Slot = "Trail",
		Price = 0,
		Icon = "💨",
		Colors = { rgb(205, 190, 165) },
		Texture = PUFF,
	},
	{
		Id = "PinkTrail",
		Name = "Candyfloss",
		Slot = "Trail",
		Price = 100,
		Icon = "🌸",
		Colors = { rgb(255, 150, 205) },
		Texture = PUFF,
	},
	{
		Id = "SlimeTrail",
		Name = "Swamp Gas",
		Slot = "Trail",
		Price = 240,
		Icon = "🐸",
		Colors = { rgb(140, 225, 80) },
		Texture = PUFF,
	},
	{
		Id = "SparkTrail",
		Name = "Stardust",
		Slot = "Trail",
		Price = 600,
		Icon = "✨",
		Colors = { rgb(255, 230, 120) },
		Texture = SPARKLE,
	},
	{
		Id = "RainbowTrail",
		Name = "Rainbow",
		Slot = "Trail",
		Price = 1800,
		Icon = "🌈",
		Colors = RAINBOW,
		Texture = PUFF,
	},

	{
		Id = "DustSmash",
		Name = "Plain Dust",
		Slot = "Smash",
		Price = 0,
		Icon = "🧱",
		Colors = { rgb(225, 215, 200) },
		Texture = PUFF,
	},
	{
		Id = "PaintSmash",
		Name = "Paint Splat",
		Slot = "Smash",
		Price = 130,
		Icon = "🟣",
		Colors = { rgb(170, 90, 240), rgb(80, 200, 240) },
		Texture = PUFF,
	},
	{
		Id = "FlameSmash",
		Name = "Fireball",
		Slot = "Smash",
		Price = 450,
		Icon = "🔥",
		Colors = { rgb(255, 170, 60) },
		Texture = FLAME,
	},
	{
		Id = "StarSmash",
		Name = "Star Shower",
		Slot = "Smash",
		Price = 850,
		Icon = "🌟",
		Colors = { rgb(255, 235, 130) },
		Texture = SPARKLE,
	},
	{
		Id = "RainbowSmash",
		Name = "Confetti Cannon",
		Slot = "Smash",
		Price = 1600,
		Icon = "🎊",
		Colors = RAINBOW,
		Texture = SPARKLE,
	},
}

local Items = {}

Items.List = list
Items.Slots = { "Paint", "Blade", "Topper", "Horn", "Trail", "Smash" } :: { Slot }

local byId: { [string]: Item } = {}
local defaults: { [string]: Item } = {}
for _, item in list do
	byId[item.Id] = item
	if item.Price == 0 then
		defaults[item.Slot] = item
	end
end

function Items.find(id: unknown): Item?
	return if type(id) == "string" then byId[id] else nil
end

-- What this player has equipped. The server writes it on the player, where everyone can see it.
function Items.getEquipped(player: Player, slot: Slot): Item
	local item = Items.find(player:GetAttribute(`Equipped{slot}`))
	return if item and item.Slot == slot then item else defaults[slot]
end

return Items
