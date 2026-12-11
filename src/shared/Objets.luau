--!strict
-- Les modèles 3D de tous les objets du catalogue, construits pièce par pièce.
-- Chaque modèle est construit autour de l'origine : posé sur y = 0, face avant vers +Z.
-- On le place ensuite avec Model:PivotTo().
--
-- Pour remplacer un objet par un vrai modèle 3D (Toolbox, Blender…), il suffit de mettre
-- un Model portant l'Id de l'objet dans ReplicatedStorage > ModelesPerso : il sera utilisé à la place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(script.Parent.Outils)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material
local I = CFrame.identity

local NOIR = RGB(22, 22, 26)
local GRAPHITE = RGB(45, 45, 52)
local ALU = RGB(170, 172, 178)
local BLANC = RGB(238, 238, 240)
local ECRAN_ON = RGB(40, 110, 200)

type Ctx = {
	m: Model,
	b: (nom: string, taille: Vector3, pos: Vector3, couleur: Color3, mat: Enum.Material?, rot: CFrame?) -> Part,
	cyl: (
		nom: string,
		longueur: number,
		diametre: number,
		pos: Vector3,
		couleur: Color3,
		mat: Enum.Material?,
		rot: CFrame?
	) -> Part,
	boule: (nom: string, diametre: number, pos: Vector3, couleur: Color3, mat: Enum.Material?) -> Part,
}

local function ctx(m: Model): Ctx
	local c = {} :: Ctx
	c.m = m
	c.b = function(nom, taille, pos, couleur, mat, rot)
		return Outils.L(I, m, nom, taille, pos, couleur, mat, rot)
	end
	c.cyl = function(nom, longueur, diametre, pos, couleur, mat, rot)
		-- axe vertical par défaut
		local p = Outils.P({
			Nom = nom,
			Taille = V(longueur, diametre, diametre),
			CF = CFrame.new(pos) * (rot or CFrame.Angles(0, 0, math.rad(90))),
			Couleur = couleur,
			Mat = mat,
			Parent = m,
			Forme = Enum.PartType.Cylinder,
		})
		return p
	end
	c.boule = function(nom, diametre, pos, couleur, mat)
		return Outils.Boule(I, m, nom, diametre, pos, couleur, mat)
	end
	return c
end

local function rx(d: number): CFrame
	return CFrame.Angles(math.rad(d), 0, 0)
end
local function ry(d: number): CFrame
	return CFrame.Angles(0, math.rad(d), 0)
end
local function rz(d: number): CFrame
	return CFrame.Angles(0, 0, math.rad(d))
end
local HORIZ_Z = CFrame.Angles(0, math.rad(90), 0) -- cylindre couché selon Z
local HORIZ_X = CFrame.identity -- cylindre couché selon X

local function lumiere(
	p: BasePart,
	genre: "Point" | "Spot" | "Surface",
	couleur: Color3,
	portee: number,
	intensite: number,
	face: Enum.NormalId?,
	angle: number?
)
	Outils.Lumiere(p, genre, couleur, portee, intensite, face, angle)
end

-- Écran plat : dalle + cadre fin + pied
local function ecranPlat(
	c: Ctx,
	nom: string,
	largeur: number,
	hauteur: number,
	pos: Vector3,
	rot: CFrame,
	piedAuSol: boolean?
)
	local base = CFrame.new(pos) * rot
	local function lb(n: string, t: Vector3, p: Vector3, col: Color3, mat: Enum.Material?)
		return Outils.P({ Nom = n, Taille = t, CF = base * CFrame.new(p), Couleur = col, Mat = mat, Parent = c.m })
	end
	local yEcran = if piedAuSol then 0 else 1.0 + hauteur / 2
	lb(nom .. "Cadre", V(largeur, hauteur, 0.16), V(0, yEcran, 0), NOIR, M.SmoothPlastic)
	local dalle = lb(nom .. "Dalle", V(largeur - 0.12, hauteur - 0.12, 0.02), V(0, yEcran, 0.085), ECRAN_ON, M.Neon)
	dalle.Transparency = 0.05
	lumiere(dalle, "Surface", RGB(110, 160, 255), 7, 0.6, Enum.NormalId.Front, 120)
	if not piedAuSol then
		lb(nom .. "Pied", V(0.3, 1.0, 0.25), V(0, 0.5, -0.2), GRAPHITE, M.Metal)
		lb(nom .. "Socle", V(1.4, 0.08, 0.9), V(0, 0.04, 0), GRAPHITE, M.Metal)
	end
end

local function clavierSouris(c: Ctx, pos: Vector3, rgb: boolean?)
	local clavier = c.b("Clavier", V(2.6, 0.12, 0.85), pos + V(0, 0.06, 0), NOIR)
	if rgb then
		local bande = c.b("ClavierRGB", V(2.5, 0.02, 0.75), pos + V(0, 0.13, 0), RGB(160, 80, 255), M.Neon)
		bande.Transparency = 0.4
	end
	clavier.Name = "Clavier"
	c.b("TapisSouris", V(1.3, 0.03, 1.0), pos + V(2.0, 0.015, 0.05), GRAPHITE, M.Fabric)
	c.b("Souris", V(0.28, 0.14, 0.45), pos + V(2.0, 0.1, 0.1), NOIR)
end

