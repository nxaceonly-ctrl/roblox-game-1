--!strict
-- Point d'entrée côté client (StarterPlayerScripts > Client).
--   Interface   : jauge d'alarme, rôle, objectifs, notifications, résultats
--   VisionRoles : ce que chaque rôle voit à travers les murs
--   Commandes   : touches F / G / 1-4 et clavier du coffre
--   Cinematique : arrivée du van au début du casse
--   Ambiance    : pluie, musique dynamique, alarme et sirène
--   Boutique    : masques, équipement et améliorations du van (au QG)
--   Minimap     : carte en bas à gauche pendant le casse et la fuite

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ambiance = require(script.Ambiance)
local Boutique = require(script.Boutique)
local Cinematique = require(script.Cinematique)
local Commandes = require(script.Commandes)
local Interface = require(script.Interface)
local Minimap = require(script.Minimap)
local VisionRoles = require(script.VisionRoles)

Interface.demarrer()
VisionRoles.demarrer()
Commandes.demarrer()
Cinematique.demarrer()
Ambiance.demarrer()
Boutique.demarrer()
Minimap.demarrer()

print(`[Client] {Players.LocalPlayer.Name} a rejoint {Config.GameName}`)
