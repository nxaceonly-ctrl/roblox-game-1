--!strict
-- Tenues de casse : pendant une mission, chaque joueur enfile une combinaison sombre,
-- un masque et un accessoire propres à son rôle. L'infiltré, lui, porte l'uniforme vert
-- des agents d'entretien et pas de masque. Tout est rendu à la fin du casse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Roles = require(ReplicatedStorage.Shared.Roles)

local Tenues = {}

type Sauvegarde = { Vetements: { Instance }, Couleurs: { [string]: Color3 } }

local sauvegardes: { [Player]: Sauvegarde } = {}

local COMBINAISON = Color3.fromRGB(28, 28, 34)
local UNIFORME_INFILTRE = Color3.fromRGB(60, 140, 90)
local NOM_DOSSIER = "TenueDeCasse"

local function souder(parent: Instance, partie: BasePart, ancre: BasePart, decalage: CFrame): BasePart
	partie.Anchored = false
	partie.CanCollide = false
	partie.CanQuery = false
	partie.CanTouch = false
	partie.Massless = true
	partie.TopSurface = Enum.SurfaceType.Smooth
	partie.BottomSurface = Enum.SurfaceType.Smooth
	partie.CFrame = ancre.CFrame * decalage
	local w = Instance.new("WeldConstraint")
	w.Part0 = ancre
	w.Part1 = partie
	w.Parent = partie
	partie.Parent = parent
	return partie
end