local function trepied(c: Ctx, hauteur: number, couleur: Color3?)
	local col = couleur or NOIR
	for i = 0, 2 do
		local a = math.rad(i * 120)
		local pied = Outils.P({
			Nom = "PiedTrepied",
			Taille = V(0.12, hauteur * 1.03, 0.12),
			CF = CFrame.new(math.sin(a) * 0.7, hauteur / 2, math.cos(a) * 0.7)
				* CFrame.Angles(math.cos(a) * math.rad(-14), 0, math.sin(a) * math.rad(14)),
			Couleur = col,
			Mat = M.Metal,
			Parent = c.m,
		})
		pied.Name = "PiedTrepied"
	end
	c.cyl("Colonne", 0.8, 0.22, V(0, hauteur - 0.2, 0), col, M.Metal)
end

local function pied(
	c: Ctx,
	x: number,
	z: number,
	hauteur: number,
	couleur: Color3,
	epaisseur: number?,
	mat: Enum.Material?
)
	local e = epaisseur or 0.25
	c.b("Pied", V(e, hauteur, e), V(x, hauteur / 2, z), couleur, mat or M.Wood)
end

-- ---------------------------------------------------------------- constructeurs

local C: { [string]: (Ctx) -> () } = {}

-- Caméras -----------------------------------------------------------

C.telephone = function(c)
	-- mini trépied de table
	for i = 0, 2 do
		local a = math.rad(i * 120)
		c.b(
			"PiedMini",
			V(0.06, 0.6, 0.06),
			V(math.sin(a) * 0.2, 0.28, math.cos(a) * 0.2),
			NOIR,
			M.Metal,
			CFrame.Angles(math.cos(a) * math.rad(-20), 0, math.sin(a) * math.rad(20))
		)
	end
	c.b("Pince", V(0.5, 0.12, 0.12), V(0, 0.62, 0), NOIR, M.Metal)
	c.b("Telephone", V(0.42, 0.85, 0.06), V(0, 1.06, 0), RGB(30, 30, 34))
	local ecran = c.b("Ecran", V(0.38, 0.78, 0.01), V(0, 1.06, -0.035), RGB(80, 90, 110), M.Glass)
	ecran.Transparency = 0.2
	c.b("Fissure", V(0.02, 0.6, 0.012), V(0.05, 1.08, -0.04), RGB(230, 230, 230), M.Neon, rz(30)).Transparency = 0.4
	c.cyl("Objectif", 0.03, 0.09, V(-0.12, 1.36, 0.035), NOIR, M.Glass, HORIZ_Z)
end

C.webcam_hd = function(c)
	for i = 0, 2 do
		local a = math.rad(i * 120)
		c.b(
			"PiedMini",
			V(0.06, 0.7, 0.06),
			V(math.sin(a) * 0.22, 0.33, math.cos(a) * 0.22),
			NOIR,
			M.Metal,
			CFrame.Angles(math.cos(a) * math.rad(-20), 0, math.sin(a) * math.rad(20))
		)
	end
	local corps = c.b("Webcam", V(0.9, 0.32, 0.32), V(0, 0.86, 0), NOIR)
	corps.Name = "Webcam"
	c.cyl("Objectif", 0.06, 0.22, V(0, 0.86, 0.17), RGB(40, 60, 90), M.Glass, HORIZ_Z)
	c.b("Voyant", V(0.05, 0.05, 0.02), V(0.3, 0.9, 0.165), RGB(80, 255, 120), M.Neon)
end

local function grosseCamera(c: Ctx, hauteur: number, couleur: Color3, taille: number)
	trepied(c, hauteur)
	local y = hauteur + 0.2 + 0.35 * taille
	c.b("Boitier", V(0.9 * taille, 0.75 * taille, 1.1 * taille), V(0, y, -0.1), couleur)
	c.cyl("Objectif", 0.9 * taille, 0.55 * taille, V(0, y, 0.85 * taille), NOIR, M.SmoothPlastic, HORIZ_Z)
	c.cyl("Lentille", 0.04, 0.45 * taille, V(0, y, 1.3 * taille + 0.02), RGB(60, 90, 140), M.Glass, HORIZ_Z)
	c.b("Viseur", V(0.4, 0.3, 0.5), V(-0.55 * taille, y + 0.2, -0.5 * taille), NOIR)
	c.b("Voyant", V(0.08, 0.08, 0.04), V(0.3 * taille, y + 0.3 * taille, 0.45 * taille), RGB(255, 40, 60), M.Neon)
end

C.camera_4k = function(c)
	grosseCamera(c, 4.6, RGB(30, 30, 34), 1)
end

C.camera_cinema = function(c)
	grosseCamera(c, 4.4, RGB(150, 25, 35), 1.35)
	c.b("PoigneeHaut", V(0.15, 0.35, 1.2), V(0, 4.4 + 0.2 + 0.47 + 0.7, -0.1), NOIR, M.Metal)
	c.b("EcranControle", V(0.9, 0.6, 0.08), V(0.9, 5.6, -0.4), NOIR, M.SmoothPlastic, ry(-30))
end

-- Ordinateurs -------------------------------------------------------

