--!strict
-- Point d'entrée côté client (StarterPlayerScripts > Client).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

print(`[Client] {Players.LocalPlayer.Name} a rejoint {Config.GameName}`)
