--!strict
-- Point d'entrée du serveur : construit la ville et lance la partie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Partie = require(script.Partie)

Partie.Demarrer()

print(`[Serveur] {Config.NomDuJeu} v{Config.Version} démarré`)
