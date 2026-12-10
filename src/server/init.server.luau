--!strict
-- Point d'entrée côté serveur (ServerScriptService > Server).
-- Le gameplay n'est pas encore écrit : ce script vérifie juste que la synchro Rojo marche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

print(`[Serveur] {Config.GameName} v{Config.Version} démarré`)