C.vieux_portable = function(c)
	c.b("Base", V(2.0, 0.12, 1.4), V(0, 0.06, 0), RGB(130, 130, 135), M.Metal)
	c.b("Touches", V(1.8, 0.02, 0.7), V(0, 0.13, 0.15), NOIR)
	local charniere = CFrame.new(0, 0.12, -0.7) * rx(-18)
	Outils.P({
		Nom = "Ecran",
		Taille = V(2.0, 1.35, 0.08),
		CF = charniere * CFrame.new(0, 0.67, 0),
		Couleur = RGB(130, 130, 135),
		Mat = M.Metal,
		Parent = c.m,
	})
	local dalle = Outils.P({
		Nom = "Dalle",
		Taille = V(1.8, 1.15, 0.02),
		CF = charniere * CFrame.new(0, 0.67, 0.05),
		Couleur = RGB(70, 100, 150),
		Mat = M.Neon,
		Parent = c.m,
	})
	lumiere(dalle, "Surface", RGB(120, 150, 220), 5, 0.4, Enum.NormalId.Front)
	c.b("Autocollant", V(0.4, 0.4, 0.01), V(0.5, 0.75, -0.95), RGB(255, 200, 60), M.SmoothPlastic, rx(-18))
end

local function tour(
	c: Ctx,
	couleur: Color3,
	largeur: number,
	hauteur: number,
	profondeur: number,
	vitre: boolean,
	rgb: Color3?
)
	c.b("Tour", V(largeur, hauteur, profondeur), V(0, hauteur / 2 + 0.15, 0), couleur, M.Metal)
	for _, x in { -largeur / 2 + 0.15, largeur / 2 - 0.15 } do
		for _, z in { -profondeur / 2 + 0.2, profondeur / 2 - 0.2 } do
			c.b("PiedTour", V(0.15, 0.15, 0.15), V(x, 0.075, z), NOIR)
		end
	end
	c.b(
		"Facade",
		V(largeur - 0.1, hauteur - 0.2, 0.04),
		V(0, hauteur / 2 + 0.15, profondeur / 2 + 0.01),
		RGB(30, 30, 34)
	)
	c.b("Bouton", V(0.12, 0.12, 0.03), V(0, hauteur - 0.1, profondeur / 2 + 0.04), rgb or RGB(80, 200, 255), M.Neon)
	if vitre then
		local v = c.b(
			"Vitre",
			V(0.04, hauteur - 0.3, profondeur - 0.3),
			V(largeur / 2 + 0.01, hauteur / 2 + 0.15, 0),
			RGB(40, 40, 50),
			M.Glass
		)
		v.Transparency = 0.5
		for i = 0, 2 do
			local ventilo = c.cyl(
				"Ventilo",
				0.1,
				0.75,
				V(largeur / 2 - 0.15, 0.7 + i * (hauteur - 0.9) / 3 + 0.4, profondeur / 2 - 0.55),
				rgb or RGB(160, 90, 255),
				M.Neon,
				HORIZ_X
			)
			ventilo.Name = "VentiloRGB"
		end
		local carte =
			c.b("CarteGraphique", V(0.1, 0.4, profondeur * 0.6), V(largeur / 2 - 0.3, hauteur * 0.45, -0.1), NOIR)
		carte.Name = "CarteGraphique"
		local l = c.b(
			"LumiereInterne",
			V(0.1, 0.1, 0.1),
			V(largeur / 2 - 0.4, hauteur / 2, 0),
			rgb or RGB(160, 90, 255),
			M.Neon
		)
		lumiere(l, "Point", rgb or RGB(160, 90, 255), 8, 1)
	end
end

-- Les PC sont au sol à gauche du bureau ; clavier et souris vont sur le bureau
local DECALAGE_CLAVIER = V(5.3, 3.3, 1.3)

C.pc_bureau = function(c)
	tour(c, RGB(55, 55, 62), 0.9, 2.3, 2.0, false)
	clavierSouris(c, DECALAGE_CLAVIER, false)
end

C.pc_gamer = function(c)
	tour(c, RGB(25, 25, 30), 1.1, 2.7, 2.4, true, RGB(170, 90, 255))
	clavierSouris(c, DECALAGE_CLAVIER, true)
end

C.station_montage = function(c)
	tour(c, RGB(225, 225, 232), 1.3, 3.0, 2.6, true, RGB(70, 200, 255))
	clavierSouris(c, DECALAGE_CLAVIER, false)
	-- console de montage à molettes
	c.b("Console", V(1.6, 0.15, 0.9), DECALAGE_CLAVIER + V(-2.6, 0.08, 0.0), GRAPHITE)
	for i = -1, 1 do
		c.cyl("Molette", 0.1, 0.35, DECALAGE_CLAVIER + V(-2.6 + i * 0.5, 0.2, 0.1), ALU, M.Metal)
	end
end

-- Micros -----------------------------------------------------------------

C.ecouteurs = function(c)
	c.boule("Ecouteur1", 0.16, V(-0.15, 0.08, 0), BLANC)
	c.boule("Ecouteur2", 0.16, V(0.15, 0.08, 0.05), BLANC)
	c.b("Fil", V(0.03, 0.02, 0.8), V(0, 0.02, 0.35), BLANC, M.SmoothPlastic, ry(20))
end

