--!strict
-- La rue et le quartier : route, trottoirs, passage piéton, feux, lampadaires, arbres,
-- mobilier urbain, voitures garées, et les immeubles voisins avec leurs commerces.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Voiture = require(ReplicatedStorage.Shared.Voiture)
local Lieux = require(ReplicatedStorage.Shared.Lieux)

local P = Outils.P
local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

local Ville = {}

local hasard = Random.new(2026)
local racine: Folder

local TROTTOIR = Lieux.HauteurTrottoir
local LONGUEUR = 560 -- longueur de la rue

-- Deux rues transversales coupent la rue principale en x = ±70 (chaussée de 20, trottoirs de 8)
Ville.XTransversale = 70
local SEGMENTS = { { -380, -80 }, { -60, 60 }, { 80, 380 } }

-- vrai si x est dans un carrefour (rien à poser là : lampadaire, arbre, voiture garée…)
local function carrefour(x: number, marge: number?): boolean
	local ecart = math.abs(math.abs(x) - Ville.XTransversale)
	return ecart < 10 + (marge or 6)
end
Ville.Carrefour = carrefour

-- ---------------------------------------------------------------- sol, route, trottoirs

local function sol()
	local d = Outils.Dossier("Rue", racine)
	P({
		Nom = "Terrain",
		Taille = V(1400, 2, 1400),
		Pos = V(0, -1.05, 0),
		Couleur = RGB(88, 110, 70),
		Mat = M.Grass,
		Parent = d,
	})
	P({
		Nom = "Route",
		Taille = V(LONGUEUR + 200, 1, 24),
		Pos = V(0, -0.5, 0),
		Couleur = RGB(52, 52, 56),
		Mat = M.Asphalt,
		Parent = d,
	})

	-- marquages : ligne centrale en pointillés, lignes de rive, places de parking
	for x = -LONGUEUR / 2, LONGUEUR / 2, 10 do
		if math.abs(x) > 6 then
			P({
				Nom = "LigneCentrale",
				Taille = V(5, 0.04, 0.35),
				Pos = V(x, 0.02, 0),
				Couleur = RGB(235, 235, 228),
				Parent = d,
				Collision = false,
			})
		end
	end
	for _, z in { -8, 8 } do
		P({
			Nom = "LigneRive",
			Taille = V(LONGUEUR, 0.04, 0.3),
			Pos = V(0, 0.02, z),
			Couleur = RGB(235, 235, 228),
			Parent = d,
			Collision = false,
		})
	end
	-- passage piéton (bandes parallèles à la route)
	for i = 0, 10 do
		P({
			Nom = "PassagePieton",
			Taille = V(7, 0.05, 1.1),
			Pos = V(Lieux.Passage, 0.03, -11 + i * 2.2),
			Couleur = RGB(245, 245, 245),
			Parent = d,
			Collision = false,
		})
	end
	-- lignes d'arrêt
	P({
		Nom = "LigneArret",
		Taille = V(0.6, 0.05, 8),
		Pos = V(-5.5, 0.03, -4),
		Couleur = RGB(245, 245, 245),
		Parent = d,
		Collision = false,
	})
	P({
		Nom = "LigneArret",
		Taille = V(0.6, 0.05, 8),
		Pos = V(5.5, 0.03, 4),
		Couleur = RGB(245, 245, 245),
		Parent = d,
		Collision = false,
	})

	for _, cote in { -1, 1 } do
		local zBord = 12 * cote
		local zCentre = 17 * cote
		-- le trottoir est coupé aux deux rues transversales (x = ±70)
		for _, segment in SEGMENTS do
			local x0, x1 = segment[1], segment[2]
			P({
				Nom = "Trottoir",
				Taille = V(x1 - x0, TROTTOIR, 10),
				Pos = V((x0 + x1) / 2, TROTTOIR / 2, zCentre),
				Couleur = RGB(178, 176, 170),
				Mat = M.Pavement,
				Parent = d,
			})
			P({
				Nom = "Bordure",
				Taille = V(x1 - x0, TROTTOIR + 0.05, 0.6),
				Pos = V((x0 + x1) / 2, TROTTOIR / 2 + 0.02, zBord + 0.3 * cote),
				Couleur = RGB(150, 150, 148),
				Mat = M.Concrete,
				Parent = d,
			})
		end
		for _, xc in { -Ville.XTransversale, Ville.XTransversale } do
			P({
				Nom = "Carrefour",
				Taille = V(20, 1, 10),
				Pos = V(xc, -0.5, zCentre),
				Couleur = RGB(52, 52, 56),
				Mat = M.Asphalt,
				Parent = d,
			})
			-- passage piéton sur la rue principale, devant le carrefour
			for i = 0, 10 do
				P({
					Nom = "PassagePieton",
					Taille = V(1.1, 0.05, 7),
					Pos = V(xc - 11 + i * 2.2, 0.03, 18.5 * cote),
					Couleur = RGB(245, 245, 245),
					Parent = d,
					Collision = false,
				})
			end
		end
		-- joints de dalles
		for x = -LONGUEUR / 2, LONGUEUR / 2, 6 do
			if carrefour(x, 0) then
				continue
			end
			P({
				Nom = "Joint",
				Taille = V(0.08, 0.02, 9.4),
				Pos = V(x, TROTTOIR + 0.005, zCentre + 0.3 * cote),
				Couleur = RGB(150, 148, 142),
				Parent = d,
				Collision = false,
				Ombre = false,
			})
		end
		-- bateau devant le passage piéton
		P({
			Nom = "Bateau",
			Taille = V(7, 0.1, 1.2),
			Pos = V(Lieux.Passage, TROTTOIR - 0.05, zBord + 0.6 * cote),
			Couleur = RGB(200, 60, 60),
			Mat = M.Concrete,
			Parent = d,
		})
	end
