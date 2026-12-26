--!strict
-- Runs on each player's device: input, camera, UI and effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local BoostButton = require(script:WaitForChild("Screen"):WaitForChild("BoostButton"))
local BuildingView = require(script:WaitForChild("World"):WaitForChild("BuildingView"))
local BulldozerView = require(script:WaitForChild("Vehicles"):WaitForChild("BulldozerView"))
local Combo = require(script:WaitForChild("Screen"):WaitForChild("Combo"))
local Driving = require(script:WaitForChild("Vehicles"):WaitForChild("Driving"))
local Particles = require(script:WaitForChild("Effects"):WaitForChild("Particles"))
local FollowCamera = require(script:WaitForChild("Vehicles"):WaitForChild("FollowCamera"))
local Hud = require(script:WaitForChild("Screen"):WaitForChild("Hud"))
local MapView = require(script:WaitForChild("World"):WaitForChild("MapView"))
local ShopScreen = require(script:WaitForChild("Screen"):WaitForChild("ShopScreen"))
local Smashing = require(script:WaitForChild("Effects"):WaitForChild("Smashing"))
local Sounds = require(script:WaitForChild("Effects"):WaitForChild("Sounds"))
local StrengthLabels = require(script:WaitForChild("Screen"):WaitForChild("StrengthLabels"))
local TruckView = require(script:WaitForChild("Vehicles"):WaitForChild("TruckView"))
local VoteScreen = require(script:WaitForChild("Screen"):WaitForChild("VoteScreen"))

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
-- Use the very top of the screen, but stay clear of a phone's notch.
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

Sounds.start()
Particles.start()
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