C.micro_usb = function(c)
	c.cyl("Socle", 0.08, 0.7, V(0, 0.04, 0), NOIR, M.Metal)
	c.cyl("Tige", 0.5, 0.08, V(0, 0.3, 0), NOIR, M.Metal)
	c.b("Fourche", V(0.5, 0.08, 0.08), V(0, 0.55, 0), NOIR, M.Metal)
	c.cyl("Corps", 0.95, 0.38, V(0, 0.95, 0), GRAPHITE, M.Metal)
	c.boule("Grille", 0.38, V(0, 1.42, 0), ALU, M.DiamondPlate)
	c.b("Voyant", V(0.06, 0.06, 0.02), V(0, 0.85, 0.19), RGB(80, 255, 120), M.Neon)
end

local function microBras(c: Ctx, couleurMicro: Color3, grand: boolean)
	-- pince au bord arrière du bureau, bras articulé qui vient devant la bouche du joueur
	c.b("Pince", V(0.3, 0.5, 0.3), V(0, 0.25, 0), NOIR, M.Metal)
	c.cyl("Colonne", 1.2, 0.12, V(0, 1.0, 0), NOIR, M.Metal)
	c.b("Bras1", V(0.1, 0.1, 2.0), V(0, 1.9, 0.75), NOIR, M.Metal, rx(-30))
	c.b("Bras2", V(0.1, 0.1, 1.8), V(0, 2.25, 2.25), NOIR, M.Metal, rx(15))
	local y, z = 2.0, 3.1
	if grand then
		c.cyl("Suspension", 0.9, 0.7, V(0, y, z), ALU, M.Metal)
		c.cyl("Corps", 1.2, 0.48, V(0, y - 0.1, z), couleurMicro, M.Metal)
		c.boule("Grille", 0.48, V(0, y + 0.5, z), RGB(200, 180, 120), M.DiamondPlate)
	else
		c.cyl("Corps", 1.0, 0.42, V(0, y, z), couleurMicro, M.Metal, rx(80) * rz(90))
	end
	local filtre = c.cyl("AntiPop", 0.05, 0.65, V(0, y, z + 0.6), NOIR, M.Fabric, HORIZ_Z)
	filtre.Transparency = 0.35
end

C.micro_bras = function(c)
	microBras(c, RGB(30, 30, 34), false)
end

C.micro_studio = function(c)
	microBras(c, RGB(200, 170, 80), true)
end

-- Lumières ---------------------------------------------------------------

C.lampe_bureau = function(c)
	c.cyl("Socle", 0.1, 0.6, V(0, 0.05, 0), GRAPHITE, M.Metal)
	c.b("Bras1", V(0.08, 1.2, 0.08), V(0, 0.6, 0.15), GRAPHITE, M.Metal, rx(15))
	c.b("Bras2", V(0.08, 1.0, 0.08), V(0, 1.3, 0.55), GRAPHITE, M.Metal, rx(60))
	local abat = c.b("AbatJour", V(0.6, 0.35, 0.6), V(0, 1.45, 1.0), RGB(230, 200, 120), M.Metal, rx(20))
	local ampoule = c.boule("Ampoule", 0.25, V(0, 1.27, 1.05), RGB(255, 225, 160), M.Neon)
	ampoule.Name = "AmpouleClignotante"
	lumiere(ampoule, "Spot", RGB(255, 210, 150), 12, 1.6, Enum.NormalId.Bottom, 80)
	lumiere(abat, "Point", RGB(255, 210, 150), 5, 0.4)
end

C.anneau_led = function(c)
	trepied(c, 3.6, RGB(40, 40, 44))
	c.cyl("Mat", 1.6, 0.1, V(0, 4.4, 0), RGB(40, 40, 44), M.Metal)
	local centre = V(0, 6.0, 0)
	local rayon = 1.0
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local seg = Outils.P({
			Nom = "Anneau",
			Taille = V(0.42, 0.18, 0.12),
			CF = CFrame.new(centre + V(math.cos(a) * rayon, math.sin(a) * rayon, 0))
				* CFrame.Angles(0, 0, a + math.pi / 2),
			Couleur = RGB(255, 255, 250),
			Mat = M.Neon,
			Parent = c.m,
		})
		seg.Name = "Anneau"
	end
	local coeur = c.b("Support", V(0.4, 0.6, 0.2), centre, NOIR)
	lumiere(coeur, "Spot", RGB(255, 250, 240), 16, 2.2, Enum.NormalId.Front, 70)
end

local function panneau(c: Ctx, pos: Vector3, angle: number, hauteur: number, taille: number, couleur: Color3)
	local base = CFrame.new(pos) * ry(angle)
	local function lb(n: string, t: Vector3, p: Vector3, col: Color3, mat: Enum.Material?, r: CFrame?)
		return Outils.P({
			Nom = n,
			Taille = t,
			CF = base * CFrame.new(p) * (r or I),
			Couleur = col,
			Mat = mat,
			Parent = c.m,
		})
	end
	for i = 0, 2 do
		local a = math.rad(i * 120)
		lb(
			"PiedPanneau",
			V(0.1, 1.6, 0.1),
			V(math.sin(a) * 0.6, 0.75, math.cos(a) * 0.6),
			NOIR,
			M.Metal,
			CFrame.Angles(math.cos(a) * math.rad(-25), 0, math.sin(a) * math.rad(25))
		)
	end
	lb("Mat", V(0.12, hauteur, 0.12), V(0, hauteur / 2 + 0.5, 0), NOIR, M.Metal)
	local yp = hauteur + 0.5 + taille / 2 - 0.2
	lb("Boite", V(taille * 1.3, taille, 0.5), V(0, yp, -0.1), NOIR, M.SmoothPlastic, rx(-12))
	local diffuseur =
		lb("Diffuseur", V(taille * 1.25, taille * 0.95, 0.05), V(0, yp - 0.05, 0.18), couleur, M.Neon, rx(-12))
	lumiere(diffuseur, "Surface", couleur, 18, 1.4, Enum.NormalId.Front, 100)
