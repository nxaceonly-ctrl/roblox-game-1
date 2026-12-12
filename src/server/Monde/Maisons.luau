--!strict
-- Lot 4 : les logements. Le studio fond vert dans l'ancien débarras du loft, le toit-terrasse
-- (jacuzzi, barbecue, salle de montage), la villa habitable aux Villas (setup, lit, salle de sport,
-- dressing, piscine), le mur des trophées et les thèmes de setup.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Maison = require(ReplicatedStorage.Shared.Maison)
local Quartiers = require(script.Parent.Quartiers)
local Districts = require(script.Parent.Districts)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material
local A = Lieux.A

local function ry(d: number): CFrame
	return CFrame.Angles(0, math.rad(d), 0)
end

export type Repere = {
	Bureau: CFrame, -- repère du bureau (même sens que Lieux.RepereBureau)
	Lit: CFrame, -- repère du lit (même sens que Lieux.Appart, au centre du lit)
	Siege: Seat?,
}

export type Actions = {
	Filmer: (joueur: Player, lieu: string) -> (),
	Dormir: (joueur: Player) -> (),
}

local Maisons = {}

local stockage: Folder
local racine: Instance
local dossiers: { [string]: Instance } = {} -- toit, montage, studio, villa_pancarte…
local parents: { [Instance]: Instance } = {}
local reperes: { [string]: Repere } = {}
local zonesLit: { [string]: ProximityPrompt } = {}
local zonesTournage: { [string]: ProximityPrompt } = {}
local mursTheme: { BasePart } = {}
local ledsTheme: { BasePart } = {}
local tropheesDossiers: { Instance } = {}
local tropheesReperes: { CFrame } = {}

local TOIT = 45.2 -- dessus du toit de l'immeuble
local NUIT = RGB(34, 38, 50)
local ACIER = RGB(28, 28, 30)
local CHENE = RGB(176, 128, 82)

local function ranger(objet: Instance, visible: boolean)
	if not parents[objet] then
		parents[objet] = objet.Parent :: Instance
	end
	objet.Parent = if visible then parents[objet] else stockage
end

