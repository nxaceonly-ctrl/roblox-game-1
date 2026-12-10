--!strict
-- L'immeuble « Résidence des Tilleuls » et l'appart hérité au rez-de-chaussée :
-- entrée, salon, coin setup, cuisine, salle de bain, chambre, débarras (futur studio).
-- Au départ, l'appart est presque vide : les meubles et le setup s'ajoutent avec les achats.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Ville = require(script.Parent.Ville)

local P = Outils.P
local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

local Appart = {}

local SOL = Lieux.SolAppart -- 1.2
local PLAFOND = SOL + Lieux.HauteurPlafond -- 13.2
local HAUT = PLAFOND + 3 * 10 + 1 -- toit de l'immeuble
local Z0 = -39 -- z monde du centre de l'appart

local BRIQUE = RGB(176, 112, 88)
local PLATRE = RGB(236, 232, 224)
local PLATRE_CHAMBRE = RGB(214, 224, 232)
local BLANC = RGB(242, 242, 240)
local INOX = RGB(190, 192, 196)
local NOIR = RGB(25, 25, 28)

local racine: Folder

-- position monde depuis le repère de l'appart
local function A(x: number, y: number, z: number): Vector3
	return V(x, SOL + y, Z0 + z)
end

local function b(
	nom: string,
	taille: Vector3,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?,
	parent: Instance?,
	rot: CFrame?
): Part
	return P({
		Nom = nom,
		Taille = taille,
		CF = CFrame.new(pos) * (rot or CFrame.identity),
		Couleur = couleur,
		Mat = mat,
		Parent = parent or racine,
	})
end

-- ---------------------------------------------------------------- fenêtres et portes

-- Fenêtre posée dans une ouverture. axe : "X" (mur le long de X) ou "Z". fixe : coordonnée du plan du mur.
-- interieur : +1 ou -1, côté de la pièce.
local function fenetre(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	bas: number,
	haut: number,
	interieur: number,
	rideaux: Color3?
)
	local l = a - de
	local h = haut - bas
	local c = (de + a) / 2
	local yc = (bas + haut) / 2
	local function pos(le: number, y: number, prof: number): Vector3
		if axe == "X" then
			return V(le, y, fixe + prof * interieur)
		end
		return V(fixe + prof * interieur, y, le)
	end
	local function taille(le: number, y: number, prof: number): Vector3
		if axe == "X" then
			return V(le, y, prof)
		end
		return V(prof, y, le)
	end
	local cadre = RGB(248, 248, 246)
	-- dormant
	b("Dormant", taille(l, 0.25, 1.0), pos(c, bas + 0.12, 0), cadre, M.SmoothPlastic, parent)
	b("Dormant", taille(l, 0.25, 1.0), pos(c, haut - 0.12, 0), cadre, M.SmoothPlastic, parent)
	b("Dormant", taille(0.25, h, 1.0), pos(de + 0.12, yc, 0), cadre, M.SmoothPlastic, parent)
	b("Dormant", taille(0.25, h, 1.0), pos(a - 0.12, yc, 0), cadre, M.SmoothPlastic, parent)
	b("Meneau", taille(0.2, h, 0.3), pos(c, yc, 0), cadre, M.SmoothPlastic, parent)
	local vitre = b("Vitre", taille(l - 0.3, h - 0.3, 0.08), pos(c, yc, -0.1), RGB(190, 215, 230), M.Glass, parent)
	vitre.Transparency = 0.82
	vitre.Reflectance = 0.05
	-- appui intérieur
	b("Appui", taille(l + 0.6, 0.15, 0.9), pos(c, bas - 0.05, 0.7), RGB(230, 228, 222), M.Marble, parent)
	if rideaux then
		for _, cote in { -1, 1 } do
			local x = if cote < 0 then de - 0.4 else a + 0.4
			local r = b("Rideau", taille(1.3, h + 1.4, 0.15), pos(x, yc + 0.3, 0.9), rideaux, M.Fabric, parent)
			r.Name = "Rideau"
		end
		b("Tringle", taille(l + 3.6, 0.1, 0.1), pos(c, haut + 1.0, 0.9), NOIR, M.Metal, parent)
	end
end

local function chambranle(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	bas: number,
	haut: number,
	epaisseur: number
)
	local function t(le: number, y: number): Vector3
		return if axe == "X" then V(le, y, epaisseur + 0.2) else V(epaisseur + 0.2, y, le)
	end
	local function p(le: number, y: number): Vector3
		return if axe == "X" then V(le, y, fixe) else V(fixe, y, le)
	end
	b("Chambranle", t(0.3, haut - bas), p(de - 0.15, (bas + haut) / 2), BLANC, M.Wood, parent)
	b("Chambranle", t(0.3, haut - bas), p(a + 0.15, (bas + haut) / 2), BLANC, M.Wood, parent)
	b("Chambranle", t(a - de + 0.6, 0.3), p((de + a) / 2, haut + 0.15), BLANC, M.Wood, parent)
end