end

C.panneaux_led = function(c)
	panneau(c, V(-4.6, 0, -1.0), 77, 4.6, 1.6, RGB(235, 242, 255))
	panneau(c, V(4.6, 0, -1.0), -77, 4.6, 1.6, RGB(255, 240, 225))
end

C.eclairage_studio = function(c)
	panneau(c, V(-4.6, 0, -1.0), 77, 5.2, 2.4, RGB(255, 248, 235))
	panneau(c, V(4.6, 0, -1.0), -77, 5.2, 2.4, RGB(255, 248, 235))
	-- lumière de contre derrière le joueur
	panneau(c, V(-3.5, 0, 5.5), 145, 6.5, 1.4, RGB(140, 170, 255))
end

-- Écrans ----------------------------------------------------------------

C.vieille_tele = function(c)
	c.b("Caisse", V(2.6, 2.1, 2.2), V(0, 1.05, -0.2), RGB(95, 78, 62), M.Wood)
	c.b("Facade", V(2.4, 1.9, 0.1), V(0, 1.05, 0.92), RGB(60, 50, 42))
	local dalle = c.b("Tube", V(1.7, 1.4, 0.06), V(0, 1.15, 0.98), RGB(110, 125, 115), M.Neon)
	dalle.Transparency = 0.25
	lumiere(dalle, "Surface", RGB(150, 180, 160), 6, 0.4, Enum.NormalId.Front)
	c.cyl("Bouton1", 0.08, 0.18, V(1.0, 0.7, 0.98), ALU, M.Metal, HORIZ_Z)
	c.cyl("Bouton2", 0.08, 0.18, V(1.0, 0.4, 0.98), ALU, M.Metal, HORIZ_Z)
	c.b("Antenne1", V(0.05, 1.4, 0.05), V(-0.35, 2.7, -0.3), ALU, M.Metal, rz(25))
	c.b("Antenne2", V(0.05, 1.4, 0.05), V(0.35, 2.7, -0.3), ALU, M.Metal, rz(-25))
end

C.un_ecran = function(c)
	ecranPlat(c, "Ecran", 3.4, 2.0, V(0, 0, 0), I)
end

C.deux_ecrans = function(c)
	ecranPlat(c, "EcranG", 3.3, 1.9, V(-1.7, 0, 0.15), ry(12))
	ecranPlat(c, "EcranD", 3.3, 1.9, V(1.7, 0, 0.15), ry(-12))
end

C.trois_ecrans = function(c)
	ecranPlat(c, "EcranC", 3.0, 1.9, V(0, 0, 0), I)
	ecranPlat(c, "EcranG", 2.6, 1.9, V(-2.75, 0, 0.55), ry(30))
	ecranPlat(c, "EcranD", 2.6, 1.9, V(2.75, 0, 0.55), ry(-30))
	local bande = c.b("BandeLED", V(7.0, 0.05, 0.05), V(0, 3.05, -0.15), RGB(90, 140, 255), M.Neon)
	lumiere(bande, "Point", RGB(90, 140, 255), 8, 0.8)
end

-- Ambiance (fixée au mur, face avant = vers la pièce) -----------------------

C.guirlande_led = function(c)
	local couleurs = { RGB(255, 80, 160), RGB(120, 90, 255), RGB(60, 200, 255), RGB(255, 200, 60) }
	for i = 0, 18 do
		local x = -4.5 + i * 0.5
		local y = 8.6 - math.sin(i / 18 * math.pi * 3) ^ 2 * 0.6
		local b = c.boule("Ampoule", 0.22, V(x, y, 0.1), couleurs[i % 4 + 1], M.Neon)
		if i % 3 == 0 then
			lumiere(b, "Point", couleurs[i % 4 + 1], 6, 0.6)
		end
	end
end

C.fond_lumineux = function(c)
	-- mosaïque d'hexagones lumineux (approchée par des carrés tournés)
	local couleurs = { RGB(120, 80, 255), RGB(255, 60, 140), RGB(60, 190, 255) }
	local n = 0
	for ligne = 0, 3 do
		for col = 0, 4 do
			if (ligne + col) % 2 == 0 or col == 2 then
				n += 1
				local x = -3.2 + col * 1.6 + (ligne % 2) * 0.8
				local y = 4.2 + ligne * 1.3
				local tuile = c.b("Tuile", V(1.1, 1.1, 0.12), V(x, y, 0.06), couleurs[n % 3 + 1], M.Neon, rz(45))
				if n % 2 == 0 then
					lumiere(tuile, "Point", couleurs[n % 3 + 1], 8, 0.7)
				end
			end
		end
	end
end

