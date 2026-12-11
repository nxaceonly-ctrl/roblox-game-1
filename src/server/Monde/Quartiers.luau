--!strict
-- Le reste de la ville, autour de la rue principale :
--  · deux rues transversales (Avenue du Parc à l'ouest, Rue des Lilas à l'est) ;
--  · le parc (fontaine, terrain de basket, barres de sport, aire de jeux, glacier) ;
--  · le mur de graffitis et la Résidence des Glycines (les appartements voisins) ;
--  · les maisons des voisins, rue des Lilas ;
--  · le Café des Créateurs (avec son intérieur) et le commissariat ;
--  · les points d'activité (ProximityPrompt avec l'attribut « Activite »), les idées à ramasser,
--    le chat perdu et le vélo volé des quêtes des voisins.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Voiture = require(ReplicatedStorage.Shared.Voiture)
local Ville = require(script.Parent.Ville)

local P = Outils.P
local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

local Quartiers = {}

local T = Lieux.HauteurTrottoir
local XT = Ville.XTransversale -- 70
local NORD_FIN = -250
local SUD_FIN = 160

local hasard = Random.new(77)
local racine: Folder

export type Points = {
	Idees: { BasePart },
	Chat: Model,
	Velo: Model,
	CachettesChat: { CFrame },
	CachettesVelo: { CFrame },
}

-- ---------------------------------------------------------------- outils

local function ry(d: number): CFrame
	return CFrame.Angles(0, math.rad(d), 0)
end

-- Point d'activité : une pièce invisible avec une action. L'attribut « Activite » dit au serveur quoi faire.
local function point(
	parent: Instance,
	pos: Vector3,
	activite: string,
	action: string,
	objet: string,
	maintien: number?,
	distance: number?
): ProximityPrompt
	local p = P({
		Nom = "Point_" .. activite,
		Taille = V(2, 2, 2),
		Pos = pos,
		Parent = parent,
		Collision = false,
		Transparence = 1,
	})
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = objet
	pp.HoldDuration = maintien or 0.3
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = distance or 8
	pp:SetAttribute("Activite", activite)
	pp.Parent = p
	CollectionService:AddTag(pp, "Activite")
	return pp
end
Quartiers.Point = point