-- Porte intérieure ouverte, plaquée contre le mur
local function porteOuverte(parent: Instance, charniere: Vector3, angle: number, largeur: number)
	local cf = CFrame.new(charniere) * CFrame.Angles(0, math.rad(angle), 0)
	local battant = P({
		Nom = "Battant",
		Taille = V(largeur, 7.5, 0.25),
		CF = cf * CFrame.new(largeur / 2, 3.75, 0),
		Couleur = BLANC,
		Mat = M.Wood,
		Parent = parent,
	})
	P({
		Nom = "Poignee",
		Taille = V(0.5, 0.1, 0.5),
		CF = battant.CFrame * CFrame.new(largeur / 2 - 0.4, 0, 0),
		Couleur = INOX,
		Mat = M.Metal,
		Parent = parent,
	})
end

-- ---------------------------------------------------------------- structure

local function structure()
	local d = Outils.Dossier("Structure", racine)

	-- dalle et fondations
	b("Dalle", V(48, SOL, 34), V(0, SOL / 2, -39), RGB(120, 120, 120), M.Concrete, d)
	b("Parquet", V(46, 0.05, 32), A(0, 0.025, 0), RGB(170, 128, 88), M.WoodPlanks, d)
	-- carrelage cuisine et salle de bain
	b("CarrelageCuisine", V(11.3, 0.07, 14), A(7.65, 0.035, 9), RGB(220, 218, 212), M.CeramicTiles, d)
	b("CarrelageSdb", V(9.25, 0.07, 13.75), A(18.37, 0.035, 9.12), RGB(170, 190, 200), M.CeramicTiles, d)
	-- plafond
	b("Plafond", V(46, 0.6, 32), A(0, 12.3, 0), RGB(245, 245, 242), M.Plaster, d)

	-- Façade (côté rue) : brique dehors, plâtre dedans, avec porte et fenêtres
	local ouverturesFacade = {
		{ De = -2.25, A = 2.25, Bas = SOL, Haut = SOL + 7.8 },
		{ De = -19, A = -14, Bas = SOL + 3.3, Haut = SOL + 9.6 },
		{ De = -10.5, A = -5.5, Bas = SOL + 3.3, Haut = SOL + 9.6 },
		{ De = 5, A = 10, Bas = SOL + 4.3, Haut = SOL + 9.6 },
		{ De = 18.5, A = 21.5, Bas = SOL + 7, Haut = SOL + 9.6 },
	}
	Outils.Mur(d, "FacadeBrique", "X", -22.3, -24, 24, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesFacade)
	Outils.Mur(d, "FacadePlatre", "X", -22.8, -23, 23, SOL, PLAFOND, 0.4, PLATRE, M.Plaster, ouverturesFacade)

	-- Mur du fond (cour)
	local ouverturesFond = { { De = 11, A = 19, Bas = SOL + 3.3, Haut = SOL + 9.6 } }
	Outils.Mur(d, "FondBrique", "X", -55.7, -24, 24, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesFond)
	Outils.Mur(d, "FondPlatre", "X", -55.2, -23, 23, SOL, PLAFOND, 0.4, PLATRE, M.Plaster, ouverturesFond)

	-- Mur de gauche (fenêtre au-dessus du bureau)
	local ouverturesGauche = { { De = -53, A = -47, Bas = SOL + 7, Haut = SOL + 11 } }
	Outils.Mur(d, "GaucheBrique", "Z", -23.7, -56, -22, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesGauche)
	Outils.Mur(d, "GauchePlatre", "Z", -23.2, -55.4, -22.6, SOL, PLAFOND, 0.4, PLATRE, M.Plaster, ouverturesGauche)

	-- Mur de droite (fenêtre de la chambre)
	local ouverturesDroite = { { De = -50, A = -45, Bas = SOL + 3.3, Haut = SOL + 9.6 } }
	Outils.Mur(d, "DroiteBrique", "Z", 23.7, -56, -22, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesDroite)
	Outils.Mur(d, "DroitePlatre", "Z", 23.2, -55.4, -22.6, SOL, PLAFOND, 0.4, PLATRE, M.Plaster, ouverturesDroite)

	-- Dalle des étages et toit
	b("DalleEtages", V(48, HAUT - PLAFOND - 1, 34), V(0, (PLAFOND + 0.6 + HAUT - 1) / 2 + 0.3, -39), BRIQUE, M.Brick, d)
	b("Toit", V(49, 1, 35), V(0, HAUT + 0.5, -39), RGB(70, 70, 75), M.Slate, d)
	b("Acrotere", V(49, 1.6, 0.6), V(0, HAUT + 1.3, -21.9), BRIQUE, M.Brick, d)
	b("Corniche", V(49, 0.8, 1.4), V(0, HAUT - 0.2, -21.6), RGB(225, 220, 210), M.Concrete, d)
	b("Bandeau", V(48.6, 0.6, 0.6), V(0, PLAFOND + 0.6, -21.8), RGB(225, 220, 210), M.Concrete, d)
	b("Soubassement", V(48.4, SOL + 0.6, 0.4), V(0, (SOL + 0.6) / 2, -21.85), RGB(110, 105, 100), M.Granite, d)

	-- Fenêtres des étages (décor, allumées la nuit au hasard)
	local etages = Outils.Modele("Etages", d)
	local repere = CFrame.new(0, 0, -22)
	local hasard = Random.new(12)
	for etage = 0, 2 do
		local y = PLAFOND + 1 + etage * 10 + 5
		for _, x in { -18, -10, -2, 6, 14, 20 } do
			Ville.Fenetre(etages, repere, x, y, 3.2, 5, hasard:NextNumber() < 0.5)
		end
		if etage == 1 then
			b("Balcon", V(14, 0.4, 2.4), V(-6, y - 2.8, -20.8), RGB(205, 205, 200), M.Concrete, d)
			local gc = b("GardeCorps", V(14, 2.4, 0.15), V(-6, y - 1.5, -19.65), NOIR, M.Metal, d)
			gc.Transparency = 0.2
			b("Jardiniere", V(3, 1, 1), V(-11, y - 2.1, -20.2), RGB(170, 90, 60), M.Slate, d)
		end
	end

	-- Fenêtres de l'appart
	fenetre(d, "X", -22.8, -19, -14, SOL + 3.3, SOL + 9.6, -1, RGB(200, 185, 150))
	fenetre(d, "X", -22.8, -10.5, -5.5, SOL + 3.3, SOL + 9.6, -1, RGB(200, 185, 150))
	fenetre(d, "X", -22.8, 5, 10, SOL + 4.3, SOL + 9.6, -1)
	fenetre(d, "X", -22.8, 18.5, 21.5, SOL + 7, SOL + 9.6, -1)
	fenetre(d, "X", -55.2, 11, 19, SOL + 3.3, SOL + 9.6, 1, RGB(90, 110, 150))
	fenetre(d, "Z", -23.2, -53, -47, SOL + 7, SOL + 11, 1)
	fenetre(d, "Z", 23.2, -50, -45, SOL + 3.3, SOL + 9.6, -1, RGB(90, 110, 150))

	-- Radiateurs sous les fenêtres du salon
	for _, x in { -16.5, -8 } do
		local r = b("Radiateur", V(4, 2, 0.4), A(x, 1.6, 15.5), BLANC, M.Metal, d)
		for i = -4, 4 do
			b("Ailette", V(0.1, 1.9, 0.45), r.Position + V(i * 0.42, 0, 0), RGB(230, 230, 230), M.Metal, d)
		end
	end

	-- Plinthes le long des murs extérieurs
	b("Plinthe", V(46, 0.4, 0.1), A(0, 0.2, 15.75), BLANC, M.Wood, d)
	b("Plinthe", V(46, 0.4, 0.1), A(0, 0.2, -15.75), BLANC, M.Wood, d)
	b("Plinthe", V(0.1, 0.4, 32), A(-22.75, 0.2, 0), BLANC, M.Wood, d)
	b("Plinthe", V(0.1, 0.4, 32), A(22.75, 0.2, 0), BLANC, M.Wood, d)