C.panneaux_acoustiques = function(c)
	for ligne = 0, 3 do
		for col = 0, 5 do
			local fonce = (ligne + col) % 2 == 0
			c.b(
				"Mousse",
				V(1.1, 1.1, 0.35),
				V(-3 + col * 1.2, 2.8 + ligne * 1.2, 0.18),
				if fonce then RGB(35, 35, 50) else RGB(70, 40, 90),
				M.Fabric
			)
		end
	end
	local enseigne = c.b("NeonEnDirect", V(3.2, 0.7, 0.1), V(0, 8.5, 0.12), RGB(255, 50, 80), M.Neon)
	Outils.Texte(enseigne, Enum.NormalId.Front, "EN DIRECT", RGB(255, 255, 255), Enum.Font.GothamBlack)
	lumiere(enseigne, "Point", RGB(255, 50, 80), 10, 1.2)
end

-- Lits (tête vers -Z) ------------------------------------------------------------

C.matelas = function(c)
	c.b("Matelas", V(3.8, 0.7, 6.6), V(0, 0.35, 0), RGB(205, 200, 185), M.Fabric)
	c.b("Drap", V(3.6, 0.1, 3.2), V(0.2, 0.74, 1.4), RGB(150, 160, 175), M.Fabric, rz(3))
	c.b("Oreiller", V(2.4, 0.4, 1.1), V(0, 0.9, -2.6), RGB(240, 238, 232), M.Fabric, rz(-4))
end

C.lit_simple = function(c)
	local bois = RGB(150, 110, 75)
	c.b("Cadre", V(4.4, 0.6, 7.4), V(0, 0.9, 0), bois, M.Wood)
	for _, x in { -2.0, 2.0 } do
		for _, z in { -3.5, 3.5 } do
			pied(c, x, z, 0.6, bois)
		end
	end
	c.b("TeteDeLit", V(4.4, 2.6, 0.3), V(0, 1.3, -3.75), bois, M.Wood)
	c.b("Matelas", V(4.1, 0.7, 7.1), V(0, 1.55, 0), RGB(240, 240, 235), M.Fabric)
	c.b("Couette", V(4.2, 0.3, 4.6), V(0, 2.0, 1.2), RGB(70, 110, 170), M.Fabric)
	c.b("Oreiller", V(2.8, 0.5, 1.2), V(0, 2.1, -2.8), RGB(245, 245, 245), M.Fabric)
end

C.grand_lit = function(c)
	local tissu = RGB(90, 85, 95)
	c.b("Sommier", V(6.6, 1.0, 7.6), V(0, 0.7, 0), tissu, M.Fabric)
	c.b("TeteDeLit", V(7.0, 4.2, 0.6), V(0, 2.1, -3.9), tissu, M.Fabric)
	for i = -2, 2 do
		c.b("Capiton", V(1.2, 3.2, 0.1), V(i * 1.35, 2.4, -3.55), RGB(105, 100, 110), M.Fabric)
	end
	c.b("Matelas", V(6.3, 0.8, 7.3), V(0, 1.6, 0.1), RGB(242, 242, 238), M.Fabric)
	c.b("Couette", V(6.4, 0.35, 4.8), V(0, 2.1, 1.3), RGB(150, 60, 70), M.Fabric)
	c.b("Plaid", V(6.5, 0.38, 1.2), V(0, 2.12, 3.0), RGB(230, 210, 180), M.Fabric)
	for _, x in { -1.6, 1.6 } do
		c.b("Oreiller", V(2.6, 0.55, 1.2), V(x, 2.25, -2.9), RGB(245, 245, 245), M.Fabric)
	end
	-- tables de chevet et lampes
	for _, x in { -4.4, 4.4 } do
		c.b("Chevet", V(1.8, 2.0, 1.6), V(x, 1.0, -3.0), RGB(160, 120, 85), M.Wood)
		c.b("Tiroir", V(1.6, 0.6, 0.05), V(x, 1.3, -2.18), RGB(140, 100, 70), M.Wood)
		c.cyl("PiedLampe", 0.8, 0.15, V(x, 2.4, -3.1), ALU, M.Metal)
		local abat = c.cyl("AbatJour", 0.6, 0.8, V(x, 3.0, -3.1), RGB(245, 235, 210), M.Fabric)
		lumiere(abat, "Point", RGB(255, 210, 150), 9, 0.9)
	end
end

-- Meubles ---------------------------------------------------------------------

C.canape = function(c)
	local tissu = RGB(85, 95, 115)
	c.b("Base", V(7.2, 1.2, 3.0), V(0, 0.9, 0), tissu, M.Fabric)
	c.b("Dossier", V(7.2, 2.2, 0.8), V(0, 2.1, -1.1), tissu, M.Fabric)
	for _, x in { -3.3, 3.3 } do
		c.b("Accoudoir", V(0.6, 1.9, 3.0), V(x, 1.45, 0), tissu, M.Fabric)
	end
	for i = -1, 1 do
		c.b("Assise", V(2.0, 0.5, 2.1), V(i * 2.05, 1.75, 0.3), RGB(95, 105, 125), M.Fabric)
		c.b("Coussin", V(1.95, 1.5, 0.5), V(i * 2.05, 2.6, -0.55), RGB(95, 105, 125), M.Fabric, rx(-10))
	end
	c.b("CoussinDeco", V(1.0, 1.0, 0.35), V(-2.3, 2.4, -0.1), RGB(230, 150, 60), M.Fabric, rx(-15) * rz(10))
	for _, x in { -3.4, 3.4 } do
		for _, z in { -1.3, 1.3 } do
			pied(c, x, z, 0.3, RGB(60, 45, 35), 0.25)
		end
	end
end

