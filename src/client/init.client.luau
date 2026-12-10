--!strict
-- Point d'entrée côté client (StarterPlayerScripts > Client).
--   Interface   : jauge d'alarme, rôle, objectifs, notifications, résultats
--   VisionRoles : ce que chaque rôle voit à travers les murs
--   Commandes   : touches F / G / 1-4 et clavier du coffre
--   Cinematique : arrivée du van au début du casse
--   Ambiance    : pluie, musique dynamique, alarme et sirène

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ambiance = require(script.Ambiance)
local Cinematique = require(script.Cinematique)
local Commandes = require(script.Commandes)
local Interface = require(script.Interface)
local VisionRoles = require(script.VisionRoles)

Interface.demarrer()
VisionRoles.demarrer()
Commandes.demarrer()
Cinematique.demarrer()
Ambiance.demarrer()

print(`[Client] {Players.LocalPlayer.Name} a rejoint {Config.GameName}`)