end

local function cloisons()
	local d = Outils.Dossier("Cloisons", racine)
	-- Débarras (futur studio)
	Outils.Mur(d, "CloisonDebarras", "Z", -6, -55, -47, SOL, PLAFOND, 0.5, PLATRE, M.Plaster)
	Outils.Mur(d, "CloisonDebarrasChambre", "Z", 6, -55, -41, SOL, PLAFOND, 0.5, PLATRE_CHAMBRE, M.Plaster)
	local porteDebarras = { { De = -1.5, A = 1.5, Bas = SOL, Haut = SOL + 7.6 } }
	Outils.Mur(d, "CloisonDebarrasAvant", "X", -47, -6.25, 6.25, SOL, PLAFOND, 0.5, PLATRE, M.Plaster, porteDebarras)
	chambranle(d, "X", -47, -1.5, 1.5, SOL, SOL + 7.6, 0.5)
	local porte = b("PorteDebarras", V(3, 7.6, 0.25), V(0, SOL + 3.8, -47), RGB(235, 235, 232), M.Wood, d)
	b("Poignee", V(0.5, 0.1, 0.6), V(1.0, SOL + 3.6, -46.8), INOX, M.Metal, d)
	local pancarte = b("Pancarte", V(1.8, 1.1, 0.05), V(0, SOL + 5.4, -46.85), RGB(255, 250, 230), M.SmoothPlastic, d)
	Outils.Texte(
		pancarte,
		Enum.NormalId.Back,
		"Débarras\n(futur studio · niveau 7)",
		RGB(60, 50, 40),
		Enum.Font.Gotham
	)
	porte.Name = "PorteDebarras"

	-- Chambre
	local porteChambre = { { De = 8, A = 11, Bas = SOL, Haut = SOL + 7.6 } }
	Outils.Mur(d, "CloisonChambre", "X", -41, 6, 23, SOL, PLAFOND, 0.5, PLATRE_CHAMBRE, M.Plaster, porteChambre)
	chambranle(d, "X", -41, 8, 11, SOL, SOL + 7.6, 0.5)
	porteOuverte(d, V(8, SOL, -40.6), -90, 3)

	-- Salle de bain
	Outils.Mur(d, "CloisonSdbCuisine", "Z", 13.5, -37, -23, SOL, PLAFOND, 0.5, RGB(230, 235, 238), M.Plaster)
	local porteSdb = { { De = 15.5, A = 18.5, Bas = SOL, Haut = SOL + 7.6 } }
	Outils.Mur(d, "CloisonSdb", "X", -37, 13.25, 23, SOL, PLAFOND, 0.5, RGB(230, 235, 238), M.Plaster, porteSdb)
	chambranle(d, "X", -37, 15.5, 18.5, SOL, SOL + 7.6, 0.5)
	porteOuverte(d, V(18.5, SOL, -36.6), 90, 3)

	-- Mur de la chambre peint d'une autre couleur
	b("PeintureChambre", V(16.4, 12, 0.05), A(14.6, 6, -15.72), PLATRE_CHAMBRE, M.Plaster, d)
