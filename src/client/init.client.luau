--!strict
-- Runs on each player's device: input, camera, UI and effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

print(`[Client] Welcome to {Config.GameName}, {Players.LocalPlayer.DisplayName}`)
