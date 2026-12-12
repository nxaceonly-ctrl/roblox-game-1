--!strict
-- L'immeuble « Résidence des Tilleuls » et l'appart hérité au rez-de-chaussée.
-- Style loft : brique apparente côté rue, grandes fenêtres à petits carreaux noirs,
-- poutres en chêne, parquet en lames, verrière d'atelier pour la chambre,
-- cuisine noire et chêne, salle de bain en zellige vert, coin setup sombre avec tasseaux.
-- Les meubles et le setup achetés s'ajoutent par-dessus (voir Catalogue et Objets).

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

-- Palette
local BRIQUE = RGB(176, 112, 88)
local BRIQUE_INT = RGB(168, 104, 82)
local BLANC_CHAUD = RGB(240, 236, 228)
local BLANC = RGB(246, 245, 242)
local VERT_SAUGE = RGB(78, 102, 86)
local NUIT = RGB(34, 38, 50) -- murs du coin setup
local ARGILE = RGB(198, 142, 112) -- mur de la chambre
local CHENE = RGB(176, 128, 82)
local CHENE_FONCE = RGB(128, 88, 56)
local ACIER = RGB(28, 28, 30)
local LAITON = RGB(196, 158, 92)
local INOX = RGB(190, 192, 196)
local LIN = RGB(236, 230, 216)
local CHAUD = RGB(255, 206, 150) -- lumière chaude 2700 K
local FEUILLE = RGB(62, 118, 64)
local FEUILLE_CLAIRE = RGB(96, 150, 80)

local racine: Folder
local hasard = Random.new(31)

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

local function cyl(
	nom: string,
	longueur: number,
	diametre: number,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?,
	parent: Instance
): Part
	return Outils.Cylindre(CFrame.identity, parent, nom, longueur, diametre, pos, couleur, mat)
end

local function boule(
	nom: string,
	diametre: number,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?,
	parent: Instance
): Part
	return Outils.Boule(CFrame.identity, parent, nom, diametre, pos, couleur, mat)
end

local function ry(d: number): CFrame
	return CFrame.Angles(0, math.rad(d), 0)
end

local function varier(c: Color3, amplitude: number): Color3
	local k = 1 + hasard:NextNumber(-amplitude, amplitude)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- ---------------------------------------------------------------- sols

