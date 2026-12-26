--!strict
-- Runs on each player's device: input, camera, UI and effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Driving = require(script:WaitForChild("Driving"))
local FollowCamera = require(script:WaitForChild("FollowCamera"))
local Hud = require(script:WaitForChild("Hud"))
local Smashing = require(script:WaitForChild("Smashing"))
local TruckView = require(script:WaitForChild("TruckView"))

Smashing.start()
Driving.start()
TruckView.start()
FollowCamera.start(Driving.getChassis)
Hud.start()

print(`[Client] Welcome to {Config.GameName}, {Players.LocalPlayer.DisplayName}`)
