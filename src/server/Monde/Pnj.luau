--!strict
-- Les personnages non joueurs : Marco le vendeur, les passants qui se promènent,
-- et les modèles des parents et du livreur (utilisés par les cinématiques du client).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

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

-- ---------------------------------------------------------------- collisions

-- Les PNJ ne se cognent ni entre eux ni contre le joueur (sinon ils s'envolent) :
-- ils marchent chacun dans leur couloir et s'arrêtent quand le joueur est devant eux.
local GROUPE_PNJ = "Pnj"
local GROUPE_JOUEUR = "Joueurs"
local groupesPrets = false
local function preparerGroupes()
	if groupesPrets then
		return
	end
	groupesPrets = true
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUPE_PNJ)
		PhysicsService:RegisterCollisionGroup(GROUPE_JOUEUR)
		PhysicsService:CollisionGroupSetCollidable(GROUPE_PNJ, GROUPE_PNJ, false)
		PhysicsService:CollisionGroupSetCollidable(GROUPE_PNJ, GROUPE_JOUEUR, false)
	end)
end

local function mettreDansGroupe(m: Instance, groupe: string)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = groupe
		end
	end
	m.DescendantAdded:Connect(function(p)
		if p:IsA("BasePart") then
			p.CollisionGroup = groupe
		end
	end)
end

local function suivreJoueurs()
	local function perso(c: Model)
		mettreDansGroupe(c, GROUPE_JOUEUR)
	end
	local function joueurArrive(j: Player)
		if j.Character then
			perso(j.Character)
		end
		j.CharacterAdded:Connect(perso)
	end
	Players.PlayerAdded:Connect(joueurArrive)
	for _, j in Players:GetPlayers() do
		joueurArrive(j)
	end
end

-- distance du joueur le plus proche à un segment [a, b] (à plat)
local function joueurSurLeChemin(a: Vector3, b: Vector3): boolean
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local p = r.Position * Vector3.new(1, 0, 1)
			local a0, b0 = a * Vector3.new(1, 0, 1), b * Vector3.new(1, 0, 1)
			local ab = b0 - a0
			local t = if ab.Magnitude > 0 then math.clamp((p - a0):Dot(ab) / ab:Dot(ab), 0, 1) else 0
			if (a0 + ab * t - p).Magnitude < 3.2 then
				return true
			end
		end
	end
	return false
end

-- ---------------------------------------------------------------- passants

local function animerMarche(h: Humanoid)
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
end

-- Un PNJ qui fait l'aller-retour entre deux points (en ligne droite, par petits bouts)
local function marcheur(parent: Instance, nom: string, look: Look, a: Vector3, b: Vector3, vitesse: number?): Model?
	local m = Pnj.Creer(nom, look)
	if not m then
		return nil
	end
	local depart = a:Lerp(b, math.random())
	m:PivotTo(CFrame.new(depart + V(0, 3, 0)))
	mettreDansGroupe(m, GROUPE_PNJ)
	m.Parent = parent
	local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local racine = m:FindFirstChild("HumanoidRootPart") :: BasePart
	h.WalkSpeed = vitesse or (6 + math.random() * 2)
	pcall(function()
		racine:SetNetworkOwner(nil)
	end)
	animerMarche(h)
	task.spawn(function()
		local cible = if math.random() < 0.5 then a else b
		while m.Parent do
			local ici = racine.Position * V(1, 0, 1) + V(0, a.Y, 0)
			local vers = cible - ici
			local reste = (vers * V(1, 0, 1)).Magnitude
			if reste < 1.5 then
				cible = if cible == a then b else a
				if math.random() < 0.5 then
					task.wait(1 + math.random() * 3)
				end
				continue
			end
			local pas = math.min(8, reste)
			local prochain = ici + (vers * V(1, 0, 1)).Unit * pas
			if joueurSurLeChemin(ici, prochain) then
				-- le joueur est devant : on s'arrête poliment
				h:MoveTo(racine.Position)
				task.wait(1)
				continue
			end
			h:MoveTo(V(prochain.X, a.Y, prochain.Z))
			h.MoveToFinished:Wait()
			if math.random() < 0.04 then
				task.wait(2 + math.random() * 3) -- s'arrête regarder une vitrine
			end
		end
	end)
	return m
end
Pnj.Marcheur = marcheur