end

-- ---------------------------------------------------------------- mobilier urbain

local function lampadaire(parent: Instance, x: number, cote: number)
	local m = Outils.Modele("Lampadaire", parent)
	local z = 12.9 * cote
	local base = CFrame.new(x, TROTTOIR, z)
	local versRoute = -cote
	Outils.Cylindre(base, m, "Mat", 15, 0.45, V(0, 7.5, 0), RGB(45, 48, 52), M.Metal)
	Outils.Cylindre(base, m, "Pied", 1.2, 0.8, V(0, 0.6, 0), RGB(45, 48, 52), M.Metal)
	P({
		Nom = "Bras",
		Taille = V(0.3, 0.3, 3.2),
		CF = base * CFrame.new(0, 14.8, 1.4 * versRoute),
		Couleur = RGB(45, 48, 52),
		Mat = M.Metal,
		Parent = m,
	})
	local tete = P({
		Nom = "Tete",
		Taille = V(1.6, 0.5, 2.4),
		CF = base * CFrame.new(0, 14.6, 2.9 * versRoute),
		Couleur = RGB(40, 42, 46),
		Mat = M.Metal,
		Parent = m,
	})
	local ampoule = P({
		Nom = "Ampoule",
		Taille = V(1.3, 0.1, 2.0),
		CF = tete.CFrame * CFrame.new(0, -0.28, 0),
		Couleur = RGB(255, 225, 170),
		Mat = M.SmoothPlastic,
		Parent = m,
	})
	CollectionService:AddTag(ampoule, "NeonNocturne")
	local l = Outils.Lumiere(ampoule, "Spot", RGB(255, 215, 160), 30, 2.2, Enum.NormalId.Bottom, 110, math.abs(x) < 40)
	Outils.Nocturne(l)
end

local function arbre(parent: Instance, x: number, z: number, taille: number)
	local m = Outils.Modele("Arbre", parent)
	local base = CFrame.new(x, TROTTOIR, z)
	P({
		Nom = "Grille",
		Taille = V(3.2, 0.06, 3.2),
		CF = base * CFrame.new(0, 0.03, 0),
		Couleur = RGB(40, 40, 42),
		Mat = M.DiamondPlate,
		Parent = m,
	})
	Outils.Cylindre(base, m, "Tronc", 7 * taille, 0.9 * taille, V(0, 3.5 * taille, 0), RGB(95, 72, 52), M.Wood)
	Outils.Cylindre(base, m, "Branche", 3 * taille, 0.45 * taille, V(0.8, 7 * taille, 0), RGB(95, 72, 52), M.Wood)
	local verts = { RGB(70, 120, 55), RGB(85, 135, 60), RGB(60, 110, 50) }
	local boules =
		{ V(0, 9.5, 0), V(2, 8.5, 1), V(-1.8, 8.8, -0.8), V(0.6, 11, -1.2), V(-0.8, 10.5, 1.6), V(1.5, 10.2, -1.6) }
	for i, p in boules do
		Outils.Boule(base, m, "Feuillage", (4.2 + (i % 3)) * taille, p * taille, verts[i % 3 + 1], M.LeafyGrass)
	end
