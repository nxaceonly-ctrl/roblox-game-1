--!strict
-- Crée l'état partagé et les « remotes » (messages serveur <-> joueurs) dans ReplicatedStorage.
-- L'état de la partie est stocké en attributs sur ReplicatedStorage.EtatPartie :
-- les clients n'ont qu'à les lire pour mettre l'interface à jour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reseau = {}

local etat = Instance.new("Configuration")
etat.Name = "EtatPartie"
etat:SetAttribute("Phase", "Lobby") -- Lobby, Decompte, Casse, Resultats
etat:SetAttribute("Decompte", 0)
etat:SetAttribute("SurZone", 0)
etat:SetAttribute("Requis", 3)
etat:SetAttribute("Alarme", 0)
etat:SetAttribute("NiveauAlarme", "Calme") -- Calme, Suspicion, Alerte
etat:SetAttribute("TempsPolice", -1)
etat:SetAttribute("Butin", 0)
etat:SetAttribute("Bilan", "")
etat:SetAttribute("Lieu", "Bijouterie") -- casse choisi au QG
etat:SetAttribute("NomLieu", "Bijouterie Éclat")
etat:SetAttribute("LasersCoupes", -1)
etat:SetAttribute("TempsTrain", -1) -- JSON du bilan de fin (notes)
etat:SetAttribute("Objectif", "")
etat:SetAttribute("CamerasCoupees", false)
etat:SetAttribute("NbJoueursCasse", 0)
etat:SetAttribute("Resultat", "")
etat:SetAttribute("Reussi", false)
etat.Parent = ReplicatedStorage

local dossier = Instance.new("Folder")
dossier.Name = "Remotes"
dossier.Parent = ReplicatedStorage

local function evenement(nom: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = nom
	r.Parent = dossier
	return r
end

Reseau.Etat = etat
Reseau.Notification = evenement("Notification") -- serveur -> joueur : (texte, couleur?)
Reseau.CodeCoffre = evenement("CodeCoffre") -- serveur -> hacker : (code)
Reseau.OuvrirClavier = evenement("OuvrirClavier") -- serveur -> voleur
Reseau.EntrerCode = evenement("EntrerCode") -- voleur -> serveur : (code)
Reseau.MarquerGarde = evenement("MarquerGarde") -- guetteur -> serveur : (modèle du garde)
Reseau.LacherSac = evenement("LacherSac") -- joueur -> serveur
Reseau.OuvrirBoutique = evenement("OuvrirBoutique") -- serveur -> joueur
local boutique = Instance.new("RemoteFunction")
boutique.Name = "Boutique" -- joueur -> serveur : (catégorie, id) -> (ok, message)
boutique.Parent = dossier
Reseau.Boutique = boutique
Reseau.Emote = evenement("Emote") -- joueur -> serveur : (nom de l'emote)

function Reseau.definir(nom: string, valeur: any)
	etat:SetAttribute(nom, valeur)
end

function Reseau.lire(nom: string): any
	return etat:GetAttribute(nom)
end

function Reseau.notifier(joueur: Player, texte: string, couleur: Color3?)
	Reseau.Notification:FireClient(joueur, texte, couleur)
end

function Reseau.notifierTous(texte: string, couleur: Color3?)
	Reseau.Notification:FireAllClients(texte, couleur)
end

return Reseau