function Pnj.Installer(parent: Instance)
	local dossier = Outils.Dossier("Personnages", parent)
	preparerGroupes()
	suivreJoueurs()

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
		-- les amis du quartier, pour la fête de la fin
		Ami1 = {
			Peau = RGB(200, 150, 110),
			Haut = RGB(240, 240, 240),
			Bas = RGB(40, 50, 80),
			Cheveux = RGB(30, 25, 20),
		},
		Ami2 = {
			Peau = RGB(250, 215, 190),
			Haut = RGB(150, 90, 200),
			Bas = RGB(50, 50, 60),
			Cheveux = RGB(230, 190, 90),
			CheveuxLongs = true,
		},
		Ami3 = {
			Peau = RGB(120, 80, 55),
			Haut = RGB(40, 170, 140),
			Bas = RGB(70, 60, 50),
			Casquette = RGB(225, 35, 60),
		},
		Ami4 = {
			Peau = RGB(235, 190, 150),
			Haut = RGB(255, 170, 60),
			Bas = RGB(30, 30, 35),
			Cheveux = RGB(90, 40, 30),
			CheveuxLongs = true,
			Lunettes = true,
		},
		Ami5 = { Peau = RGB(180, 125, 90), Haut = RGB(30, 30, 35), Bas = RGB(90, 90, 100), Cheveux = RGB(20, 20, 20) },
		Ami6 = {
			Peau = RGB(245, 205, 175),
			Haut = RGB(225, 35, 60),
			Bas = RGB(240, 240, 240),
			Cheveux = RGB(160, 100, 50),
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

	-- Les passants, chacun dans son couloir sur les trottoirs
	local T = Lieux.HauteurTrottoir
	local XT = 70
	local couloirs: { { Vector3 } } = {
		{ V(-56, T, -16.2), V(50, T, -16.2) },
		{ V(-56, T, -18.8), V(50, T, -18.8) },
		{ V(-34, T, 16.2), V(54, T, 16.2) },
		{ V(-34, T, 18.8), V(54, T, 18.8) },
		{ V(90, T, -17.5), V(250, T, -17.5) },
		{ V(-250, T, 17.5), V(-90, T, 17.5) },
		{ V(XT + 15.5, T, -30), V(XT + 15.5, T, -235) },
		{ V(XT - 15.5, T, -30), V(XT - 15.5, T, -235) },
		{ V(-XT - 15.5, T, -30), V(-XT - 15.5, T, -235) },
		{ V(-XT + 15.5, T, 30), V(-XT + 15.5, T, 150) },
		{ V(XT + 15.5, T, 30), V(XT + 15.5, T, 150) },
		{ V(-195, T, -128.5), V(-160, T, -128.5) },
		{ V(-128, T, -131.5), V(-92, T, -131.5) },
		{ V(-145.5, T, -195), V(-145.5, T, -146) },
		{ V(-142.5, T, -114), V(-142.5, T, -65) },
	}
	for i, c in couloirs do
		local look = LOOKS_PASSANTS[(i - 1) % #LOOKS_PASSANTS + 1]
		marcheur(dossier, "Passant", look, c[1], c[2])
	end

	-- La police municipale patrouille à pied
	local policier: Look = {
		Peau = RGB(200, 150, 115),
		Haut = RGB(30, 45, 90),
		Bas = RGB(25, 30, 50),
		Casquette = RGB(25, 35, 70),
		Badge = "POLICE",
	}
	marcheur(dossier, "Policier", policier, V(-56, T, -17.5), V(50, T, -17.5), 5)
	local policiere: Look = {
		Peau = RGB(120, 85, 60),
		Haut = RGB(30, 45, 90),
		Bas = RGB(25, 30, 50),
		Cheveux = RGB(20, 15, 10),
		CheveuxLongs = true,
		Casquette = RGB(25, 35, 70),
		Badge = "POLICE",
	}
	marcheur(dossier, "Policiere", policiere, V(XT + 17, T, -30), V(XT + 17, T, -240), 5)
end

-- ---------------------------------------------------------------- voisins

export type Voisin = {
	Id: string,
	Nom: string,
	Look: Look,
	Lieu: CFrame,
	Assis: boolean?,
	Taille: number?,
	Activite: string?, -- par défaut « voisin_<Id> »
	Etiquette: string?, -- texte au-dessus de la tête (par défaut le nom)
}

-- Un voisin immobile avec qui on peut parler (le serveur gère le dialogue et les quêtes)
function Pnj.Voisin(parent: Instance, v: Voisin): Model?
	local m = Pnj.Creer(v.Nom, v.Look)
	if not m then
		return nil
	end
	if v.Taille then
		m:ScaleTo(v.Taille)
	end
	mettreDansGroupe(m, GROUPE_PNJ)
	planter(m, v.Lieu, parent)
	local h = m:FindFirstChildOfClass("Humanoid")
	if v.Assis and h then
		Anims.Jouer(h, "sit", true)
	end
	local tete = m:FindFirstChild("Head") :: BasePart?
	if tete then
		Outils.Etiquette(tete, v.Etiquette or v.Nom, V(0, 2, 0), 40)
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Parler"
		pp.ObjectText = v.Nom
		pp.HoldDuration = 0
		pp.RequiresLineOfSight = false
		pp.MaxActivationDistance = 9
		pp:SetAttribute("Activite", v.Activite or ("voisin_" .. v.Id))
		pp.Parent = tete
		CollectionService:AddTag(pp, "Activite")
	end
	return m
end

function Pnj.LookAuHasard(): Look
	local base = LOOKS_PASSANTS[math.random(1, #LOOKS_PASSANTS)]
	local look = table.clone(base)
	-- un peu de variété dans les couleurs de vêtements
	look.Haut = Color3.fromHSV(math.random(), 0.45 + math.random() * 0.4, 0.5 + math.random() * 0.45)
	return look
end

-- Un figurant (fan, foule du meet-up…). Mobile : il peut marcher avec Humanoid:MoveTo.
function Pnj.Figurant(parent: Instance, nom: string, look: Look?, cf: CFrame, mobile: boolean): Model?
	local m = Pnj.Creer(nom, look or Pnj.LookAuHasard())
	if not m then
		return nil
	end
	preparerGroupes()
	mettreDansGroupe(m, GROUPE_PNJ)
	if mobile then
		m:PivotTo(cf)
		m.Parent = parent
		local h = m:FindFirstChildOfClass("Humanoid")
		local racine = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if racine then
			racine.Anchored = false
			pcall(function()
				racine:SetNetworkOwner(nil)
			end)
		end
		if h then
			h.WalkSpeed = 10
			animerMarche(h)
		end
	else
		planter(m, cf, parent)
	end
	return m
end

-- Joue une animation sur un voisin (salut, rire…)
function Pnj.Geste(m: Model?, animation: string)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if h then
		local piste = Anims.Jouer(h, animation, false)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
end

return Pnj