end

local function banc(parent: Instance, x: number, cote: number)
	local m = Outils.Modele("Banc", parent)
	local base = CFrame.new(x, TROTTOIR, 20.5 * cote) * CFrame.Angles(0, if cote > 0 then 0 else math.pi, 0)
	local bois = RGB(150, 105, 65)
	for i = 0, 2 do
		Outils.L(base, m, "Latte", V(5, 0.15, 0.45), V(0, 1.6, -0.5 + i * 0.5), bois, M.Wood)
	end
	for i = 0, 1 do
		Outils.L(
			base,
			m,
			"Dossier",
			V(5, 0.45, 0.15),
			V(0, 2.3 + i * 0.55, -0.85),
			bois,
			M.Wood,
			CFrame.Angles(math.rad(-10), 0, 0)
		)
	end
	for _, xx in { -2.1, 2.1 } do
		Outils.L(base, m, "PiedBanc", V(0.2, 1.6, 1.6), V(xx, 0.8, -0.2), RGB(40, 40, 44), M.Metal)
	end
	-- poubelle à côté
	Outils.Cylindre(base, m, "Poubelle", 2.6, 1.4, V(3.6, 1.3, 0), RGB(40, 90, 60), M.Metal)
	Outils.Cylindre(base, m, "Couvercle", 0.2, 1.5, V(3.6, 2.65, 0), RGB(30, 70, 45), M.Metal)
end

local function feu(parent: Instance, x: number, cote: number, sens: string)
	local m = Outils.Modele("FeuTricolore", parent)
	local base = CFrame.new(x, TROTTOIR, 12.8 * cote)
	Outils.Cylindre(base, m, "Mat", 9, 0.35, V(0, 4.5, 0), RGB(45, 48, 52), M.Metal)
	-- le boîtier regarde les voitures qui arrivent
	local regard = if sens == "Est" then CFrame.Angles(0, math.rad(90), 0) else CFrame.Angles(0, math.rad(-90), 0)
	local boitier = base * CFrame.new(0, 8, 0) * regard
	P({ Nom = "Boitier", Taille = V(1.1, 3.0, 0.9), CF = boitier, Couleur = RGB(30, 32, 35), Mat = M.Metal, Parent = m })
	local couleurs = { Rouge = RGB(255, 40, 40), Orange = RGB(255, 170, 30), Vert = RGB(40, 230, 90) }
	for i, nom in { "Rouge", "Orange", "Vert" } do
		local lampe = P({
			Nom = nom,
			Taille = V(0.7, 0.7, 0.2),
			CF = boitier * CFrame.new(0, 1.0 - (i - 1) * 0.95, -0.5),
			Couleur = couleurs[nom]:Lerp(Color3.new(0, 0, 0), 0.75),
			Mat = M.SmoothPlastic,
			Parent = m,
			Forme = Enum.PartType.Cylinder,
		})
		lampe.CFrame = lampe.CFrame * CFrame.Angles(0, math.rad(90), 0)
		lampe:SetAttribute("Couleur", couleurs[nom])
		local l = Outils.Lumiere(lampe, "Point", couleurs[nom], 6, 1, nil, nil, false)
		l.Enabled = false
	end
	m:SetAttribute("Sens", sens)
	CollectionService:AddTag(m, "FeuTricolore")
end