-- (pcall : l'aperçu hors de Roblox ne connaît pas Triggered)
local function brancher(pp: ProximityPrompt, f: (Player) -> ())
	pcall(function()
		pp.Triggered:Connect(f)
	end)
end

local function led(part: BasePart)
	CollectionService:AddTag(part, "LedTheme")
	table.insert(ledsTheme, part)
end

local function point(parent: Instance, pos: Vector3, activite: string, action: string, objet: string): ProximityPrompt
	return Quartiers.Point(parent, pos, activite, action, objet, 0.3, 8)
end

-- un coin bureau complet (plateau, caisson, chaise avec siège) dans un repère de bureau
local function bureau(parent: Instance, R: CFrame): Seat
	local HB = Lieux.HauteurBureau
	local function lb(nom: string, taille: Vector3, pos: Vector3, couleur: Color3, mat: Enum.Material?): Part
		return Outils.L(R, parent, nom, taille, pos, couleur, mat)
	end
	lb("Plateau", V(8.4, 0.25, 3.5), V(0, HB - 0.125, 0), RGB(30, 30, 34), M.Wood)
	for _, x in { -3.9, 3.9 } do
		lb("Montant", V(0.25, HB - 0.25, 3.0), V(x, (HB - 0.25) / 2, -0.1), ACIER, M.Metal)
	end
	lb("Caisson", V(1.6, 2.2, 2.6), V(2.8, 1.15, -0.3), RGB(40, 40, 44), M.Wood)
	lb("TapisBureau", V(7.6, 0.03, 2.8), V(0, HB + 0.015, 0.2), RGB(35, 35, 40), M.Fabric)
	led(lb("LedBureau", V(8.2, 0.08, 0.08), V(0, HB - 0.3, 1.7), RGB(140, 90, 255), M.Neon))
	local C = Lieux.Chaise
	local siege = Instance.new("Seat")
	siege.Name = "Siege"
	siege.Anchored = true
	siege.Size = V(2.2, 0.5, 2.2)
	siege.CFrame = R * CFrame.new(C.X, 2.2, C.Z)
	siege.Color = RGB(40, 40, 46)
	siege.Material = M.Fabric
	siege.Parent = parent
	lb("Dossier", V(2.2, 3, 0.4), V(C.X, 3.8, C.Z + 1.1), RGB(40, 40, 46), M.Fabric)
	lb("PiedChaise", V(0.4, 2, 0.4), V(C.X, 1, C.Z), ACIER, M.Metal)
	lb("Etoile", V(2.4, 0.2, 2.4), V(C.X, 0.15, C.Z), ACIER, M.Metal)
	return siege
end

-- ---------------------------------------------------------------- studio fond vert (débarras du loft)

local function studio()
	local d = Outils.Dossier("StudioFondVert", racine)
	local VERT = RGB(30, 200, 70)
	-- fond vert arrondi : mur du fond, sol et gorge
	Outils.P({
		Nom = "FondVert",
		Taille = V(11.4, 11.6, 0.2),
		Pos = A(0, 5.9, -15.6),
		Couleur = VERT,
		Mat = M.SmoothPlastic,
		Parent = d,
	})
	Outils.P({
		Nom = "SolVert",
		Taille = V(11.4, 0.06, 5),
		Pos = A(0, 0.03, -13.2),
		Couleur = VERT,
		Mat = M.SmoothPlastic,
		Parent = d,
	})
	Outils.P({
		Nom = "Gorge",
		Taille = V(11.4, 1.2, 1.2),
		CF = CFrame.new(A(0, 0.4, -15.1)) * CFrame.Angles(math.rad(45), 0, 0),
		Couleur = VERT,
		Mat = M.SmoothPlastic,
		Parent = d,
	})
	-- deux boîtes à lumière sur pied
	for _, x in { -4, 4 } do
		local base = CFrame.new(A(x, 0, -10.2))
		Outils.Cylindre(base, d, "PiedSoftbox", 6, 0.2, V(0, 3, 0), ACIER, M.Metal)
		local boite = Outils.L(
			base,
			d,
			"Softbox",
			V(2.6, 2.6, 1.2),
			V(0, 6.6, 0),
			RGB(20, 20, 22),
			M.Fabric,
			ry(if x < 0 then 200 else 160)
		)
		local face = Outils.L(
			base,
			d,
			"Diffuseur",
			V(2.3, 2.3, 0.05),
			V(0, 6.6, 0),
			RGB(255, 252, 240),
			M.Neon,
			ry(if x < 0 then 200 else 160) * CFrame.new(0, 0, -0.62)
		)
		Outils.Lumiere(face, "Spot", RGB(255, 248, 235), 18, 1.6, Enum.NormalId.Front, 70, true)
		boite.CastShadow = false
	end
	-- caméra sur trépied et prompteur
	local trepied = CFrame.new(A(-1.2, 0, -9.7)) * ry(180)
	for k = 0, 2 do
		Outils.L(
			trepied,
			d,
			"PiedTrepied",
			V(0.12, 4.6, 0.12),
			V(0, 2.2, 0),
			ACIER,
			M.Metal,
			ry(k * 120) * CFrame.Angles(math.rad(14), 0, 0)
		)
	end
	Outils.L(trepied, d, "CameraStudio", V(1.2, 0.9, 1.8), V(0, 4.9, 0), RGB(25, 25, 28), M.SmoothPlastic)
	Outils.Cylindre(trepied, d, "Objectif", 0.8, 0.7, V(0, 4.9, -1.2), RGB(15, 15, 18), M.Glass, false).CFrame = trepied
		* CFrame.new(0, 4.9, -1.2)
		* ry(90)
	local prompteur = Outils.L(trepied, d, "Prompteur", V(1.6, 1.1, 0.1), V(0, 5.9, -0.7), RGB(10, 10, 14), M.Glass)
	Outils.Texte(prompteur, Enum.NormalId.Back, "BONJOUR À TOUS !", RGB(255, 255, 255), Enum.Font.GothamBold)
	-- repère au sol
	Outils.P({
		Nom = "Marque",
		Taille = V(1.2, 0.05, 0.2),
		Pos = A(0, 0.08, -13),
		Couleur = RGB(255, 60, 60),
		Mat = M.Neon,
		Parent = d,
	})
	point(d, A(0, 2.5, -11), "studio", "Tourner au studio", "Studio fond vert")
	dossiers.studio = d
end

-- ---------------------------------------------------------------- toit-terrasse

local function toit()
	local d = Outils.Dossier("ToitTerrasse", racine)
	local Y = TOIT
	local base = CFrame.new(0, Y, -39)
	local function L(
		nom: string,
		taille: Vector3,
		pos: Vector3,
		couleur: Color3,
		mat: Enum.Material?,
		rot: CFrame?
	): Part
		return Outils.L(base, d, nom, taille, pos, couleur, mat, rot)
	end
	-- terrasse en bois et garde-corps vitré
	L("Terrasse", V(47, 0.3, 33), V(0, 0.15, 0), RGB(150, 108, 72), M.WoodPlanks)
	for _, c in
		{
			{ V(47, 3.4, 0.2), V(0, 1.9, 16.5) },
			{ V(47, 3.4, 0.2), V(0, 1.9, -16.5) },
			{ V(0.2, 3.4, 33), V(-23.5, 1.9, 0) },
			{ V(0.2, 3.4, 33), V(23.5, 1.9, 0) },
		}
	do
		local vitre = L("GardeCorps", c[1], c[2], RGB(200, 225, 235), M.Glass)
		vitre.Transparency = 0.6
		L("MainCourante", V(math.max(c[1].X, 0.3), 0.2, math.max(c[1].Z, 0.3)), c[2] + V(0, 1.8, 0), ACIER, M.Metal)
	end
	-- cabane de l'ascenseur
	L("Ascenseur", V(8, 9, 6), V(0, 4.8, -13.3), RGB(60, 62, 66), M.Concrete)
	L("PorteAscenseur", V(3.6, 7, 0.2), V(0, 3.8, -10.25), RGB(180, 182, 186), M.Metal)
	led(L("CadreAscenseur", V(4.2, 0.2, 0.1), V(0, 7.5, -10.15), RGB(140, 90, 255), M.Neon))
	point(d, V(0, Y + 2.5, -48.5), "ascenseur_bas", "Redescendre au loft", "Ascenseur")
	-- jacuzzi
	local jac = CFrame.new(14, Y, -28)
	Outils.Cylindre(jac, d, "Jacuzzi", 2.4, 8.6, V(0, 1.5, 0), RGB(240, 238, 232), M.Marble)
	local eau = Outils.Cylindre(jac, d, "EauJacuzzi", 0.2, 7.6, V(0, 2.62, 0), RGB(80, 210, 240), M.Glass)
	eau.Transparency = 0.25
	eau.CanCollide = false
	Outils.Lumiere(eau, "Point", RGB(90, 210, 255), 12, 1.2)
	L("Marche", V(3, 0.8, 1.5), V(14, 0.7, 6.4), RGB(150, 108, 72), M.WoodPlanks)
	point(d, V(14, Y + 3, -32.5), "jacuzzi", "Se détendre dans le jacuzzi", "Jacuzzi")
	-- transats et parasol
	for k = 0, 2 do
		local t = CFrame.new(-6 + k * 4, Y, -26)
		Outils.L(t, d, "Transat", V(2.2, 0.6, 5.5), V(0, 0.9, 0), RGB(245, 245, 240), M.Fabric)
		Outils.L(
			t,
			d,
			"Dossier",
			V(2.2, 0.4, 2.2),
			V(0, 1.6, -2.4),
			RGB(245, 245, 240),
			M.Fabric,
			CFrame.Angles(math.rad(40), 0, 0)
		)
		Outils.L(t, d, "PiedsTransat", V(2.3, 0.6, 5.2), V(0, 0.35, 0), CHENE, M.Wood)
	end
	Outils.Cylindre(CFrame.new(2, Y, -21), d, "MatParasol", 8, 0.3, V(0, 4, 0), ACIER, M.Metal)
	Outils.Cylindre(CFrame.new(2, Y, -21), d, "Parasol", 0.4, 9, V(0, 8, 0), RGB(240, 230, 210), M.Fabric)
	-- barbecue
	local bbq = CFrame.new(-17, Y, -27)
	Outils.L(bbq, d, "Barbecue", V(4, 3, 2), V(0, 1.8, 0), RGB(30, 30, 32), M.Metal)
	Outils.L(bbq, d, "Grille", V(3.6, 0.1, 1.6), V(0, 3.35, 0), RGB(90, 90, 95), M.DiamondPlate)
	local braises = Outils.L(bbq, d, "Braises", V(3.4, 0.1, 1.4), V(0, 3.2, 0), RGB(255, 110, 40), M.Neon)
	Outils.Lumiere(braises, "Point", RGB(255, 120, 50), 8, 0.8)
	point(d, V(-17, Y + 2.5, -24), "barbecue", "Faire un barbecue (6 €)", "Barbecue")
	-- jardinières
	for _, p in { V(-21, 0, 14), V(21, 0, 14), V(-21, 0, -8), V(-10, 0, 14) } do
		local j = base * CFrame.new(p)
		Outils.L(j, d, "Jardiniere", V(3, 1.6, 3), V(0, 1.1, 0), RGB(70, 70, 74), M.Concrete)
		for k = 0, 2 do
			Outils.Boule(
				j,
				d,
				"Feuillage",
				1.8 + k * 0.3,
				V(-0.6 + k * 0.6, 2.4 + k * 0.4, 0),
				RGB(70, 130, 60),
				M.LeafyGrass
			)
		end
	end
	-- guirlandes lumineuses
	for _, z in { -8, 0, 8 } do
		for x = -22, 22, 2.75 do
			local ampoule = Outils.Boule(
				base,
				d,
				"Guirlande",
				0.45,
				V(x, 7.2 - math.abs(math.sin(x / 7)) * 0.6, z),
				RGB(255, 220, 150),
				M.Neon
			)
			ampoule.CanCollide = false
			if math.floor(x) % 11 == 0 then
				Outils.Nocturne(Outils.Lumiere(ampoule, "Point", RGB(255, 210, 140), 14, 0.8))
			end
		end
	end
	for _, c in { V(-23, 0, -8), V(23, 0, -8), V(-23, 0, 8), V(23, 0, 8) } do
		Outils.Cylindre(base, d, "PoteauGuirlande", 7.4, 0.3, c + V(0, 3.7, 0), ACIER, M.Metal)
	end
	point(d, V(0, Y + 2.5, -30), "vlog_toit", "Tourner une vidéo", "Toit-terrasse")
	dossiers.toit = d

	-- salle de montage (pièce à construire sur le toit)
	local s = Outils.Dossier("SalleMontage", racine)
	local R = CFrame.new(15.5, Y, -48.5)
	local function S(nom: string, taille: Vector3, pos: Vector3, couleur: Color3, mat: Enum.Material?): Part
		return Outils.L(R, s, nom, taille, pos, couleur, mat)
	end
	S("SolMontage", V(15, 0.4, 13), V(0, 0.5, 0), RGB(40, 40, 46), M.Carpet)
	S("MurFond", V(15, 9, 0.5), V(0, 4.8, -6.5), RGB(36, 36, 42), M.Concrete)
	S("MurGauche", V(0.5, 9, 13), V(-7.5, 4.8, 0), RGB(36, 36, 42), M.Concrete)
	S("MurDroit", V(0.5, 9, 13), V(7.5, 4.8, 0), RGB(36, 36, 42), M.Concrete)
	S("Plafond", V(15.5, 0.5, 13.5), V(0, 9.5, 0), RGB(30, 30, 34), M.Concrete)
	local baie = S("Baie", V(9, 6.5, 0.2), V(-2.5, 4, 6.5), RGB(160, 200, 220), M.Glass)
	baie.Transparency = 0.5
	S("MurAvant", V(3, 9, 0.5), V(6, 4.8, 6.5), RGB(36, 36, 42), M.Concrete)
	S("Linteau", V(15, 2.2, 0.5), V(0, 8.4, 6.5), RGB(36, 36, 42), M.Concrete)
	-- mousses acoustiques colorées
	for i = 0, 5 do
		for j = 0, 2 do
			local mousse = S(
				"Mousse",
				V(1.6, 1.6, 0.3),
				V(-4.5 + i * 1.8, 3.5 + j * 1.8, -6.1),
				if (i + j) % 2 == 0 then RGB(60, 50, 120) else RGB(30, 30, 40),
				M.Fabric
			)
			mousse.CastShadow = false
		end
	end
	-- bureau de montage à trois écrans
	S("BureauMontage", V(9, 0.3, 3), V(0, 3.4, -4.3), RGB(25, 25, 28), M.Wood)
	for _, x in { -4.2, 4.2 } do
		S("PiedBureau", V(0.3, 3.2, 2.6), V(x, 1.8, -4.3), ACIER, M.Metal)
	end
	for k = -1, 1 do
		local ecran = Outils.L(
			R * CFrame.new(k * 2.9, 5.6, -5.2) * ry(-k * 18),
			s,
			"Ecran",
			V(2.8, 1.7, 0.15),
			V(),
			RGB(15, 15, 18),
			M.SmoothPlastic
		)
		local image = Outils.L(
			R * CFrame.new(k * 2.9, 5.6, -5.2) * ry(-k * 18),
			s,
			"Image",
			V(2.6, 1.5, 0.05),
			V(0, 0, 0.1),
			RGB(70, 120, 220),
			M.Neon
		)
		image.CastShadow = false
		Outils.Lumiere(image, "Surface", RGB(90, 140, 255), 8, 0.4, Enum.NormalId.Back)
		ecran.CastShadow = false
	end
	S("Fauteuil", V(2.4, 0.6, 2.4), V(0, 2.2, -1.6), RGB(20, 20, 24), M.Fabric)
	S("DossierFauteuil", V(2.4, 3.2, 0.5), V(0, 4, -0.5), RGB(20, 20, 24), M.Fabric)
	led(S("LedPlafond", V(14, 0.1, 0.1), V(0, 9.1, -6), RGB(140, 90, 255), M.Neon))
	point(s, V(15.5, Y + 2.5, -48), "salle_montage", "Remasteriser une vidéo (1 h)", "Salle de montage")
	dossiers.montage = s
end

-- ---------------------------------------------------------------- villa

local function villa(actions: Actions)
	local R = Districts.RepereVilla
	local d = Outils.Dossier("VillaJoueur", racine)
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
	local MUR = RGB(245, 243, 236)
	-- dalle, murs, baie vitrée et toit
	L("SolVilla", V(36, 0.5, 22), V(0, 0.25, -28), RGB(232, 228, 220), M.Marble)
	L("MurFondVilla", V(36, 12, 0.6), V(0, 6.5, -39), MUR, M.Plaster)
	L("MurGaucheVilla", V(0.6, 12, 22), V(-18, 6.5, -28), MUR, M.Plaster)
	L("MurDroitVilla", V(0.6, 12, 22), V(18, 6.5, -28), MUR, M.Plaster)
	L("PilierAvant", V(2, 12, 0.6), V(-17, 6.5, -17), MUR, M.Plaster)
	L("PilierAvant", V(2, 12, 0.6), V(17, 6.5, -17), MUR, M.Plaster)
	L("LinteauAvant", V(36, 3, 0.6), V(0, 11, -17), MUR, M.Plaster)
	for _, seg in { { -13, 6 }, { 5, 22 } } do
		local baie = L("BaieVilla", V(seg[2], 9, 0.2), V(seg[1], 5, -17), RGB(170, 205, 220), M.Glass)
		baie.Transparency = 0.55
	end
	L("Toit", V(40, 1, 26), V(0, 13, -28), RGB(60, 60, 64), M.Slate)
	L("Etage", V(26, 10, 20), V(-5, 18.5, -30), MUR, M.Plaster)
	L("Toit2", V(28, 1, 22), V(-5, 24, -30), RGB(60, 60, 64), M.Slate)
	local vitre = L("VitreEtage", V(18, 6, 0.3), V(-5, 18.5, -19.9), RGB(150, 190, 210), M.Glass)
	vitre.Transparency = 0.3
	-- éclairage intérieur
	for _, p in { V(-10, 12.3, -26), V(0, 12.3, -30), V(10, 12.3, -26), V(10, 12.3, -34) } do
		local spot = L("SpotPlafond", V(0.8, 0.1, 0.8), p, RGB(255, 240, 215), M.Neon)
		Outils.Lumiere(spot, "Spot", RGB(255, 236, 210), 20, 1.2, Enum.NormalId.Bottom, 90, true)
	end

	-- coin setup : bureau contre le mur de gauche, cloison sombre derrière la chaise (fond des vidéos)
	local RB = R * CFrame.new(-16.1, 0.5, -31) * ry(90)
	local siege = bureau(d, RB)
	local cloison = L("CloisonSetup", V(0.4, 11.5, 14), V(-8, 6.25, -32), NUIT, M.Plaster)
	cloison:SetAttribute("MurTheme", true)
	table.insert(mursTheme, cloison)
	led(L("GorgeLed", V(0.1, 0.1, 13.6), V(-8.3, 11.6, -32), RGB(140, 90, 255), M.Neon))
	local neon = L("NeonVilla", V(4, 0.8, 0.08), V(-8.25, 4.6, -27), RGB(255, 80, 150), M.Neon, ry(90))
	neon.CastShadow = false
	table.insert(tropheesReperes, R * CFrame.new(-8.3, 7.8, -31) * ry(90))
	local zt = Outils.P({
		Nom = "ZoneTournageVilla",
		Taille = V(2, 2, 2),
		Pos = (RB * CFrame.new(0, 4.5, 2.2)).Position,
		Parent = d,
		Collision = false,
		Transparence = 1,
	})
	local ppT = Instance.new("ProximityPrompt")
	ppT.ActionText = "Tourner une vidéo"
	ppT.ObjectText = "Coin setup de la villa"
	ppT.HoldDuration = 0.3
	ppT.RequiresLineOfSight = false
	ppT.MaxActivationDistance = 7
	ppT.Parent = zt
	brancher(ppT, function(joueur)
		actions.Filmer(joueur, "bureau")
	end)
	zonesTournage.villa = ppT

	-- chambre : le lit installé vient ici quand on vit à la villa
	local RL = R * CFrame.new(11, 0.5, -34.5)
	local zl = Outils.P({
		Nom = "ZoneLitVilla",
		Taille = V(4.5, 2.5, 7.5),
		CF = RL * CFrame.new(0, 1.25, 0),
		Parent = d,
		Collision = false,
		Transparence = 1,
	})
	local ppL = Instance.new("ProximityPrompt")
	ppL.ActionText = "Dormir"
	ppL.ObjectText = "Passer au jour suivant"
	ppL.HoldDuration = 0.6
	ppL.RequiresLineOfSight = false
	ppL.MaxActivationDistance = 9
	ppL.Parent = zl
	brancher(ppL, actions.Dormir)
	zonesLit.villa = ppL
	Outils.L(RL, d, "TeteDeLit", V(6, 5, 0.5), V(0, 2.5, -4), RGB(90, 70, 60), M.Fabric)
	for _, x in { -4.2, 4.2 } do
		Outils.L(RL, d, "Chevet", V(2, 2, 2), V(x, 1, -2.8), CHENE, M.Wood)
		local lampe = Outils.L(RL, d, "LampeChevet", V(0.8, 1, 0.8), V(x, 2.6, -2.8), RGB(255, 235, 200), M.Neon)
		Outils.Lumiere(lampe, "Point", RGB(255, 220, 180), 10, 0.6)
	end
	Outils.L(RL, d, "TapisChambre", V(10, 0.05, 7), V(0, 0.05, 1.5), RGB(210, 200, 185), M.Fabric)

	-- salon : canapé d'angle, télé, table basse
	L("Canape", V(12, 2, 3.5), V(2, 1.5, -21), RGB(70, 75, 85), M.Fabric)
	L("DossierCanape", V(12, 2.6, 1), V(2, 3, -19.6), RGB(70, 75, 85), M.Fabric)
	L("AngleCanape", V(3.5, 2, 6), V(-5.75, 1.5, -24), RGB(70, 75, 85), M.Fabric)
	L("TableBasse", V(5, 1.2, 3), V(2, 1.1, -25.5), RGB(30, 30, 32), M.Marble)
	L("Tapis", V(14, 0.05, 10), V(2, 0.55, -24), RGB(225, 215, 200), M.Fabric)
	L("MeubleTele", V(10, 1.5, 1.6), V(2, 1.25, -30.5), RGB(30, 30, 32), M.Wood)
	local tele = L("TeleGeante", V(9, 5, 0.3), V(2, 5, -31.2), RGB(10, 10, 12), M.SmoothPlastic)
	local imageTele = L("ImageTele", V(8.6, 4.6, 0.05), V(2, 5, -31.0), RGB(60, 90, 160), M.Neon)
	imageTele.CastShadow = false
	tele.CastShadow = false
	-- îlot de cuisine
	L("Ilot", V(6, 3.2, 2.6), V(-13, 2.1, -21), RGB(245, 245, 245), M.Marble)
	for k = 0, 2 do
		L("Tabouret", V(1, 2.6, 1), V(-15 + k * 2, 1.8, -19.2), RGB(30, 30, 32), M.Metal)
	end
	-- salle de sport (dans un coin vitré)
	L("TapisSol", V(7, 0.1, 5), V(14, 0.55, -21), RGB(40, 40, 44), M.Rubber)
	L("Banc", V(1.4, 1.6, 4), V(12, 1.3, -21), RGB(30, 30, 32), M.Fabric)
	L("Rack", V(0.4, 6, 4), V(16.8, 3.5, -21), ACIER, M.Metal)
	for k = 0, 3 do
		Outils.Cylindre(R, d, "Haltere", 1, 0.6, V(16.3, 1.2 + k * 1.2, -22.5 + k), RGB(20, 20, 22), M.Metal, false)
	end
	L("TapisCourse", V(2.6, 1.2, 6), V(14.5, 1.1, -27), RGB(30, 30, 34), M.Metal)
	point(d, (R * CFrame.new(13, 3, -24)).Position, "villa_sport", "Faire une séance de sport", "Salle de sport")
	-- dressing
	L("Dressing", V(1.6, 9, 7), V(17, 5, -26.5), RGB(240, 236, 228), M.Wood)
	led(L("LedDressing", V(0.1, 0.1, 6.6), V(16.15, 9.3, -26.5), RGB(140, 90, 255), M.Neon))
	point(d, (R * CFrame.new(15, 3, -26.5)).Position, "garde_robe", "Ouvrir la garde-robe", "Dressing")
	-- plantes
	for _, p in { V(-16.5, 0.5, -18.5), V(16.5, 0.5, -37.5), V(-6.5, 0.5, -37.5) } do
		local j = R * CFrame.new(p)
		Outils.Cylindre(j, d, "Pot", 1.6, 1.6, V(0, 0.8, 0), RGB(230, 225, 215), M.Concrete)
		Outils.Boule(j, d, "Feuillage", 2.4, V(0, 2.6, 0), RGB(70, 130, 60), M.LeafyGrass)
		Outils.Boule(j, d, "Feuillage", 1.8, V(0.4, 3.6, 0.3), RGB(80, 140, 65), M.LeafyGrass)
	end
	-- piscine
	point(d, (R * CFrame.new(8, 2.5, -0.6)).Position, "villa_piscine", "Piquer une tête", "Piscine")
	point(d, (R * CFrame.new(-4, 2.5, -9)).Position, "vlog_piscine", "Tourner une vidéo", "Bord de piscine")

	reperes.villa = { Bureau = RB, Lit = RL, Siege = siege }
	dossiers.villa = d
end

-- ---------------------------------------------------------------- construction

function Maisons.Construire(parent: Instance, actions: Actions, zoneLitLoft: BasePart)
	racine = Outils.Dossier("Maisons", parent)
	stockage = Instance.new("Folder")
	stockage.Name = "MaisonsRangees"
	stockage.Parent = ServerStorage

	-- loft : repères d'origine, murs et LED du coin setup
	local siegeLoft: Seat? = nil
	local coin = parent:FindFirstChild("CoinSetup", true)
	if coin then
		local chaise = coin:FindFirstChild("ChaiseBureau")
		local s = chaise and chaise:FindFirstChild("Siege")
		if s and s:IsA("Seat") then
			siegeLoft = s
		end
		for _, x in coin:GetDescendants() do
			if x:IsA("BasePart") then
				if x.Material == M.Neon and x.Name:find("Led") then
					led(x)
				elseif x.Color == NUIT then
					table.insert(mursTheme, x)
				end
			end
		end
	end
	reperes.loft = { Bureau = Lieux.RepereBureau, Lit = Lieux.Appart * CFrame.new(Lieux.Lit), Siege = siegeLoft }
	local pp = zoneLitLoft:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		zonesLit.loft = pp
	end
	-- mur des trophées du loft : face sombre du débarras, derrière la chaise (visible en vidéo)
	table.insert(tropheesReperes, Lieux.Appart * CFrame.new(-6.4, 7.8, -12) * ry(90))

	studio()
	toit()
	villa(actions)

	-- points du loft : ascenseur et garde-robe
	point(racine, A(-3.5, 3, 13), "ascenseur_haut", "Monter sur le toit", "Ascenseur")
	point(racine, A(21, 3, -5), "garde_robe", "Ouvrir la garde-robe", "Armoire")
	for _, nom in { "Studio", "Trophees" } do
		Outils.Dossier(nom, racine)
	end
end

-- ---------------------------------------------------------------- état

-- Affiche ce que le joueur possède : toit, salle de montage, studio, villa achetée
function Maisons.Afficher(logements: { string }, pieces: { string }, logement: string)
	local aToit = table.find(logements, "toit") ~= nil
	ranger(dossiers.toit, aToit)
	ranger(dossiers.montage, aToit and table.find(pieces, "montage") ~= nil)
	local aStudio = table.find(pieces, "studio") ~= nil
	ranger(dossiers.studio, aStudio)
	-- la porte du débarras disparaît quand le studio est construit
	local monde = racine.Parent :: Instance
	for _, nom in { "PorteDebarras", "Poignee", "Cadenas" } do
		local x = monde:FindFirstChild(nom, true) or stockage:FindFirstChild(nom, true)
		if x then
			ranger(x, not aStudio)
		end
	end
	local appart = monde:FindFirstChild("Appart")
	local pancarte = appart and appart:FindFirstChild("Pancarte", true)
	if pancarte and pancarte:IsA("BasePart") then
		pancarte.Transparency = if aStudio then 1 else 0
		local gui = pancarte:FindFirstChildWhichIsA("SurfaceGui")
		local label = gui and gui:FindFirstChildWhichIsA("TextLabel")
		if label then
			label.Text = `FUTUR STUDIO\ndès « {Niveaux.Liste[4].Titre} »`
		end
	end
	-- la villa : pancarte « À vendre » et prompts
	local aVilla = table.find(logements, "villa") ~= nil
	local vente = monde:FindFirstChild("VillaAVendre", true) or stockage:FindFirstChild("VillaAVendre", true)
	if vente then
		local pancarteVente = vente:FindFirstChild("AVendre")
		if pancarteVente then
			ranger(pancarteVente, not aVilla)
		end
	end
	for id, ppLit in zonesLit do
		ppLit.Enabled = id == logement
	end
	for id, ppT in zonesTournage do
		ppT.Enabled = id == logement
	end
end

function Maisons.Repere(logement: string): Repere
	return reperes[logement] or reperes.loft
end

-- Le joueur se place sur la marque du studio, face à la caméra
function Maisons.MarqueStudio(): CFrame
	return CFrame.lookAt(A(0, 3, -13), A(0, 3, -9))
end

-- Plan de caméra du studio (position, cible)
function Maisons.PlanStudio(): { Vector3 }
	return { A(-1.2, 4.9, -10.4), A(0, 4.6, -13) }
end

-- ---------------------------------------------------------------- thèmes

function Maisons.AppliquerTheme(themeId: string, objets: Instance?)
	local t = Maison.Theme(themeId)
	local couleur = t.Couleurs[1]
	for _, mur in mursTheme do
		mur.Color = t.Mur
	end
	local liste = table.clone(ledsTheme)
	if objets then
		for _, x in objets:GetDescendants() do
			if x:IsA("BasePart") and x.Material == M.Neon and (x.Name:find("Led") or x.Name:find("Ruban")) then
				led(x)
				table.insert(liste, x)
			end
		end
	end
	for _, p in liste do
		p.Color = couleur
		for _, l in p:GetChildren() do
			if l:IsA("Light") then
				l.Color = couleur
			end
		end
	end
	-- plusieurs couleurs : le client les fait défiler
	local codes = {}
	for _, c in t.Couleurs do
		table.insert(codes, `{math.floor(c.R * 255)},{math.floor(c.G * 255)},{math.floor(c.B * 255)}`)
	end
	workspace:SetAttribute("ThemeCouleurs", table.concat(codes, ";"))
end

-- ---------------------------------------------------------------- trophées

local function plaque(parent: Instance, cf: CFrame, t: Maison.Trophee)
	local m = Outils.Modele("Trophee_" .. t.Id, parent)
	local cadre = Outils.L(cf, m, "Cadre", V(1.7, 1.3, 0.15), V(), RGB(25, 25, 28), M.Wood)
	local fond = Outils.L(
		cf,
		m,
		"Plaque",
		V(1.45, 1.05, 0.06),
		V(0, 0, -0.09),
		t.Couleur,
		if t.Id == "diplome" then M.SmoothPlastic else M.Foil
	)
	fond.Reflectance = if t.Id == "diplome" then 0 else 0.25
	Outils.Texte(
		fond,
		Enum.NormalId.Front,
		if t.Id == "diplome" then "1 000\nABONNÉS" else "▶",
		if t.Id == "diplome" then RGB(60, 50, 40) else RGB(255, 255, 255),
		Enum.Font.GothamBlack
	)
	if t.Id ~= "diplome" then
		local l = Outils.Lumiere(fond, "Surface", t.Couleur, 6, 0.3, Enum.NormalId.Front)
		l.Shadows = false
	end
	cadre.CastShadow = false
end

function Maisons.AfficherTrophees(ids: { string })
	for _, d in tropheesDossiers do
		d:Destroy()
	end
	tropheesDossiers = {}
	for _, cf in tropheesReperes do
		local d = Outils.Dossier("MurTrophees", racine)
		table.insert(tropheesDossiers, d)
		if #ids > 0 then
			-- rampe lumineuse au-dessus des trophées
			local rampe = Outils.L(cf, d, "RampeTrophees", V(7.5, 0.15, 0.3), V(0, 1.4, -0.3), RGB(30, 30, 32), M.Metal)
			local tube = Outils.L(cf, d, "TubeRampe", V(7.3, 0.06, 0.1), V(0, 1.32, -0.35), RGB(255, 240, 215), M.Neon)
			Outils.Lumiere(tube, "Surface", RGB(255, 236, 210), 6, 1.2, Enum.NormalId.Bottom, 100, false)
			rampe.CastShadow = false
		end
		local k = 0
		for _, t in Maison.Trophees do
			if table.find(ids, t.Id) then
				plaque(d, cf * CFrame.new((k - 1.5) * 1.95, if k % 2 == 0 then 0 else 0.3, 0), t)
				k += 1
			end
		end
	end
end

-- ---------------------------------------------------------------- objets exclusifs et merch (lot 5)

local exclusifsDossier: Instance? = nil
local COULEURS_MERCH: { [string]: Color3 } = {
	noir = RGB(25, 25, 28),
	blanc = RGB(240, 240, 240),
	rouge = RGB(220, 40, 60),
	violet = RGB(139, 108, 255),
	turquoise = RGB(46, 211, 183),
}
Maisons.PositionMerch = A(-19, 0, 8)

function Maisons.AfficherExclusifs(ids: { string }, pseudo: string, marque: string?, couleur: string?)
	if exclusifsDossier then
		exclusifsDossier:Destroy()
	end
	local d = Outils.Dossier("Exclusifs", racine)
	exclusifsDossier = d
	local HB = Lieux.HauteurBureau
	local bureaux = {}
	for _, r in reperes do
		table.insert(bureaux, r.Bureau)
	end
	if table.find(ids, "neon_nom") then
		for _, cf in tropheesReperes do
			local m = Outils.Modele("NeonNom", d)
			local fond =
				Outils.L(cf, m, "FondNeon", V(7.4, 1.5, 0.08), V(0, 2.5, 0.02), RGB(12, 10, 16), M.SmoothPlastic)
			local t =
				Outils.Texte(fond, Enum.NormalId.Front, string.upper(pseudo), RGB(255, 60, 170), Enum.Font.GothamBlack)
			t.TextStrokeColor3 = RGB(255, 170, 230)
			t.TextStrokeTransparency = 0.4
			local gui = t.Parent :: SurfaceGui
			gui.LightInfluence = 0
			gui.Brightness = 3
			Outils.Lumiere(fond, "Surface", RGB(255, 60, 170), 8, 1.5, Enum.NormalId.Front, 120, false)
		end
	end
	for _, R in bureaux do
		if table.find(ids, "tapis_rouge") then
			local m = Outils.Modele("TapisRouge", d)
			Outils.L(R, m, "Tapis", V(6.4, 0.05, 6), V(0, 0.04, 3.6), RGB(170, 20, 30), M.Fabric)
			for _, x in { -3.1, 3.1 } do
				Outils.L(R, m, "Galon", V(0.18, 0.06, 6), V(x, 0.05, 3.6), RGB(230, 180, 60), M.Foil)
			end
		end
		if table.find(ids, "statue") then
			local m = Outils.Modele("Statue", d)
			local OR = RGB(240, 190, 60)
			local base = CFrame.new(-3.3, HB, -0.9)
			local function sp(nom: string, taille: Vector3, pos: Vector3, couleur: Color3, mat: Enum.Material)
				local x = Outils.L(R * base, m, nom, taille, pos, couleur, mat)
				x.CanCollide = false
				return x
			end
			sp("Socle", V(0.8, 0.3, 0.8), V(0, 0.15, 0), RGB(25, 25, 28), M.Marble)
			sp("Jambes", V(0.36, 0.5, 0.2), V(0, 0.55, 0), OR, M.Foil)
			sp("Corps", V(0.46, 0.5, 0.26), V(0, 1.05, 0), OR, M.Foil)
			sp("BrasLeve", V(0.12, 0.5, 0.12), V(0.3, 1.45, 0), OR, M.Foil)
			sp("Bras", V(0.12, 0.45, 0.12), V(-0.3, 1.05, 0), OR, M.Foil)
			local tete = sp("Tete", V(0.34, 0.34, 0.34), V(0, 1.5, 0), OR, M.Foil)
			tete.Shape = Enum.PartType.Ball
			sp("Etoile", V(0.22, 0.22, 0.05), V(0.3, 1.8, 0), RGB(255, 240, 160), M.Neon)
		end
	end
	-- présentoir de la marque de merch dans le loft
	if marque then
		local c = COULEURS_MERCH[couleur or "noir"] or COULEURS_MERCH.noir
		local m = Outils.Modele("PresentoirMerch", d)
		local R = CFrame.new(Maisons.PositionMerch) * ry(90)
		for _, x in { -2.6, 2.6 } do
			Outils.L(R, m, "Montant", V(0.15, 5.4, 0.15), V(x, 2.7, 0), ACIER, M.Metal)
			Outils.L(R, m, "Pied", V(0.2, 0.1, 1.6), V(x, 0.05, 0), ACIER, M.Metal)
		end
		Outils.L(R, m, "Barre", V(5.4, 0.1, 0.1), V(0, 5.1, 0), ACIER, M.Metal)
		for k = 0, 4 do
			local x = -2 + k
			Outils.L(R, m, "Cintre", V(0.6, 0.05, 0.05), V(x, 4.95, 0), RGB(200, 200, 205), M.Metal)
			local t = Outils.L(R, m, "TShirt", V(0.95, 1.5, 0.14), V(x, 4.1, 0), c, M.Fabric)
			Outils.L(R, m, "Manches", V(1.35, 0.4, 0.12), V(x, 4.6, 0), c, M.Fabric)
			if k % 2 == 0 then
				Outils.Texte(
					t,
					Enum.NormalId.Back,
					marque,
					if couleur == "blanc" then RGB(20, 20, 20) else RGB(250, 250, 250),
					Enum.Font.GothamBlack
				)
			end
		end
		local enseigne = Outils.L(R, m, "Enseigne", V(5.6, 0.9, 0.12), V(0, 6.2, 0), RGB(18, 18, 22), M.SmoothPlastic)
		Outils.Texte(
			enseigne,
			Enum.NormalId.Back,
			`👕 {marque}`,
			c:Lerp(RGB(255, 255, 255), 0.35),
			Enum.Font.GothamBlack
		)
		for k = 0, 2 do
			Outils.L(R, m, "Pile", V(1.2, 0.35, 1), V(-1.5 + k * 1.5, 0.2 + 0, 1.2), c, M.Fabric)
		end
	end
end

return Maisons
