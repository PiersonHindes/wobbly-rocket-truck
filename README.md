# Wobbly Rocket Truck

A co-op Roblox game for 1 to 8 players (working title). A truck carrying a fizzing homemade rocket can't stop. Everyone drives a bulldozer and smashes the buildings in its way. Press Shift (or the flame button) to boost. Never flatten a pink Puppy Hotel: that costs a heart. You start with a slow, weak bulldozer. Earn coins (even when you lose), buy upgrades, and get a little further each time. Reaching the finish is meant to be hard. You start in a garage lobby, where you pick Solo or Multiplayer. Maps are random, and the shop opens in the break between races.

Code lives in `src/` and Rojo syncs it into Roblox Studio.

| Folder | Where it goes | What it's for |
| --- | --- | --- |
| `src/server` | ServerScriptService | Rules, hits, breaks, coins, saving |
| `src/client` | StarterPlayerScripts | Driving, camera, screen, scenery, sound |
| `src/shared` | ReplicatedStorage | Maps, trucks, shop items and settings |

## Each time you work
1. Run `rojo serve` in this folder.
2. In Studio, open `wobbly-rocket-truck.rbxl`, then Plugins > Rojo > Connect.
3. Press Play. Code edits sync into Studio as you save, and show up the next time you press Play.

Edit scripts here, not in Studio: Rojo overwrites Studio's copy. The game builds its maps from code, so they don't need saving in Studio. Never build over `wobbly-rocket-truck.rbxl`.

## What's in the player's folder
| Folder in `src/client` | What it's for |
| --- | --- |
| `Screen` | Lobby, hearts, buttons, shop, the break and other things on screen |
| `World` | Road, scenery, building details, day and night, the lobby's garage |
| `Vehicles` | Driving, the camera, how the truck and bulldozers move and sound |
| `Effects` | Smashing, rubble, dust and sounds |

## Commands
- `rojo build -o build/check.rbxl`: check that the project builds
- `selene src`: check for mistakes
- `stylua src`: tidy formatting

## Where to change things
- Bulldozer speed, crushing power and boost at each level, and what upgrades cost: `src/shared/Upgrades.luau`
- Camera, smashing, coins earned, length of the break: `src/shared/Config.luau`
- The lobby: `src/client/Screen/LobbyScreen.luau` for the buttons and `src/client/World/Garage.luau` for the garage. Its music is `Lobby` in `Sounds.luau`.
- The break between races: `src/server/Breaks.luau` and `src/client/Screen/BreakScreen.luau`
- The Solo or Multiplayer choice: `src/server/Modes.luau`. In code and saves, Multiplayer is called `Together`; don't change that, or best distances are lost. Solo moves the player to a server of their own, which only works once the game is published. In Studio, the test server just switches.
- Sounds: the list at the top of `src/client/Effects/Sounds.luau`
- Colours and style of the screen: `src/client/Screen/Ui.luau`
- Day, sunset and night light: `src/client/World/Mood.luau`. How often each comes up is `pickTime` in `src/shared/MapBuilder.luau`

## How maps are made
Every round gets a new map. `src/shared/MapBuilder.luau` joins short road pieces from a theme into one long road, then puts buildings and Puppy Hotels on it at random. It keeps things fair: the road can't cross itself, the first buildings are easy, two hard ones never come in a row, and a Puppy Hotel only ever blocks half the road. The truck's route (`src/shared/TruckPath.luau`) is random too, but always takes the free half.

To make the whole game harder or easier, change `Pace` and `Gaps` under `Difficulty` in `Config.luau`.

More players get a harder map: closer and tougher buildings, pairs side by side, and a slightly faster truck. Tune that under `Difficulty` in `Config.luau`.

A map's id is its theme, a random number and the number of players, such as `BigCity#4821#3`. The same id always gives the same map, so the server only has to send that. Only the stretch near the players is built at any moment.

How tough a building is comes from its kind, so players can tell by looking: a barn is flimsy (1 hit per block), a motel is solid (2) and an apartment block is hard (3). Set it with `Strength` in `src/shared/BuildingKinds.luau`. A boosted hit counts as 3, except on a Puppy Hotel.

The server only makes plain building blocks. Each device adds windows, trim and signs (`src/client/World/BuildingView.luau`) one building at a time, which keeps phones and the network fast. When a building falls, `src/client/Effects/Demolition.luau` makes it burst into real pieces.

Hills, towers, mesas or mountains stand all round the map (`src/client/World/Backdrop.luau`), so nobody ever sees where it ends. Each theme picks one with `Backdrop`.

## Rain
About 1 race in 6 is rainy on Toy Town, Winding Hills and Big City (themes with `CanRain`). Bulldozers slide a little, and the truck swerves wider, runs on too far and slides back (`src/shared/TruckSlide.luau`). Tune it all under `Rain` in `src/shared/Config.luau`.

To make it rain every time while testing: in Studio, click Workspace in the Explorer, scroll down to Attributes in Properties, and tick `ForceRain` before you press Play. It does nothing in the published game.

## Add a map theme
1. Copy a file in `src/shared/Maps/`, such as `WindingHills.luau`, and change its `Id` and `Name`.
2. List some road `Pieces`. Each is a few stretches with a `Length` in studs, and `Turn` is how many degrees a stretch bends. The builder flips pieces left to right by itself.
3. Set the `Length` range (a one-minute race is about 3,200 studs times `Pace`), the `Kinds` of building (list one twice to see it more often, and include some with a `Strength` of 1), the `Gap` between them, and a `Backdrop`.
4. Add the file to the list in `src/shared/Maps/init.luau`.
5. Play it twice: doing nothing should lose, and good driving should win. If it is too hard, make `Gap` bigger, list fewer tough `Kinds`, raise `HeadStart` or lower `Pace`.

New building types go in `src/shared/BuildingKinds.luau`. New scenery goes in `src/client/World/Props.luau`.

## Add a truck
1. Copy an entry in `src/shared/Trucks.luau` and change its `Id`, `Name` and numbers.
2. Add a function with the same `Id` in `src/server/TruckModel.luau` that builds its look. The first part must be the base, and a part named `Fizz` gives off sparks.
3. Check that it can be beaten on every map. Toy Town is the hardest one for trucks that swerve widely.

## Add a shop item
1. Copy an entry in `src/shared/Items.luau`, and give it a new `Id` and a price.
2. Blades and toppers can also have a shape: add a function with the same `Id` in `src/shared/BulldozerLook.luau`.

Never change or reuse an `Id` once people have bought the item, because their save remembers it. Items must only change looks and sounds; anything that changes how the bulldozer drives is an upgrade.

## Saving
`src/server/Profiles.luau` saves coins, items, upgrades and your best distance. It only works once the game is published. Before that, or if a save can't be loaded, players get temporary coins and nothing is overwritten. To change what is saved, raise `VERSION` there and add a step to `migrations`.