local function abribus(parent: Instance, x: number)
	local m = Outils.Modele("Abribus", parent)
	local base = CFrame.new(x, TROTTOIR, 19)
	Outils.L(base, m, "Toit", V(10, 0.3, 4), V(0, 8, 0), RGB(50, 55, 60), M.Metal)
	local fond = Outils.L(base, m, "Fond", V(10, 6.5, 0.15), V(0, 4.3, 1.9), RGB(180, 210, 230), M.Glass)
	fond.Transparency = 0.6
	for _, xx in { -4.9, 4.9 } do
		Outils.L(base, m, "Poteau", V(0.25, 8, 0.25), V(xx, 4, 1.9), RGB(50, 55, 60), M.Metal)
		Outils.L(base, m, "Poteau", V(0.25, 8, 0.25), V(xx, 4, -1.9), RGB(50, 55, 60), M.Metal)
	end
	Outils.L(base, m, "Banc", V(6, 0.3, 1.2), V(0, 1.6, 1.2), RGB(160, 160, 165), M.Metal)
	local pub = Outils.L(base, m, "Affiche", V(0.2, 5.5, 3.4), V(4.7, 4, 0), RGB(255, 255, 255), M.Neon)
	Outils.Texte(
		pub,
		Enum.NormalId.Left,
		"ÉLECTRO\nCOMPTOIR\n\nLe setup\nde tes rêves\nen face de\nchez toi",
		RGB(30, 30, 50),
		Enum.Font.GothamBlack,
		RGB(120, 220, 255)
	)
	local panneau = Outils.L(base, m, "Panneau", V(2, 1, 0.2), V(-5.6, 7.6, -1.6), RGB(30, 90, 170), M.SmoothPlastic)
	Outils.Texte(panneau, Enum.NormalId.Front, "Arrêt Les Tilleuls", RGB(255, 255, 255))
end

local function mobilier()
	local d = Outils.Dossier("Mobilier", racine)
	for x = -LONGUEUR / 2 + 10, LONGUEUR / 2 - 10, 26 do
		if not carrefour(x) then
			lampadaire(d, x, -1)
		end
		if not carrefour(x + 13) then
			lampadaire(d, x + 13, 1)
		end
	end
	for x = -LONGUEUR / 2 + 20, LONGUEUR / 2 - 20, 26 do
		if math.abs(x - 0) > 14 and not carrefour(x + 6) and not carrefour(x - 6) then
			arbre(d, x + 6, -14.6, 0.9 + hasard:NextNumber() * 0.25)
			arbre(d, x - 6, 14.6, 0.9 + hasard:NextNumber() * 0.25)
		end
	end
	for _, x in { -46, 34, 88, -98 } do
		banc(d, x, -1)
		banc(d, x + 18, 1)
	end
	feu(d, -7.5, -1, "Est")
	feu(d, 7.5, 1, "Ouest")
	abribus(d, -42)

	-- potelets au bord du passage piéton
	for _, cote in { -1, 1 } do
		for _, x in { -4.5, 4.5 } do
			Outils.Cylindre(
				CFrame.new(x, TROTTOIR, 12.9 * cote),
				d,
				"Potelet",
				2.6,
				0.35,
				V(0, 1.3, 0),
				RGB(60, 60, 65),
				M.Metal
			)
		end
	end
	-- boîte aux lettres jaune et borne incendie
	local boite = P({
		Nom = "BoiteAuxLettres",
		Taille = V(1.4, 2.4, 1.2),
		Pos = V(-12, TROTTOIR + 2.6, -20.8),
		Couleur = RGB(240, 200, 40),
		Mat = M.Metal,
		Parent = d,
	})
	P({
		Nom = "PiedBoite",
		Taille = V(0.3, 1.4, 0.3),
		Pos = V(-12, TROTTOIR + 0.7, -20.8),
		Couleur = RGB(60, 60, 65),
		Mat = M.Metal,
		Parent = d,
	})
	Outils.Texte(boite, Enum.NormalId.Back, "LETTRES", RGB(40, 60, 140))
	Outils.Cylindre(CFrame.new(16, TROTTOIR, 13.4), d, "Borne", 2.2, 0.8, V(0, 1.1, 0), RGB(190, 30, 30), M.Metal)
end

-- ---------------------------------------------------------------- voitures garées

