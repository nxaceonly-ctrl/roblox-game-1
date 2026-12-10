--!strict
-- Point d'entrée côté serveur (ServerScriptService > Server).
-- Construit le QG et lance la boucle de jeu. Le détail est dans les modules à côté :
--   Partie    : QG -> casse -> résultats
--   Carte     : construction du QG et de la bijouterie
--   Alarme    : jauge Calme / Suspicion / Alerte
--   Gardes, Cameras, Vision : détection des joueurs
--   Butin     : vitrines, coffre, sacs, camion
--   Capacites : piratage du hacker, marquage du guetteur
--   Reseau    : état partagé et messages serveur <-> joueurs

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Partie = require(script.Partie)

Partie.demarrer()

print(`[Serveur] {Config.GameName} v{Config.Version} démarré`)
