--!strict
-- Point d'entrée côté joueur : interface, vie de la ville, cinématiques, mini-jeu de tournage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(script.Interface)
local Scenes = require(script.Scenes)
local Vie = require(script.Vie)
local Tournage = require(script.Tournage)
local Cinematique = require(script.Cinematique)
local Publication = require(script.Publication)
local Telephone = require(script.Telephone)
local Direct = require(script.Direct)
local Ui = require(script.Ui)
local Quartier = require(script.Quartier)
require(script.AppsVille)
local MaisonClient = require(script.MaisonClient)
require(script.AppsMaison)
local CarriereClient = require(script.CarriereClient)
require(script.AppsCarriere)
require(script.AppsJeu)
require(script.AppsSocial)
local ClassementClient = require(script.ClassementClient)
local AdminClient = require(script.AdminClient)
local Performance = require(script.Performance)
local Raccourcis = require(script.Raccourcis)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Etat = Remotes:WaitForChild("Etat") :: RemoteEvent
local Notif = Remotes:WaitForChild("Notif") :: RemoteEvent
local Sommeil = Remotes:WaitForChild("Sommeil") :: RemoteEvent
local Reveil = Remotes:WaitForChild("Reveil") :: RemoteEvent
local Scene = Remotes:WaitForChild("Scene") :: RemoteEvent
local DebutTournage = Remotes:WaitForChild("DebutTournage") :: RemoteEvent
local MenuTournage = Remotes:WaitForChild("MenuTournage") :: RemoteEvent
local LiveRemote = Remotes:WaitForChild("Live") :: RemoteEvent
local ChoixRemote = Remotes:WaitForChild("Choix") :: RemoteEvent
local FinTournage = Remotes:WaitForChild("FinTournage") :: RemoteEvent
local IntroFinie = Remotes:WaitForChild("IntroFinie") :: RemoteEvent
local MiniJeu = Remotes:WaitForChild("MiniJeu") :: RemoteEvent
local Dialogue = Remotes:WaitForChild("Dialogue") :: RemoteEvent

Interface.Creer()
Vie.Demarrer()
Telephone.Demarrer()
Quartier.Demarrer()
MaisonClient.Demarrer()
CarriereClient.Demarrer()
ClassementClient.Demarrer()
AdminClient.Demarrer()
Performance.Demarrer()
Raccourcis.Demarrer()

local introLancee = false
Etat.OnClientEvent:Connect(function(etat: Interface.EtatClient)
	game:GetService("Players").LocalPlayer:SetAttribute("PretClient", true)
	Interface.MettreAJour(etat)
	Telephone.MettreAJour(etat)
	Quartier.MettreAJour(etat)
	CarriereClient.MettreAJour(etat)
	ClassementClient.MettreAJour(etat)
	if not etat.IntroVue and not introLancee then
		introLancee = true
		task.spawn(function()
			-- on attend la fin de l'intro ELYX Studio
			local joueur = game:GetService("Players").LocalPlayer
			local t0 = os.clock()
			while not joueur:GetAttribute("IntroElyxFinie") and os.clock() - t0 < 30 do
				task.wait(0.1)
			end
			Scenes.Intro()
			IntroFinie:FireServer()
		end)
	end
end)

Notif.OnClientEvent:Connect(function(message: string, genre: string)
	Interface.Notifier(message, genre)
end)

-- menu de tournage : on choisit le format, la série, le sujet du jour, la collab, le drone
local menuOuvert = false
MenuTournage.OnClientEvent:Connect(function(donnees)
	if menuOuvert then
		return
	end
	menuOuvert = true
	Telephone.Ouvrir(false)
	local choix = Publication.Menu(donnees)
	menuOuvert = false
	if choix then
		MenuTournage:FireServer(choix)
	end
end)

-- tournage, montage, miniature et titre, puis on envoie tout au serveur
DebutTournage.OnClientEvent:Connect(function(donnees)
	local resultat = Scenes.Tournage(donnees)
	FinTournage:FireServer(resultat)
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

-- le live en direct
LiveRemote.OnClientEvent:Connect(function(donnees)
	Telephone.Ouvrir(false)
	local reponse = Direct.Jouer(donnees)
	LiveRemote:FireServer(donnees.Jeton, reponse)
end)

-- une décision à prendre (drama, meet-up…)
ChoixRemote.OnClientEvent:Connect(
	function(jeton: number, titre: string, texte: string, options: { string }, bloques: { boolean })
		local fin, attendre = Ui.Attendre()
		local fenetre, contenu = Ui.Fenetre(titre, 640, 200 + #options * 62, 70)
		Ui.Texte(contenu, texte, UDim2.new(1, 0, 0, 80), UDim2.new(), 17, Ui.C.Doux).TextYAlignment =
			Enum.TextYAlignment.Top
		for i, o in options do
			local b =
				Ui.Bouton(contenu, o, UDim2.new(1, 0, 0, 52), UDim2.fromOffset(0, 90 + (i - 1) * 62), Ui.C.Carte, 16)
			if bloques[i] then
				b.BackgroundTransparency = 0.6
				b.Text = "🔒 " .. o
			else
				b.Activated:Connect(function()
					fin(i)
				end)
			end
		end
		local index: number = attendre()
		fenetre:Destroy()
		ChoixRemote:FireServer(jeton, index)
	end
)

Dialogue.OnClientEvent:Connect(function(nom: string, texte: string)
	Interface.Dialogue(nom, texte)
end)

Sommeil.OnClientEvent:Connect(function(avecLivraison: boolean, rapport)
	Scenes.Nuit(avecLivraison, rapport, function()
		Reveil:FireServer()
	end)
end)

Scene.OnClientEvent:Connect(function(nom: string, donnees)
	if Quartier.Scene(nom, donnees) or MaisonClient.Scene(nom, donnees) or CarriereClient.Scene(nom, donnees) then
		return
	elseif nom == "Achat" then
		Scenes.Achat(donnees)
	elseif nom == "Travail" then
		Scenes.Travail(donnees)
	elseif nom == "Deballage" then
		Scenes.Deballage(donnees)
	elseif nom == "Publication" then
		Publication.Fiche(donnees)
	elseif nom == "Selfie" then
		Scenes.Selfie(donnees)
	elseif nom == "PhotoGroupe" then
		Scenes.PhotoGroupe(donnees)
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