local function voituresGarees()
	local d = Outils.Dossier("VoituresGarees", racine)
	local genres: { any } = { "Citadine", "Berline", "Citadine", "Berline" }
	for _, cote in { -1, 1 } do
		local x = -LONGUEUR / 2 + 20
		while x < LONGUEUR / 2 - 20 do
			local loin = math.abs(x) > 24 and not carrefour(x, 10)
			if loin and hasard:NextNumber() < 0.55 then
				local genre = genres[hasard:NextInteger(1, #genres)]
				local couleur = Voiture.Couleurs[hasard:NextInteger(1, #Voiture.Couleurs)]
				local v = Voiture.Construire(genre, couleur)
				v.Name = "VoitureGaree"
				-- face vers +X côté nord, vers -X côté sud (sens de circulation)
				local yaw = if cote < 0 then math.rad(90) else math.rad(-90)
				v:PivotTo(CFrame.new(x, 0, 10.2 * cote) * CFrame.Angles(0, yaw, 0))
				v.Parent = d
			end
			x += 15
		end
	end
end

-- ---------------------------------------------------------------- immeubles

local COMMERCES: { { any } } = {
	{ "BOULANGERIE", RGB(190, 130, 60), RGB(255, 240, 210) },
	{ "PHARMACIE", RGB(40, 150, 80), RGB(255, 255, 255) },
	{ "PRESSING", RGB(60, 120, 190), RGB(255, 255, 255) },
	{ "FLEURISTE", RGB(200, 90, 140), RGB(255, 255, 255) },
	{ "LIBRAIRIE", RGB(120, 70, 50), RGB(255, 230, 190) },
	{ "COIFFURE", RGB(30, 30, 35), RGB(255, 200, 220) },
	{ "SUPÉRETTE", RGB(220, 70, 40), RGB(255, 255, 255) },
	{ "SNACK", RGB(230, 170, 40), RGB(40, 20, 10) },
	{ "OPTICIEN", RGB(60, 60, 140), RGB(255, 255, 255) },
}

local FACADES: { { any } } = {
	{ RGB(196, 160, 130), M.Brick },
	{ RGB(225, 215, 195), M.Plaster },
	{ RGB(170, 105, 85), M.Brick },
	{ RGB(205, 205, 200), M.Concrete },
	{ RGB(232, 222, 205), M.Limestone },
	{ RGB(150, 160, 170), M.Plaster },
	{ RGB(215, 185, 150), M.Sandstone },
}

function Ville.Fenetre(m: Model, repere: CFrame, x: number, y: number, l: number, h: number, nuit: boolean)
	local cadre = RGB(240, 238, 232)
	Outils.L(repere, m, "Appui", V(l + 0.6, 0.3, 0.6), V(x, y - h / 2 - 0.15, 0.3), cadre, M.Concrete)
	Outils.L(repere, m, "Linteau", V(l + 0.4, 0.4, 0.3), V(x, y + h / 2 + 0.2, 0.15), cadre, M.Concrete)
	-- vitre légèrement en avant du mur (sombre et réfléchissante le jour, éclairée la nuit)
	local vitre = Outils.L(repere, m, "Vitre", V(l - 0.2, h - 0.2, 0.06), V(x, y, 0.04), RGB(90, 110, 130), M.Glass)
	vitre.Reflectance = 0.2
	CollectionService:AddTag(vitre, "FenetreNuit")
	vitre:SetAttribute("Allumee", nuit)
	for _, dx in { -l / 2, l / 2 } do
		Outils.L(repere, m, "Montant", V(0.2, h, 0.16), V(x + dx, y, 0.08), cadre, M.SmoothPlastic)
	end
	Outils.L(repere, m, "Traverse", V(l, 0.2, 0.16), V(x, y - h / 2, 0.08), cadre, M.SmoothPlastic)
	Outils.L(repere, m, "Traverse", V(l, 0.2, 0.16), V(x, y + h / 2, 0.08), cadre, M.SmoothPlastic)
	Outils.L(repere, m, "Meneau", V(0.14, h, 0.14), V(x, y, 0.08), cadre, M.SmoothPlastic)
	Outils.L(repere, m, "Croisillon", V(l, 0.12, 0.14), V(x, y + h / 6, 0.08), cadre, M.SmoothPlastic)
end

-- Immeuble générique. repere : centre bas de la façade, +Z = vers la rue.
function Ville.Immeuble(
	parent: Instance,
	repere: CFrame,
	largeur: number,
	profondeur: number,
	etages: number,
	couleur: Color3,
	mat: Enum.Material,
	commerce: { any }?,
	rdcPlein: boolean?
)
	local m = Outils.Modele("Immeuble", parent)
	local hRdc = 13
	local hEtage = 10
	local hauteur = hRdc + etages * hEtage
	Outils.L(repere, m, "Corps", V(largeur, hauteur, profondeur), V(0, hauteur / 2, -profondeur / 2), couleur, mat)
	-- soubassement et corniche
	Outils.L(repere, m, "Soubassement", V(largeur + 0.2, 1.2, 0.4), V(0, 0.6, 0.1), RGB(120, 115, 110), M.Granite)
	Outils.L(repere, m, "Corniche", V(largeur + 1, 0.8, 1.2), V(0, hauteur + 0.2, 0.3), RGB(225, 220, 210), M.Concrete)
	Outils.L(repere, m, "Bandeau", V(largeur + 0.4, 0.6, 0.5), V(0, hRdc, 0.2), RGB(225, 220, 210), M.Concrete)
	-- toit : acrotère, clim, antenne
	Outils.L(repere, m, "Acrotere", V(largeur, 1.4, 0.5), V(0, hauteur + 1.3, 0), couleur, mat)
	if largeur > 16 then
		Outils.L(
			repere,
			m,
			"Clim",
			V(3, 2, 2.5),
			V(largeur / 4, hauteur + 1, -profondeur / 2),
			RGB(190, 190, 195),
			M.Metal
		)
		Outils.L(
			repere,
			m,
			"Antenne",
			V(0.2, 5, 0.2),
			V(-largeur / 4, hauteur + 2.5, -profondeur / 3),
			RGB(80, 80, 85),
			M.Metal
		)
	end

	-- fenêtres des étages
	local colonnes = math.max(2, math.floor((largeur - 4) / 6))
	local pas = (largeur - 4) / colonnes
	for etage = 0, etages - 1 do
		local y = hRdc + etage * hEtage + 5.5
		for c = 0, colonnes - 1 do
			local x = -largeur / 2 + 2 + pas * (c + 0.5)
			Ville.Fenetre(m, repere, x, y, 3.2, 5, hasard:NextNumber() < 0.45)
		end
		-- balcons un étage sur deux
		if etage % 2 == 1 then
			Outils.L(
				repere,
				m,
				"Balcon",
				V(largeur * 0.6, 0.4, 2.4),
				V(0, y - 2.8, 1.2),
				RGB(200, 200, 200),
				M.Concrete
			)
			Outils.L(
				repere,
				m,
				"GardeCorps",
				V(largeur * 0.6, 2.4, 0.15),
				V(0, y - 1.5, 2.35),
				RGB(40, 40, 45),
				M.Metal
			).Transparency =
				0.2
		end
	end

	if rdcPlein then
		return m
	end
	-- rez-de-chaussée : commerce ou porte d'immeuble
	if commerce then
		local vitrine =
			Outils.L(repere, m, "Vitrine", V(largeur - 6, 8, 0.2), V(-1, 4.6, 0.05), RGB(150, 180, 200), M.Glass)
		vitrine.Transparency = 0.3
		vitrine.Reflectance = 0.15
		local interieur = Outils.L(
			repere,
			m,
			"Interieur",
			V(largeur - 6.4, 7.6, 0.1),
			V(-1, 4.6, -2),
			RGB(255, 230, 190),
			M.SmoothPlastic
		)
		interieur.Name = "InterieurBoutique"
		Outils.L(repere, m, "Encadrement", V(largeur - 5.4, 0.5, 0.35), V(-1, 8.8, 0.1), RGB(40, 40, 45), M.Metal)
		local enseigne = Outils.L(
			repere,
			m,
			"Enseigne",
			V(math.min(largeur - 6, 16), 2, 0.4),
			V(-1, 10.6, 0.3),
			commerce[2],
			M.SmoothPlastic
		)
		Outils.Texte(enseigne, Enum.NormalId.Front, commerce[1], commerce[3], Enum.Font.GothamBlack)
		-- store banne rayé
		local banne = Outils.Coin({
			Nom = "Store",
			Taille = V(largeur - 5, 1.6, 3.2),
			CF = repere * CFrame.new(-1, 9.4, 1.7) * CFrame.Angles(0, math.rad(180), 0),
			Couleur = commerce[2],
			Mat = M.Fabric,
			Parent = m,
		})
		banne.Name = "Store"
		Outils.L(repere, m, "PorteBoutique", V(3, 8, 0.3), V(largeur / 2 - 2.5, 4, 0.05), RGB(60, 50, 45), M.Wood)
	else
		Outils.L(repere, m, "PorteImmeuble", V(4, 8.5, 0.4), V(0, 4.25, 0.05), RGB(70, 50, 40), M.Wood)
		Outils.L(repere, m, "Marquise", V(6, 0.4, 2.4), V(0, 9.2, 1.2), RGB(40, 40, 45), M.Metal)
		for _, x in { -largeur / 4 - 2, largeur / 4 + 2 } do
			Ville.Fenetre(m, repere, x, 6, 3.4, 5, hasard:NextNumber() < 0.5)
		end
	end
	return m
end

local function quartier()
	local d = Outils.Dossier("Immeubles", racine)
	local nCommerce = 0
	for _, cote in { -1, 1 } do
		for _, sens in { -1, 1 } do
			local x = if cote < 0 then 25.5 else 23.5 -- bord de l'immeuble de l'appart / du magasin
			if cote < 0 and sens > 0 then
				x = 51 -- le Café des Créateurs occupe le début (voir Quartiers)
			elseif cote > 0 and sens > 0 then
				x = 23.5
			end
			while x < LONGUEUR / 2 - 10 do
				local largeur = hasard:NextInteger(20, 30)
				-- on laisse la place à la rue transversale (de 52 à 88)
				if x >= 52 - 1 and x < 88 then
					x = 88
					if cote > 0 and sens > 0 then
						x = 120 -- le commissariat occupe le coin (voir Quartiers)
					end
					continue
				end
				if x + largeur > 52 and x < 52 then
					largeur = 52 - x
					if largeur < 12 then
						x = 88
						continue
					end
				end
				local centre = (x + largeur / 2) * sens
				local facade = FACADES[hasard:NextInteger(1, #FACADES)]
				local etages = hasard:NextInteger(2, 5)
				local commerce = nil
				if hasard:NextNumber() < 0.6 then
					nCommerce += 1
					commerce = COMMERCES[nCommerce % #COMMERCES + 1]
				end
				local repere = if cote < 0
					then CFrame.new(centre, TROTTOIR, -22)
					else CFrame.new(centre, TROTTOIR, 22) * CFrame.Angles(0, math.pi, 0)
				Ville.Immeuble(d, repere, largeur, 30, etages, facade[1], facade[2], commerce)
				x += largeur + hasard:NextInteger(0, 1) * 4
			end
		end
	end

	-- Arrière-cour derrière l'immeuble de l'appart : pelouse, arbres, palissade
	local cour = Outils.Dossier("Cour", racine)
	P({
		Nom = "Pelouse",
		Taille = V(60, 0.4, 30),
		Pos = V(0, 0.2, -71),
		Couleur = RGB(90, 140, 70),
		Mat = M.Grass,
		Parent = cour,
	})
	for i = 0, 6 do
		P({
			Nom = "Palissade",
			Taille = V(8.2, 6, 0.4),
			Pos = V(-24 + i * 8, 3, -86),
			Couleur = RGB(150, 110, 75),
			Mat = M.WoodPlanks,
			Parent = cour,
		})
	end
	for _, p in { V(-28, 0, -66), V(-30, 0, -78), V(-14, 0, -80), V(18, 0, -70), V(26, 0, -80) } do
		arbre(cour, p.X, p.Z, 1.2)
	end
	Ville.Immeuble(
		cour,
		CFrame.new(0, 0, -88) * CFrame.Angles(0, 0, 0),
		80,
		20,
		3,
		RGB(200, 190, 175),
		M.Plaster,
		nil,
		true
	)
end

function Ville.Construire(parent: Instance)
	racine = Outils.Dossier("Ville", parent)
	sol()
	mobilier()
	voituresGarees()
	quartier()
end

return Ville