C.table_basse = function(c)
	local bois = RGB(165, 125, 85)
	c.b("Plateau", V(4.0, 0.2, 2.2), V(0, 1.35, 0), bois, M.Wood)
	c.b("Etagere", V(3.6, 0.1, 1.9), V(0, 0.45, 0), bois, M.Wood)
	for _, x in { -1.8, 1.8 } do
		for _, z in { -0.9, 0.9 } do
			pied(c, x, z, 1.25, RGB(40, 40, 40), 0.15, M.Metal)
		end
	end
	c.b("Magazine", V(0.9, 0.04, 1.2), V(-0.9, 1.47, 0.1), RGB(220, 70, 70), M.SmoothPlastic, ry(12))
	c.b("Manette", V(0.6, 0.15, 0.4), V(0.8, 1.53, -0.2), NOIR, M.SmoothPlastic, ry(-20))
	c.cyl("Tasse", 0.35, 0.3, V(1.3, 1.62, 0.4), BLANC, M.SmoothPlastic)
end

C.plante = function(c)
	c.cyl("Pot", 1.5, 1.4, V(0, 0.75, 0), RGB(190, 110, 70), M.Slate)
	c.cyl("Terre", 0.05, 1.3, V(0, 1.5, 0), RGB(70, 50, 35), M.Ground)
	c.b("Tige", V(0.15, 3.0, 0.15), V(0, 3.0, 0), RGB(90, 70, 40), M.Wood)
	local feuillage = {
		V(0, 4.8, 0),
		V(0.7, 4.0, 0.3),
		V(-0.6, 4.2, -0.4),
		V(0.3, 3.3, -0.6),
		V(-0.5, 3.4, 0.6),
		V(0.1, 5.5, 0.2),
	}
	for i, p in feuillage do
		c.boule(
			"Feuilles",
			1.4 + (i % 3) * 0.3,
			p,
			if i % 2 == 0 then RGB(55, 130, 60) else RGB(75, 150, 70),
			M.LeafyGrass
		)
	end
end

C.tapis = function(c)
	c.b("Tapis", V(9, 0.06, 6), V(0, 0.03, 0), RGB(170, 60, 70), M.Fabric)
	c.b("Motif", V(8.2, 0.07, 5.2), V(0, 0.035, 0), RGB(200, 90, 90), M.Fabric)
	c.b("Centre", V(5, 0.08, 2.6), V(0, 0.04, 0), RGB(230, 200, 150), M.Fabric)
end

C.poster = function(c)
	c.b("Cadre", V(3.0, 4.2, 0.15), V(0, 2.1, 0), NOIR, M.Wood)
	local affiche = c.b("Affiche", V(2.7, 3.9, 0.02), V(0, 2.1, 0.08), RGB(255, 190, 60))
	Outils.Texte(
		affiche,
		Enum.NormalId.Front,
		"COURSE\nDE\nPINGOUINS",
		RGB(30, 30, 60),
		Enum.Font.FredokaOne,
		RGB(120, 200, 255)
	)
end

C.lampe_ambiance = function(c)
	c.cyl("Socle", 0.2, 1.2, V(0, 0.1, 0), GRAPHITE, M.Metal)
	c.cyl("Tige", 5.0, 0.14, V(0, 2.7, 0), GRAPHITE, M.Metal)
	local abat = c.cyl("AbatJour", 1.3, 1.6, V(0, 5.6, 0), RGB(250, 225, 190), M.Fabric)
	abat.Transparency = 0.1
	lumiere(abat, "Point", RGB(255, 170, 90), 14, 1.4)
end

