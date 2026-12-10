--!strict
-- Les personnages non joueurs : Marco le vendeur, les passants qui se promènent,
-- et les modèles des parents et du livreur (utilisés par les cinématiques du client).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Anims = require(ReplicatedStorage.Shared.Anims)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

local Pnj = {}

export type Look = {
	Peau: Color3,
	Haut: Color3,
	Bas: Color3,
	Cheveux: Color3?,
	CheveuxLongs: boolean?,
	Casquette: Color3?,
	Lunettes: boolean?,
	Badge: string?,
}

local marco: Model? = nil

local function souder(partie: BasePart, a: BasePart)
	partie.Anchored = false
	partie.CanCollide = false
	partie.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = partie
	w.Parent = partie
	partie.Parent = a.Parent
end

function Pnj.Creer(nom: string, look: Look): Model?
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = look.Peau
	desc.LeftArmColor = look.Peau
	desc.RightArmColor = look.Peau
	desc.TorsoColor = look.Haut
	desc.LeftLegColor = look.Bas
	desc.RightLegColor = look.Bas
	local ok, modele = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not modele then
		warn("[PNJ] Impossible de créer", nom, modele)
		return nil
	end
	local m = modele :: Model
	m.Name = nom
	local tete = m:FindFirstChild("Head") :: BasePart?
	local torse = m:FindFirstChild("UpperTorso") :: BasePart?
	-- haut des bras de la couleur du haut (manches)
	for _, n in { "LeftUpperArm", "RightUpperArm" } do
		local bras = m:FindFirstChild(n)
		if bras and bras:IsA("BasePart") then
			bras.Color = look.Haut
		end
	end
	if tete then
		if look.Cheveux then
			local cheveux = Outils.P({
				Nom = "Cheveux",
				Taille = V(1.25, 0.45, 1.25),
				CF = tete.CFrame * CFrame.new(0, 0.5, 0.05),
				Couleur = look.Cheveux,
				Mat = M.Fabric,
			})
			souder(cheveux, tete)
			if look.CheveuxLongs then
				local arriere = Outils.P({
					Nom = "CheveuxLongs",
					Taille = V(1.2, 1.4, 0.35),
					CF = tete.CFrame * CFrame.new(0, -0.1, 0.55),
					Couleur = look.Cheveux,
					Mat = M.Fabric,
				})
				souder(arriere, tete)
			end
		end
		if look.Casquette then
			local calotte = Outils.P({
				Nom = "Casquette",
				Taille = V(1.3, 0.5, 1.3),
				CF = tete.CFrame * CFrame.new(0, 0.55, 0),
				Couleur = look.Casquette,
				Mat = M.Fabric,
			})
			souder(calotte, tete)
			local visiere = Outils.P({
				Nom = "Visiere",
				Taille = V(1.1, 0.1, 0.7),
				CF = tete.CFrame * CFrame.new(0, 0.4, -0.85),
				Couleur = look.Casquette,
				Mat = M.Fabric,
			})
			souder(visiere, tete)
		end
		if look.Lunettes then
			local lunettes = Outils.P({
				Nom = "Lunettes",
				Taille = V(1.05, 0.22, 0.06),
				CF = tete.CFrame * CFrame.new(0, 0.15, -0.62),
				Couleur = RGB(20, 20, 20),
				Mat = M.Glass,
			})
			souder(lunettes, tete)
		end
	end
	if torse and look.Badge then
		local badge = Outils.P({
			Nom = "Badge",
			Taille = V(0.5, 0.3, 0.05),
			CF = torse.CFrame * CFrame.new(0.4, 0.3, -0.52),
			Couleur = RGB(255, 255, 255),
		})
		Outils.Texte(badge, Enum.NormalId.Front, look.Badge, RGB(30, 60, 120), Enum.Font.GothamBold)
		souder(badge, torse)
	end
	local humanoide = m:FindFirstChildOfClass("Humanoid")
	if humanoide then
		humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		if not humanoide:FindFirstChildOfClass("Animator") then
			Instance.new("Animator").Parent = humanoide
		end
	end
	return m
end

-- Place un PNJ immobile (racine ancrée) et lui fait jouer son animation de repos
local function planter(m: Model, cf: CFrame, parent: Instance)
	local racine = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if racine then
		racine.Anchored = true
	end
	m:PivotTo(cf)
	m.Parent = parent
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		Anims.Jouer(h, "idle", true)
	end
end

function Pnj.Vendeur(animation: string)
	local m = marco
	if not m then
		return
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		local piste = Anims.Jouer(h, animation, false)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
end

