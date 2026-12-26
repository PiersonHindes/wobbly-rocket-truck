--!strict
-- Runs on each player's device: input, camera, UI and effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local BoostButton = require(script:WaitForChild("BoostButton"))
local BuildingView = require(script:WaitForChild("BuildingView"))
local BulldozerView = require(script:WaitForChild("BulldozerView"))
local Combo = require(script:WaitForChild("Combo"))
local Driving = require(script:WaitForChild("Driving"))
local Effects = require(script:WaitForChild("Effects"))
local FollowCamera = require(script:WaitForChild("FollowCamera"))
local Hud = require(script:WaitForChild("Hud"))
local MapView = require(script:WaitForChild("MapView"))
local ShopScreen = require(script:WaitForChild("ShopScreen"))
local Smashing = require(script:WaitForChild("Smashing"))
local Sounds = require(script:WaitForChild("Sounds"))
local StrengthLabels = require(script:WaitForChild("StrengthLabels"))
local TruckView = require(script:WaitForChild("TruckView"))
local VoteScreen = require(script:WaitForChild("VoteScreen"))

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
-- Use the very top of the screen, but stay clear of a phone's notch.
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

Sounds.start()
Effects.start()
MapView.start()
Smashing.start()
BuildingView.start()
Driving.start()
TruckView.start()
FollowCamera.start(Driving.getChassis, Driving.isBoosting)
Hud.start(gui, Driving.getChassis)
Combo.start(gui)
VoteScreen.start(gui)
ShopScreen.start(gui)
BoostButton.start(gui)
StrengthLabels.start()
BulldozerView.start()

print(`[Client] Welcome to {Config.GameName}, {Players.LocalPlayer.DisplayName}`)
