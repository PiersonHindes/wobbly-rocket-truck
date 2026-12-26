# Wobbly rocket truck

A co-op Roblox game for 1 to 8 players (working title). A truck carrying a fizzing homemade rocket can't stop. Everyone drives a bulldozer and smashes the buildings in its way. Win coins, spend them in the shop, vote for the next map, play again.

Code lives in `src/` and Rojo syncs it into Roblox Studio.

| Folder | Where it goes | What it's for |
| --- | --- | --- |
| `src/server` | ServerScriptService | Rules, hits, votes, coins, saving |
| `src/client` | StarterPlayerScripts | Driving, camera, screen, scenery, sound |
| `src/shared` | ReplicatedStorage | Maps, trucks, shop items and settings |

## Each time you work
1. Run `rojo serve` in this folder.
2. In Studio, open `game.rbxl`, then Plugins > Rojo > Connect.
3. Press Play. Code edits sync into Studio as you save, and show up the next time you press Play.

Edit scripts here, not in Studio: Rojo overwrites Studio's copy. The game builds its maps from code, so they don't need saving in Studio. Never build over `game.rbxl`.

## Commands
- `rojo build -o build/check.rbxl`: check that the project builds
- `selene src`: check for mistakes
- `stylua src`: tidy formatting

## Where to change things
- Speeds, camera, smashing, coins earned, vote time: `src/shared/Config.luau`
- Sounds: the list at the top of `src/client/Sounds.luau`
- Colours and style of the screen: `src/client/Ui.luau`

## Add a map
1. Copy a file in `src/shared/Maps/`, such as `WindingHills.luau`, and change its `Id` and `Name`.
2. Describe the road as `Pieces`. Each has a `Length` in studs, and `Turn` is how many degrees it bends right (use a minus number for left). Keep the first 100 studs straight for parking, and keep the road from coming back near itself.
3. List the `Buildings`. `At` is studs along the road and `Side` is studs right of the middle. Leave about 40 studs between them, and keep them off tight corners.
4. Set `FinishAt` about 25 studs before the road ends.
5. Add the file to the list in `src/shared/Maps/init.luau`.
6. Play it twice: doing nothing should lose, and good driving should win. If it is too hard, raise `HeadStart` or lower `Pace`.

New building types go in `src/server/BuildingKinds.luau`. New scenery goes in `src/client/Props.luau`.

## Add a truck
1. Copy an entry in `src/shared/Trucks.luau` and change its `Id`, `Name` and numbers.
2. Add a function with the same `Id` in `src/server/TruckModel.luau` that builds its look. The first part must be the base, and a part named `Fizz` gives off sparks.
3. Check that it can be beaten on every map. Toy Town is the hardest one for trucks that swerve widely.

## Add a shop item
1. Copy an entry in `src/shared/Items.luau`, and give it a new `Id` and a price.
2. Blades and toppers can also have a shape: add a function with the same `Id` in `src/shared/BulldozerLook.luau`.

Never change or reuse an `Id` once people have bought the item, because their save remembers it. Items must only change looks and sounds.

## Saving
`src/server/Profiles.luau` saves coins and items. It only works once the game is published. Before that, or if a save can't be loaded, players get temporary coins and nothing is overwritten. To change what is saved, raise `VERSION` there and add a step to `migrations`.
