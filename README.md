# Roblox game

Code lives in `src/` and Rojo syncs it into Roblox Studio.

| Folder | Where it goes | What it's for |
| --- | --- | --- |
| `src/server` | ServerScriptService | Rules, scores, saving |
| `src/client` | StarterPlayerScripts | Input, camera, UI |
| `src/shared` | ReplicatedStorage | Settings and code both sides use |

## Each time you work
1. Run `rojo serve` in this folder.
2. In Studio, open `game.rbxl`, then Plugins > Rojo > Connect.
3. Press Play. Code edits sync into Studio as you save.

Edit scripts here, not in Studio: Rojo overwrites Studio's copy. Build the map in Studio and save it to `game.rbxl`. Never build over that file: it holds your map.

## Commands
- `rojo build -o build/check.rbxl`: check that the project builds
- `selene src`: check for mistakes
- `stylua src`: tidy formatting