C.bibliotheque = function(c)
	local bois = RGB(125, 90, 60)
	c.b("Fond", V(4.6, 7.2, 0.15), V(0, 3.6, -0.6), bois, M.Wood)
	for _, x in { -2.25, 2.25 } do
		c.b("Montant", V(0.15, 7.2, 1.4), V(x, 3.6, 0), bois, M.Wood)
	end
	local couleurs = {
		RGB(180, 50, 50),
		RGB(50, 90, 160),
		RGB(220, 180, 60),
		RGB(60, 130, 80),
		RGB(230, 230, 220),
		RGB(120, 60, 140),
	}
	for etage = 0, 4 do
		local y = 0.1 + etage * 1.75
		c.b("Planche", V(4.4, 0.12, 1.3), V(0, y, 0), bois, M.Wood)
		if etage < 4 then
			local x = -2.0
			local i = etage
			while x < 1.6 do
				i += 1
				local largeur = 0.18 + (i % 3) * 0.06
				local hauteur = 1.0 + (i % 4) * 0.12
				c.b(
					"Livre",
					V(largeur, hauteur, 0.9),
					V(x + largeur / 2, y + 0.06 + hauteur / 2, 0.1),
					couleurs[i % #couleurs + 1],
					M.SmoothPlastic
				)
				x += largeur + 0.02
				if i % 7 == 0 then
					-- une figurine
					c.boule("Figurine", 0.5, V(x + 0.35, y + 0.35, 0.1), RGB(255, 120, 40), M.SmoothPlastic)
					x += 0.8
				end
			end
		end
	end
end

C.aquarium = function(c)
	c.b("Meuble", V(4.0, 2.4, 1.6), V(0, 1.2, 0), RGB(40, 40, 45), M.Wood)
	local verre = c.b("Bac", V(3.8, 2.4, 1.5), V(0, 3.62, 0), RGB(180, 220, 240), M.Glass)
	verre.Transparency = 0.7
	local eau = c.b("Eau", V(3.7, 2.1, 1.4), V(0, 3.5, 0), RGB(60, 150, 210), M.Glass)
	eau.Transparency = 0.55
	c.b("Sable", V(3.7, 0.25, 1.4), V(0, 2.55, 0), RGB(220, 200, 150), M.Sand)
	for i = 0, 3 do
		c.b("Algue", V(0.12, 1.0 + (i % 2) * 0.5, 0.12), V(-1.5 + i * 1.0, 3.2, -0.4), RGB(60, 160, 80), M.Grass)
	end
	local poissons = { RGB(255, 140, 30), RGB(255, 220, 40), RGB(60, 120, 255) }
	for i, col in poissons do
		local p = c.b("Poisson", V(0.4, 0.22, 0.08), V(-1 + i * 0.6, 3.3 + i * 0.25, 0.1), col, M.Neon)
		p.Name = "Poisson"
	end
	local couvercle = c.b("Couvercle", V(3.9, 0.15, 1.6), V(0, 4.9, 0), NOIR)
	lumiere(couvercle, "Spot", RGB(120, 200, 255), 8, 1.2, Enum.NormalId.Bottom, 90)
end

local function drone(c: Ctx, taille: number, coque: Color3, accent: Color3)
	-- socle d'atterrissage
	c.cyl("Socle", 0.08, 3.2 * taille, V(0, 0.04, 0), RGB(40, 40, 44), M.Rubber)
	c.b("H", V(0.9 * taille, 0.09, 0.15 * taille), V(0, 0.09, 0), RGB(240, 240, 240), M.SmoothPlastic)
	c.b("H2", V(0.15 * taille, 0.09, 0.9 * taille), V(0, 0.09, 0), RGB(240, 240, 240), M.SmoothPlastic)
	local y = 0.5 * taille
	c.b("Corps", V(0.9, 0.35, 1.3) * taille, V(0, y, 0), coque, M.SmoothPlastic)
	c.b("Dessus", V(0.7, 0.12, 1.0) * taille, V(0, y + 0.22 * taille, 0), accent, M.SmoothPlastic)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local bout = V(sx * 0.95, y, sz * 0.95) * Vector3.new(taille, 1, taille)
			local milieu = V(sx * 0.48 * taille, y, sz * 0.48 * taille)
			c.b("Bras", V(0.12 * taille, 0.1 * taille, 1.35 * taille), milieu, coque, M.SmoothPlastic, ry(sx * sz * 45))
			c.cyl("Moteur", 0.22 * taille, 0.22 * taille, bout + V(0, 0.08 * taille, 0), RGB(30, 30, 30), M.Metal)
			local helice = c.b(
				"Helice",
				V(0.9 * taille, 0.02, 0.1 * taille),
				bout + V(0, 0.22 * taille, 0),
				RGB(25, 25, 25),
				M.SmoothPlastic,
				ry(sx * 30)
			)
			helice.Name = "Helice"
			c.b("Pied", V(0.06, 0.3 * taille, 0.06), bout + V(0, -0.2 * taille, 0), RGB(30, 30, 30), M.Metal)
		end
	end
	c.boule("Camera", 0.32 * taille, V(0, y - 0.25 * taille, -0.55 * taille), RGB(20, 20, 24), M.Glass)
	local led = c.b("Led", V(0.1, 0.06, 0.06), V(0, y, 0.66 * taille), accent, M.Neon)
	lumiere(led, "Point", accent, 4, 0.6)
end

C.drone_mini = function(c)
	drone(c, 1, RGB(230, 230, 232), RGB(46, 211, 183))
end

C.drone_pro = function(c)
	drone(c, 1.35, RGB(45, 45, 50), RGB(255, 140, 40))
end

-- ---------------------------------------------------------------- API

local Objets = {}

function Objets.Construire(id: string): Model
	local perso = ReplicatedStorage:FindFirstChild("ModelesPerso")
	local modelePerso = perso and perso:FindFirstChild(id)
	if modelePerso and modelePerso:IsA("Model") then
		local copie = modelePerso:Clone()
		copie.Name = id
		return copie
	end

	local m = Instance.new("Model")
	m.Name = id
	local constructeur = C[id]
	if constructeur then
		constructeur(ctx(m))
	else
		Outils.P({ Nom = "Boite", Taille = V(1, 1, 1), Pos = V(0, 0.5, 0), Parent = m })
	end
	m.WorldPivot = CFrame.identity
	return m
end

function Objets.Existe(id: string): boolean
	return C[id] ~= nil
end

-- Version réduite pour un présentoir : tient dans une boîte de « taille » studs
function Objets.Miniature(id: string, taille: number): Model
	local m = Objets.Construire(id)
	local cf, dims = m:GetBoundingBox()
	local plusGrand = math.max(dims.X, dims.Y, dims.Z)
	if plusGrand > taille then
		m:ScaleTo(taille / plusGrand)
		cf, dims = m:GetBoundingBox()
	end
	-- recentrer : bas de la boîte sur y = 0, centré en X et Z
	local decalage = CFrame.new(-cf.Position.X, -(cf.Position.Y - dims.Y / 2), -cf.Position.Z)
	m:PivotTo(decalage * m:GetPivot())
	m.WorldPivot = CFrame.identity
	return m
end

return Objets