local LOOKS_PASSANTS: { Look } = {
	{ Peau = RGB(234, 192, 160), Haut = RGB(180, 50, 60), Bas = RGB(40, 50, 80), Cheveux = RGB(60, 40, 25) },
	{
		Peau = RGB(140, 95, 65),
		Haut = RGB(240, 240, 235),
		Bas = RGB(60, 60, 65),
		Cheveux = RGB(20, 15, 10),
		CheveuxLongs = true,
	},
	{
		Peau = RGB(250, 215, 185),
		Haut = RGB(60, 130, 90),
		Bas = RGB(150, 130, 100),
		Cheveux = RGB(200, 160, 80),
		CheveuxLongs = true,
	},
	{ Peau = RGB(95, 65, 45), Haut = RGB(40, 40, 45), Bas = RGB(70, 90, 140), Casquette = RGB(200, 60, 40) },
	{
		Peau = RGB(220, 175, 140),
		Haut = RGB(250, 190, 60),
		Bas = RGB(45, 45, 50),
		Cheveux = RGB(120, 120, 120),
		Lunettes = true,
	},
	{ Peau = RGB(180, 130, 95), Haut = RGB(90, 70, 140), Bas = RGB(30, 30, 35), Cheveux = RGB(30, 20, 15) },
}

local function promeneur(parent: Instance, look: Look, z: number, depart: number)
	local m = Pnj.Creer("Passant", look)
	if not m then
		return
	end
	m:PivotTo(CFrame.new(depart, Lieux.HauteurTrottoir + 3, z))
	m.Parent = parent
	local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local racine = m:FindFirstChild("HumanoidRootPart") :: BasePart
	h.WalkSpeed = 6 + math.random() * 2
	pcall(function()
		racine:SetNetworkOwner(nil)
	end)

	local marche: AnimationTrack? = nil
	Anims.Jouer(h, "idle", true)
	h.Running:Connect(function(vitesse)
		if vitesse > 0.5 then
			if not marche then
				marche = Anims.Jouer(h, "walk", true, h.WalkSpeed / 14)
			end
		elseif marche then
			marche:Stop(0.2)
			marche = nil
		end
	end)

	task.spawn(function()
		local sens = if math.random() < 0.5 then 1 else -1
		while m.Parent do
			local x = racine.Position.X
			local cible = x + sens * (14 + math.random() * 8)
			if math.abs(cible) > 150 then
				sens = -sens
				cible = x + sens * 16
			end
			h:MoveTo(V(cible, Lieux.HauteurTrottoir, z + (math.random() - 0.5) * 1.2))
			h.MoveToFinished:Wait()
			if math.random() < 0.15 then
				task.wait(2 + math.random() * 4) -- s'arrête regarder une vitrine
			end
		end
	end)
end

function Pnj.Installer(parent: Instance)
	local dossier = Outils.Dossier("Personnages", parent)

	-- Marco, le vendeur, derrière la caisse
	local m = Pnj.Creer("Marco", {
		Peau = RGB(225, 180, 145),
		Haut = RGB(40, 120, 200),
		Bas = RGB(40, 40, 50),
		Cheveux = RGB(35, 25, 20),
		Badge = "MARCO",
	})
	if m then
		planter(m, CFrame.new(Lieux.Vendeur + V(0, 3, 0)) * CFrame.Angles(0, 0, 0), dossier)
		local tete = m:FindFirstChild("Head") :: BasePart?
		if tete then
			Outils.Etiquette(tete, "Marco, le vendeur", V(0, 2, 0), 30)
		end
		marco = m
	end

	-- Modèles pour les cinématiques (le client les copie)
	local modeles = Outils.Dossier("Modeles", ReplicatedStorage)
	local modelesPnj: { [string]: Look } = {
		Mere = {
			Peau = RGB(240, 200, 170),
			Haut = RGB(200, 90, 110),
			Bas = RGB(60, 70, 110),
			Cheveux = RGB(120, 70, 40),
			CheveuxLongs = true,
		},
		Pere = {
			Peau = RGB(230, 190, 160),
			Haut = RGB(70, 110, 150),
			Bas = RGB(150, 140, 120),
			Cheveux = RGB(140, 140, 140),
			Lunettes = true,
		},
		Livreur = {
			Peau = RGB(160, 115, 85),
			Haut = RGB(250, 190, 40),
			Bas = RGB(40, 40, 45),
			Casquette = RGB(250, 190, 40),
			Badge = "EXPRESS",
		},
	}
	for nom, look in modelesPnj do
		local modele = Pnj.Creer(nom, look)
		if modele then
			local racine = modele:FindFirstChild("HumanoidRootPart") :: BasePart?
			if racine then
				racine.Anchored = true
			end
			modele.Parent = modeles
		end
	end

	-- Les passants
	for i, look in LOOKS_PASSANTS do
		local z = if i % 2 == 0 then 16.8 else -16.6
		promeneur(dossier, look, z, -100 + i * 32)
	end
end

return Pnj