end

-- ---------------------------------------------------------------- entrée

local function entree()
	local d = Outils.Dossier("Entree", racine)
	-- marche devant la porte
	b(
		"Marche",
		V(6, SOL - Lieux.HauteurTrottoir, 1.4),
		V(0, Lieux.HauteurTrottoir + (SOL - Lieux.HauteurTrottoir) / 2, -21.3),
		RGB(150, 148, 145),
		M.Granite,
		d
	)
	chambranle(d, "X", -22.3, -2.25, 2.25, SOL, SOL + 7.8, 1.0)

	-- porte d'entrée battante (ouverte par le client quand le joueur s'approche)
	local porte = Outils.Modele("PorteEntree", d)
	local charniere = V(-2.2, SOL, -22.55)
	local battant = P({
		Nom = "Battant",
		Taille = V(4.4, 7.7, 0.3),
		CF = CFrame.new(charniere + V(2.2, 3.85, 0)),
		Couleur = RGB(60, 80, 90),
		Mat = M.Wood,
		Parent = porte,
	})
	for i = 0, 2 do
		P({
			Nom = "Moulure",
			Taille = V(3.4, 1.8, 0.05),
			CF = battant.CFrame * CFrame.new(0, 2.3 - i * 2.3, 0.17),
			Couleur = RGB(70, 92, 102),
			Mat = M.Wood,
			Parent = porte,
		})
	end
	P({
		Nom = "Poignee",
		Taille = V(0.6, 0.12, 0.2),
		CF = battant.CFrame * CFrame.new(1.7, 0, 0.25),
		Couleur = RGB(200, 170, 90),
		Mat = M.Metal,
		Parent = porte,
	})
	P({
		Nom = "PoigneeInt",
		Taille = V(0.6, 0.12, 0.2),
		CF = battant.CFrame * CFrame.new(1.7, 0, -0.25),
		Couleur = RGB(200, 170, 90),
		Mat = M.Metal,
		Parent = porte,
	})
	porte.WorldPivot = CFrame.new(charniere)
	porte:SetAttribute("Angle", 105) -- vers l'intérieur
	CollectionService:AddTag(porte, "PorteBattante")

	-- numéro, interphone, applique, enseigne de l'immeuble
	local numero = b("Numero", V(1, 1, 0.1), V(3.4, SOL + 6.5, -21.95), RGB(30, 60, 120), M.SmoothPlastic, d)
	Outils.Texte(numero, Enum.NormalId.Back, "12", RGB(255, 255, 255), Enum.Font.GothamBlack)
	b("Interphone", V(0.8, 1.4, 0.15), V(3.4, SOL + 4.2, -21.95), INOX, M.Metal, d)
	local applique = b("Applique", V(0.8, 1.2, 0.6), V(-3.6, SOL + 7, -21.7), NOIR, M.Metal, d)
	local ampoule =
		b("AmpouleApplique", V(0.5, 0.6, 0.3), V(-3.6, SOL + 6.9, -21.45), RGB(255, 220, 160), M.SmoothPlastic, d)
	CollectionService:AddTag(ampoule, "NeonNocturne")
	Outils.Nocturne(Outils.Lumiere(applique, "Point", RGB(255, 210, 150), 12, 1.2))
	local enseigne = b("Enseigne", V(12, 1.4, 0.2), V(0, PLAFOND + 2.2, -21.85), RGB(240, 235, 220), M.Concrete, d)
	Outils.Texte(enseigne, Enum.NormalId.Back, "RÉSIDENCE DES TILLEULS", RGB(60, 50, 40), Enum.Font.Garamond)

	-- intérieur : paillasson, portemanteau, interrupteur
	b("Paillasson", V(3.5, 0.08, 2.2), A(0, 0.04, 14.4), RGB(110, 80, 55), M.Fabric, d)
	b("Portemanteau", V(3, 0.3, 0.3), A(-4.6, 6.2, 15.6), RGB(140, 100, 70), M.Wood, d)
	for i = 0, 2 do
		b("Patere", V(0.15, 0.15, 0.5), A(-5.6 + i, 6.2, 15.3), INOX, M.Metal, d)
	end
	b("Veste", V(1.2, 2.6, 0.5), A(-5.6, 5, 15.2), RGB(60, 70, 90), M.Fabric, d)
	b("Interrupteur", V(0.35, 0.5, 0.05), A(3, 4.2, 15.75), BLANC, M.SmoothPlastic, d)
	-- cartons laissés par le déménagement des parents
	local c1 = b("VieuxCarton", V(2.4, 2, 2), A(-6, 1, 12.6), RGB(185, 145, 100), M.Cardboard, d)
	Outils.Texte(c1, Enum.NormalId.Front, "AFFAIRES\nDE PAPA", RGB(40, 30, 20), Enum.Font.PermanentMarker)
	b(
		"VieuxCarton",
		V(2, 1.6, 1.8),
		A(-6.2, 2.8, 12.7),
		RGB(195, 155, 110),
		M.Cardboard,
		d,
		CFrame.Angles(0, math.rad(12), 0)
	)