local function bloc(taille: Vector3, couleur: Color3, materiau: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Size = taille
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	return p
end

local function partie(perso: Model, nom: string): BasePart?
	local p = perso:FindFirstChild(nom)
	return if p and p:IsA("BasePart") then p else nil
end

-- Masque : plaque devant le visage, deux trous pour les yeux, couleur du rôle.
local function masque(dossier: Instance, tete: BasePart, couleur: Color3, style: string)
	local materiau = if style == "Or"
		then Enum.Material.Foil
		elseif style == "NeonTotal" or style == "Fantome" then Enum.Material.Neon
		else Enum.Material.SmoothPlastic
	local plaque = bloc(Vector3.new(1.15, 1.05, 0.15), couleur, materiau)
	if style == "Fantome" then
		plaque.Transparency = 0.35
	end
	plaque.Name = "Masque"
	souder(dossier, plaque, tete, CFrame.new(0, 0.05, -0.62))
	for _, x in { -0.25, 0.25 } do
		local oeil = bloc(Vector3.new(0.28, 0.16, 0.05), Color3.new(0, 0, 0))
		oeil.Name = "TrouOeil"
		souder(dossier, oeil, plaque, CFrame.new(x, 0.15, -0.08))
	end
	if style == "Bandeau" then
		-- Bandeau de couleur en travers du masque
		local bande = bloc(Vector3.new(1.2, 0.18, 0.05), Color3.fromRGB(20, 20, 20))
		souder(dossier, bande, plaque, CFrame.new(0, 0.15, -0.06))
	elseif style == "Croix" then
		local v = bloc(Vector3.new(0.12, 0.4, 0.05), Color3.fromRGB(220, 30, 30))
		souder(dossier, v, plaque, CFrame.new(0, -0.25, -0.08))
		local h = bloc(Vector3.new(0.4, 0.12, 0.05), Color3.fromRGB(220, 30, 30))
		souder(dossier, h, plaque, CFrame.new(0, -0.25, -0.08))
	elseif style == "Neon" then
		local ligne = bloc(Vector3.new(0.9, 0.06, 0.05), couleur, Enum.Material.Neon)
		souder(dossier, ligne, plaque, CFrame.new(0, -0.2, -0.08))
	elseif style == "Oreilles" then
		-- Masque de renard : deux oreilles pointues et un museau sombre
		for _, x in { -0.4, 0.4 } do
			local oreille = Instance.new("WedgePart")
			oreille.Size = Vector3.new(0.15, 0.55, 0.35)
			oreille.Color = couleur
			souder(dossier, oreille, plaque, CFrame.new(x, 0.75, 0.1) * CFrame.Angles(0, math.rad(90), 0))
		end
		local museau = bloc(Vector3.new(0.35, 0.25, 0.2), Color3.fromRGB(30, 20, 15))
		souder(dossier, museau, plaque, CFrame.new(0, -0.2, -0.15))
	elseif style == "Crane" then
		local nez = bloc(Vector3.new(0.15, 0.2, 0.05), Color3.new(0, 0, 0))
		souder(dossier, nez, plaque, CFrame.new(0, -0.05, -0.08))
		for i = -2, 2 do
			local dent = bloc(Vector3.new(0.05, 0.22, 0.05), Color3.new(0, 0, 0))
			souder(dossier, dent, plaque, CFrame.new(i * 0.12, -0.35, -0.08))
		end
	elseif style == "Clown" then
		local nez = bloc(Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(220, 30, 30))
		nez.Shape = Enum.PartType.Ball
		souder(dossier, nez, plaque, CFrame.new(0, -0.05, -0.18))
		local larme = bloc(Vector3.new(0.08, 0.25, 0.05), Color3.fromRGB(40, 90, 220))
		souder(dossier, larme, plaque, CFrame.new(0.25, -0.12, -0.08))
		local bouche = bloc(Vector3.new(0.5, 0.08, 0.05), Color3.fromRGB(220, 30, 30))
		souder(dossier, bouche, plaque, CFrame.new(0, -0.35, -0.08))
	end
end

-- Accessoire de rôle (un objet qui se voit de loin)
local function accessoire(dossier: Instance, perso: Model, role: string, couleur: Color3)
	local tete = partie(perso, "Head")
	local torse = partie(perso, "UpperTorso") or partie(perso, "Torso")
	if not tete or not torse then
		return
	end

	if role == "Hacker" then
		-- Casque audio et ordinateur portable dans le dos
		local arceau = bloc(Vector3.new(1.4, 0.15, 0.25), Color3.fromRGB(30, 30, 30))
		souder(dossier, arceau, tete, CFrame.new(0, 0.62, 0))
		for _, x in { -0.68, 0.68 } do
			local ecouteur = bloc(Vector3.new(0.2, 0.5, 0.5), couleur, Enum.Material.Neon)
			souder(dossier, ecouteur, tete, CFrame.new(x, 0.1, 0))
		end
		local pc = bloc(Vector3.new(1.6, 1.1, 0.15), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
		souder(dossier, pc, torse, CFrame.new(0, 0.1, 0.62))
	elseif role == "Voleur" then
		-- Bonnet et gants
		local bonnet = bloc(Vector3.new(1.25, 0.45, 1.25), Color3.fromRGB(20, 20, 20), Enum.Material.Fabric)
		souder(dossier, bonnet, tete, CFrame.new(0, 0.55, 0))
		for _, nom in { "LeftHand", "RightHand" } do
			local main = partie(perso, nom)
			if main then
				local gant = bloc(main.Size + Vector3.new(0.08, 0.08, 0.08), couleur, Enum.Material.Fabric)
				souder(dossier, gant, main, CFrame.new())
			end
		end
	elseif role == "Guetteur" or role == "TireurElite" then
		-- Jumelles autour du cou / béret
		local jumelles = bloc(Vector3.new(0.7, 0.35, 0.35), Color3.fromRGB(40, 40, 40), Enum.Material.Metal)
		souder(dossier, jumelles, torse, CFrame.new(0, 0.55, -0.62))
		local beret = bloc(
			Vector3.new(1.3, 0.3, 1.3),
			if role == "TireurElite" then Color3.fromRGB(70, 20, 40) else couleur,
			Enum.Material.Fabric
		)
		souder(dossier, beret, tete, CFrame.new(0.1, 0.6, 0) * CFrame.Angles(0, 0, math.rad(-10)))
	elseif role == "Chauffeur" then
		-- Casquette et lunettes
		local casquette = bloc(Vector3.new(1.25, 0.35, 1.25), couleur, Enum.Material.Fabric)
		souder(dossier, casquette, tete, CFrame.new(0, 0.6, 0))
		local visiere = bloc(Vector3.new(1.1, 0.1, 0.6), couleur, Enum.Material.Fabric)
		souder(dossier, visiere, tete, CFrame.new(0, 0.45, -0.8))
	elseif role == "Artificier" then
		-- Casque et gilet orange fluo
		local casque = bloc(Vector3.new(1.35, 0.55, 1.35), Color3.fromRGB(255, 140, 30))
		souder(dossier, casque, tete, CFrame.new(0, 0.55, 0))
		local gilet =
			bloc(torse.Size + Vector3.new(0.12, -0.3, 0.12), Color3.fromRGB(255, 120, 20), Enum.Material.Fabric)
		souder(dossier, gilet, torse, CFrame.new(0, 0.1, 0))
	elseif role == "Infiltre" then
		-- Badge d'employé
		local badge = bloc(Vector3.new(0.4, 0.5, 0.05), Color3.new(1, 1, 1))
		souder(dossier, badge, torse, CFrame.new(0.45, 0.3, -0.55))
	elseif role == "Medecin" then
		-- Brassard blanc à croix rouge et sacoche
		local bras = partie(perso, "LeftUpperArm") or partie(perso, "Left Arm")
		if bras then
			local brassard = bloc(bras.Size * Vector3.new(1.1, 0.35, 1.1), Color3.new(1, 1, 1), Enum.Material.Fabric)
			souder(dossier, brassard, bras, CFrame.new(0, 0.1, 0))
			local croix = bloc(Vector3.new(0.12, 0.3, 0.05), Color3.fromRGB(220, 30, 30))
			souder(dossier, croix, brassard, CFrame.new(-bras.Size.X * 0.56, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
		end
		local sacoche = bloc(Vector3.new(0.9, 0.7, 0.5), Color3.new(1, 1, 1), Enum.Material.Fabric)
		souder(dossier, sacoche, torse, CFrame.new(0.9, -0.6, 0))
	end
end

local function couleursCorps(perso: Model): BodyColors?
	return perso:FindFirstChildOfClass("BodyColors")
end

-- Enfile la tenue du rôle (appelé au départ du casse et à chaque réapparition pendant le casse).
function Tenues.habiller(joueur: Player)
	local perso = joueur.Character
	local tete = perso and partie(perso, "Head")
	if not perso or not tete then
		return
	end
	Tenues.retirerAccessoires(joueur)

	local roles = Roles.duJoueur(joueur)
	local role = roles[1]
	if not role then
		return
	end
	local info = Roles.Infos[role]
	local couleur = if info then info.Couleur else Color3.new(1, 1, 1)
	local infiltre = role == "Infiltre"

	-- Vêtements : on les met de côté pour les rendre à la fin
	local sauvegarde: Sauvegarde = sauvegardes[joueur] or { Vetements = {}, Couleurs = {} }
	local vetements: { Instance } = sauvegarde.Vetements
	for _, v: Instance in perso:GetChildren() do
		local classe = v.ClassName
		if classe == "Shirt" or classe == "Pants" or classe == "ShirtGraphic" then
			table.insert(vetements, v)
			v.Parent = nil
		end
	end
	local bc = couleursCorps(perso)
	if bc then
		if next(sauvegarde.Couleurs) == nil then
			sauvegarde.Couleurs = {
				TorsoColor3 = bc.TorsoColor3,
				LeftArmColor3 = bc.LeftArmColor3,
				RightArmColor3 = bc.RightArmColor3,
				LeftLegColor3 = bc.LeftLegColor3,
				RightLegColor3 = bc.RightLegColor3,
			}
		end
		local tenue = if infiltre then UNIFORME_INFILTRE else COMBINAISON
		bc.TorsoColor3 = tenue
		bc.LeftArmColor3 = tenue
		bc.RightArmColor3 = tenue
		bc.LeftLegColor3 = if infiltre then Color3.fromRGB(40, 90, 60) else COMBINAISON
		bc.RightLegColor3 = if infiltre then Color3.fromRGB(40, 90, 60) else COMBINAISON
	end
	sauvegardes[joueur] = sauvegarde

	local dossier = Instance.new("Folder")
	dossier.Name = NOM_DOSSIER
	dossier.Parent = perso

	-- Bande de couleur du rôle en travers du torse : on reconnaît ses coéquipiers de loin
	local torse = partie(perso, "UpperTorso") or partie(perso, "Torso")
	if torse and not infiltre then
		local bande = bloc(Vector3.new(torse.Size.X + 0.1, 0.25, torse.Size.Z + 0.1), couleur, Enum.Material.Neon)
		bande.Name = "BandeRole"
		souder(dossier, bande, torse, CFrame.new(0, -0.1, 0))
	end

	if not infiltre then
		-- Masque acheté à la boutique, sinon celui du rôle
		local choisi = joueur:GetAttribute("MasqueChoisi")
		local m = if typeof(choisi) == "string" and choisi ~= "Role" then Catalogue.masque(choisi) else nil
		if m then
			masque(dossier, tete, m.Couleur, m.Style)
		else
			local style = ({
				Hacker = "Neon",
				Voleur = "Bandeau",
				Medecin = "Croix",
				TireurElite = "Bandeau",
			})[role] or "Simple"
			masque(dossier, tete, couleur:Lerp(Color3.new(1, 1, 1), 0.15), style)
		end
	end
	for _, r in roles do
		local i = Roles.Infos[r]
		accessoire(dossier, perso, r, if i then i.Couleur else couleur)
	end
end

function Tenues.retirerAccessoires(joueur: Player)
	local perso = joueur.Character
	local dossier = perso and perso:FindFirstChild(NOM_DOSSIER)
	if dossier then
		dossier:Destroy()
	end
end

-- Rend les vêtements d'origine.
function Tenues.deshabiller(joueur: Player)
	Tenues.retirerAccessoires(joueur)
	local sauvegarde = sauvegardes[joueur]
	sauvegardes[joueur] = nil
	local perso = joueur.Character
	if not sauvegarde or not perso then
		return
	end
	for _, v in sauvegarde.Vetements do
		v.Parent = perso
	end
	local bc = couleursCorps(perso)
	if bc and next(sauvegarde.Couleurs) ~= nil then
		bc.TorsoColor3 = sauvegarde.Couleurs.TorsoColor3
		bc.LeftArmColor3 = sauvegarde.Couleurs.LeftArmColor3
		bc.RightArmColor3 = sauvegarde.Couleurs.RightArmColor3
		bc.LeftLegColor3 = sauvegarde.Couleurs.LeftLegColor3
		bc.RightLegColor3 = sauvegarde.Couleurs.RightLegColor3
	end
end

-- Nouveau personnage : l'ancienne sauvegarde ne vaut plus (vêtements déjà neufs).
function Tenues.oublier(joueur: Player)
	sauvegardes[joueur] = nil
end

Players.PlayerRemoving:Connect(function(joueur)
	sauvegardes[joueur] = nil
end)

return Tenues
