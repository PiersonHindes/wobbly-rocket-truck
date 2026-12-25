# Roblox game
Rojo project in Luau. See README.md for layout and workflow.
- After code changes run: `stylua src && selene src && rojo build -o build/check.rbxl`
- Never build over `game.rbxl`: the map the user makes in Studio lives there.
- Server decides everything that matters. Validate every RemoteEvent argument from clients.