end

-- ---------------------------------------------------------------- cuisine

local function cuisine()
	local d = Outils.Dossier("Cuisine", racine)
	local xMur = 13.25
	local facade = RGB(70, 110, 105)
	-- meubles bas + plan de travail le long de la cloison de la salle de bain
	for i = 0, 4 do
		local z = 5.2 + i * 2
		b("MeubleBas", V(2.2, 3.0, 1.95), A(xMur - 1.1, 1.6, z), facade, M.Wood, d)
		b("PoigneeMeuble", V(0.05, 0.1, 0.8), A(xMur - 2.22, 2.6, z), INOX, M.Metal, d)
		b("Joint", V(0.02, 3.0, 0.05), A(xMur - 2.21, 1.6, z + 0.99), RGB(50, 80, 76), M.SmoothPlastic, d)
	end
	b("Socle", V(2.0, 0.2, 10), A(xMur - 1.0, 0.1, 9.2), NOIR, M.SmoothPlastic, d)
	b("PlanDeTravail", V(2.5, 0.25, 10.2), A(xMur - 1.25, 3.2, 9.2), RGB(60, 60, 62), M.Granite, d)
	b("Credence", V(0.08, 3.0, 10.2), A(xMur - 0.04, 4.8, 9.2), RGB(240, 240, 238), M.CeramicTiles, d)
	-- évier
	b("Evier", V(1.6, 0.1, 2.2), A(xMur - 1.2, 3.3, 7.2), INOX, M.Metal, d)
	b("Bac", V(1.3, 0.12, 1.8), A(xMur - 1.2, 3.31, 7.2), RGB(120, 122, 126), M.Metal, d)
	b("Robinet", V(0.15, 1.2, 0.15), A(xMur - 0.4, 3.9, 7.2), INOX, M.Metal, d)
	b("Bec", V(0.8, 0.12, 0.12), A(xMur - 0.8, 4.45, 7.2), INOX, M.Metal, d)
	-- plaques et four
	b("Plaques", V(1.9, 0.05, 2.2), A(xMur - 1.25, 3.34, 11.4), NOIR, M.Glass, d)
	for _, dz in { -0.5, 0.5 } do
		for _, dx in { -0.45, 0.45 } do
			local feu = b(
				"Foyer",
				V(0.05, 0.7, 0.7),
				A(xMur - 1.25 + dx, 3.37, 11.4 + dz),
				RGB(60, 60, 64),
				M.SmoothPlastic,
				d,
				CFrame.Angles(0, 0, math.rad(90))
			)
			feu.Shape = Enum.PartType.Cylinder
		end
	end
	b("Four", V(0.05, 2.0, 1.8), A(xMur - 2.22, 1.7, 11.2), NOIR, M.Glass, d)
	b("PoigneeFour", V(0.12, 0.1, 1.5), A(xMur - 2.3, 2.85, 11.2), INOX, M.Metal, d)
	-- hotte et meubles hauts
	b("Hotte", V(2.0, 0.8, 2.4), A(xMur - 1.0, 8.4, 11.4), INOX, M.Metal, d)
	b("Conduit", V(0.8, 3.0, 1.0), A(xMur - 0.5, 10.3, 11.4), INOX, M.Metal, d)
	for _, z in { 5.6, 7.6, 14.0 } do
		b("MeubleHaut", V(1.3, 2.8, 1.95), A(xMur - 0.65, 8.6, z), RGB(235, 235, 230), M.Wood, d)
		b("PoigneeHaut", V(0.05, 0.1, 0.7), A(xMur - 1.33, 7.4, z), INOX, M.Metal, d)
	end
	-- frigo
	local frigo = b("Frigo", V(2.4, 6.4, 2.4), A(12, 3.2, 2.85), RGB(235, 236, 238), M.SmoothPlastic, d)
	frigo.Reflectance = 0.05
	b("PoigneeFrigo", V(0.1, 2.2, 0.15), A(10.75, 4.4, 3.75), INOX, M.Metal, d)
	b("PoigneeCongel", V(0.1, 1.0, 0.15), A(10.75, 1.4, 3.75), INOX, M.Metal, d)
	b("Joint", V(0.05, 0.05, 2.3), A(10.79, 2.2, 2.85), RGB(200, 200, 200), M.SmoothPlastic, d)
	local aimant = b("Photo", V(0.05, 0.9, 0.7), A(10.78, 5.1, 2.6), RGB(250, 250, 245), M.SmoothPlastic, d)
	Outils.Texte(aimant, Enum.NormalId.Left, "♥\nPapa\n& Maman", RGB(200, 60, 80), Enum.Font.IndieFlower)
	-- micro-ondes et bouilloire
	b("MicroOndes", V(1.4, 1.0, 1.9), A(xMur - 1.0, 3.85, 13.6), NOIR, M.SmoothPlastic, d)
	b("Bouilloire", V(0.6, 0.9, 0.6), A(xMur - 1.2, 3.8, 9.3), RGB(200, 60, 60), M.SmoothPlastic, d)

	-- table et chaises, avec la lettre des parents et les clés
	local bois = RGB(180, 140, 100)
	b("Table", V(4.2, 0.25, 3.0), A(6.5, 3.0, 9), bois, M.Wood, d)
	for _, dx in { -1.8, 1.8 } do
		for _, dz in { -1.2, 1.2 } do
			b("PiedTable", V(0.25, 2.9, 0.25), A(6.5 + dx, 1.45, 9 + dz), RGB(60, 55, 50), M.Metal, d)
		end
	end
	for _, dz in { -2.4, 2.4 } do
		local dir = if dz < 0 then -1 else 1
		b("Assise", V(1.6, 0.2, 1.6), A(6.5, 1.9, 9 + dz), bois, M.Wood, d)
		b("DossierChaise", V(1.6, 2.0, 0.15), A(6.5, 3.0, 9 + dz + 0.75 * dir), bois, M.Wood, d)
		for _, ax in { -0.65, 0.65 } do
			for _, az in { -0.65, 0.65 } do
				b("PiedChaise", V(0.15, 1.9, 0.15), A(6.5 + ax, 0.95, 9 + dz + az), RGB(60, 55, 50), M.Metal, d)
			end
		end
	end
	local lettre = b(
		"LettreDesParents",
		V(1.0, 0.03, 1.4),
		A(6.1, 3.15, 9.1),
		RGB(252, 250, 242),
		M.SmoothPlastic,
		d,
		CFrame.Angles(0, math.rad(15), 0)
	)
	b(
		"Enveloppe",
		V(1.2, 0.03, 0.8),
		A(7.0, 3.14, 8.6),
		RGB(240, 225, 190),
		M.SmoothPlastic,
		d,
		CFrame.Angles(0, math.rad(-20), 0)
	)
	b("Cles", V(0.5, 0.06, 0.2), A(5.6, 3.16, 9.8), RGB(210, 180, 90), M.Metal, d)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "PromptLettre"
	pp.ActionText = "Relire la lettre"
	pp.ObjectText = "Lettre des parents"
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 8
	pp.Parent = lettre
