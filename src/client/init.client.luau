--!strict
-- Point d'entrée côté joueur : interface, intro, mini-jeu de tournage, sommeil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(script.Interface)
local Intro = require(script.Intro)
local Tournage = require(script.Tournage)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Etat = Remotes:WaitForChild("Etat") :: RemoteEvent
local Notif = Remotes:WaitForChild("Notif") :: RemoteEvent
local Rapport = Remotes:WaitForChild("Rapport") :: RemoteEvent
local Sommeil = Remotes:WaitForChild("Sommeil") :: RemoteEvent
local DebutTournage = Remotes:WaitForChild("DebutTournage") :: RemoteEvent
local FinTournage = Remotes:WaitForChild("FinTournage") :: RemoteEvent
local IntroFinie = Remotes:WaitForChild("IntroFinie") :: RemoteEvent

Interface.Creer()

local introLancee = false
Etat.OnClientEvent:Connect(function(etat: Interface.EtatClient)
	Interface.MettreAJour(etat)
	if not etat.IntroVue and not introLancee then
		introLancee = true
		task.spawn(function()
			Intro.Jouer()
			IntroFinie:FireServer()
		end)
	end
end)

Notif.OnClientEvent:Connect(function(message: string, genre: string)
	Interface.Notifier(message, genre)
end)

DebutTournage.OnClientEvent:Connect(function(formatId: string, facilite: number)
	local score = Tournage.Jouer(formatId, facilite)
	FinTournage:FireServer(score)
end)

Sommeil.OnClientEvent:Connect(function()
	Interface.Fondu(true, 1.2)
end)

Rapport.OnClientEvent:Connect(function(r)
	task.wait(0.4)
	Interface.Rapport(r)
	Interface.Fondu(false, 1.2)
end)

-- Relire la lettre des parents
task.spawn(function()
	local monde = workspace:WaitForChild("Monde")
	local lettre = monde:WaitForChild("Appart"):WaitForChild("LettreDesParents")
	local prompt = lettre:WaitForChild("PromptLettre") :: ProximityPrompt
	prompt.Triggered:Connect(function()
		Interface.Lettre()
	end)
end)

-- L'interface est prête : on demande l'état de la partie
Etat:FireServer()
