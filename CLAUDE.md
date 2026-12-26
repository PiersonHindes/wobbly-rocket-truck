# Wobbly Rocket Truck (Roblox game, working title)
Rojo project in Luau. See README.md for layout and workflow.
- After code changes run: `stylua src && selene src && rojo build -o build/check.rbxl`
- Never build over `wobbly-rocket-truck.rbxl`: the map the user makes in Studio lives there.
- Server decides everything that matters. Validate every RemoteEvent argument from clients.

## Two Roblox games on this Mac: keep them apart
- **This game:** folder `~/code/roblox-game`, Studio file `wobbly-rocket-truck.rbxl` (test copies in `build/`), Rojo ports 34872 and 34873 (test project). The Studio file was called `game.rbxl` until 2026-12-26, so a window opened before then still shows that name.
- **Not this one:** Kingsbrook, in `~/code/kingsbrook-roblox`, Studio file `kingsbrook.rbxl`, Rojo port 34880. Never change, move or delete anything there or in the vault's Kingsbrook notes and files. Never use port 34880.
- Before any Studio action, list the open Studio windows, confirm which one is this game, and pass its `studio_id` every time. If unsure, stop and ask.
- Never stop a playtest, close a Studio window or end a Rojo process you didn't start. Check its folder and port first. No `killall` or `pkill`.
- When asking the user to connect Rojo, give the window name and the port.
- Before a speed test or a test with several pretend players, check whether Kingsbrook is open or playing. If it is, ask first.
- When helping to publish, remind the user to check they are publishing to this game, not over Kingsbrook.
- If code from one game turns up in the other, stop, don't save, and tell the user.