end

-- ---------------------------------------------------------------- salle de bain

local function salleDeBain()
	local d = Outils.Dossier("SalleDeBain", racine)
	-- faïence murale
	b("Faience", V(9.2, 4.5, 0.05), A(18.3, 2.25, 15.72), RGB(200, 220, 228), M.CeramicTiles, d)
	b("Faience", V(0.05, 4.5, 13.5), A(22.72, 2.25, 9.2), RGB(200, 220, 228), M.CeramicTiles, d)
	-- WC
	local x, z = 21.6, 13
	b("Cuvette", V(1.9, 1.4, 1.4), A(x - 0.3, 0.7, z), BLANC, M.SmoothPlastic, d)
	b("Abattant", V(2.0, 0.15, 1.5), A(x - 0.35, 1.45, z), BLANC, M.SmoothPlastic, d)
	b("Reservoir", V(0.8, 2.0, 1.8), A(x + 0.75, 2.4, z), BLANC, M.SmoothPlastic, d)
	b("Rouleau", V(0.4, 0.4, 0.4), A(22.5, 2.8, z - 1.6), BLANC, M.Fabric, d)
	-- lavabo, meuble et miroir (contre le mur de façade)
	b("MeubleLavabo", V(3.2, 2.6, 1.6), A(16.2, 1.3, 14.9), RGB(150, 110, 80), M.Wood, d)
	b("Vasque", V(3.0, 0.4, 1.7), A(16.2, 2.8, 14.9), BLANC, M.Marble, d)
	b("RobinetLavabo", V(0.15, 0.7, 0.15), A(16.2, 3.3, 15.5), INOX, M.Metal, d)
	local miroir = b("Miroir", V(2.6, 3.0, 0.08), A(16.2, 6.0, 15.66), RGB(210, 220, 225), M.Glass, d)
	miroir.Reflectance = 0.6
	local reglette = b("Reglette", V(2.6, 0.2, 0.3), A(16.2, 7.7, 15.5), BLANC, M.Neon, d)
	Outils.Lumiere(reglette, "Spot", RGB(255, 245, 230), 10, 1, Enum.NormalId.Bottom)
	-- douche dans le coin (côté couloir)
	b("Receveur", V(3.6, 0.3, 3.4), A(21.0, 0.15, 3.95), BLANC, M.SmoothPlastic, d)
	local paroi = b("Paroi", V(0.08, 7, 3.4), A(19.2, 3.8, 3.95), RGB(220, 235, 240), M.Glass, d)
	paroi.Transparency = 0.7
	local paroi2 = b("Paroi", V(1.8, 7, 0.08), A(20.1, 3.8, 5.65), RGB(220, 235, 240), M.Glass, d)
	paroi2.Transparency = 0.7
	b("BarreDouche", V(0.1, 3.5, 0.1), A(22.6, 6, 3.95), INOX, M.Metal, d)
	b("Pommeau", V(0.6, 0.15, 0.6), A(22.3, 7.8, 3.95), INOX, M.Metal, d)
	b("Serviette", V(0.2, 2.4, 1.6), A(13.95, 4.5, 9), RGB(240, 200, 120), M.Fabric, d)
	b("TapisBain", V(2.4, 0.05, 1.6), A(19.5, 0.08, 9), RGB(120, 170, 200), M.Fabric, d)
