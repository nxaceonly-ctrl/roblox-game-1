--!strict
-- Point d'entrée côté joueur : interface, vie de la ville, cinématiques, mini-jeu de tournage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(script.Interface)
local Scenes = require(script.Scenes)
local Vie = require(script.Vie)
local Tournage = require(script.Tournage)
local Cinematique = require(script.Cinematique)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Etat = Remotes:WaitForChild("Etat") :: RemoteEvent
local Notif = Remotes:WaitForChild("Notif") :: RemoteEvent
local Sommeil = Remotes:WaitForChild("Sommeil") :: RemoteEvent
local Reveil = Remotes:WaitForChild("Reveil") :: RemoteEvent
local Scene = Remotes:WaitForChild("Scene") :: RemoteEvent
local DebutTournage = Remotes:WaitForChild("DebutTournage") :: RemoteEvent
local FinTournage = Remotes:WaitForChild("FinTournage") :: RemoteEvent
local IntroFinie = Remotes:WaitForChild("IntroFinie") :: RemoteEvent
local MiniJeu = Remotes:WaitForChild("MiniJeu") :: RemoteEvent
local Dialogue = Remotes:WaitForChild("Dialogue") :: RemoteEvent

Interface.Creer()
Vie.Demarrer()

local introLancee = false
Etat.OnClientEvent:Connect(function(etat: Interface.EtatClient)
	Interface.MettreAJour(etat)
	if not etat.IntroVue and not introLancee then
		introLancee = true
		task.spawn(function()
			Scenes.Intro()
			IntroFinie:FireServer()
		end)
	end
end)

Notif.OnClientEvent:Connect(function(message: string, genre: string)
	Interface.Notifier(message, genre)
end)

DebutTournage.OnClientEvent:Connect(function(formatId: string, facilite: number, jeu: string)
	local score = Scenes.Tournage(formatId, facilite, jeu or "bulles")
	FinTournage:FireServer(score)
end)

-- mini-jeu d'une activité (basket, borne d'arcade)
MiniJeu.OnClientEvent:Connect(function(jeton: number, titre: string, jeu: string, facilite: number)
	Cinematique.Debut(false)
	local camera = workspace.CurrentCamera
	local perso = game:GetService("Players").LocalPlayer.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if racine then
		local cf = racine.CFrame
		camera.CFrame = CFrame.lookAt((cf * CFrame.new(4, 4, 8)).Position, cf.Position + Vector3.new(0, 2, 0))
	end
	local score = Tournage.Jouer(titre, jeu, facilite, false)
	Cinematique.Fin()
	MiniJeu:FireServer(jeton, score)
end)

Dialogue.OnClientEvent:Connect(function(nom: string, texte: string)
	Interface.Dialogue(nom, texte)
end)

Sommeil.OnClientEvent:Connect(function(avecLivraison: boolean, rapport)
	Scenes.Nuit(avecLivraison, rapport, function()
		Reveil:FireServer()
	end)
end)

Scene.OnClientEvent:Connect(function(nom: string, donnees)
	if nom == "Achat" then
		Scenes.Achat(donnees)
	elseif nom == "Travail" then
		Scenes.Travail(donnees)
	elseif nom == "Deballage" then
		Scenes.Deballage(donnees)
	end
end)

-- Relire la lettre des parents
task.spawn(function()
	local monde = workspace:WaitForChild("Monde")
	local appart = monde:WaitForChild("Appart")
	local lettre = appart:WaitForChild("Cuisine"):WaitForChild("LettreDesParents")
	local prompt = lettre:WaitForChild("PromptLettre") :: ProximityPrompt
	prompt.Triggered:Connect(function()
		Interface.Lettre()
	end)
end)

-- L'interface est prête : on demande l'état de la partie
Etat:FireServer()