local function arbre(parent: Instance, pos: Vector3, taille: number)
	local m = Outils.Modele("Arbre", parent)
	local base = CFrame.new(pos)
	Outils.Cylindre(base, m, "Tronc", 7 * taille, 0.9 * taille, V(0, 3.5 * taille, 0), RGB(95, 72, 52), M.Wood)
	local verts = { RGB(70, 120, 55), RGB(85, 135, 60), RGB(60, 110, 50), RGB(110, 140, 60) }
	local boules =
		{ V(0, 9.5, 0), V(2, 8.5, 1), V(-1.8, 8.8, -0.8), V(0.6, 11, -1.2), V(-0.8, 10.5, 1.6), V(1.5, 10.2, -1.6) }
	local teinte = hasard:NextInteger(1, #verts)
	for i, p in boules do
		Outils.Boule(
			base,
			m,
			"Feuillage",
			(4.2 + (i % 3)) * taille,
			p * taille,
			verts[(i + teinte) % #verts + 1],
			M.LeafyGrass
		)
	end
end

local function haie(parent: Instance, a: Vector3, b: Vector3)
	local milieu = (a + b) / 2
	local l = (b - a).Magnitude
	P({
		Nom = "Haie",
		Taille = V(1.6, 3, l),
		CF = CFrame.lookAt(milieu + V(0, 1.5, 0), b + V(0, 1.5, 0)),
		Couleur = RGB(62, 104, 52),
		Mat = M.LeafyGrass,
		Parent = parent,
	})
end
Quartiers.Arbre = arbre
Quartiers.Haie = haie

local function lampadaire(parent: Instance, base: CFrame)
	local m = Outils.Modele("Lampadaire", parent)
	local noir = RGB(40, 42, 46)
	Outils.Cylindre(base, m, "Mat", 11, 0.4, V(0, 5.5, 0), noir, M.Metal)
	Outils.Cylindre(base, m, "Pied", 1, 0.8, V(0, 0.5, 0), noir, M.Metal)
	local lanterne = Outils.L(base, m, "Lanterne", V(1.4, 1.8, 1.4), V(0, 11.6, 0), RGB(255, 230, 180), M.Glass)
	lanterne.Transparency = 0.2
	Outils.L(base, m, "Chapeau", V(1.9, 0.4, 1.9), V(0, 12.7, 0), noir, M.Metal)
	CollectionService:AddTag(lanterne, "NeonNocturne")
	Outils.Nocturne(Outils.Lumiere(lanterne, "Point", RGB(255, 210, 150), 26, 1.4, nil, nil, false))
end

local function banc(parent: Instance, base: CFrame)
	local m = Outils.Modele("Banc", parent)
	local bois = RGB(150, 105, 65)
	for i = 0, 2 do
		Outils.L(base, m, "Latte", V(5, 0.15, 0.45), V(0, 1.6, -0.5 + i * 0.5), bois, M.Wood)
	end
	Outils.L(base, m, "Dossier", V(5, 0.9, 0.15), V(0, 2.5, 0.85), bois, M.Wood, CFrame.Angles(math.rad(10), 0, 0))
	for _, x in { -2.1, 2.1 } do
		Outils.L(base, m, "PiedBanc", V(0.2, 1.6, 1.6), V(x, 0.8, 0.2), RGB(40, 40, 44), M.Metal)
	end
end

-- ---------------------------------------------------------------- rues transversales

local function rueTransversale(parent: Instance, xc: number, z0: number, z1: number, nom: string)
	local d = Outils.Dossier(nom, parent)
	local l = math.abs(z1 - z0)
	local zc = (z0 + z1) / 2
	P({
		Nom = "Chaussee",
		Taille = V(20, 1, l),
		Pos = V(xc, -0.5, zc),
		Couleur = RGB(52, 52, 56),
		Mat = M.Asphalt,
		Parent = d,
	})
	for _, cote in { -1, 1 } do
		P({
			Nom = "Trottoir",
			Taille = V(8, T, l),
			Pos = V(xc + cote * 14, T / 2, zc),
			Couleur = RGB(178, 176, 170),
			Mat = M.Pavement,
			Parent = d,
		})
		P({
			Nom = "Bordure",
			Taille = V(0.6, T + 0.05, l),
			Pos = V(xc + cote * 10.3, T / 2 + 0.02, zc),
			Couleur = RGB(150, 150, 148),
			Mat = M.Concrete,
			Parent = d,
		})
	end
	local sens = if z1 > z0 then 1 else -1
	local z = z0 + sens * 6
	local i = 0
	while (z1 - z) * sens > 4 do
		P({
			Nom = "Ligne",
			Taille = V(0.35, 0.04, 5),
			Pos = V(xc, 0.02, z),
			Couleur = RGB(235, 235, 228),
			Parent = d,
			Collision = false,
		})
		if i % 3 == 0 then
			local cote = if (i // 3) % 2 == 0 then -1 else 1
			lampadaire(d, CFrame.new(xc + cote * 11.2, T, z))
			arbre(d, V(xc - cote * 11.6, T, z + sens * 7), 0.75)
		end
		z += sens * 10
		i += 1
	end
	-- plaque de rue
	local plaque = P({
		Nom = "PlaqueRue",
		Taille = V(0.2, 1.2, 4.4),
		Pos = V(xc + 10.8, T + 7.5, z0 + sens * 2),
		Couleur = RGB(30, 60, 130),
		Mat = M.Metal,
		Parent = d,
	})
	Outils.Texte(plaque, Enum.NormalId.Left, nom, RGB(255, 255, 255), Enum.Font.GothamBold)
	Outils.Texte(plaque, Enum.NormalId.Right, nom, RGB(255, 255, 255), Enum.Font.GothamBold)
	Outils.Cylindre(
		CFrame.new(xc + 10.8, T, z0 + sens * 2),
		d,
		"PoteauPlaque",
		7,
		0.25,
		V(0, 3.5, 0),
		RGB(50, 50, 55),
		M.Metal
	)
	-- voitures garées le long du trottoir
	local zz = z0 + sens * 30
	while (z1 - zz) * sens > 20 do
		if hasard:NextNumber() < 0.5 then
			local cote = if hasard:NextNumber() < 0.5 then -1 else 1
			local v = Voiture.Construire(
				if hasard:NextNumber() < 0.5 then "Citadine" else "Berline",
				Voiture.Couleurs[hasard:NextInteger(1, #Voiture.Couleurs)]
			)
			v.Name = "VoitureGaree"
			v:PivotTo(CFrame.new(xc + cote * 7.8, 0, zz) * ry(if cote > 0 then 180 else 0))
			v.Parent = d
		end
		zz += sens * 17
	end
end

-- ---------------------------------------------------------------- maisons des voisins

local COULEURS_MAISONS = {
	{ RGB(236, 226, 204), RGB(150, 70, 55) },
	{ RGB(190, 214, 224), RGB(70, 72, 80) },
	{ RGB(200, 214, 186), RGB(120, 60, 50) },
	{ RGB(224, 170, 140), RGB(70, 72, 80) },
	{ RGB(244, 240, 232), RGB(60, 90, 110) },
	{ RGB(232, 206, 150), RGB(140, 60, 45) },
}

-- Maison avec jardin. repere : milieu du bord du terrain côté trottoir, +Z vers la rue.
local function maison(parent: Instance, repere: CFrame, numero: number, style: number): CFrame
	local m = Outils.Modele("Maison" .. numero, parent)
	local mur, toit = COULEURS_MAISONS[style][1], COULEURS_MAISONS[style][2]
	local L = function(
		nom: string,
		taille: Vector3,
		pos: Vector3,
		couleur: Color3,
		mat: Enum.Material?,
		rot: CFrame?
	): Part
		return Outils.L(repere, m, nom, taille, pos, couleur, mat, rot)
	end
	-- terrain : pelouse un peu surélevée, allée en dalles
	L("Pelouse", V(30, T, 46), V(0, T / 2, -23), RGB(96, 140, 72), M.Grass)
	for i = 0, 6 do
		L("Dalle", V(3, 0.1, 1.6), V(0, T + 0.05, -1.5 - i * 2.1), RGB(190, 185, 175), M.Slate)
	end
	-- clôture basse en bois avec portillon ouvert
	for _, x in { -9.5, 9.5 } do
		L("Cloture", V(11, 2.4, 0.3), V(x, T + 1.2, -0.3), RGB(240, 238, 230), M.WoodPlanks)
	end
	L("Pilier", V(0.8, 3, 0.8), V(-3.6, T + 1.5, -0.3), RGB(220, 216, 206), M.Brick)
	L("Pilier", V(0.8, 3, 0.8), V(3.6, T + 1.5, -0.3), RGB(220, 216, 206), M.Brick)
	-- boîte aux lettres avec numéro
	local boite = L("BoiteLettres", V(1.2, 1, 0.8), V(5.2, T + 3.0, -0.3), RGB(40, 60, 50), M.Metal)
	Outils.Texte(boite, Enum.NormalId.Front, tostring(numero), RGB(255, 255, 255), Enum.Font.GothamBlack)
	-- corps de la maison
	local h = 10
	L("Corps", V(20, h, 16), V(0, T + h / 2, -24), mur, M.Plaster)
	L("Soubassement", V(20.4, 1, 16.4), V(0, T + 0.5, -24), RGB(150, 145, 138), M.Concrete)
	-- toit à deux pans (deux biseaux)
	for _, cote in { -1, 1 } do
		local pan = Outils.Coin({
			Nom = "Toit",
			Taille = V(21.6, 6, 9.2),
			CF = repere * CFrame.new(0, T + h + 3, -24 + cote * 4.4) * ry(if cote > 0 then 0 else 180),
			Couleur = toit,
			Mat = M.Slate,
			Parent = m,
		})
		pan.Name = "Toit"
	end
	L("Cheminee", V(1.6, 5, 1.6), V(6, T + h + 4, -27), RGB(150, 80, 60), M.Brick)
	-- porte, auvent, marches, fenêtres
	local porte = L("Porte", V(3.2, 7, 0.3), V(0, T + 3.5, -15.9), RGB(40 + style * 20, 70, 90), M.Wood)
	porte.Name = "Porte"
	L("Poignee", V(0.2, 0.2, 0.3), V(1.1, T + 3.4, -15.7), RGB(200, 170, 90), M.Metal)
	L("Auvent", V(6, 0.3, 2.4), V(0, T + 7.8, -14.8), toit, M.Slate)
	L("Marche", V(5, 0.4, 1.6), V(0, T + 0.2, -15.0), RGB(170, 165, 158), M.Concrete)
	local applique = L("Applique", V(0.5, 0.8, 0.4), V(-2.4, T + 6.4, -15.7), RGB(255, 225, 170), M.SmoothPlastic)
	CollectionService:AddTag(applique, "NeonNocturne")
	Outils.Nocturne(Outils.Lumiere(applique, "Point", RGB(255, 210, 150), 12, 1))
	local fenetres = Outils.Modele("Fenetres", m)
	for _, x in { -6.2, 6.2 } do
		Ville.Fenetre(fenetres, repere * CFrame.new(0, 0, -16), x, T + 4.6, 3.6, 4.4, hasard:NextNumber() < 0.6)
		L("Volet", V(1.4, 4.6, 0.15), V(x - 2.6, T + 4.6, -15.85), toit, M.Wood)
		L("Volet", V(1.4, 4.6, 0.15), V(x + 2.6, T + 4.6, -15.85), toit, M.Wood)
		L("Jardiniere", V(3.6, 0.6, 0.6), V(x, T + 2.1, -15.5), RGB(140, 80, 55), M.Wood)
		for k = 0, 3 do
			Outils.Boule(
				repere,
				m,
				"Fleur",
				0.6,
				V(x - 1.3 + k * 0.85, T + 2.6, -15.5),
				if k % 2 == 0 then RGB(230, 70, 90) else RGB(250, 210, 70),
				M.SmoothPlastic
			)
		end
	end
	-- un arbre et un massif dans le jardin
	arbre(m, (repere * CFrame.new(-10, T, -8)).Position, 0.7)
	L("Massif", V(5, 1.2, 2.2), V(8, T + 0.6, -6), RGB(70, 120, 60), M.LeafyGrass)
	-- voiture devant le garage une fois sur deux
	if numero % 2 == 0 then
		local v = Voiture.Construire("Citadine", Voiture.Couleurs[(numero % #Voiture.Couleurs) + 1])
		v.Name = "VoitureVoisin"
		v:PivotTo(repere * CFrame.new(10, T, -9) * ry(180))
		v.Parent = m
	end
	-- point où se tient le voisin (devant la porte, tourné vers la rue)
	return repere * CFrame.new(-3.5, T + 3, -11) * ry(180)
end

-- ---------------------------------------------------------------- parc

local repereArcade = CFrame.identity

local function parc(parent: Instance, points: { BasePart }): { [string]: CFrame }
	local d = Outils.Dossier("Parc", parent)
	local x0, x1, z0, z1 = -200, -88, -200, -60
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local reperes: { [string]: CFrame } = {}
	P({
		Nom = "Pelouse",
		Taille = V(x1 - x0, T, z1 - z0),
		Pos = V(cx, T / 2, cz),
		Couleur = RGB(98, 146, 70),
		Mat = M.Grass,
		Parent = d,
	})
	-- allées en gravier : une croix et un tour
	local gravier = RGB(206, 194, 164)
	P({
		Nom = "Allee",
		Taille = V(x1 - x0, 0.1, 7),
		Pos = V(cx, T + 0.05, cz),
		Couleur = gravier,
		Mat = M.Ground,
		Parent = d,
	})
	P({
		Nom = "Allee",
		Taille = V(7, 0.1, z1 - z0),
		Pos = V(cx, T + 0.05, cz),
		Couleur = gravier,
		Mat = M.Ground,
		Parent = d,
	})
	-- haies sur le pourtour, entrées côté avenue
	haie(d, V(x0, T, z0), V(x1, T, z0))
	haie(d, V(x0, T, z1), V(x1, T, z1))
	haie(d, V(x0, T, z0), V(x0, T, z1))
	haie(d, V(x1, T, z0), V(x1, T, cz - 5))
	haie(d, V(x1, T, cz + 5), V(x1, T, z1))
	-- grille d'entrée
	for _, dz in { -5, 5 } do
		Outils.Cylindre(CFrame.new(x1, T, cz + dz), d, "PilierEntree", 6, 1.2, V(0, 3, 0), RGB(60, 60, 64), M.Metal)
	end
	local panneau = P({
		Nom = "PanneauParc",
		Taille = V(0.3, 2, 9),
		Pos = V(x1 + 0.4, T + 6.6, cz),
		Couleur = RGB(40, 70, 50),
		Mat = M.Wood,
		Parent = d,
	})
	Outils.Texte(panneau, Enum.NormalId.Right, "PARC DES TILLEULS", RGB(255, 240, 200), Enum.Font.Garamond)

	-- fontaine au centre
	local f = Outils.Modele("Fontaine", d)
	local base = CFrame.new(cx, T, cz)
	Outils.Cylindre(base, f, "Bassin", 1.8, 24, V(0, 0.9, 0), RGB(200, 196, 188), M.Limestone)
	local eau = Outils.Cylindre(base, f, "Eau", 0.2, 22.4, V(0, 1.6, 0), RGB(70, 140, 170), M.Glass)
	eau.Transparency = 0.25
	eau.Reflectance = 0.2
	eau.CanCollide = false
	Outils.Cylindre(base, f, "Colonne", 5, 2, V(0, 3.5, 0), RGB(200, 196, 188), M.Limestone)
	Outils.Cylindre(base, f, "Vasque", 0.8, 7, V(0, 6, 0), RGB(200, 196, 188), M.Limestone)
	local jet = Outils.Cylindre(base, f, "Jet", 1.2, 0.8, V(0, 7, 0), RGB(150, 200, 220), M.Glass)
	jet.Transparency = 0.5
	local gouttes = Instance.new("ParticleEmitter")
	gouttes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	gouttes.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
	gouttes.Size = NumberSequence.new(0.5, 0.2)
	gouttes.Transparency = NumberSequence.new(0.3, 1)
	gouttes.Lifetime = NumberRange.new(1.2, 1.6)
	gouttes.Rate = 60
	gouttes.Speed = NumberRange.new(9, 12)
	gouttes.SpreadAngle = Vector2.new(18, 18)
	gouttes.Acceleration = V(0, -18, 0)
	gouttes.EmissionDirection = Enum.NormalId.Top
	gouttes.Parent = jet
	reperes.Fontaine = base
	point(d, V(cx + 15, T + 2.5, cz + 4), "vlog_parc", "Filmer un vlog", "Fontaine du parc", 0.5, 9)
	-- bancs autour de la fontaine
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		banc(
			d,
			CFrame.new(cx + math.cos(a) * 19, T, cz + math.sin(a) * 19)
				* CFrame.lookAt(V(), V(-math.cos(a), 0, -math.sin(a)))
		)
	end
	reperes.BancAlbert = CFrame.new(cx + math.cos(math.rad(45)) * 19, T, cz + math.sin(math.rad(45)) * 19)
		* CFrame.lookAt(V(), V(-math.cos(math.rad(45)), 0, -math.sin(math.rad(45))))
	-- lampadaires le long des allées
	for _, p in { V(cx - 30, T, cz + 5.5), V(cx + 30, T, cz - 5.5), V(cx + 5.5, T, cz - 40), V(cx - 5.5, T, cz + 40) } do
		lampadaire(d, CFrame.new(p))
	end
	-- arbres
	for _ = 1, 26 do
		local x = x0 + 8 + hasard:NextNumber() * (x1 - x0 - 16)
		local z = z0 + 8 + hasard:NextNumber() * (z1 - z0 - 16)
		local loinCentre = (V(x, 0, z) - V(cx, 0, cz)).Magnitude > 20
		local loinAllees = math.abs(x - cx) > 8 and math.abs(z - cz) > 8
		local loinBasket = not (x > -136 and x < -98 and z > -100 and z < -66)
		local loinJeux = not (x > -192 and x < -150 and z > -195 and z < -150)
		local loinHall = not (x > -132 and x < -92 and z > -124 and z < -98)
		if loinCentre and loinAllees and loinBasket and loinJeux and loinHall then
			arbre(d, V(x, T, z), 0.9 + hasard:NextNumber() * 0.5)
		end
	end

	-- terrain de basket (quart nord-est)
	local terrain = Outils.Modele("Basket", d)
	local tb = CFrame.new(-117, T, -83)
	Outils.L(tb, terrain, "Sol", V(34, 0.12, 28), V(0, 0.06, 0), RGB(190, 90, 60), M.Concrete)
	Outils.L(tb, terrain, "Interieur", V(30, 0.13, 24), V(0, 0.07, 0), RGB(40, 110, 150), M.Concrete)
	for _, p in
		{
			{ V(30, 0.14, 0.25), V(0, 0, 12) },
			{ V(30, 0.14, 0.25), V(0, 0, -12) },
			{ V(0.25, 0.14, 24), V(15, 0, 0) },
			{ V(0.25, 0.14, 24), V(-15, 0, 0) },
			{ V(0.25, 0.14, 24), V(0, 0, 0) },
		}
	do
		Outils.L(tb, terrain, "Ligne", p[1], p[2] + V(0, 0.08, 0), RGB(245, 245, 245), M.SmoothPlastic)
	end
	-- panier côté ouest
	Outils.L(tb, terrain, "Poteau", V(0.5, 11, 0.5), V(-16.5, 5.5, 0), RGB(40, 40, 44), M.Metal)
	Outils.L(tb, terrain, "Bras", V(2, 0.4, 0.4), V(-15.6, 10.6, 0), RGB(40, 40, 44), M.Metal)
	local planche =
		Outils.L(tb, terrain, "Planche", V(0.2, 3.6, 6), V(-14.6, 11, 0), RGB(245, 245, 245), M.SmoothPlastic)
	planche.Transparency = 0.1
	Outils.L(tb, terrain, "Carre", V(0.22, 1.4, 2), V(-14.55, 10.4, 0), RGB(200, 60, 40), M.SmoothPlastic)
	local cercle = Outils.L(tb, terrain, "Cercle", V(1.8, 0.1, 1.8), V(-13.6, 9.9, 0), RGB(230, 100, 30), M.Metal)
	cercle.Shape = Enum.PartType.Cylinder
	cercle.Size = V(0.12, 1.8, 1.8)
	cercle.CFrame = tb * CFrame.new(-13.6, 9.9, 0) * CFrame.Angles(0, 0, math.rad(90))
	local filet = Outils.L(tb, terrain, "Filet", V(1.4, 1.2, 1.4), V(-13.6, 9.2, 0), RGB(240, 240, 240), M.Fabric)
	filet.Transparency = 0.5
	Outils.Boule(tb, terrain, "Ballon", 1, V(-8, 0.6, 3), RGB(220, 110, 40), M.SmoothPlastic)
	point(d, (tb * CFrame.new(-7, 2.5, 0)).Position, "basket", "Tirer au panier", "Terrain de basket", 0.3, 9)
	reperes.Basket = tb

	-- barres de sport (street workout)
	local sport = Outils.Modele("Sport", d)
	local sb = CFrame.new(-180, T, -80)
	for i = 0, 2 do
		local h = 6 + i * 1.5
		for _, dz in { -2.5, 2.5 } do
			Outils.L(sb, sport, "Montant", V(0.35, h, 0.35), V(i * 5, h / 2, dz), RGB(40, 40, 44), M.Metal)
		end
		Outils.Cylindre(sb, sport, "Barre", 5.2, 0.25, V(i * 5, h, 0), RGB(200, 200, 205), M.Metal, false).CFrame = sb
			* CFrame.new(i * 5, h, 0)
			* ry(90)
	end
	Outils.L(sb, sport, "SolSouple", V(18, 0.1, 9), V(5, 0.05, 0), RGB(60, 60, 64), M.Rubber)
	point(d, (sb * CFrame.new(5, 2.5, 4)).Position, "sport", "Faire du sport", "Barres de traction", 0.6, 9)

	-- aire de jeux
	local jeux = Outils.Modele("AireDeJeux", d)
	local jb = CFrame.new(-172, T, -172)
	Outils.L(jb, jeux, "Sable", V(36, 0.15, 36), V(0, 0.08, 0), RGB(226, 206, 160), M.Sand)
	for _, x in { -6, 6 } do
		Outils.L(
			jb,
			jeux,
			"PiedBalancoire",
			V(0.4, 9, 0.4),
			V(x, 4.5, -10),
			RGB(200, 60, 50),
			M.Metal,
			CFrame.Angles(0, 0, math.rad(if x < 0 then 8 else -8))
		)
	end
	Outils.L(jb, jeux, "TraverseBalancoire", V(12, 0.4, 0.4), V(0, 8.8, -10), RGB(200, 60, 50), M.Metal)
	for _, x in { -2.5, 2.5 } do
		Outils.L(jb, jeux, "Chaine", V(0.08, 5.6, 0.08), V(x - 0.6, 6, -10), RGB(150, 150, 150), M.Metal)
		Outils.L(jb, jeux, "Chaine", V(0.08, 5.6, 0.08), V(x + 0.6, 6, -10), RGB(150, 150, 150), M.Metal)
		Outils.L(jb, jeux, "Siege", V(1.6, 0.2, 0.8), V(x, 3.2, -10), RGB(40, 40, 44), M.Rubber)
	end
	Outils.L(jb, jeux, "Tour", V(6, 6, 6), V(8, 3, 6), RGB(80, 160, 220), M.Plastic)
	Outils.L(jb, jeux, "ToitTour", V(7, 0.6, 7), V(8, 9.5, 6), RGB(250, 200, 50), M.Plastic)
	for _, xz in { V(5.2, 0, 3.2), V(10.8, 0, 3.2), V(5.2, 0, 8.8), V(10.8, 0, 8.8) } do
		Outils.L(jb, jeux, "Poteau", V(0.4, 3.5, 0.4), xz + V(0, 7.6, 0), RGB(250, 200, 50), M.Plastic)
	end
	Outils.Coin({
		Nom = "Toboggan",
		Taille = V(2.6, 6, 10),
		CF = jb * CFrame.new(8, 3, -4) * ry(180),
		Couleur = RGB(250, 200, 50),
		Mat = M.Plastic,
		Parent = jeux,
	})
	reperes.AireDeJeux = jb

	-- kiosque à glaces
	local k = Outils.Modele("Glacier", d)
	local kb = CFrame.new(-100, T, -178) * ry(-90)
	reperes.Glacier = kb
	Outils.L(kb, k, "Cabane", V(10, 8, 6), V(0, 4, -3), RGB(250, 240, 230), M.WoodPlanks)
	for i = 0, 4 do
		Outils.L(
			kb,
			k,
			"Store",
			V(2, 0.3, 3),
			V(-4 + i * 2, 8.6, 1.2),
			if i % 2 == 0 then RGB(240, 120, 160) else RGB(255, 255, 255),
			M.Fabric,
			CFrame.Angles(math.rad(-15), 0, 0)
		)
	end
	Outils.L(kb, k, "Comptoir", V(9, 0.3, 1.2), V(0, 3.6, 0.4), RGB(150, 105, 65), M.Wood)
	local enseigne = Outils.L(kb, k, "Enseigne", V(7, 1.6, 0.2), V(0, 10, -0.2), RGB(240, 120, 160), M.SmoothPlastic)
	Outils.Texte(enseigne, Enum.NormalId.Front, "GLACES", RGB(255, 255, 255), Enum.Font.FredokaOne)
	for i = 0, 2 do
		Outils.Boule(
			kb,
			k,
			"Boule",
			0.9,
			V(-2 + i * 2, 4.2, 0.4),
			({ RGB(250, 200, 210), RGB(120, 80, 50), RGB(240, 240, 200) })[i + 1],
			M.SmoothPlastic
		)
	end
	point(d, (kb * CFrame.new(0, 2.5, 3)).Position, "glace", "Acheter une glace (4 €)", "Glacier du parc", 0.3, 8)

	-- idées cachées dans le parc
	for _, p in { V(-195, T + 2.5, -195), V(-130, T + 2.5, -66), V(-190, T + 2.5, -120), V(-95, T + 2.5, -140) } do
		table.insert(
			points,
			P({ Nom = "IdeePos", Taille = V(1, 1, 1), Pos = p, Parent = d, Transparence = 1, Collision = false })
		)
	end
	return reperes
end

-- ---------------------------------------------------------------- mur de graffitis

local function murGraffitis(parent: Instance)
	local d = Outils.Dossier("MurGraffitis", parent)
	local base = CFrame.new(-44, T, -86) * ry(-90) -- face à l'avenue (vers -X)
	P({
		Nom = "Dalle",
		Taille = V(22, T, 40),
		Pos = V(-41, T / 2, -86),
		Couleur = RGB(140, 140, 140),
		Mat = M.Concrete,
		Parent = d,
	})
	Outils.L(base, d, "Mur", V(36, 12, 1.2), V(0, 6, -1), RGB(150, 150, 150), M.Concrete)
	local couleurs = {
		RGB(255, 70, 120),
		RGB(60, 200, 255),
		RGB(255, 210, 60),
		RGB(140, 90, 255),
		RGB(60, 220, 140),
		RGB(255, 130, 50),
	}
	for i = 1, 16 do
		local c = couleurs[(i % #couleurs) + 1]
		local x = -16 + hasard:NextNumber() * 32
		local y = 1.5 + hasard:NextNumber() * 9
		local t = 1.5 + hasard:NextNumber() * 4
		local forme = Outils.L(
			base,
			d,
			"Graff",
			V(t, t * (0.4 + hasard:NextNumber()), 0.1),
			V(x, y, -0.35),
			c,
			M.SmoothPlastic,
			CFrame.Angles(0, 0, math.rad(hasard:NextNumber(-30, 30)))
		)
		forme.Name = "Graff"
	end
	local tag = Outils.L(base, d, "Tag", V(20, 4, 0.1), V(0, 6.5, -0.3), RGB(20, 20, 24), M.SmoothPlastic)
	tag.Transparency = 1
	Outils.Texte(tag, Enum.NormalId.Front, "CRÉE TON RÊVE", RGB(255, 255, 255), Enum.Font.PermanentMarker)
	-- petite rampe de skate
	Outils.Coin({
		Nom = "Rampe",
		Taille = V(8, 2.4, 6),
		CF = base * CFrame.new(-8, 1.2, 10),
		Couleur = RGB(110, 110, 115),
		Mat = M.Concrete,
		Parent = d,
	})
	Outils.L(base, d, "Box", V(8, 2.4, 5), V(4, 1.2, 10), RGB(110, 110, 115), M.Concrete)
	point(d, (base * CFrame.new(0, 2.5, 6)).Position, "vlog_graffiti", "Filmer un vlog", "Mur de graffitis", 0.5, 9)
end

-- ---------------------------------------------------------------- Café des Créateurs

local function cafe(parent: Instance, points: { BasePart }): CFrame
	local d = Outils.Modele("CafeDesCreateurs", parent)
	-- repère : milieu de la façade sur le trottoir nord, +Z vers la rue
	local R = CFrame.new(38, T, -22)
	local function L(
		nom: string,
		taille: Vector3,
		pos: Vector3,
		couleur: Color3,
		mat: Enum.Material?,
		rot: CFrame?
	): Part
		return Outils.L(R, d, nom, taille, pos, couleur, mat, rot)
	end
	local larg, prof, h = 24, 30, 13
	local brique = RGB(60, 58, 56)
	local bois = RGB(150, 105, 65)
	-- sol, murs, plafond
	L("Sol", V(larg, 0.2, prof), V(0, 0.1, -prof / 2), RGB(180, 140, 100), M.WoodPlanks)
	L("MurFond", V(larg, h, 1), V(0, h / 2, -prof), brique, M.Brick)
	L("MurGauche", V(1, h, prof), V(-larg / 2, h / 2, -prof / 2), brique, M.Brick)
	L("MurDroit", V(1, h, prof), V(larg / 2, h / 2, -prof / 2), brique, M.Brick)
	L("Plafond", V(larg, 0.6, prof), V(0, h, -prof / 2), RGB(40, 40, 44), M.Concrete)
	-- étages au-dessus
	local etages = Ville.Immeuble(d, R, larg, prof, 2, RGB(60, 58, 56), M.Brick, nil, true)
	local corps = etages:FindFirstChild("Corps") :: BasePart?
	if corps then
		-- le bloc de l'immeuble ne garde que les étages : le rez-de-chaussée, c'est le café
		corps.Size = V(larg, 20, prof)
		corps.CFrame = R * CFrame.new(0, 23, -prof / 2)
	end
	local soubassement = etages:FindFirstChild("Soubassement")
	if soubassement then
		soubassement:Destroy()
	end
	-- façade : grande vitrine à cadre noir, porte au milieu
	for _, x in { -7.5, 7.5 } do
		local vitre = L("Vitrine", V(8.5, 9, 0.15), V(x, 5, 0), RGB(200, 220, 230), M.Glass)
		vitre.Transparency = 0.75
		L("Allege", V(9, 1, 0.6), V(x, 0.5, 0), RGB(30, 30, 32), M.Metal)
	end
	for _, x in { -12, -3, 3, 12 } do
		L("Montant", V(0.4, 10, 0.5), V(x, 5, 0), RGB(25, 25, 28), M.Metal)
	end
	L("Linteau", V(larg, 3, 0.6), V(0, 11.5, 0), RGB(25, 25, 28), M.Metal)
	local enseigne = L("Enseigne", V(16, 2, 0.3), V(0, 11.5, 0.4), RGB(25, 25, 28), M.SmoothPlastic)
	Outils.Texte(
		enseigne,
		Enum.NormalId.Front,
		"☕ LE CAFÉ DES CRÉATEURS",
		RGB(255, 205, 140),
		Enum.Font.GothamBlack
	)
	local neon = L("NeonEnseigne", V(16.4, 0.12, 0.12), V(0, 10.2, 0.5), RGB(255, 170, 90), M.Neon)
	Outils.Lumiere(neon, "Point", RGB(255, 170, 90), 12, 0.8, nil, nil, false)
	-- store banne
	for i = 0, 5 do
		local bande = Outils.Coin({
			Nom = "Store",
			Taille = V(4, 1.4, 3.4),
			CF = R * CFrame.new(-10 + i * 4, 9.2, 1.8) * ry(180),
			Couleur = if i % 2 == 0 then RGB(30, 80, 60) else RGB(240, 236, 220),
			Mat = M.Fabric,
			Parent = d,
		})
		bande.Name = "Store"
	end
	-- terrasse : deux petites tables
	for _, x in { -8, 8 } do
		Outils.Cylindre(R, d, "TableTerrasse", 0.15, 2.4, V(x, 2.6, 2.5), RGB(30, 30, 32), M.Metal)
		Outils.Cylindre(R, d, "PiedTerrasse", 2.5, 0.2, V(x, 1.25, 2.5), RGB(30, 30, 32), M.Metal)
	end

	-- comptoir en bois et machine à café
	L("Comptoir", V(10, 3.6, 2.4), V(5, 1.8, -20), bois, M.Wood)
	L("PlanComptoir", V(10.4, 0.25, 2.8), V(5, 3.7, -20), RGB(235, 232, 225), M.Marble)
	L("Machine", V(2.8, 2, 1.6), V(7.5, 4.8, -20.4), RGB(190, 192, 196), M.Metal)
	L("Vitrine", V(3.6, 1.6, 2.2), V(2, 4.6, -20), RGB(220, 235, 240), M.Glass).Transparency = 0.5
	for i = 0, 3 do
		Outils.Boule(R, d, "Croissant", 0.6, V(0.8 + i * 0.8, 4.2, -20), RGB(210, 150, 70), M.SmoothPlastic)
	end
	local menu = L("Menu", V(8, 4, 0.2), V(5, 8, -29.4), RGB(25, 25, 28), M.Slate)
	Outils.Texte(
		menu,
		Enum.NormalId.Front,
		"CAFÉ 3 €\nCROQUE 6 €\nCOOKIE 2 €",
		RGB(240, 240, 230),
		Enum.Font.PermanentMarker
	)
	L("EtagereMurale", V(9, 0.3, 1.2), V(5, 7.4, -29.2), bois, M.Wood)
	for i = 0, 5 do
		Outils.Cylindre(R, d, "Bocal", 0.9, 0.7, V(1.2 + i * 1.5, 8.0, -29.2), RGB(200, 220, 210), M.Glass).Transparency =
			0.3
	end
	point(
		d,
		(R * CFrame.new(5, 3.5, -17.5)).Position,
		"cafe",
		"Commander un café (3 €)",
		"Café des Créateurs",
		0.3,
		7
	)
	point(
		d,
		(R * CFrame.new(1, 3.5, -17.5)).Position,
		"croque",
		"Manger un croque (6 €)",
		"Café des Créateurs",
		0.3,
		7
	)

	-- tables et banquette
	L("Banquette", V(2.2, 1.8, 20), V(-10.7, 0.9, -14), RGB(120, 60, 50), M.Fabric)
	L("DossierBanquette", V(0.8, 2.6, 20), V(-11.4, 2.9, -14), RGB(120, 60, 50), M.Fabric)
	for i = 0, 2 do
		local z = -7 - i * 6.5
		Outils.Cylindre(R, d, "Table", 0.2, 3, V(-7.5, 3, z), RGB(235, 232, 225), M.Marble)
		Outils.Cylindre(R, d, "PiedTable", 3, 0.3, V(-7.5, 1.5, z), RGB(30, 30, 32), M.Metal)
		Outils.Cylindre(R, d, "Tabouret", 0.3, 1.6, V(-4.8, 1.9, z), RGB(30, 30, 32), M.Metal)
		Outils.Cylindre(R, d, "PiedTabouret", 1.8, 0.2, V(-4.8, 0.9, z), RGB(30, 30, 32), M.Metal)
		Outils.Cylindre(R, d, "Tasse", 0.4, 0.5, V(-7.8, 3.3, z + 0.3), RGB(250, 250, 248), M.SmoothPlastic)
	end
	-- borne d'arcade dans le coin
	local arcade = Outils.Modele("BorneArcade", d)
	local ab = R * CFrame.new(10, 0, -8) * ry(-90)
	repereArcade = ab
	Outils.L(ab, arcade, "Caisson", V(3, 7, 2.6), V(0, 3.5, 0), RGB(40, 30, 90), M.SmoothPlastic)
	local ecran = Outils.L(
		ab,
		arcade,
		"Ecran",
		V(2.4, 2, 0.1),
		V(0, 5, 1.2),
		RGB(60, 200, 255),
		M.Neon,
		CFrame.Angles(math.rad(-15), 0, 0)
	)
	Outils.Texte(ecran, Enum.NormalId.Front, "ESQUIVE\nLE LAG", RGB(255, 255, 255), Enum.Font.Arcade, RGB(30, 20, 80))
	Outils.L(ab, arcade, "Pupitre", V(3, 0.4, 1.4), V(0, 3.6, 1.6), RGB(30, 30, 32), M.SmoothPlastic)
	Outils.Boule(ab, arcade, "Bouton", 0.4, V(0.6, 3.9, 1.6), RGB(255, 60, 90), M.Neon)
	Outils.Boule(ab, arcade, "Bouton", 0.4, V(1.1, 3.9, 1.6), RGB(255, 210, 60), M.Neon)
	Outils.Cylindre(ab, arcade, "Joystick", 0.7, 0.15, V(-0.7, 4.1, 1.6), RGB(20, 20, 20), M.Plastic)
	local fronton = Outils.L(ab, arcade, "Fronton", V(3, 1, 0.4), V(0, 7.2, 1.0), RGB(255, 60, 140), M.Neon)
	Outils.Lumiere(fronton, "Point", RGB(255, 60, 140), 10, 0.8, nil, nil, false)
	point(d, (ab * CFrame.new(0, 3, 3.2)).Position, "arcade", "Jouer à la borne (1 €)", "Borne d'arcade", 0.3, 7)
	point(d, (R * CFrame.new(-4, 3, -24)).Position, "vlog_cafe", "Filmer un vlog", "Café des Créateurs", 0.5, 8)

	-- éclairage chaud : suspensions
	for _, p in { V(-7.5, 0, -7), V(-7.5, 0, -13.5), V(-7.5, 0, -20), V(5, 0, -18), V(0, 0, -6) } do
		Outils.L(R, d, "Fil", V(0.05, 3, 0.05), p + V(0, h - 1.5, 0), RGB(20, 20, 20), M.Plastic)
		local ampoule = Outils.Boule(R, d, "Ampoule", 0.6, p + V(0, h - 3.2, 0), RGB(255, 220, 160), M.Neon)
		Outils.Lumiere(ampoule, "Point", RGB(255, 200, 140), 14, 0.9, nil, nil, true)
	end
	-- plantes
	for _, p in { V(-10.5, 0, -27.5), V(10.5, 0, -27.5), V(10.5, 0, -2) } do
		Outils.Cylindre(R, d, "Pot", 1.6, 1.6, p + V(0, 0.8, 0), RGB(200, 120, 80), M.Concrete)
		for k = 0, 4 do
			Outils.Boule(
				R,
				d,
				"Feuillage",
				1.6,
				p + V(math.cos(k) * 0.5, 2.4 + k * 0.5, math.sin(k) * 0.5),
				RGB(70, 125, 60),
				M.LeafyGrass
			)
		end
	end
	table.insert(
		points,
		P({
			Nom = "IdeePos",
			Taille = V(1, 1, 1),
			Pos = (R * CFrame.new(-10, 4.5, -27)).Position,
			Parent = d,
			Transparence = 1,
			Collision = false,
		})
	)
	-- où se tient la barista (derrière le comptoir, tournée vers la salle)
	return R * CFrame.new(5, 3, -22.5) * ry(180)
end

-- ---------------------------------------------------------------- commissariat

local function commissariat(parent: Instance): CFrame
	local d = Outils.Modele("Commissariat", parent)
	-- face à la rue principale côté sud (+Z du repère vers -Z monde)
	local R = CFrame.new(104, T, 22) * ry(180)
	Outils.L(R, d, "Corps", V(30, 24, 28), V(0, 12, -14), RGB(232, 234, 238), M.Concrete)
	Outils.L(R, d, "Bandeau", V(30.4, 2, 0.6), V(0, 10.5, 0.1), RGB(30, 60, 130), M.SmoothPlastic)
	local enseigne = Outils.L(R, d, "Enseigne", V(18, 1.8, 0.3), V(0, 10.5, 0.5), RGB(30, 60, 130), M.SmoothPlastic)
	Outils.Texte(enseigne, Enum.NormalId.Front, "POLICE MUNICIPALE", RGB(255, 255, 255), Enum.Font.GothamBlack)
	Outils.L(R, d, "Porte", V(5, 8, 0.4), V(0, 4, 0.05), RGB(60, 80, 110), M.Glass).Transparency = 0.3
	Outils.L(R, d, "Marquise", V(8, 0.4, 3), V(0, 8.6, 1.5), RGB(30, 60, 130), M.Metal)
	local lampe = Outils.L(R, d, "LampeBleue", V(1, 1.2, 1), V(4.5, 7.5, 0.6), RGB(60, 120, 255), M.Neon)
	Outils.Lumiere(lampe, "Point", RGB(60, 120, 255), 12, 1, nil, nil, false)
	local fenetres = Outils.Modele("Fenetres", d)
	for _, x in { -10, -5, 5, 10 } do
		Ville.Fenetre(fenetres, R, x, 4.8, 3.2, 4, false)
	end
	for etage = 0, 1 do
		for _, x in { -11, -5.5, 0, 5.5, 11 } do
			Ville.Fenetre(fenetres, R, x, 15 + etage * 6.5, 3, 4, hasard:NextNumber() < 0.4)
		end
	end
	Outils.L(R, d, "Drapeau", V(0.2, 8, 0.2), V(-13, 28, -2), RGB(180, 180, 185), M.Metal)
	return R * CFrame.new(-4, 3, 3) * ry(180) -- où se tient l'agente, devant la porte, face à la rue
end

-- ---------------------------------------------------------------- objets des quêtes

local function chat(parent: Instance): Model
	local m = Outils.Modele("ChatPerdu", parent)
	local roux = RGB(220, 140, 60)
	local base = CFrame.identity
	Outils.L(base, m, "Corps", V(0.9, 0.8, 1.8), V(0, 0.7, 0), roux, M.Fabric)
	Outils.L(base, m, "Tete", V(0.9, 0.8, 0.8), V(0, 1.3, -1.1), roux, M.Fabric)
	for _, x in { -0.28, 0.28 } do
		Outils.Coin({
			Nom = "Oreille",
			Taille = V(0.25, 0.35, 0.3),
			CF = CFrame.new(x, 1.85, -1.1),
			Couleur = roux,
			Mat = M.Fabric,
			Parent = m,
		})
		Outils.L(base, m, "Oeil", V(0.14, 0.14, 0.05), V(x * 0.8, 1.4, -1.52), RGB(60, 200, 90), M.Neon)
	end
	Outils.L(base, m, "Queue", V(0.2, 0.2, 1.4), V(0, 1.2, 1.4), roux, M.Fabric, CFrame.Angles(math.rad(35), 0, 0))
	for _, x in { -0.3, 0.3 } do
		for _, z in { -0.6, 0.6 } do
			Outils.L(base, m, "Patte", V(0.22, 0.5, 0.22), V(x, 0.25, z), RGB(245, 235, 220), M.Fabric)
		end
	end
	local collier =
		Outils.L(base, m, "Collier", V(0.95, 0.15, 0.2), V(0, 1.0, -0.85), RGB(200, 30, 50), M.SmoothPlastic)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Attraper Moustache"
	pp.ObjectText = "Le chat de Mme Lefèvre"
	pp.HoldDuration = 0.5
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 8
	pp:SetAttribute("Activite", "objet_chat")
	pp.Parent = collier
	CollectionService:AddTag(pp, "Activite")
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
		end
	end
	m.WorldPivot = CFrame.identity
	return m
end

local function velo(parent: Instance): Model
	local m = Outils.Modele("VeloVole", parent)
	local base = CFrame.identity
	for _, z in { -1.6, 1.6 } do
		local roue = Outils.L(base, m, "Roue", V(0.2, 2.6, 2.6), V(0, 1.3, z), RGB(25, 25, 25), M.Rubber)
		roue.Shape = Enum.PartType.Cylinder
		roue.Size = V(0.2, 2.6, 2.6)
	end
	Outils.L(
		base,
		m,
		"Cadre",
		V(0.2, 0.2, 3.2),
		V(0, 2.2, 0),
		RGB(40, 160, 220),
		M.Metal,
		CFrame.Angles(math.rad(-10), 0, 0)
	)
	Outils.L(base, m, "Tube", V(0.2, 1.8, 0.2), V(0, 2, 0.6), RGB(40, 160, 220), M.Metal)
	Outils.L(base, m, "Selle", V(0.5, 0.2, 1), V(0, 3, 0.8), RGB(30, 30, 30), M.Fabric)
	local guidon = Outils.L(base, m, "Guidon", V(1.8, 0.15, 0.15), V(0, 3.2, -1.2), RGB(30, 30, 30), M.Metal)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Récupérer le vélo"
	pp.ObjectText = "Vélo volé"
	pp.HoldDuration = 0.8
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 8
	pp:SetAttribute("Activite", "objet_velo")
	pp.Parent = guidon
	CollectionService:AddTag(pp, "Activite")
	m.WorldPivot = CFrame.identity
	return m
end

-- ---------------------------------------------------------------- construction

export type Reperes = {
	Barista: CFrame,
	Agente: CFrame,
	Maisons: { CFrame },
	Parc: { [string]: CFrame },
	Arcade: CFrame,
	Glycines: CFrame,
}

function Quartiers.Construire(parent: Instance): (Points, Reperes)
	racine = Outils.Dossier("Quartiers", parent)
	local idees: { BasePart } = {}

	-- rues transversales (nord et sud, de chaque côté)
	rueTransversale(racine, -XT, -22, NORD_FIN, "Avenue du Parc")
	rueTransversale(racine, -XT, 22, SUD_FIN, "Avenue du Parc ")
	rueTransversale(racine, XT, -22, NORD_FIN, "Rue des Lilas")
	rueTransversale(racine, XT, 22, SUD_FIN, "Rue des Lilas ")

	local reperesParc = parc(racine, idees)
	murGraffitis(racine)

	-- maisons rue des Lilas (côté est, tournées vers la rue = vers -X)
	local maisons = {}
	local num = 1
	for i = 0, 4 do
		local z = -78 - i * 34
		local cf = maison(racine, CFrame.new(XT + 18, 0, z) * ry(-90), num, (i % #COULEURS_MAISONS) + 1)
		table.insert(maisons, cf)
		num += 2
	end
	-- et côté ouest (tournées vers +X), derrière l'arrière-cour de l'appart
	num = 2
	for i = 0, 2 do
		local z = -128 - i * 34
		local cf = maison(racine, CFrame.new(XT - 18, 0, z) * ry(90), num, ((i + 3) % #COULEURS_MAISONS) + 1)
		table.insert(maisons, cf)
		num += 2
	end

	-- Résidence des Glycines : les appartements voisins, le long de l'avenue (côté est)
	local glycines = CFrame.new(-XT + 18, T, -160) * ry(-90)
	local res = Ville.Immeuble(racine, glycines, 70, 26, 4, RGB(236, 220, 196), M.Plaster, nil)
	res.Name = "ResidenceGlycines"
	local plaque =
		Outils.L(glycines, res, "Plaque", V(10, 1.4, 0.3), V(0, 11.5, 0.4), RGB(120, 90, 160), M.SmoothPlastic)
	Outils.Texte(plaque, Enum.NormalId.Front, "RÉSIDENCE DES GLYCINES", RGB(255, 255, 255), Enum.Font.Garamond)
	-- glycine qui grimpe sur la façade
	for i = 0, 18 do
		Outils.Boule(
			glycines,
			res,
			"Glycine",
			2 + hasard:NextNumber() * 1.2,
			V(-30 + i * 3.3, 11 + math.sin(i) * 1.5, 0.8),
			if i % 3 == 0 then RGB(150, 110, 200) else RGB(90, 130, 70),
			M.LeafyGrass
		)
	end

	-- immeubles au sud, le long des rues transversales
	for _, xc in { -XT, XT } do
		for _, cote in { -1, 1 } do
			local z = 62
			while z < SUD_FIN - 20 do
				local largeur = hasard:NextInteger(26, 36)
				if z + largeur > SUD_FIN - 6 then
					break
				end
				local rep = CFrame.new(xc + cote * 18, T, z + largeur / 2) * ry(if cote > 0 then -90 else 90)
				Ville.Immeuble(
					racine,
					rep,
					largeur,
					26,
					hasard:NextInteger(2, 4),
					Color3.fromHSV(
						hasard:NextNumber(0.05, 0.12),
						0.2 + hasard:NextNumber() * 0.2,
						0.75 + hasard:NextNumber() * 0.15
					),
					M.Plaster,
					nil
				)
				z += largeur + 2
			end
		end
		-- immeubles qui ferment la perspective au bout des rues
		Ville.Immeuble(racine, CFrame.new(xc, T, SUD_FIN + 2) * ry(180), 52, 24, 4, RGB(205, 190, 170), M.Brick, nil)
		Ville.Immeuble(racine, CFrame.new(xc, T, NORD_FIN - 2), 52, 24, 5, RGB(190, 170, 150), M.Brick, nil)
	end

	local barista = cafe(racine, idees)
	local agente = commissariat(racine)

	-- autres idées cachées en ville
	for _, p in
		{
			V(-40, T + 2.5, -110), -- derrière le mur de graffitis
			V(0, 0.4 + 2.5, -80), -- arrière-cour de l'appart
			V(XT + 14, T + 2.5, -230), -- au bout de la rue des Lilas
			V(-XT - 14, T + 2.5, 140), -- au sud de l'avenue
			V(150, T + 2.5, -16), -- loin sur la rue principale
			V(-150, T + 2.5, 16),
			V(XT - 14, T + 2.5, 100),
		}
	do
		table.insert(
			idees,
			P({ Nom = "IdeePos", Taille = V(1, 1, 1), Pos = p, Parent = racine, Transparence = 1, Collision = false })
		)
	end

	local chatPerdu = chat(racine)
	chatPerdu:PivotTo(CFrame.new(0, -50, 0))
	local veloVole = velo(racine)
	veloVole:PivotTo(CFrame.new(0, -50, 0))

	return {
		Idees = idees,
		Chat = chatPerdu,
		Velo = veloVole,
		CachettesChat = {
			CFrame.new(-150, T, -186) * ry(30), -- aire de jeux
			CFrame.new(-26, 0.4, -84) * ry(-60), -- arrière-cour
			CFrame.new(XT + 30, T, -150) * ry(120), -- jardin d'une maison
		},
		CachettesVelo = {
			CFrame.new(-38, T, -104) * ry(90), -- derrière le mur de graffitis
			CFrame.new(XT - 14, T, 150) * ry(10), -- au bout de la rue des Lilas, côté sud
			CFrame.new(-196, T, -64) * ry(45), -- coin du parc
		},
	}, {
		Barista = barista,
		Agente = agente,
		Maisons = maisons,
		Parc = reperesParc,
		Arcade = repereArcade,
		Glycines = glycines * CFrame.new(-6, 3, 4) * ry(180),
	}
end

return Quartiers