end

-- ---------------------------------------------------------------- chambre et coin setup

local function chambre()
	local d = Outils.Dossier("Chambre", racine)
	-- armoire
	b("Armoire", V(2.4, 9, 5.5), A(21.6, 4.5, -6.5), RGB(225, 220, 210), M.Wood, d)
	b("Separation", V(0.05, 8.8, 0.06), A(20.39, 4.5, -6.5), RGB(180, 175, 165), M.Wood, d)
	for _, dz in { -0.35, 0.35 } do
		b("PoigneeArmoire", V(0.1, 1.2, 0.1), A(20.3, 4.8, -6.5 + dz), INOX, M.Metal, d)
	end
	-- linge par terre, sac de sport
	b("Linge", V(1.6, 0.4, 1.2), A(10, 0.2, -6), RGB(70, 90, 140), M.Fabric, d, CFrame.Angles(0, math.rad(25), 0))
	b("Sac", V(2.2, 1.2, 1.1), A(20.5, 0.6, -13.5), RGB(40, 40, 45), M.Fabric, d)
	b("TapisChambre", V(5, 0.05, 3.2), A(10.6, 0.06, -11), RGB(190, 180, 160), M.Fabric, d)
end

local function coinSetup()
	local d = Outils.Dossier("CoinSetup", racine)
	local R = Lieux.RepereBureau
	local HB = Lieux.HauteurBureau
	local plateau = RGB(55, 50, 52)
	local function lb(nom: string, taille: Vector3, pos: Vector3, couleur: Color3, mat: Enum.Material?): Part
		return Outils.L(R, d, nom, taille, pos, couleur, mat)
	end
	-- bureau
	lb("Plateau", V(8.2, 0.25, 3.5), V(0, HB - 0.125, 0), plateau, M.Wood)
	for _, x in { -3.85, 3.85 } do
		lb("Montant", V(0.3, HB - 0.25, 3.1), V(x, (HB - 0.25) / 2, -0.1), RGB(30, 30, 32), M.Metal)
	end
	lb("Traverse", V(7.4, 0.4, 0.15), V(0, 1.4, -1.4), RGB(30, 30, 32), M.Metal)
	lb("Caisson", V(1.6, 2.2, 2.6), V(2.7, 1.15, -0.3), RGB(70, 65, 68), M.Wood)
	lb("TiroirHaut", V(1.4, 0.05, 0.6), V(2.7, 1.9, 1.01), INOX, M.Metal)
	lb("GoulotteCables", V(5, 0.3, 0.4), V(0, HB - 0.45, -1.4), NOIR, M.SmoothPlastic)
	lb("TapisBureau", V(7.6, 0.03, 2.8), V(0, HB + 0.015, 0.2), RGB(35, 35, 40), M.Fabric)
	lb("Multiprise", V(1.2, 0.2, 0.4), V(-3.0, 0.1, -1.2), BLANC, M.SmoothPlastic)
	lb("Canette", V(0.3, 0.45, 0.3), V(-3.4, HB + 0.22, 0.9), RGB(40, 160, 220), M.Metal)

	-- chaise de bureau (le joueur s'y assoit pour filmer)
	local C = Lieux.Chaise
	local chaise = Outils.Modele("ChaiseBureau", d)
	local siege = Instance.new("Seat")
	siege.Name = "Siege"
	siege.Anchored = true
	siege.Size = V(2.2, 0.5, 2.2)
	siege.CFrame = R * CFrame.new(C.X, 2.2, C.Z)
	siege.Color = RGB(40, 40, 46)
	siege.Material = M.Fabric
	siege.TopSurface = Enum.SurfaceType.Smooth
	siege.Parent = chaise
	local fixe = R * CFrame.new(C.X, 0, C.Z)
	Outils.L(
		fixe,
		chaise,
		"Dossier",
		V(2.1, 3.2, 0.4),
		V(0, 4.1, 1.05),
		RGB(40, 40, 46),
		M.Fabric,
		CFrame.Angles(math.rad(8), 0, 0)
	)
	Outils.L(
		fixe,
		chaise,
		"Liseré",
		V(0.25, 3.0, 0.42),
		V(0, 4.1, 1.05),
		RGB(200, 50, 70),
		M.Fabric,
		CFrame.Angles(math.rad(8), 0, 0)
	)
	Outils.L(fixe, chaise, "Appuitete", V(1.4, 0.7, 0.5), V(0, 6.0, 1.3), RGB(40, 40, 46), M.Fabric)
	for _, x in { -1.15, 1.15 } do
		Outils.L(fixe, chaise, "Accoudoir", V(0.25, 0.15, 1.4), V(x, 3.0, 0.1), NOIR, M.SmoothPlastic)
		Outils.L(fixe, chaise, "SupportAccoudoir", V(0.15, 0.8, 0.15), V(x, 2.6, 0.3), NOIR, M.Metal)
	end
	Outils.Cylindre(fixe, chaise, "Verin", 1.6, 0.3, V(0, 1.1, 0), INOX, M.Metal)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		Outils.L(
			fixe,
			chaise,
			"Branche",
			V(0.2, 0.15, 1.3),
			V(math.sin(a) * 0.65, 0.35, math.cos(a) * 0.65),
			NOIR,
			M.SmoothPlastic,
			CFrame.Angles(0, a, 0)
		)
		Outils.Boule(fixe, chaise, "Roulette", 0.3, V(math.sin(a) * 1.25, 0.15, math.cos(a) * 1.25), NOIR, M.Rubber)
	end
end

-- ---------------------------------------------------------------- lumières

local function lumieres()
	local d = Outils.Dossier("Plafonniers", racine)
	local points: { { any } } = {
		{ A(-13, 0, 8), 1.0 }, -- salon
		{ A(-14, 0, -8), 0.8 }, -- coin setup
		{ A(2, 0, 3), 0.7 }, -- entrée
		{ A(7, 0, 9), 0.9 }, -- cuisine
		{ A(15, 0, -9), 0.8 }, -- chambre
		{ A(18, 0, 9), 0.8 }, -- salle de bain
		{ A(12, 0, -0.5), 0.5 }, -- couloir
	}
	for _, p in points do
		local base = p[1] :: Vector3
		local intensite = p[2] :: number
		b("Rosace", V(0.6, 0.15, 0.6), V(base.X, PLAFOND - 0.02, base.Z), BLANC, M.SmoothPlastic, d)
		b("Fil", V(0.05, 1.8, 0.05), V(base.X, PLAFOND - 0.95, base.Z), NOIR, M.Plastic, d)
		b("Douille", V(0.25, 0.35, 0.25), V(base.X, PLAFOND - 1.95, base.Z), NOIR, M.Plastic, d)
		local ampoule = Outils.Boule(
			CFrame.identity,
			d,
			"Ampoule",
			0.45,
			V(base.X, PLAFOND - 2.3, base.Z),
			RGB(255, 236, 200),
			M.Neon
		)
		Outils.Lumiere(ampoule, "Point", RGB(255, 222, 180), 22, intensite, nil, nil, true)
	end
end

function Appart.Construire(parent: Instance)
	racine = Outils.Dossier("Appart", parent)
	structure()
	cloisons()
	entree()
	cuisine()
	salleDeBain()
	chambre()
	coinSetup()
	lumieres()

	-- point d'apparition dans l'entrée
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Apparition"
	spawn.Anchored = true
	spawn.Size = V(4, 0.2, 4)
	spawn.CFrame = CFrame.new(A(0, 0.1, 10))
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = racine

	-- zone du lit (porte l'action « Dormir », quel que soit le lit installé)
	local zone = P({
		Nom = "ZoneLit",
		Taille = V(4.5, 2.5, 7.5),
		Pos = A(Lieux.Lit.X, 1.25, Lieux.Lit.Z),
		Couleur = BLANC,
		Parent = racine,
		Collision = false,
		Transparence = 1,
	})
	return zone
end

-- Position monde de la chaise et du siège (pour asseoir le joueur)
function Appart.Siege(): Seat?
	local d = racine and racine:FindFirstChild("CoinSetup")
	local chaise = d and d:FindFirstChild("ChaiseBureau")
	local s = chaise and chaise:FindFirstChild("Siege")
	return if s and s:IsA("Seat") then s else nil
end

return Appart