-- Parquet en lames de chêne décalées (les lames vont vers la rue).
-- coupe(x) renvoie la limite haute en z de la rangée (pour laisser la place au carrelage).
local function parquet(parent: Instance, x0: number, x1: number, z0: number, coupe: (number) -> number)
	local largeur = 1.15
	local tons = { RGB(184, 136, 90), RGB(170, 122, 80), RGB(192, 146, 98), RGB(160, 114, 74) }
	local x = x0
	local rang = 0
	while x < x1 - 0.01 do
		local l = math.min(largeur, x1 - x)
		local zMax = coupe(x + l / 2)
		local z = z0
		local premier = true
		while z < zMax - 0.01 do
			local longueur = if premier then 2 + (rang * 3.7) % 6 else hasard:NextNumber(6, 10)
			premier = false
			local fin = math.min(z + longueur, zMax)
			b(
				"Lame",
				V(l - 0.05, 0.1, fin - z - 0.05),
				A(x + l / 2, -0.05, (z + fin) / 2),
				varier(tons[hasard:NextInteger(1, #tons)], 0.04),
				M.WoodPlanks,
				parent
			)
			z = fin
		end
		x += l
		rang += 1
	end
end

-- Carrelage : des carreaux posés sur un lit de joints
local function carrelage(
	parent: Instance,
	nom: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	pas: number,
	joint: Color3,
	couleur: (i: number, j: number) -> Color3,
	mat: Enum.Material
)
	b(nom .. "Joints", V(x1 - x0, 0.08, z1 - z0), A((x0 + x1) / 2, -0.06, (z0 + z1) / 2), joint, M.Concrete, parent)
	local i = 0
	local x = x0
	while x < x1 - 0.01 do
		local lx = math.min(pas, x1 - x)
		local j = 0
		local z = z0
		while z < z1 - 0.01 do
			local lz = math.min(pas, z1 - z)
			local t = b(nom, V(lx - 0.06, 0.1, lz - 0.06), A(x + lx / 2, -0.05, z + lz / 2), couleur(i, j), mat, parent)
			t.Reflectance = 0.04
			z += pas
			j += 1
		end
		x += pas
		i += 1
	end
end

-- Faïence murale (petits carreaux rectangulaires posés en quinconce).
-- axe "X" : mur le long de X, au plan z = fixe ; dir = côté de la pièce (+1 / -1).
local function faience(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	bas: number,
	haut: number,
	dir: number,
	base: Color3,
	lx: number,
	ly: number
)
	local function pos(le: number, y: number, prof: number): Vector3
		return if axe == "X" then A(le, y, fixe + prof * dir) else A(fixe + prof * dir, y, le)
	end
	local function taille(le: number, y: number, prof: number): Vector3
		return if axe == "X" then V(le, y, prof) else V(prof, y, le)
	end
	b(
		"Joints",
		taille(a - de, haut - bas, 0.04),
		pos((de + a) / 2, (bas + haut) / 2, 0.02),
		RGB(235, 232, 226),
		M.Concrete,
		parent
	)
	local rangee = 0
	local y = bas
	while y < haut - 0.01 do
		local hy = math.min(ly, haut - y)
		local le = de - (if rangee % 2 == 1 then lx / 2 else 0)
		while le < a - 0.01 do
			local d = math.max(le, de)
			local f = math.min(le + lx, a)
			if f - d > 0.05 then
				local t = b(
					"Carreau",
					taille(f - d - 0.05, hy - 0.05, 0.08),
					pos((d + f) / 2, y + hy / 2, 0.06),
					varier(base, 0.08),
					M.SmoothPlastic,
					parent
				)
				t.Reflectance = 0.12
			end
			le += lx
		end
		y += ly
		rangee += 1
	end
end

-- Couche de peinture posée sur un mur (pour changer la couleur d'une seule face)
local function peinture(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	bas: number,
	haut: number,
	dir: number,
	couleur: Color3,
	mat: Enum.Material?
): Part
	local c = (de + a) / 2
	local y = (bas + haut) / 2
	if axe == "X" then
		return b("Peinture", V(a - de, haut - bas, 0.04), A(c, y, fixe + 0.02 * dir), couleur, mat or M.Plaster, parent)
	end
	return b("Peinture", V(0.04, haut - bas, a - de), A(fixe + 0.02 * dir, y, c), couleur, mat or M.Plaster, parent)
end

local function plinthe(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	dir: number,
	couleur: Color3?
)
	local c = (de + a) / 2
	if axe == "X" then
		b("Plinthe", V(a - de, 0.55, 0.12), A(c, 0.275, fixe + 0.06 * dir), couleur or BLANC, M.Wood, parent)
	else
		b("Plinthe", V(0.12, 0.55, a - de), A(fixe + 0.06 * dir, 0.275, c), couleur or BLANC, M.Wood, parent)
	end
end

-- ---------------------------------------------------------------- fenêtres

-- Fenêtre d'atelier : cadre en acier noir, petits carreaux, appui en chêne.
-- Coordonnées en repère de l'appart (sauf bas/haut : hauteur au-dessus du sol).
-- axe "X" : mur le long de X au plan z = fixe ; dir : côté intérieur (+1 / -1).
local function fenetre(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	bas: number,
	haut: number,
	dir: number,
	options: { Rideaux: boolean?, Depoli: boolean?, Colonnes: number?, Appui: boolean? }?
)
	local opt: { Rideaux: boolean?, Depoli: boolean?, Colonnes: number?, Appui: boolean? } = options or {}
	local l = a - de
	local h = haut - bas
	local c = (de + a) / 2
	local yc = (bas + haut) / 2
	local function pos(le: number, y: number, prof: number): Vector3
		return if axe == "X" then A(le, y, fixe + prof * dir) else A(fixe + prof * dir, y, le)
	end
	local function taille(le: number, y: number, prof: number): Vector3
		return if axe == "X" then V(le, y, prof) else V(prof, y, le)
	end
	local m = Outils.Modele("Fenetre", parent)
	-- tableau (épaisseur du mur) en plâtre clair
	b("Tableau", taille(l, 0.1, 1.2), pos(c, haut + 0.05, 0), BLANC_CHAUD, M.Plaster, m)
	b("Tableau", taille(0.1, h, 1.2), pos(de - 0.05, yc, 0), BLANC_CHAUD, M.Plaster, m)
	b("Tableau", taille(0.1, h, 1.2), pos(a + 0.05, yc, 0), BLANC_CHAUD, M.Plaster, m)
	-- vitre
	local vitre = b("Vitre", taille(l, h, 0.06), pos(c, yc, 0), RGB(200, 222, 235), M.Glass, m)
	vitre.Transparency = if opt.Depoli then 0.35 else 0.86
	vitre.Reflectance = 0.06
	vitre.CastShadow = false
	if opt.Depoli then
		vitre.Color = RGB(235, 240, 242)
		vitre.Material = M.SmoothPlastic
	end
	-- cadre et petits bois en acier
	local cols = opt.Colonnes or math.max(2, math.floor(l / 1.7 + 0.5))
	b("Cadre", taille(l, 0.22, 0.25), pos(c, bas + 0.11, 0), ACIER, M.Metal, m)
	b("Cadre", taille(l, 0.22, 0.25), pos(c, haut - 0.11, 0), ACIER, M.Metal, m)
	b("Cadre", taille(0.22, h, 0.25), pos(de + 0.11, yc, 0), ACIER, M.Metal, m)
	b("Cadre", taille(0.22, h, 0.25), pos(a - 0.11, yc, 0), ACIER, M.Metal, m)
	for i = 1, cols - 1 do
		b("PetitBois", taille(0.09, h, 0.16), pos(de + l * i / cols, yc, 0), ACIER, M.Metal, m)
	end
	local lignes = math.max(2, math.floor(h / 2.2 + 0.5))
	for j = 1, lignes - 1 do
		local y = bas + h * j / lignes
		b("PetitBois", taille(l, if j == lignes - 1 then 0.16 else 0.09, 0.16), pos(c, y, 0), ACIER, M.Metal, m)
	end
	-- poignée en laiton
	b("Poignee", taille(0.1, 0.6, 0.12), pos(c + 0.25, yc - 0.6, 0.18), LAITON, M.Metal, m)
	-- appui intérieur en chêne
	if opt.Appui ~= false then
		b("Appui", taille(l + 0.5, 0.16, 0.9), pos(c, bas - 0.08, 0.5), CHENE, M.Wood, m)
	end
	-- rideaux en lin, noués sur les côtés
	if opt.Rideaux then
		local hauteurRideau = haut + 0.9
		b("Tringle", taille(l + 3.2, 0.1, 0.1), pos(c, hauteurRideau, 0.75), ACIER, M.Metal, m)
		for _, cote in { -1, 1 } do
			local x = if cote < 0 then de - 0.6 else a + 0.6
			boule("Embout", 0.25, pos(c + cote * (l / 2 + 1.65), hauteurRideau, 0.75), ACIER, M.Metal, m)
			for k = 0, 2 do
				local pli = b(
					"Rideau",
					taille(0.45, hauteurRideau - 0.05, 0.14),
					pos(x + cote * (k - 1) * 0.36, (hauteurRideau - 0.05) / 2, 0.75 + (k % 2) * 0.1),
					varier(LIN, 0.03),
					M.Fabric,
					m
				)
				pli.Transparency = 0.15
				pli.CastShadow = true
			end
			b("Embrasse", taille(1.3, 0.12, 0.3), pos(x, 3.6, 0.8), CHENE_FONCE, M.Fabric, m)
		end
	end
	return m
end

-- ---------------------------------------------------------------- éléments de déco

local function plantePot(parent: Instance, base: Vector3, hauteur: number, pot: Color3)
	local m = Outils.Modele("PlanteDeco", parent)
	local hp = math.max(0.8, hauteur * 0.28)
	cyl("Pot", hp, hp * 0.9, base + V(0, hp / 2, 0), pot, M.Concrete, m)
	cyl("Terre", 0.05, hp * 0.8, base + V(0, hp - 0.05, 0), RGB(60, 44, 32), M.Ground, m)
	local n = math.floor(hauteur * 2) + 4
	for i = 1, n do
		local a = i * 2.39
		local r = hasard:NextNumber(0.1, 0.35) * hauteur * 0.5
		local y = hp + hasard:NextNumber(0.35, 1) * (hauteur - hp)
		local d = hasard:NextNumber(0.5, 0.9) * math.min(1.6, hauteur * 0.35)
		boule(
			"Feuillage",
			d,
			base + V(math.cos(a) * r, y, math.sin(a) * r),
			if i % 3 == 0 then FEUILLE_CLAIRE else FEUILLE,
			M.Grass,
			m
		)
	end
	b("Tige", V(0.12, hauteur - hp, 0.12), base + V(0, hp + (hauteur - hp) / 2, 0), RGB(90, 70, 45), M.Wood, m)
end

-- Plante retombante suspendue (pothos)
local function planteSuspendue(parent: Instance, attache: Vector3, longueur: number)
	local m = Outils.Modele("PlanteSuspendue", parent)
	for _, dx in { -0.35, 0.35 } do
		b("Corde", V(0.04, longueur, 0.04), attache + V(dx, -longueur / 2, 0), RGB(210, 195, 160), M.Fabric, m)
	end
	local pot = attache + V(0, -longueur - 0.4, 0)
	cyl("Pot", 0.8, 1.0, pot, RGB(232, 226, 214), M.Concrete, m)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		for k = 0, 3 do
			boule(
				"Feuille",
				0.38,
				pot + V(math.cos(a) * (0.55 + k * 0.05), 0.3 - k * 0.55, math.sin(a) * (0.55 + k * 0.05)),
				if (i + k) % 2 == 0 then FEUILLE else FEUILLE_CLAIRE,
				M.Grass,
				m
			)
		end
	end
end

-- Cadre au mur (affiche abstraite en blocs de couleur). axe/fixe/dir comme pour les murs.
local function cadre(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	le: number,
	y: number,
	dir: number,
	l: number,
	h: number,
	couleurs: { Color3 }
)
	local m = Outils.Modele("Cadre", parent)
	local function pos(u: number, yy: number, prof: number): Vector3
		return if axe == "X" then A(le + u, yy, fixe + prof * dir) else A(fixe + prof * dir, yy, le + u)
	end
	local function taille(u: number, yy: number, prof: number): Vector3
		return if axe == "X" then V(u, yy, prof) else V(prof, yy, u)
	end
	b("Baguette", taille(l, h, 0.12), pos(0, y, 0.06), ACIER, M.Wood, m)
	b("PasseP", taille(l - 0.2, h - 0.2, 0.04), pos(0, y, 0.13), RGB(244, 240, 232), M.SmoothPlastic, m)
	-- composition : trois formes
	local n = #couleurs
	for i, couleur in couleurs do
		local u = -l / 2 + 0.5 + (i - 0.5) * (l - 1) / n
		local hh = (h - 1) * (0.4 + 0.5 * ((i * 37) % 10) / 10)
		b(
			"Forme",
			taille((l - 1) / n - 0.08, hh, 0.03),
			pos(u, y - (h - 1) / 2 + hh / 2, 0.16),
			couleur,
			M.SmoothPlastic,
			m
		)
	end
	local soleil =
		b("Soleil", taille(0.9, 0.9, 0.03), pos(l * 0.18, y + h * 0.22, 0.17), RGB(232, 140, 70), M.SmoothPlastic, m)
	soleil.Shape = Enum.PartType.Cylinder
	soleil.CFrame = soleil.CFrame * (if axe == "X" then CFrame.Angles(0, math.rad(90), 0) else CFrame.identity)
	soleil.Size = V(0.03, 0.9, 0.9)
end

local function suspension(
	parent: Instance,
	x: number,
	z: number,
	longueurFil: number,
	diametre: number,
	couleur: Color3,
	intensite: number,
	portee: number
)
	local m = Outils.Modele("Suspension", parent)
	b("Rosace", V(0.7, 0.12, 0.7), A(x, 12 - 0.06, z), ACIER, M.Metal, m)
	b("Fil", V(0.05, longueurFil, 0.05), A(x, 12 - longueurFil / 2, z), ACIER, M.Plastic, m)
	local y = 12 - longueurFil
	-- abat-jour en dôme : anneaux de plus en plus larges
	local anneaux = { { 0.3, 0.12 }, { 0.55, 0.14 }, { 0.75, 0.16 }, { 0.9, 0.16 }, { 1.0, 0.12 } }
	local yy = y
	for _, a in anneaux do
		yy -= a[2]
		local anneau = cyl("Dome", a[2] + 0.02, diametre * a[1], A(x, yy + a[2] / 2, z), couleur, M.Metal, m)
		anneau.CastShadow = true
	end
	cyl("Bord", 0.06, diametre * 1.02, A(x, yy, z), LAITON, M.Metal, m)
	y = yy + 0.25
	local ampoule = boule("Ampoule", diametre * 0.3, A(x, y - 0.1, z), RGB(255, 236, 200), M.Neon, m)
	Outils.Lumiere(ampoule, "Point", CHAUD, portee, intensite, nil, nil, true)
	return ampoule
end

local function rail(parent: Instance, x0: number, x1: number, z: number, n: number, intensite: number)
	local m = Outils.Modele("RailSpots", parent)
	b("Rail", V(x1 - x0, 0.2, 0.3), A((x0 + x1) / 2, 11.85, z), ACIER, M.Metal, m)
	for i = 0, n - 1 do
		local x = x0 + 0.8 + (x1 - x0 - 1.6) * i / math.max(1, n - 1)
		b("Bras", V(0.12, 0.5, 0.12), A(x, 11.5, z), ACIER, M.Metal, m)
		local spot = cyl("Spot", 0.9, 0.55, A(x, 11.0, z), ACIER, M.Metal, m)
		local verre = b("Verre", V(0.4, 0.05, 0.4), A(x, 10.53, z), RGB(255, 236, 200), M.Neon, m)
		spot.CastShadow = false
		Outils.Lumiere(verre, "Spot", CHAUD, 18, intensite, Enum.NormalId.Bottom, 55, true)
	end
end

-- Ruban LED dans une gorge au plafond (lumière indirecte)
local function gorgeLed(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	dir: number,
	couleur: Color3,
	intensite: number
)
	local c = (de + a) / 2
	local l = a - de
	if axe == "X" then
		b("Gorge", V(l, 0.5, 0.7), A(c, 11.55, fixe + 0.35 * dir), BLANC, M.Plaster, parent)
		local led = b("Ruban", V(l - 0.2, 0.08, 0.1), A(c, 11.27, fixe + 0.62 * dir), couleur, M.Neon, parent)
		Outils.Lumiere(led, "Surface", couleur, 12, intensite, Enum.NormalId.Bottom, 120, false)
	else
		b("Gorge", V(0.7, 0.5, l), A(fixe + 0.35 * dir, 11.55, c), BLANC, M.Plaster, parent)
		local led = b("Ruban", V(0.1, 0.08, l - 0.2), A(fixe + 0.62 * dir, 11.27, c), couleur, M.Neon, parent)
		Outils.Lumiere(led, "Surface", couleur, 12, intensite, Enum.NormalId.Bottom, 120, false)
	end
end

local function livres(parent: Instance, base: Vector3, longueur: number, axe: "X" | "Z")
	local couleurs = {
		RGB(160, 60, 50),
		RGB(40, 70, 110),
		RGB(220, 200, 160),
		RGB(60, 100, 80),
		RGB(30, 30, 34),
		RGB(200, 150, 60),
		RGB(150, 140, 130),
	}
	local u = 0
	while u < longueur - 0.25 do
		local e = hasard:NextNumber(0.15, 0.3)
		local h = hasard:NextNumber(0.9, 1.4)
		local pos = if axe == "X" then base + V(u + e / 2, h / 2, 0) else base + V(0, h / 2, u + e / 2)
		local t = if axe == "X" then V(e, h, 0.8) else V(0.8, h, e)
		b("Livre", t, pos, couleurs[hasard:NextInteger(1, #couleurs)], M.SmoothPlastic, parent)
		u += e + 0.02
	end
end

-- ---------------------------------------------------------------- structure

local function structure()
	local d = Outils.Dossier("Structure", racine)

	-- dalle (le sol fini est à SOL, posé sur la dalle)
	b("Dalle", V(48, SOL - 0.1, 34), V(0, (SOL - 0.1) / 2, Z0), RGB(110, 110, 110), M.Concrete, d)
	-- parquet partout, sauf entrée (carreaux de ciment), cuisine et salle de bain (carrelage)
	parquet(d, -23, 23, -16, function(x: number): number
		if x > 2.5 then
			return 2
		elseif x > -4 then
			return 11
		end
		return 16
	end)
	-- entrée : carreaux de ciment noir et blanc en damier
	carrelage(d, "CarreauCiment", -4, 2.5, 11, 16, 1.3, RGB(60, 60, 60), function(i: number, j: number): Color3
		return if (i + j) % 2 == 0 then RGB(236, 232, 222) else RGB(40, 42, 46)
	end, M.Slate)
	-- cuisine : grands carreaux en pierre grise
	carrelage(d, "CarreauCuisine", 2.5, 13.5, 2, 16, 2.75, RGB(120, 118, 114), function(_i: number, _j: number): Color3
		return varier(RGB(196, 192, 184), 0.03)
	end, M.Slate)
	-- salle de bain : petits carreaux blancs façon terrazzo
	carrelage(d, "CarreauSdb", 13.5, 23, 2, 16, 1.2, RGB(190, 186, 180), function(_i: number, _j: number): Color3
		return varier(RGB(232, 228, 220), 0.02)
	end, M.Marble)
	-- couloir devant la salle de bain
	-- (le parquet couvre x > 0 jusqu'à z = 2)

	-- plafond blanc et poutres en chêne
	b("Plafond", V(46, 0.6, 32), A(0, 12.3, 0), BLANC, M.Plaster, d)
	for _, z in { -13, -7, -1, 5, 11 } do
		b("Poutre", V(46, 1.0, 0.9), A(0, 11.5, z), varier(CHENE_FONCE, 0.04), M.Wood, d)
	end

	-- Façade (côté rue) : brique dehors ET dedans (brique apparente façon loft)
	local ouverturesFacade = {
		{ De = -2.25, A = 2.25, Bas = SOL, Haut = SOL + 10.6 }, -- porte + imposte vitrée
		{ De = -20.5, A = -13.5, Bas = SOL + 3.2, Haut = SOL + 10.6 },
		{ De = -11, A = -4.5, Bas = SOL + 3.2, Haut = SOL + 10.6 },
		{ De = 4.5, A = 10.5, Bas = SOL + 4.2, Haut = SOL + 10.6 },
		{ De = 18.5, A = 21.5, Bas = SOL + 7, Haut = SOL + 10.2 },
	}
	Outils.Mur(d, "FacadeBrique", "X", -22.3, -24, 24, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesFacade)
	Outils.Mur(d, "FacadeInterieur", "X", -22.8, -23, 23, SOL, PLAFOND, 0.4, BRIQUE_INT, M.Brick, ouverturesFacade)

	-- Mur du fond (cour) : fenêtre de la chambre
	local ouverturesFond = { { De = 10.5, A = 19.5, Bas = SOL + 3.2, Haut = SOL + 10.6 } }
	Outils.Mur(d, "FondBrique", "X", -55.7, -24, 24, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesFond)
	Outils.Mur(d, "FondPlatre", "X", -55.2, -23, 23, SOL, PLAFOND, 0.4, BLANC_CHAUD, M.Plaster, ouverturesFond)

	-- Mur de gauche : plein (derrière les écrans du setup)
	Outils.Mur(d, "GaucheBrique", "Z", -23.7, -56, -22, 0, HAUT, 0.6, BRIQUE, M.Brick)
	Outils.Mur(d, "GauchePlatre", "Z", -23.2, -55.4, -22.6, SOL, PLAFOND, 0.4, BLANC_CHAUD, M.Plaster)

	-- Mur de droite (fenêtre de la chambre)
	local ouverturesDroite = { { De = -54.5, A = -49.5, Bas = SOL + 3.2, Haut = SOL + 10.6 } }
	Outils.Mur(d, "DroiteBrique", "Z", 23.7, -56, -22, 0, HAUT, 0.6, BRIQUE, M.Brick, ouverturesDroite)
	Outils.Mur(d, "DroitePlatre", "Z", 23.2, -55.4, -22.6, SOL, PLAFOND, 0.4, BLANC_CHAUD, M.Plaster, ouverturesDroite)

	-- Dalle des étages et toit
	b("DalleEtages", V(48, HAUT - PLAFOND - 1, 34), V(0, (PLAFOND + 0.6 + HAUT - 1) / 2 + 0.3, Z0), BRIQUE, M.Brick, d)
	b("Toit", V(49, 1, 35), V(0, HAUT + 0.5, Z0), RGB(70, 70, 75), M.Slate, d)
	b("Acrotere", V(49, 1.6, 0.6), V(0, HAUT + 1.3, -21.9), BRIQUE, M.Brick, d)
	b("Corniche", V(49, 0.8, 1.4), V(0, HAUT - 0.2, -21.6), RGB(225, 220, 210), M.Concrete, d)
	b("Bandeau", V(48.6, 0.6, 0.6), V(0, PLAFOND + 0.6, -21.8), RGB(225, 220, 210), M.Concrete, d)
	b("Soubassement", V(48.4, SOL + 0.6, 0.4), V(0, (SOL + 0.6) / 2, -21.85), RGB(110, 105, 100), M.Granite, d)

	-- Fenêtres des étages (décor, allumées la nuit au hasard)
	local etages = Outils.Modele("Etages", d)
	local repere = CFrame.new(0, 0, -22)
	local hasardEtages = Random.new(12)
	for etage = 0, 2 do
		local y = PLAFOND + 1 + etage * 10 + 5
		for _, x in { -18, -10, -2, 6, 14, 20 } do
			Ville.Fenetre(etages, repere, x, y, 3.2, 5, hasardEtages:NextNumber() < 0.5)
		end
		if etage == 1 then
			b("Balcon", V(14, 0.4, 2.4), V(-6, y - 2.8, -20.8), RGB(205, 205, 200), M.Concrete, d)
			local gc = b("GardeCorps", V(14, 2.4, 0.15), V(-6, y - 1.5, -19.65), ACIER, M.Metal, d)
			gc.Transparency = 0.2
			b("Jardiniere", V(3, 1, 1), V(-11, y - 2.1, -20.2), RGB(170, 90, 60), M.Slate, d)
		end
	end

	-- Fenêtres de l'appart (repère de l'appart : la façade intérieure est à z = 16)
	fenetre(d, "X", 15.8, -20.5, -13.5, 3.2, 10.6, -1, { Rideaux = true, Colonnes = 4 })
	fenetre(d, "X", 15.8, -11, -4.5, 3.2, 10.6, -1, { Rideaux = true, Colonnes = 4 })
	fenetre(d, "X", 15.8, 4.5, 10.5, 4.2, 10.6, -1, { Colonnes = 4 })
	fenetre(d, "X", 15.8, 18.5, 21.5, 7, 10.2, -1, { Depoli = true, Colonnes = 2 })
	fenetre(d, "X", -15.8, 10.5, 19.5, 3.2, 10.6, 1, { Rideaux = true, Colonnes = 5 })
	fenetre(d, "Z", 22.8, -15.5, -10.5, 3.2, 10.6, -1, { Colonnes = 3 })

	-- Radiateurs en fonte noirs (chambre et cuisine)
	local function radiateur(x: number, z: number, axe: "X" | "Z")
		for i = -5, 5 do
			local p = if axe == "X" then A(x + i * 0.36, 1.6, z) else A(x, 1.6, z + i * 0.36)
			local t = if axe == "X" then V(0.26, 2.4, 0.6) else V(0.6, 2.4, 0.26)
			b("Element", t, p, RGB(40, 40, 42), M.Metal, d)
		end
		local pied = if axe == "X" then A(x, 0.2, z) else A(x, 0.2, z)
		b("Socle", if axe == "X" then V(4.2, 0.4, 0.4) else V(0.4, 0.4, 4.2), pied, RGB(40, 40, 42), M.Metal, d)
	end
	radiateur(7.5, 15.3, "X")

	-- Plinthes des murs extérieurs (la façade en brique n'en a pas)
	plinthe(d, "X", -16, -23, 23, 1)
	plinthe(d, "Z", -23, -16, 16, 1)
	plinthe(d, "Z", 23, -16, 2, -1)
end

-- ---------------------------------------------------------------- cloisons et peintures

local function chambranle(
	parent: Instance,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	haut: number,
	epaisseur: number,
	couleur: Color3
)
	local function t(le: number, y: number): Vector3
		return if axe == "X" then V(le, y, epaisseur + 0.2) else V(epaisseur + 0.2, y, le)
	end
	local function p(le: number, y: number): Vector3
		return if axe == "X" then A(le, y, fixe) else A(fixe, y, le)
	end
	b("Chambranle", t(0.3, haut), p(de - 0.15, haut / 2), couleur, M.Wood, parent)
	b("Chambranle", t(0.3, haut), p(a + 0.15, haut / 2), couleur, M.Wood, parent)
	b("Chambranle", t(a - de + 0.6, 0.3), p((de + a) / 2, haut + 0.15), couleur, M.Wood, parent)
end

-- Porte intérieure ouverte (battant en chêne), charnière en repère de l'appart
local function porteOuverte(parent: Instance, charniere: Vector3, angle: number, largeur: number)
	local cf = CFrame.new(A(charniere.X, 0, charniere.Z)) * ry(angle)
	local battant = P({
		Nom = "Battant",
		Taille = V(largeur, 7.6, 0.22),
		CF = cf * CFrame.new(largeur / 2, 3.8, 0),
		Couleur = CHENE,
		Mat = M.Wood,
		Parent = parent,
	})
	for _, y in { 1.8, -1.6 } do
		P({
			Nom = "Panneau",
			Taille = V(largeur - 0.8, 2.6, 0.26),
			CF = battant.CFrame * CFrame.new(0, y, 0),
			Couleur = varier(CHENE, 0.05),
			Mat = M.Wood,
			Parent = parent,
		})
	end
	P({
		Nom = "Poignee",
		Taille = V(0.5, 0.1, 0.45),
		CF = battant.CFrame * CFrame.new(largeur / 2 - 0.35, 0, 0),
		Couleur = ACIER,
		Mat = M.Metal,
		Parent = parent,
	})
end

-- Verrière d'atelier : bas plein, puis vitrage à petits bois noirs jusqu'au plafond
local function verriere(parent: Instance, z: number, de: number, a: number)
	local m = Outils.Modele("Verriere", parent)
	local bas, haut = 3.4, 12
	local l = a - de
	local c = (de + a) / 2
	b("Allege", V(l, bas, 0.5), A(c, bas / 2, z), BLANC_CHAUD, M.Plaster, m)
	b("AppuiAllege", V(l, 0.15, 0.7), A(c, bas + 0.075, z), CHENE, M.Wood, m)
	local vitre = b("Vitre", V(l, haut - bas, 0.06), A(c, (bas + haut) / 2, z), RGB(210, 225, 235), M.Glass, m)
	vitre.Transparency = 0.88
	vitre.CastShadow = false
	local cols = math.floor(l / 1.6 + 0.5)
	for i = 0, cols do
		b(
			"Montant",
			V(if i == 0 or i == cols then 0.25 else 0.12, haut - bas, 0.25),
			A(de + l * i / cols, (bas + haut) / 2, z),
			ACIER,
			M.Metal,
			m
		)
	end
	for _, y in { bas + 0.1, bas + 2.9, bas + 5.6, haut - 0.1 } do
		b("Traverse", V(l, 0.14, 0.25), A(c, y, z), ACIER, M.Metal, m)
	end
end

local function cloisons()
	local d = Outils.Dossier("Cloisons", racine)

	-- Débarras (futur studio) : x de -6 à 6, z de -16 à -8
	Outils.Mur(d, "CloisonDebarras", "Z", -6, -55, -47, SOL, PLAFOND, 0.5, NUIT, M.Plaster)
	Outils.Mur(d, "CloisonDebarrasChambre", "Z", 6, -55, -41, SOL, PLAFOND, 0.5, ARGILE, M.Plaster)
	local porteDebarras = { { De = -1.5, A = 1.5, Bas = SOL, Haut = SOL + 7.6 } }
	Outils.Mur(
		d,
		"CloisonDebarrasAvant",
		"X",
		-47,
		-6.25,
		6.25,
		SOL,
		PLAFOND,
		0.5,
		BLANC_CHAUD,
		M.Plaster,
		porteDebarras
	)
	chambranle(d, "X", -8, -1.5, 1.5, 7.6, 0.5, ACIER)
	-- porte du débarras : noire, fermée, avec un panneau « futur studio »
	b("PorteDebarras", V(3, 7.6, 0.22), A(0, 3.8, -8), RGB(36, 36, 40), M.Wood, d)
	b("Poignee", V(0.5, 0.1, 0.5), A(1.0, 3.6, -7.7), LAITON, M.Metal, d)
	local pancarte = b("Pancarte", V(2.0, 1.2, 0.05), A(0, 5.5, -7.86), RGB(250, 246, 232), M.SmoothPlastic, d)
	Outils.Texte(pancarte, Enum.NormalId.Back, "FUTUR STUDIO\nniveau 7", RGB(40, 36, 32), Enum.Font.GothamBold)
	b("Cadenas", V(0.4, 0.5, 0.2), A(1.0, 3.2, -7.75), LAITON, M.Metal, d)
	-- côté couloir, le mur du débarras est blanc : la face côté setup reste sombre
	peinture(d, "Z", 6, -8, -2, 0, 12, -1, BLANC_CHAUD)
	plinthe(d, "X", -8, -6.25, -1.5, 1)
	plinthe(d, "X", -8, 1.5, 6.25, 1)
	plinthe(d, "Z", -6, -16, -8, -1, RGB(30, 32, 40))

	-- Chambre : verrière d'atelier côté cuisine, porte en chêne
	local porteChambre = { { De = 8, A = 11, Bas = SOL, Haut = SOL + 7.6 } }
	Outils.Mur(d, "CloisonChambre", "X", -41, 6, 11.5, SOL, PLAFOND, 0.5, BLANC_CHAUD, M.Plaster, porteChambre)
	verriere(d, -2, 11.5, 23)
	chambranle(d, "X", -2, 8, 11, 7.6, 0.5, CHENE_FONCE)
	porteOuverte(d, V(8.15, 0, -2.3), 90, 3) -- s'ouvre côté chambre, contre la cloison
	peinture(d, "X", -16, 6, 23, 0, 12, 1, ARGILE)
	peinture(d, "Z", 6, -16, -2, 0, 12, 1, ARGILE)
	plinthe(d, "X", -2, 11.5, 23, -1)
	plinthe(d, "X", -2, 11.5, 23, 1)

	-- Salle de bain
	Outils.Mur(d, "CloisonSdbCuisine", "Z", 13.5, -37, -23, SOL, PLAFOND, 0.5, BLANC_CHAUD, M.Plaster)
	local porteSdb = { { De = 15.5, A = 18.5, Bas = SOL, Haut = SOL + 7.6 } }
	Outils.Mur(d, "CloisonSdb", "X", -37, 13.25, 23, SOL, PLAFOND, 0.5, BLANC_CHAUD, M.Plaster, porteSdb)
	chambranle(d, "X", 2, 15.5, 18.5, 7.6, 0.5, CHENE_FONCE)
	porteOuverte(d, V(15.65, 0, 2.3), -90, 3) -- s'ouvre côté salle de bain
	plinthe(d, "X", 2, 13.25, 15.5, -1)
	plinthe(d, "X", 2, 18.5, 23, -1)
end

-- ---------------------------------------------------------------- salon (sans les meubles achetés)

local function salon()
	local d = Outils.Dossier("Salon", racine)
	-- mur vert sauge avec lambris (soubassement à moulures)
	peinture(d, "Z", -23, -2, 16, 0, 12, 1, VERT_SAUGE)
	for _, z in { 1.5, 6.5, 11.5 } do
		local moulures =
			{ { 0, 3.4, 4.2, 0.12 }, { 0, 0.9, 4.2, 0.12 }, { -2.05, 2.15, 0.12, 2.6 }, { 2.05, 2.15, 0.12, 2.6 } }
		for _, mo in moulures do
			b("Moulure", V(0.08, mo[4], mo[3]), A(-22.92, mo[2], z + mo[1]), varier(VERT_SAUGE, 0.06), M.Wood, d)
		end
	end
	b("Cimaise", V(0.14, 0.18, 18), A(-22.9, 4.2, 7), varier(VERT_SAUGE, 0.08), M.Wood, d)
	plinthe(d, "Z", -23, -2, 16, 1, RGB(70, 92, 76))

	-- banquette basse en chêne sous la fenêtre de droite du salon, avec coussins
	b("Banquette", V(6, 1.5, 1.8), A(-7.75, 0.75, 14.9), CHENE, M.Wood, d)
	b("Coussin", V(5.6, 0.5, 1.6), A(-7.75, 1.75, 14.9), RGB(214, 200, 176), M.Fabric, d)
	b(
		"CoussinDos",
		V(1.6, 1.4, 0.5),
		A(-9.6, 2.6, 15.5),
		RGB(180, 110, 80),
		M.Fabric,
		d,
		CFrame.Angles(math.rad(-10), 0, 0)
	)
	b(
		"CoussinDos",
		V(1.5, 1.3, 0.5),
		A(-7.9, 2.55, 15.5),
		RGB(90, 110, 96),
		M.Fabric,
		d,
		CFrame.Angles(math.rad(-10), 0, 0)
	)
	b("Plaid", V(1.2, 0.15, 1.7), A(-5.6, 2.06, 14.9), RGB(225, 215, 196), M.Fabric, d)
	livres(d, A(-6.3, 2.0, 14.5), 0.9, "X")

	-- plantes : une grande dans le coin, une suspendue à la poutre, des petites sur l'appui
	plantePot(d, A(-21.6, 0, 1.0), 5.5, RGB(220, 214, 202))
	planteSuspendue(d, A(-17, 11.0, 11), 2.2)
	plantePot(d, A(-15, 3.2, 15.4), 1.2, RGB(196, 120, 84))
	plantePot(d, A(-18.8, 3.2, 15.4), 0.9, RGB(232, 226, 214))

	-- grand miroir arrondi posé contre le mur, côté entrée
	local miroir = b("Miroir", V(0.12, 6.5, 2.8), A(-22.7, 3.4, -0.4), RGB(210, 220, 225), M.Glass, d)
	miroir.Reflectance = 0.55
	b("CadreMiroir", V(0.1, 6.7, 3.0), A(-22.78, 3.4, -0.4), LAITON, M.Metal, d)

	-- tableaux au-dessus du lambris
	cadre(d, "Z", -23, 12.4, 7.6, 1, 2.6, 3.4, { RGB(200, 120, 80), RGB(230, 200, 150), RGB(70, 90, 80) })
	cadre(d, "Z", -23, 15.0, 7.0, 1, 1.4, 1.8, { RGB(60, 70, 110), RGB(220, 190, 120) })

	-- éclairage du salon : rail de spots et gorge LED le long de la brique
	rail(d, -20, -6, 8, 4, 1.2)
	gorgeLed(d, "X", 16, -23, -2.5, -1, CHAUD, 0.6)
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
	-- traverse et imposte vitrée au-dessus de la porte
	b("Traverse", V(4.5, 0.4, 1.0), A(0, 7.8, 15.8), ACIER, M.Metal, d)
	fenetre(d, "X", 15.8, -2.25, 2.25, 8.0, 10.6, -1, { Colonnes = 3, Appui = false })

	-- porte d'entrée battante vert sapin (ouverte par le client quand le joueur s'approche)
	local porte = Outils.Modele("PorteEntree", d)
	local charniere = V(-2.2, SOL, -22.55)
	local vert = RGB(38, 66, 58)
	local battant = P({
		Nom = "Battant",
		Taille = V(4.4, 7.7, 0.3),
		CF = CFrame.new(charniere + V(2.2, 3.85, 0)),
		Couleur = vert,
		Mat = M.Wood,
		Parent = porte,
	})
	for i = 0, 1 do
		P({
			Nom = "Moulure",
			Taille = V(3.2, 2.8, 0.05),
			CF = battant.CFrame * CFrame.new(0, 1.7 - i * 3.5, 0.17),
			Couleur = RGB(46, 78, 68),
			Mat = M.Wood,
			Parent = porte,
		})
		P({
			Nom = "MouluresInt",
			Taille = V(3.2, 2.8, 0.05),
			CF = battant.CFrame * CFrame.new(0, 1.7 - i * 3.5, -0.17),
			Couleur = RGB(46, 78, 68),
			Mat = M.Wood,
			Parent = porte,
		})
	end
	for _, cote in { 1, -1 } do
		P({
			Nom = "Poignee",
			Taille = V(0.7, 0.12, 0.2),
			CF = battant.CFrame * CFrame.new(1.6, -0.2, 0.25 * cote),
			Couleur = LAITON,
			Mat = M.Metal,
			Parent = porte,
		})
	end
	P({
		Nom = "Heurtoir",
		Taille = V(0.7, 0.7, 0.12),
		CF = battant.CFrame * CFrame.new(0, 2.6, 0.22),
		Couleur = LAITON,
		Mat = M.Metal,
		Parent = porte,
	})
	porte.WorldPivot = CFrame.new(charniere)
	porte:SetAttribute("Angle", 105) -- vers l'intérieur
	CollectionService:AddTag(porte, "PorteBattante")

	-- dehors : numéro, interphone, appliques, enseigne de l'immeuble
	local numero = b("Numero", V(1, 1, 0.1), V(3.4, SOL + 6.5, -21.95), RGB(30, 60, 120), M.SmoothPlastic, d)
	Outils.Texte(numero, Enum.NormalId.Back, "12", RGB(255, 255, 255), Enum.Font.GothamBlack)
	b("Interphone", V(0.8, 1.4, 0.15), V(3.4, SOL + 4.2, -21.95), INOX, M.Metal, d)
	for _, x in { -3.6, 3.6 } do
		local applique = b("Applique", V(0.8, 1.2, 0.6), V(x, SOL + 8, -21.7), ACIER, M.Metal, d)
		local ampoule =
			b("AmpouleApplique", V(0.5, 0.6, 0.3), V(x, SOL + 7.9, -21.45), RGB(255, 220, 160), M.SmoothPlastic, d)
		CollectionService:AddTag(ampoule, "NeonNocturne")
		Outils.Nocturne(Outils.Lumiere(applique, "Point", RGB(255, 210, 150), 12, 1.2))
	end
	local enseigne = b("Enseigne", V(12, 1.4, 0.2), V(0, PLAFOND + 2.2, -21.85), RGB(240, 235, 220), M.Concrete, d)
	Outils.Texte(enseigne, Enum.NormalId.Back, "RÉSIDENCE DES TILLEULS", RGB(60, 50, 40), Enum.Font.Garamond)

	-- dedans : patères, banc à chaussures, miroir rond, interrupteur
	b("Paillasson", V(3.5, 0.06, 2.2), A(0, 0.03, 14.4), RGB(150, 116, 70), M.Fabric, d)
	b("Planche", V(0.3, 0.3, 4), A(-3.6, 6.6, 12.6), CHENE, M.Wood, d)
	for i = 0, 3 do
		boule("Patere", 0.3, A(-3.35, 6.3, 11.1 + i), LAITON, M.Metal, d)
	end
	b("Casquette", V(0.7, 0.35, 0.8), A(-3.3, 6.05, 12.1), RGB(40, 40, 44), M.Fabric, d)
	b("Tote", V(0.2, 1.5, 1.1), A(-3.3, 5.5, 14.1), RGB(226, 216, 196), M.Fabric, d)
	-- banc à chaussures en chêne
	b("Banc", V(1.4, 0.2, 3.6), A(-4.5, 1.6, 12.6), CHENE, M.Wood, d)
	for _, dz in { -1.6, 1.6 } do
		b("PiedBanc", V(1.3, 1.5, 0.15), A(-4.5, 0.75, 12.6 + dz), ACIER, M.Metal, d)
	end
	b("EtagereBanc", V(1.3, 0.1, 3.4), A(-4.5, 0.45, 12.6), CHENE, M.Wood, d)
	for i = 0, 2 do
		b(
			"Basket",
			V(0.5, 0.45, 1.0),
			A(-4.5 + (i % 2) * 0.1, 0.75, 11.3 + i * 1.2),
			if i == 1 then RGB(230, 230, 230) else RGB(40, 40, 44),
			M.Fabric,
			d
		)
	end
	b("Interrupteur", V(0.35, 0.5, 0.05), A(3, 4.2, 15.75), BLANC, M.SmoothPlastic, d)

	-- cartons laissés par le déménagement des parents (petite touche d'histoire)
	local c1 = b("VieuxCarton", V(2.4, 2, 2), A(-4.3, 1, -6.6), RGB(185, 145, 100), M.Cardboard, d, ry(8))
	Outils.Texte(c1, Enum.NormalId.Front, "AFFAIRES\nDE PAPA", RGB(40, 30, 20), Enum.Font.PermanentMarker)
	b("VieuxCarton", V(2, 1.6, 1.8), A(-4.4, 2.8, -6.6), RGB(195, 155, 110), M.Cardboard, d, ry(20))
	b(
		"Vinyles",
		V(1.2, 1.2, 0.3),
		A(-2.6, 0.6, -7.3),
		RGB(30, 30, 30),
		M.SmoothPlastic,
		d,
		ry(-10) * CFrame.Angles(math.rad(-12), 0, 0)
	)

	-- applique d'entrée
	suspension(d, 0, 12.5, 2.2, 1.5, RGB(36, 66, 58), 0.6, 16)
end

-- ---------------------------------------------------------------- cuisine

local function cuisine()
	local d = Outils.Dossier("Cuisine", racine)
	local xMur = 13.25
	local facade = RGB(34, 36, 38) -- façades noires mates
	local plan = RGB(232, 228, 220) -- plan de travail façon marbre blanc

	-- crédence en zellige blanc sur toute la longueur, jusqu'aux étagères
	faience(d, "Z", xMur, 2.4, 15.8, 3.35, 7.5, -1, RGB(238, 236, 230), 0.9, 0.45)

	-- meubles bas (façades noires, poignées laiton) + plan de travail
	for i = 0, 5 do
		local z = 4.3 + i * 2
		b("MeubleBas", V(2.3, 2.8, 1.95), A(xMur - 1.15, 1.6, z), facade, M.SmoothPlastic, d)
		b("PoigneeMeuble", V(0.08, 0.08, 1.0), A(xMur - 2.34, 2.7, z), LAITON, M.Metal, d)
		b("Joint", V(0.02, 2.8, 0.04), A(xMur - 2.31, 1.6, z + 0.99), RGB(20, 20, 22), M.SmoothPlastic, d)
	end
	b("Socle", V(2.1, 0.2, 12), A(xMur - 1.05, 0.1, 9.3), ACIER, M.SmoothPlastic, d)
	b("PlanDeTravail", V(2.6, 0.22, 12.1), A(xMur - 1.3, 3.11, 9.3), plan, M.Marble, d)
	-- évier et robinet laiton col de cygne
	b("Bac", V(1.5, 0.08, 2.0), A(xMur - 1.25, 3.18, 7.3), RGB(150, 152, 156), M.Metal, d)
	b("Robinet", V(0.15, 1.3, 0.15), A(xMur - 0.35, 3.85, 7.3), LAITON, M.Metal, d)
	b("Bec", V(0.9, 0.13, 0.13), A(xMur - 0.75, 4.45, 7.3), LAITON, M.Metal, d)
	b("BecBas", V(0.13, 0.4, 0.13), A(xMur - 1.15, 4.3, 7.3), LAITON, M.Metal, d)
	-- plaques et four encastré
	b("Plaques", V(1.9, 0.04, 2.2), A(xMur - 1.25, 3.23, 11.4), RGB(20, 20, 22), M.Glass, d)
	for _, dz in { -0.5, 0.5 } do
		for _, dx in { -0.45, 0.45 } do
			local feu =
				cyl("Foyer", 0.02, 0.7, A(xMur - 1.25 + dx, 3.26, 11.4 + dz), RGB(70, 70, 76), M.SmoothPlastic, d)
			feu.CastShadow = false
		end
	end
	b("Four", V(0.05, 1.9, 1.8), A(xMur - 2.33, 1.75, 11.3), RGB(15, 15, 18), M.Glass, d)
	b("PoigneeFour", V(0.12, 0.1, 1.5), A(xMur - 2.4, 2.85, 11.3), LAITON, M.Metal, d)
	-- étagères ouvertes en chêne à la place des meubles hauts
	for _, y in { 7.9, 9.9 } do
		b("Etagere", V(1.2, 0.2, 9.0), A(xMur - 0.6, y, 8.6), CHENE, M.Wood, d)
		for _, z in { 4.6, 12.6 } do
			b("Equerre", V(0.9, 0.5, 0.1), A(xMur - 0.5, y - 0.35, z), LAITON, M.Metal, d)
		end
	end
	-- vaisselle et bocaux sur les étagères
	for i = 0, 5 do
		local z = 4.8 + i * 0.55
		cyl("Assiette", 1.0, 0.12, A(xMur - 0.55, 8.5, z), BLANC, M.SmoothPlastic, d).CFrame = CFrame.new(
			A(xMur - 0.55, 8.5, z)
		) * CFrame.Angles(0, math.rad(90), 0)
	end
	for i = 0, 3 do
		cyl("Bocal", 0.8, 0.55, A(xMur - 0.6, 8.4, 9 + i * 0.8), RGB(220, 230, 225), M.Glass, d).Transparency = 0.3
	end
	for i = 0, 4 do
		cyl(
			"Tasse",
			0.45,
			0.45,
			A(xMur - 0.6, 10.25, 5 + i * 0.7),
			if i % 2 == 0 then RGB(200, 120, 90) else BLANC,
			M.SmoothPlastic,
			d
		)
	end
	plantePot(d, A(xMur - 0.6, 10.0, 11.8), 1.2, RGB(232, 226, 214))
	planteSuspendue(d, A(xMur - 0.6, 10.0, 12.9), 0.1)
	-- hotte noire au-dessus des plaques (entre les étagères)
	b("Hotte", V(1.8, 0.5, 2.2), A(xMur - 0.9, 7.3, 11.4), ACIER, M.Metal, d)
	b("Conduit", V(0.8, 4.4, 1.0), A(xMur - 0.45, 9.7, 11.4), ACIER, M.Metal, d)
	local spotHotte = b("SpotHotte", V(0.6, 0.05, 0.6), A(xMur - 0.9, 7.03, 11.4), RGB(255, 236, 200), M.Neon, d)
	Outils.Lumiere(spotHotte, "Spot", CHAUD, 8, 0.8, Enum.NormalId.Bottom, 80, false)
	-- réglette LED sous l'étagère basse (éclaire la crédence)
	local reglette = b("Reglette", V(0.15, 0.06, 8.6), A(xMur - 1.0, 7.77, 8.6), RGB(255, 230, 190), M.Neon, d)
	Outils.Lumiere(reglette, "Surface", CHAUD, 6, 0.9, Enum.NormalId.Bottom, 120, false)

	-- colonne frigo encastrée (chêne)
	b("Colonne", V(2.6, 11.6, 2.6), A(12.0, 5.8, 2.85), CHENE, M.Wood, d)
	b("PorteFrigo", V(0.1, 6.2, 2.3), A(10.66, 4.1, 2.85), varier(CHENE, 0.04), M.Wood, d)
	b("PorteHaute", V(0.1, 3.6, 2.3), A(10.66, 9.6, 2.85), varier(CHENE, 0.04), M.Wood, d)
	b("PorteCongel", V(0.1, 0.9, 2.3), A(10.66, 0.55, 2.85), varier(CHENE, 0.04), M.Wood, d)
	b("PoigneeFrigo", V(0.1, 2.4, 0.12), A(10.58, 4.6, 3.9), LAITON, M.Metal, d)
	local aimant = b(
		"Photo",
		V(0.05, 1.0, 0.8),
		A(10.6, 5.6, 2.4),
		RGB(250, 250, 245),
		M.SmoothPlastic,
		d,
		ry(0) * CFrame.Angles(math.rad(4), 0, 0)
	)
	Outils.Texte(aimant, Enum.NormalId.Left, "♥\nPapa\n& Maman", RGB(200, 60, 80), Enum.Font.IndieFlower)

	-- petit électroménager
	b("CafetiereCorps", V(1.0, 1.4, 0.9), A(xMur - 1.0, 3.9, 13.8), RGB(200, 60, 50), M.SmoothPlastic, d)
	b("CafetiereVerre", V(0.6, 0.6, 0.6), A(xMur - 1.5, 3.55, 13.8), RGB(60, 40, 30), M.Glass, d)
	cyl("Bouilloire", 0.9, 0.7, A(xMur - 1.2, 3.68, 9.6), RGB(230, 226, 218), M.SmoothPlastic, d)
	b("Planche", V(1.6, 0.1, 1.0), A(xMur - 1.2, 3.27, 5.2), CHENE, M.Wood, d, ry(8))
	b("BarreAimantee", V(0.1, 0.15, 1.6), A(xMur - 0.08, 5.6, 5.4), ACIER, M.Metal, d)
	for i = 0, 2 do
		b("Couteau", V(0.05, 1.0, 0.18), A(xMur - 0.14, 5.25, 4.9 + i * 0.5), INOX, M.Metal, d)
	end
	cyl("Corbeille", 0.4, 1.3, A(6.4, 3.33, 8.0), CHENE_FONCE, M.Wood, d)
	for i = 0, 3 do
		boule(
			"Fruit",
			0.4,
			A(6.2 + (i % 2) * 0.4, 3.6, 7.8 + (i // 2) * 0.4),
			if i % 2 == 0 then RGB(230, 140, 40) else RGB(190, 40, 40),
			M.SmoothPlastic,
			d
		)
	end

	-- table en chêne massif sur pieds noirs, avec la lettre des parents et les clés
	b("Table", V(4.6, 0.3, 3.2), A(6.5, 2.95, 9), CHENE, M.Wood, d)
	for _, dx in { -1.95, 1.95 } do
		for _, dz in { -1.25, 1.25 } do
			b("PiedTable", V(0.2, 2.8, 0.2), A(6.5 + dx, 1.4, 9 + dz), ACIER, M.Metal, d)
		end
		b("Entretoise", V(0.15, 0.15, 2.5), A(6.5 + dx, 0.5, 9), ACIER, M.Metal, d)
	end
	-- chaises : deux en bois, un banc
	for _, dz in { -2.3, 2.3 } do
		local dir = if dz < 0 then -1 else 1
		for _, dx in { -1.0, 1.0 } do
			local cx, cz = 6.5 + dx, 9 + dz
			b("Assise", V(1.5, 0.15, 1.5), A(cx, 1.85, cz), CHENE, M.Wood, d)
			b("DossierChaise", V(1.4, 0.7, 0.12), A(cx, 3.5, cz + 0.68 * dir), CHENE, M.Wood, d)
			for _, ax in { -0.62, 0.62 } do
				b("Montant", V(0.12, 3.1, 0.12), A(cx + ax, 2.3, cz + 0.65 * dir), ACIER, M.Metal, d)
				b("PiedChaise", V(0.12, 1.8, 0.12), A(cx + ax, 0.9, cz - 0.62 * dir), ACIER, M.Metal, d)
			end
		end
	end
	local lettre =
		b("LettreDesParents", V(1.0, 0.03, 1.4), A(6.1, 3.115, 9.1), RGB(252, 250, 242), M.SmoothPlastic, d, ry(15))
	b("Enveloppe", V(1.2, 0.03, 0.8), A(7.0, 3.11, 8.6), RGB(240, 225, 190), M.SmoothPlastic, d, ry(-20))
	b("Cles", V(0.5, 0.06, 0.2), A(5.6, 3.13, 9.8), LAITON, M.Metal, d)
	b("Vase", V(0.5, 1.0, 0.5), A(7.6, 3.6, 9.6), RGB(220, 214, 200), M.Concrete, d)
	boule("Fleur", 0.5, A(7.6, 4.3, 9.6), RGB(240, 200, 80), M.SmoothPlastic, d)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "PromptLettre"
	pp.ActionText = "Relire la lettre"
	pp.ObjectText = "Lettre des parents"
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 8
	pp.Parent = lettre

	-- suspension au-dessus de la table
	suspension(d, 6.5, 9, 4.6, 2.4, ACIER, 1.1, 20)
	-- plante sur l'appui de fenêtre
	plantePot(d, A(6, 4.2, 15.4), 1.0, RGB(196, 120, 84))
	plantePot(d, A(8.6, 4.2, 15.4), 0.8, RGB(232, 226, 214))
end

-- ---------------------------------------------------------------- salle de bain

local function salleDeBain()
	local d = Outils.Dossier("SalleDeBain", racine)
	local zellige = RGB(78, 128, 112)
	-- zellige vert sur le mur de la douche (toute hauteur) et à mi-hauteur ailleurs
	faience(d, "Z", 23, 2.3, 6.4, 0, 9.5, -1, zellige, 0.75, 0.75)
	faience(d, "X", 2.25, 19.4, 23, 0, 9.5, 1, zellige, 0.75, 0.75)
	faience(d, "Z", 23, 6.4, 16, 0, 4.2, -1, zellige, 0.75, 0.75)
	faience(d, "X", 15.8, 13.75, 23, 0, 4.2, -1, zellige, 0.75, 0.75)
	faience(d, "Z", 13.75, 2.3, 16, 0, 4.2, 1, zellige, 0.75, 0.75)
	-- WC suspendu
	local x, z = 22.0, 12.4
	b("Bati", V(1.0, 4.2, 2.2), A(22.5, 2.1, z), BLANC, M.SmoothPlastic, d)
	b("Cuvette", V(1.9, 1.0, 1.4), A(x - 0.6, 1.4, z), BLANC, M.SmoothPlastic, d)
	b("Abattant", V(1.9, 0.12, 1.45), A(x - 0.6, 1.95, z), BLANC, M.SmoothPlastic, d)
	b("Plaque", V(0.05, 0.6, 1.0), A(21.95, 4.6, z), ACIER, M.Metal, d)
	cyl("Rouleau", 0.45, 0.45, A(22.6, 2.8, z - 1.7), BLANC, M.Fabric, d)
	-- meuble vasque en chêne, vasque posée, miroir rond rétroéclairé (contre la façade)
	b("MeubleVasque", V(4.0, 1.6, 1.7), A(16.4, 2.4, 14.95), CHENE, M.Wood, d)
	b("Rainure", V(3.8, 0.05, 0.05), A(16.4, 2.4, 14.09), CHENE_FONCE, M.Wood, d)
	cyl("Vasque", 0.5, 1.5, A(16.4, 3.45, 14.9), BLANC, M.Marble, d)
	b("Robinet", V(0.12, 1.1, 0.12), A(16.4, 3.75, 15.6), ACIER, M.Metal, d)
	b("Bec", V(0.12, 0.12, 0.5), A(16.4, 4.25, 15.4), ACIER, M.Metal, d)
	local miroir = cyl("Miroir", 0.08, 3.0, A(16.4, 6.6, 15.72), RGB(210, 220, 225), M.Glass, d)
	miroir.CFrame = CFrame.new(A(16.4, 6.6, 15.72)) * ry(90)
	miroir.Reflectance = 0.6
	local halo = cyl("Halo", 0.04, 3.2, A(16.4, 6.6, 15.78), RGB(255, 236, 210), M.Neon, d)
	halo.CFrame = CFrame.new(A(16.4, 6.6, 15.78)) * ry(90)
	Outils.Lumiere(halo, "Point", CHAUD, 10, 0.8, nil, nil, false)
	b("Savon", V(0.3, 0.6, 0.3), A(15.4, 3.5, 15.2), RGB(200, 170, 120), M.Glass, d)
	-- douche à l'italienne avec paroi vitrée cadre noir
	b("Receveur", V(3.6, 0.06, 4.0), A(21.2, 0.03, 4.3), RGB(70, 72, 74), M.Slate, d)
	local paroi = b("Paroi", V(0.06, 8, 3.2), A(19.4, 4.0, 4.0), RGB(220, 235, 240), M.Glass, d)
	paroi.Transparency = 0.82
	paroi.CastShadow = false
	b("CadreParoi", V(0.12, 0.12, 3.2), A(19.4, 8.0, 4.0), ACIER, M.Metal, d)
	b("CadreParoi", V(0.12, 8, 0.12), A(19.4, 4.0, 5.6), ACIER, M.Metal, d)
	b("Barre", V(0.08, 0.08, 1.6), A(19.4, 9.0, 3.2), ACIER, M.Metal, d)
	b("Colonne", V(0.12, 7.5, 0.12), A(22.8, 4.6, 3.4), ACIER, M.Metal, d)
	cyl("PommeauPluie", 0.1, 1.4, A(22.2, 8.3, 3.4), ACIER, M.Metal, d)
	b("BrasPommeau", V(0.6, 0.08, 0.08), A(22.5, 8.4, 3.4), ACIER, M.Metal, d)
	b("Niche", V(0.1, 1.2, 2.0), A(22.95, 4.5, 5.0), RGB(40, 60, 54), M.SmoothPlastic, d)
	-- porte-serviettes échelle, serviettes, tapis, plante
	for _, dz in { -0.7, 0.7 } do
		b("Echelle", V(0.1, 6, 0.1), A(13.95, 3, 9 + dz), CHENE, M.Wood, d, CFrame.Angles(0, 0, math.rad(-6)))
	end
	for i = 0, 3 do
		b("Barreau", V(0.08, 0.08, 1.4), A(13.95 + 0.11 * i, 1.4 + i * 1.3, 9), CHENE, M.Wood, d)
	end
	b("Serviette", V(0.35, 2.0, 1.3), A(14.2, 4.2, 9), RGB(230, 220, 200), M.Fabric, d)
	b("Serviette", V(0.3, 1.4, 1.2), A(14.0, 2.5, 9), RGB(200, 130, 100), M.Fabric, d)
	b("TapisBain", V(2.6, 0.05, 1.6), A(18.2, 0.03, 9.5), RGB(236, 230, 216), M.Fabric, d)
	plantePot(d, A(19.0, 0, 14.6), 2.6, RGB(232, 226, 214))
	-- spots encastrés
	for _, p in { A(17, 0, 10), A(21, 0, 4) } do
		local spot = b("Spot", V(0.6, 0.05, 0.6), V(p.X, PLAFOND - 0.62, p.Z), RGB(255, 236, 210), M.Neon, d)
		Outils.Lumiere(spot, "Spot", CHAUD, 14, 0.9, Enum.NormalId.Bottom, 80, true)
	end
end

-- ---------------------------------------------------------------- chambre

local function chambre()
	local d = Outils.Dossier("Chambre", racine)
	-- niches de chevet et appliques en laiton
	for _, x in { 9.6, 20.4 } do
		b("Chevet", V(1.8, 0.2, 1.6), A(x, 2.6, -15.2), CHENE, M.Wood, d)
		b("Livres", V(0.8, 0.2, 1.0), A(x - 0.3, 2.8, -15.2), RGB(60, 90, 110), M.SmoothPlastic, d)
		local tige = b("Applique", V(0.12, 0.12, 1.0), A(x, 6.6, -15.5), LAITON, M.Metal, d)
		tige.Name = "Applique"
		local abat = cyl("AbatJour", 0.8, 0.8, A(x, 6.5, -14.9), RGB(240, 230, 210), M.Fabric, d)
		Outils.Lumiere(abat, "Point", CHAUD, 9, 0.8, nil, nil, true)
	end
	-- armoire encastrée toute hauteur, portes en chêne
	b("Armoire", V(2.6, 11.6, 6.8), A(21.6, 5.8, -6.6), BLANC_CHAUD, M.Wood, d)
	for i = 0, 2 do
		b("PorteArmoire", V(0.1, 11.2, 2.2), A(20.25, 5.8, -8.85 + i * 2.25), varier(CHENE, 0.04), M.Wood, d)
		b("PoigneeArmoire", V(0.1, 2.0, 0.1), A(20.15, 5.0, -8.85 + i * 2.25 + 0.95), LAITON, M.Metal, d)
	end
	-- banc au pied du lit, panier de linge, miroir posé
	cyl("PanierLinge", 1.6, 1.4, A(21.6, 0.8, -14.8), RGB(200, 180, 140), M.Fabric, d)
	local miroir = b(
		"Miroir",
		V(0.12, 6.5, 2.4),
		A(6.6, 3.3, -6.0),
		RGB(210, 220, 225),
		M.Glass,
		d,
		CFrame.Angles(0, 0, math.rad(-6))
	)
	miroir.Reflectance = 0.55
	b("CadreMiroir", V(0.1, 6.7, 2.6), A(6.45, 3.3, -6.0), CHENE_FONCE, M.Wood, d, CFrame.Angles(0, 0, math.rad(-6)))
	b("TapisChambre", V(9, 0.05, 5.5), A(15, 0.03, -9.5), RGB(214, 204, 186), M.Fabric, d)
	plantePot(d, A(7.6, 0, -14.6), 4.0, RGB(196, 120, 84))
	cadre(d, "Z", 6, -12, 7, 1, 3.6, 2.6, { RGB(240, 200, 160), RGB(160, 90, 70), RGB(230, 170, 120) })
	-- suspension en papier (boule) au centre
	local boulePapier = boule("Lanterne", 2.2, A(15, 9.4, -9.5), RGB(248, 240, 226), M.Fabric, d)
	b("Fil", V(0.05, 1.5, 0.05), A(15, 11.25, -9.5), ACIER, M.Plastic, d)
	Outils.Lumiere(boulePapier, "Point", CHAUD, 18, 0.8, nil, nil, true)
	-- couloir : petite lumière
	local spot = b("SpotCouloir", V(0.6, 0.05, 0.6), A(18, 11.98, 0), RGB(255, 236, 210), M.Neon, d)
	Outils.Lumiere(spot, "Spot", CHAUD, 14, 0.7, Enum.NormalId.Bottom, 80, true)
end

-- ---------------------------------------------------------------- coin setup

local function coinSetup()
	local d = Outils.Dossier("CoinSetup", racine)
	-- murs sombres : mur des écrans, mur du fond, et la face du débarras (le fond des vidéos)
	peinture(d, "Z", -23, -16, -2, 0, 12, 1, NUIT)
	peinture(d, "X", -16, -23, -6, 0, 12, 1, NUIT)
	plinthe(d, "Z", -23, -16, -2, 1, RGB(30, 32, 40))
	plinthe(d, "X", -16, -23, -6.25, 1, RGB(30, 32, 40))
	-- tasseaux en chêne derrière les écrans, avec ruban LED derrière
	for i = 0, 18 do
		b("Tasseau", V(0.25, 11.4, 0.35), A(-22.82, 5.9, -15.4 + i * 0.5), varier(CHENE, 0.05), M.Wood, d)
	end
	local ledEcrans = b("RubanLedEcrans", V(0.08, 0.1, 9.2), A(-22.6, 11.55, -11), RGB(150, 110, 255), M.Neon, d)
	Outils.Lumiere(ledEcrans, "Surface", RGB(150, 110, 255), 10, 0.9, Enum.NormalId.Bottom, 120, false)
	-- étagères murales au fond, avec figurines, plante et boîtes
	for _, y in { 6.5, 8.8 } do
		b("Etagere", V(6, 0.2, 1.1), A(-18.5, y, -15.4), ACIER, M.Metal, d)
		local led = b("LedEtagere", V(5.8, 0.05, 0.08), A(-18.5, y - 0.13, -15.0), RGB(90, 200, 255), M.Neon, d)
		Outils.Lumiere(led, "Surface", RGB(90, 200, 255), 4, 0.6, Enum.NormalId.Bottom, 100, false)
	end
	for i = 0, 3 do
		local x = -20.8 + i * 1.4
		b(
			"Figurine",
			V(0.5, 0.9, 0.5),
			A(x, 7.05, -15.4),
			({ RGB(230, 80, 90), RGB(255, 200, 60), RGB(80, 180, 255), RGB(160, 255, 120) })[i + 1],
			M.SmoothPlastic,
			d
		)
		boule(
			"Tete",
			0.5,
			A(x, 7.7, -15.4),
			({ RGB(230, 80, 90), RGB(255, 200, 60), RGB(80, 180, 255), RGB(160, 255, 120) })[i + 1],
			M.SmoothPlastic,
			d
		)
	end
	plantePot(d, A(-16.2, 8.9, -15.4), 0.9, RGB(30, 30, 34))
	livres(d, A(-21.2, 8.9, -15.4), 2.2, "X")
	b("Manette", V(1.0, 0.25, 0.6), A(-18.0, 9.03, -15.3), RGB(240, 240, 245), M.SmoothPlastic, d)
	-- néon décoratif au mur du fond
	local neon = b("NeonSignature", V(3.6, 0.8, 0.08), A(-18.5, 4.6, -15.9), RGB(255, 80, 150), M.Neon, d)
	Outils.Texte(neon, Enum.NormalId.Front, "créer > dormir", RGB(255, 235, 245), Enum.Font.Sarpanch)
	Outils.Lumiere(neon, "Point", RGB(255, 80, 150), 8, 0.6, nil, nil, false)
	-- tapis gris rond sous la chaise
	local tapis = cyl("TapisSetup", 0.05, 7.5, A(-16.8, 0.03, -11), RGB(70, 72, 80), M.Fabric, d)
	tapis.CastShadow = false
	-- gorge LED violette au plafond (côté fond des vidéos)
	gorgeLed(d, "Z", -6, -16, -8.3, -1, RGB(140, 90, 255), 0.5)
	-- spots au rail
	rail(d, -21, -9, -4.5, 3, 0.9)

	-- bureau en chêne sur pieds noirs
	local R = Lieux.RepereBureau
	local HB = Lieux.HauteurBureau
	local function lb(nom: string, taille: Vector3, pos: Vector3, couleur: Color3, mat: Enum.Material?): Part
		return Outils.L(R, d, nom, taille, pos, couleur, mat)
	end
	lb("Plateau", V(8.4, 0.25, 3.5), V(0, HB - 0.125, 0), CHENE, M.Wood)
	for _, x in { -3.9, 3.9 } do
		lb("Montant", V(0.25, HB - 0.25, 3.0), V(x, (HB - 0.25) / 2, -0.1), ACIER, M.Metal)
	end
	lb("Traverse", V(7.6, 0.35, 0.15), V(0, 1.4, -1.4), ACIER, M.Metal)
	lb("Caisson", V(1.6, 2.2, 2.6), V(2.8, 1.15, -0.3), RGB(40, 40, 44), M.Wood)
	lb("TiroirHaut", V(1.4, 0.05, 0.6), V(2.8, 1.9, 1.01), LAITON, M.Metal)
	lb("GoulotteCables", V(5, 0.3, 0.4), V(0, HB - 0.45, -1.4), ACIER, M.SmoothPlastic)
	lb("TapisBureau", V(7.6, 0.03, 2.8), V(0, HB + 0.015, 0.2), RGB(35, 35, 40), M.Fabric)
	lb("Multiprise", V(1.2, 0.2, 0.4), V(-3.0, 0.1, -1.2), BLANC, M.SmoothPlastic)
	lb("Mug", V(0.35, 0.45, 0.35), V(-3.5, HB + 0.22, 0.9), RGB(230, 226, 218), M.SmoothPlastic)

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
		Outils.L(fixe, chaise, "Accoudoir", V(0.25, 0.15, 1.4), V(x, 3.0, 0.1), ACIER, M.SmoothPlastic)
		Outils.L(fixe, chaise, "SupportAccoudoir", V(0.15, 0.8, 0.15), V(x, 2.6, 0.3), ACIER, M.Metal)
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
			ACIER,
			M.SmoothPlastic,
			CFrame.Angles(0, a, 0)
		)
		Outils.Boule(fixe, chaise, "Roulette", 0.3, V(math.sin(a) * 1.25, 0.15, math.cos(a) * 1.25), ACIER, M.Rubber)
	end
end

-- ---------------------------------------------------------------- lumière du jour

-- Un peu de lumière qui « tombe » des fenêtres pour éviter un intérieur sombre le jour
local function lumiereDuJour()
	local d = Outils.Dossier("LumiereDuJour", racine)
	local points = { A(-17, 8, 14.5), A(-7.7, 8, 14.5), A(7.5, 8, 14.5), A(15, 8, -14.5) }
	for _, p in points do
		local source = P({
			Nom = "Jour",
			Taille = V(0.2, 0.2, 0.2),
			Pos = p,
			Transparence = 1,
			Collision = false,
			Parent = d,
		})
		Outils.Lumiere(source, "Point", RGB(220, 232, 255), 22, 0.35, nil, nil, false)
	end
end

function Appart.Construire(parent: Instance)
	racine = Outils.Dossier("Appart", parent)
	structure()
	cloisons()
	salon()
	entree()
	cuisine()
	salleDeBain()
	chambre()
	coinSetup()
	lumiereDuJour()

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

-- Siège de la chaise de bureau (pour asseoir le joueur)
function Appart.Siege(): Seat?
	local d = racine and racine:FindFirstChild("CoinSetup")
	local chaise = d and d:FindFirstChild("ChaiseBureau")
	local s = chaise and chaise:FindFirstChild("Siege")
	return if s and s:IsA("Seat") then s else nil
end

return Appart
