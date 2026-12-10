--!strict
-- Construit la ville par le code : la rue, l'immeuble et l'appart hérité, le magasin d'en face.
-- Affiche aussi ce que le joueur possède (setup, lit, meubles) et les cartons devant la porte.
--
-- Repère de l'appart : son centre au sol est en (0, SOL, -22).
-- x de -20 à 20, z de -14 (mur du fond) à +14 (porte, côté rue).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)

type Objet = Catalogue.Objet

export type Actions = {
	Acheter: (joueur: Player, id: string) -> (),
	Travailler: (joueur: Player) -> (),
	Dormir: (joueur: Player) -> (),
	Filmer: (joueur: Player, formatId: string) -> (),
	OuvrirCarton: (joueur: Player, index: number) -> (),
}

local SOL = 0.4
local ORIGINE_APPART = Vector3.new(0, SOL, -22)
local HAUTEUR_APPART = 12

local Monde = {}
Monde.Sol = SOL

local racine: Folder
local dossierObjets: Folder
local dossierCartons: Folder
local actions: Actions
local etiquettesMagasin: { [string]: { Prompt: ProximityPrompt, Prix: TextLabel, Socle: BasePart } } = {}

-- ---------------------------------------------------------------- outils

local function bloc(
	nom: string,
	taille: Vector3,
	position: Vector3,
	couleur: Color3,
	materiau: Enum.Material?,
	parent: Instance?
): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.Size = taille
	p.Position = position
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent or racine
	return p
end

-- Mur aligné sur les axes, de (x1, z1) à (x2, z2), posé au sol
local function mur(
	nom: string,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	bas: number,
	haut: number,
	couleur: Color3,
	parent: Instance?
): Part
	local epaisseur = 1
	local sx = math.max(math.abs(x2 - x1), epaisseur)
	local sz = math.max(math.abs(z2 - z1), epaisseur)
	return bloc(
		nom,
		Vector3.new(sx, haut - bas, sz),
		Vector3.new((x1 + x2) / 2, (bas + haut) / 2, (z1 + z2) / 2),
		couleur,
		Enum.Material.SmoothPlastic,
		parent
	)
end

local function appart(rel: Vector3): Vector3
	return ORIGINE_APPART + rel
end

local function prompt(parent: BasePart, action: string, objet: string, distance: number?): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = objet
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = distance or 8
	pp.Parent = parent
	return pp
end

local function panneau(
	part: BasePart,
	face: Enum.NormalId,
	texte: string,
	couleurTexte: Color3,
	fond: Color3?
): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = fond or Color3.new(0, 0, 0)
	label.BackgroundTransparency = if fond then 0 else 1
	label.Text = texte
	label.TextColor3 = couleurTexte
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	return label
end

local function lumiere(parent: BasePart, couleur: Color3, portee: number, intensite: number)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = intensite
	l.Shadows = true
	l.Parent = parent
end

-- ---------------------------------------------------------------- ville

local function construireRue()
	local ville = Instance.new("Folder")
	ville.Name = "Ville"
	ville.Parent = racine

	bloc(
		"Sol",
		Vector3.new(400, 1, 400),
		Vector3.new(0, -0.5, 0),
		Color3.fromRGB(70, 110, 60),
		Enum.Material.Grass,
		ville
	)
	bloc(
		"Route",
		Vector3.new(400, 0.2, 12),
		Vector3.new(0, 0.1, 3),
		Color3.fromRGB(45, 45, 50),
		Enum.Material.Asphalt,
		ville
	)
	for x = -190, 190, 12 do
		bloc(
			"Marquage",
			Vector3.new(5, 0.05, 0.4),
			Vector3.new(x, 0.22, 3),
			Color3.fromRGB(240, 240, 230),
			Enum.Material.SmoothPlastic,
			ville
		)
	end
	bloc(
		"TrottoirAppart",
		Vector3.new(400, 0.4, 5),
		Vector3.new(0, 0.2, -5.5),
		Color3.fromRGB(170, 170, 165),
		Enum.Material.Concrete,
		ville
	)
	bloc(
		"TrottoirMagasin",
		Vector3.new(400, 0.4, 5),
		Vector3.new(0, 0.2, 11.5),
		Color3.fromRGB(170, 170, 165),
		Enum.Material.Concrete,
		ville
	)

	-- Passage piéton entre l'immeuble et le magasin
	for i = 0, 5 do
		bloc(
			"PassagePieton",
			Vector3.new(6, 0.05, 1),
			Vector3.new(0, 0.23, -2 + i * 2),
			Color3.fromRGB(245, 245, 245),
			Enum.Material.SmoothPlastic,
			ville
		)
	end

	-- Lampadaires
	for _, x in { -36, -12, 12, 36 } do
		for _, z in { -4, 10 } do
			bloc(
				"Poteau",
				Vector3.new(0.5, 12, 0.5),
				Vector3.new(x, 6, z),
				Color3.fromRGB(50, 50, 55),
				Enum.Material.Metal,
				ville
			)
			local ampoule = bloc(
				"Ampoule",
				Vector3.new(1.4, 0.6, 1.4),
				Vector3.new(x, 12.2, z),
				Color3.fromRGB(255, 230, 170),
				Enum.Material.Neon,
				ville
			)
			lumiere(ampoule, Color3.fromRGB(255, 220, 160), 22, 1.2)
		end
	end

	-- Immeubles voisins (décor)
	local couleurs = {
		Color3.fromRGB(190, 150, 120),
		Color3.fromRGB(140, 150, 170),
		Color3.fromRGB(200, 190, 160),
		Color3.fromRGB(150, 120, 140),
	}
	local i = 0
	for _, x in { -62, -40, 40, 62 } do
		i += 1
		local h = 26 + (i % 3) * 8
		bloc("Immeuble", Vector3.new(20, h, 26), Vector3.new(x, h / 2, -21), couleurs[i], Enum.Material.Brick, ville)
		bloc(
			"Immeuble",
			Vector3.new(20, h - 6, 24),
			Vector3.new(x, (h - 6) / 2, 27),
			couleurs[5 - i],
			Enum.Material.Brick,
			ville
		)
	end

	-- Arbres
	for _, pos in
		{ Vector3.new(-26, 0, -4.5), Vector3.new(26, 0, -4.5), Vector3.new(-24, 0, 11), Vector3.new(24, 0, 11) }
	do
		bloc(
			"Tronc",
			Vector3.new(1, 6, 1),
			pos + Vector3.new(0, 3, 0),
			Color3.fromRGB(100, 70, 45),
			Enum.Material.Wood,
			ville
		)
		local feuilles = bloc(
			"Feuillage",
			Vector3.new(5, 5, 5),
			pos + Vector3.new(0, 7.5, 0),
			Color3.fromRGB(60, 130, 60),
			Enum.Material.Grass,
			ville
		)
		feuilles.Shape = Enum.PartType.Ball
	end

	-- La voiture des parents (elle part pendant l'intro)
	local voiture = Instance.new("Model")
	voiture.Name = "VoitureParents"
	local caisse = bloc(
		"Caisse",
		Vector3.new(10, 2.4, 5),
		Vector3.new(6, 1.9, 0),
		Color3.fromRGB(70, 130, 180),
		Enum.Material.SmoothPlastic,
		voiture
	)
	bloc(
		"Toit",
		Vector3.new(5.5, 2, 4.6),
		Vector3.new(5.5, 4, 0),
		Color3.fromRGB(60, 115, 160),
		Enum.Material.SmoothPlastic,
		voiture
	)
	bloc(
		"Valises",
		Vector3.new(4, 1.2, 3.6),
		Vector3.new(5.5, 5.6, 0),
		Color3.fromRGB(150, 90, 50),
		Enum.Material.Fabric,
		voiture
	)
	for _, dx in { -3.2, 3.2 } do
		for _, dz in { -2.6, 2.6 } do
			local roue = bloc(
				"Roue",
				Vector3.new(1, 2, 2),
				Vector3.new(6 + dx, 1, dz),
				Color3.fromRGB(25, 25, 25),
				Enum.Material.Rubber,
				voiture
			)
			roue.Shape = Enum.PartType.Cylinder
			roue.Orientation = Vector3.new(0, 90, 0)
		end
	end
	voiture.PrimaryPart = caisse
	voiture.Parent = ville
end

-- ---------------------------------------------------------------- appart

local function construireAppart()
	local dossier = Instance.new("Folder")
	dossier.Name = "Appart"
	dossier.Parent = racine

	local murs = Color3.fromRGB(225, 220, 210)
	local facade = Color3.fromRGB(175, 120, 95)

	-- Sol et plafond
	bloc(
		"Parquet",
		Vector3.new(40, SOL, 28),
		Vector3.new(0, SOL / 2, -22),
		Color3.fromRGB(160, 120, 85),
		Enum.Material.WoodPlanks,
		dossier
	)
	bloc(
		"Plafond",
		Vector3.new(42, 1, 30),
		Vector3.new(0, SOL + HAUTEUR_APPART + 0.5, -22),
		Color3.fromRGB(240, 240, 235),
		Enum.Material.SmoothPlastic,
		dossier
	)

	-- Façade de l'immeuble (3 étages au-dessus de l'appart)
	local haut = 38
	mur("MurFond", -21, -36.5, 21, -36.5, 0, haut, facade, dossier)
	mur("MurGauche", -20.5, -37, -20.5, -7, 0, haut, facade, dossier)
	mur("MurDroit", 20.5, -37, 20.5, -7, 0, haut, facade, dossier)
	mur("FacadeGauche", -21, -7.5, -2, -7.5, 0, haut, facade, dossier)
	mur("FacadeDroite", 2, -7.5, 21, -7.5, 0, haut, facade, dossier)
	mur("FacadeHautPorte", -2, -7.5, 2, -7.5, 8, haut, facade, dossier)
	bloc(
		"Toit",
		Vector3.new(43, 1, 31),
		Vector3.new(0, haut + 0.5, -22),
		Color3.fromRGB(80, 70, 70),
		Enum.Material.Slate,
		dossier
	)

	-- Intérieur des murs, plus clair
	local doublage = Color3.fromRGB(230, 225, 215)
	bloc(
		"DoublageFond",
		Vector3.new(40, HAUTEUR_APPART, 0.2),
		Vector3.new(0, SOL + HAUTEUR_APPART / 2, -35.9),
		murs,
		Enum.Material.SmoothPlastic,
		dossier
	)
	bloc(
		"DoublageGauche",
		Vector3.new(0.2, HAUTEUR_APPART, 28),
		Vector3.new(-19.9, SOL + HAUTEUR_APPART / 2, -22),
		doublage,
		Enum.Material.SmoothPlastic,
		dossier
	)
	bloc(
		"DoublageDroit",
		Vector3.new(0.2, HAUTEUR_APPART, 28),
		Vector3.new(19.9, SOL + HAUTEUR_APPART / 2, -22),
		doublage,
		Enum.Material.SmoothPlastic,
		dossier
	)

	-- Fenêtres (décor) sur la façade
	for etage = 0, 3 do
		for _, x in { -14, -7, 7, 14 } do
			local y = 6 + etage * 9
			local vitre = bloc(
				"Fenetre",
				Vector3.new(4, 4, 0.3),
				Vector3.new(x, y, -6.9),
				Color3.fromRGB(150, 200, 230),
				Enum.Material.Glass,
				dossier
			)
			vitre.Transparency = 0.2
		end
	end
	local enseigne = bloc(
		"Enseigne",
		Vector3.new(10, 1.6, 0.3),
		Vector3.new(0, 9.5, -6.9),
		Color3.fromRGB(40, 40, 45),
		Enum.Material.SmoothPlastic,
		dossier
	)
	panneau(enseigne, Enum.NormalId.Front, "Résidence des Tilleuls", Color3.fromRGB(255, 220, 150))
	panneau(enseigne, Enum.NormalId.Back, "Résidence des Tilleuls", Color3.fromRGB(255, 220, 150))

	-- Paillasson devant la porte (les cartons arrivent ici)
	bloc(
		"Paillasson",
		Vector3.new(4, 0.1, 2),
		Vector3.new(0, 0.45, -6),
		Color3.fromRGB(120, 80, 50),
		Enum.Material.Fabric,
		dossier
	)

	-- Chambre : cloison partielle
	mur("CloisonChambre", 7.5, -36, 7.5, -25, SOL, SOL + HAUTEUR_APPART, murs, dossier)

	-- Débarras fermé (futur studio)
	mur("CloisonDebarras1", 9.5, -18.5, 9.5, -14, SOL, SOL + HAUTEUR_APPART, murs, dossier)
	mur("CloisonDebarras2", 9.5, -11, 9.5, -8, SOL, SOL + HAUTEUR_APPART, murs, dossier)
	mur("CloisonDebarras3", 9, -18.5, 20, -18.5, SOL, SOL + HAUTEUR_APPART, murs, dossier)
	mur("CloisonDebarrasHaut", 9.5, -14, 9.5, -11, SOL + 8, SOL + HAUTEUR_APPART, murs, dossier)
	local porte = bloc(
		"PorteDebarras",
		Vector3.new(0.4, 8, 3),
		Vector3.new(9.5, SOL + 4, -12.5),
		Color3.fromRGB(120, 80, 55),
		Enum.Material.Wood,
		dossier
	)
	local pancarte = bloc(
		"PancarteDebarras",
		Vector3.new(0.1, 1.4, 2.6),
		Vector3.new(9.25, SOL + 5.5, -12.5),
		Color3.fromRGB(250, 245, 230),
		Enum.Material.SmoothPlastic,
		porte
	)
	panneau(pancarte, Enum.NormalId.Left, "Débarras\nfutur studio (niveau 7)", Color3.fromRGB(60, 50, 40))

	-- Cuisine et table avec la lettre des parents
	bloc(
		"Frigo",
		Vector3.new(2.6, 6, 2.6),
		appart(Vector3.new(7.5, 3, 12.4)),
		Color3.fromRGB(235, 235, 240),
		Enum.Material.SmoothPlastic,
		dossier
	)
	bloc(
		"PlanDeTravail",
		Vector3.new(5, 3.4, 2.4),
		appart(Vector3.new(3.4, 1.7, 12.6)),
		Color3.fromRGB(200, 200, 205),
		Enum.Material.Marble,
		dossier
	)
	bloc(
		"Table",
		Vector3.new(4, 0.3, 3),
		appart(Vector3.new(3, 3, 7)),
		Color3.fromRGB(170, 130, 90),
		Enum.Material.Wood,
		dossier
	)
	for _, d in
		{ Vector3.new(-1.7, 0, -1.2), Vector3.new(1.7, 0, -1.2), Vector3.new(-1.7, 0, 1.2), Vector3.new(1.7, 0, 1.2) }
	do
		bloc(
			"PiedTable",
			Vector3.new(0.3, 2.85, 0.3),
			appart(Vector3.new(3, 1.425, 7) + d),
			Color3.fromRGB(140, 100, 70),
			Enum.Material.Wood,
			dossier
		)
	end
	local lettre = bloc(
		"Lettre",
		Vector3.new(1, 0.05, 1.4),
		appart(Vector3.new(3, 3.18, 7)),
		Color3.fromRGB(250, 248, 240),
		Enum.Material.SmoothPlastic,
		dossier
	)
	lettre.Name = "LettreDesParents"
	local ppLettre = prompt(lettre, "Lire la lettre", "Lettre des parents", 8)
	ppLettre.Name = "PromptLettre" -- géré côté client (affiche la lettre)

	-- Coin setup : bureau et chaise
	local bureau = bloc(
		"Bureau",
		Vector3.new(11, 0.4, 3.4),
		appart(Vector3.new(-13, 3.2, -12)),
		Color3.fromRGB(60, 55, 60),
		Enum.Material.Wood,
		dossier
	)
	for _, dx in { -5.2, 5.2 } do
		bloc(
			"PiedBureau",
			Vector3.new(0.4, 3, 3),
			appart(Vector3.new(-13 + dx, 1.5, -12)),
			Color3.fromRGB(40, 40, 45),
			Enum.Material.Metal,
			dossier
		)
	end
	local chaise = bloc(
		"Chaise",
		Vector3.new(2.4, 2.2, 2.4),
		appart(Vector3.new(-13, 1.1, -8.8)),
		Color3.fromRGB(35, 35, 40),
		Enum.Material.Fabric,
		dossier
	)
	bloc(
		"DossierChaise",
		Vector3.new(2.4, 3, 0.4),
		appart(Vector3.new(-13, 3.4, -7.8)),
		Color3.fromRGB(35, 35, 40),
		Enum.Material.Fabric,
		dossier
	)

	prompt(bureau, "Filmer un Short", "Coin setup", 9).Triggered:Connect(function(joueur)
		actions.Filmer(joueur, "short")
	end)
	prompt(chaise, "Filmer une vidéo gaming", "Coin setup", 9).Triggered:Connect(function(joueur)
		actions.Filmer(joueur, "gaming")
	end)

	-- Lit : zone invisible qui porte l'action « Dormir »
	local zoneLit = bloc(
		"ZoneLit",
		Vector3.new(4, 2, 7),
		appart(Vector3.new(14, 1, -9)),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		dossier
	)
	zoneLit.Transparency = 1
	zoneLit.CanCollide = false
	prompt(zoneLit, "Dormir", "Passer au jour suivant", 9).Triggered:Connect(function(joueur)
		actions.Dormir(joueur)
	end)

	-- Plafonniers
	for _, rel in
		{
			Vector3.new(-12, HAUTEUR_APPART - 0.2, -7),
			Vector3.new(2, HAUTEUR_APPART - 0.2, 4),
			Vector3.new(14, HAUTEUR_APPART - 0.2, -8),
		}
	do
		local plafonnier = bloc(
			"Plafonnier",
			Vector3.new(2, 0.3, 2),
			appart(rel),
			Color3.fromRGB(255, 240, 210),
			Enum.Material.Neon,
			dossier
		)
		lumiere(plafonnier, Color3.fromRGB(255, 230, 190), 24, 0.9)
	end

	-- Point d'apparition dans le salon
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Apparition"
	spawn.Anchored = true
	spawn.Size = Vector3.new(4, 0.2, 4)
	spawn.Position = appart(Vector3.new(0, 0.1, 3))
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = dossier
end

-- ---------------------------------------------------------------- magasin

-- Une petite version d'un objet, pour le rayon du magasin
local function maquette(objet: Objet, centreBas: Vector3, parent: Instance): Part
	local plusGrand = math.max(objet.Taille.X, objet.Taille.Y, objet.Taille.Z)
	local echelle = math.min(1, 2.4 / plusGrand)
	local taille = objet.Taille * echelle
	local p = bloc(
		"Maquette_" .. objet.Id,
		Vector3.new(math.max(taille.X, 0.2), math.max(taille.Y, 0.2), math.max(taille.Z, 0.2)),
		centreBas + Vector3.new(0, math.max(taille.Y, 0.2) / 2, 0),
		objet.Couleur,
		Enum.Material.SmoothPlastic,
		parent
	)
	if objet.Lumiere then
		p.Material = Enum.Material.Neon
	end
	return p
end

local RAYONS: { { string } } = {
	{ "Camera", "Micro" },
	{ "Ordinateur", "Ecran" },
	{ "Lumiere", "Ambiance", "Lit" },
	{ "Meuble" },
}

local function construireMagasin()
	local dossier = Instance.new("Folder")
	dossier.Name = "Magasin"
	dossier.Parent = racine

	local facade = Color3.fromRGB(60, 70, 90)
	local haut = 16
	bloc(
		"SolMagasin",
		Vector3.new(40, 0.4, 28),
		Vector3.new(0, 0.2, 28),
		Color3.fromRGB(230, 230, 235),
		Enum.Material.Marble,
		dossier
	)
	mur("MurFond", -21, 42.5, 21, 42.5, 0, haut, facade, dossier)
	mur("MurGauche", -20.5, 14, -20.5, 43, 0, haut, facade, dossier)
	mur("MurDroit", 20.5, 14, 20.5, 43, 0, haut, facade, dossier)
	mur("VitrineGauche", -21, 14.5, -3, 14.5, 0, haut, facade, dossier)
	mur("VitrineDroite", 3, 14.5, 21, 14.5, 0, haut, facade, dossier)
	mur("DessusPorte", -3, 14.5, 3, 14.5, 9, haut, facade, dossier)
	bloc(
		"Toit",
		Vector3.new(43, 1, 30),
		Vector3.new(0, haut + 0.5, 28.5),
		Color3.fromRGB(50, 50, 60),
		Enum.Material.Metal,
		dossier
	)

	for _, x in { -12, 12 } do
		local vitre = bloc(
			"Vitrine",
			Vector3.new(14, 7, 0.3),
			Vector3.new(x, 4.5, 13.9),
			Color3.fromRGB(160, 210, 240),
			Enum.Material.Glass,
			dossier
		)
		vitre.Transparency = 0.3
	end
	local enseigne = bloc(
		"Enseigne",
		Vector3.new(18, 3, 0.5),
		Vector3.new(0, 12, 13.7),
		Color3.fromRGB(25, 25, 35),
		Enum.Material.SmoothPlastic,
		dossier
	)
	panneau(enseigne, Enum.NormalId.Front, "ÉLECTRO COMPTOIR", Color3.fromRGB(90, 200, 255))
	local neon = bloc(
		"NeonEnseigne",
		Vector3.new(18.4, 0.3, 0.6),
		Vector3.new(0, 10.4, 13.7),
		Color3.fromRGB(90, 200, 255),
		Enum.Material.Neon,
		dossier
	)
	lumiere(neon, Color3.fromRGB(90, 200, 255), 14, 1)

	for _, x in { -10, 0, 10 } do
		local plafonnier = bloc(
			"Plafonnier",
			Vector3.new(6, 0.3, 1),
			Vector3.new(x, haut - 0.2, 28),
			Color3.fromRGB(245, 250, 255),
			Enum.Material.Neon,
			dossier
		)
		lumiere(plafonnier, Color3.fromRGB(235, 245, 255), 26, 1.1)
	end

	-- Comptoir et vendeur
	local comptoir = bloc(
		"Comptoir",
		Vector3.new(8, 3.6, 2.4),
		Vector3.new(14, 2.2, 18.5),
		Color3.fromRGB(240, 240, 245),
		Enum.Material.SmoothPlastic,
		dossier
	)
	prompt(comptoir, "Travailler 4 h (+60 €)", "Petit boulot au magasin", 9).Triggered:Connect(function(joueur)
		actions.Travailler(joueur)
	end)
	local corps = bloc(
		"Vendeur",
		Vector3.new(2, 3, 1.2),
		Vector3.new(14, 4.3, 20.5),
		Color3.fromRGB(40, 120, 200),
		Enum.Material.SmoothPlastic,
		dossier
	)
	local tete = bloc(
		"TeteVendeur",
		Vector3.new(1.4, 1.4, 1.4),
		Vector3.new(14, 6.5, 20.5),
		Color3.fromRGB(230, 190, 150),
		Enum.Material.SmoothPlastic,
		dossier
	)
	tete.Shape = Enum.PartType.Ball
	bloc(
		"JambesVendeur",
		Vector3.new(1.8, 2.4, 1),
		Vector3.new(14, 1.6, 20.5),
		Color3.fromRGB(40, 40, 50),
		Enum.Material.SmoothPlastic,
		corps
	)
	local nom = Instance.new("BillboardGui")
	nom.Size = UDim2.fromOffset(200, 40)
	nom.StudsOffset = Vector3.new(0, 1.6, 0)
	nom.MaxDistance = 40
	nom.Parent = tete
	local nomTexte = Instance.new("TextLabel")
	nomTexte.Size = UDim2.fromScale(1, 1)
	nomTexte.BackgroundTransparency = 1
	nomTexte.Text = "Marco, le vendeur"
	nomTexte.TextColor3 = Color3.new(1, 1, 1)
	nomTexte.TextStrokeTransparency = 0.4
	nomTexte.Font = Enum.Font.GothamBold
	nomTexte.TextScaled = true
	nomTexte.Parent = nom

	-- Rayons
	for numero, categories in RAYONS do
		local z = 18 + numero * 5.2
		bloc(
			"Rayon" .. numero,
			Vector3.new(30, 2.2, 2.6),
			Vector3.new(-3, 1.3, z),
			Color3.fromRGB(200, 205, 215),
			Enum.Material.Metal,
			dossier
		)
		local nomRayon = {}
		for _, c in categories do
			table.insert(nomRayon, Catalogue.NomsCategories[c])
		end
		local plaque = bloc(
			"PlaqueRayon" .. numero,
			Vector3.new(0.3, 1.2, 2.4),
			Vector3.new(-18.3, 2.8, z),
			Color3.fromRGB(30, 30, 40),
			Enum.Material.SmoothPlastic,
			dossier
		)
		panneau(plaque, Enum.NormalId.Left, table.concat(nomRayon, " · "), Color3.fromRGB(255, 200, 80))

		local objets: { Objet } = {}
		for _, objet in Catalogue.Liste do
			if not objet.Depart and table.find(categories, objet.Categorie) then
				table.insert(objets, objet)
			end
		end
		local ecart = 3.6
		local debut = -3 - (#objets - 1) * ecart / 2
		for i, objet in objets do
			local x = debut + (i - 1) * ecart
			local socle = bloc(
				"Socle_" .. objet.Id,
				Vector3.new(2.8, 0.3, 2.4),
				Vector3.new(x, 2.55, z),
				Color3.fromRGB(245, 245, 250),
				Enum.Material.SmoothPlastic,
				dossier
			)
			maquette(objet, Vector3.new(x, 2.7, z), socle)

			local etiquette = Instance.new("BillboardGui")
			etiquette.Size = UDim2.fromOffset(150, 52)
			etiquette.StudsOffset = Vector3.new(0, 3.6, 0)
			etiquette.MaxDistance = 22
			etiquette.Parent = socle
			local nomObjet = Instance.new("TextLabel")
			nomObjet.Size = UDim2.new(1, 0, 0.5, 0)
			nomObjet.BackgroundTransparency = 1
			nomObjet.Text = objet.Nom
			nomObjet.TextColor3 = Color3.new(1, 1, 1)
			nomObjet.TextStrokeTransparency = 0.3
			nomObjet.Font = Enum.Font.GothamBold
			nomObjet.TextScaled = true
			nomObjet.Parent = etiquette
			local prix = Instance.new("TextLabel")
			prix.Size = UDim2.new(1, 0, 0.45, 0)
			prix.Position = UDim2.fromScale(0, 0.52)
			prix.BackgroundTransparency = 1
			prix.Text = `{objet.Prix} €`
			prix.TextColor3 = Color3.fromRGB(255, 210, 80)
			prix.TextStrokeTransparency = 0.3
			prix.Font = Enum.Font.GothamBold
			prix.TextScaled = true
			prix.Parent = etiquette

			local pp = prompt(socle, `Acheter ({objet.Prix} €)`, objet.Nom, 6)
			pp.Triggered:Connect(function(joueur)
				actions.Acheter(joueur, objet.Id)
			end)
			etiquettesMagasin[objet.Id] = { Prompt = pp, Prix = prix, Socle = socle }
		end
	end
end

-- ---------------------------------------------------------------- lumière du jour

function Monde.ReglerHeure(heure: number)
	Lighting.ClockTime = heure % 24
end

local function reglerAmbiance()
	Lighting.Ambient = Color3.fromRGB(90, 85, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 115, 130)
	Lighting.Brightness = 2
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.5
end

-- ---------------------------------------------------------------- objets du joueur

local function creerObjet(objet: Objet, parent: Instance): Part
	local taille = objet.Taille
	local position = appart(objet.Position) + Vector3.new(0, taille.Y / 2, 0)
	local p = bloc(objet.Id, taille, position, objet.Couleur, Enum.Material.SmoothPlastic, parent)

	if objet.Categorie == "Ecran" or objet.Categorie == "Ordinateur" then
		-- Une face lumineuse côté joueur pour faire « écran allumé »
		local ecran = bloc(
			"Ecran",
			Vector3.new(math.max(taille.X - 0.3, 0.2), math.max(taille.Y - 0.3, 0.1), 0.05),
			position + Vector3.new(0, 0, taille.Z / 2 + 0.03),
			Color3.fromRGB(70, 140, 220),
			Enum.Material.Neon,
			p
		)
		if objet.Id == "vieille_tele" then
			ecran.Color = Color3.fromRGB(110, 120, 110)
		end
	end
	if objet.Categorie == "Lit" then
		bloc(
			"Oreiller",
			Vector3.new(taille.X * 0.7, 0.5, 1.4),
			position + Vector3.new(0, taille.Y / 2 + 0.25, -taille.Z / 2 + 1),
			Color3.fromRGB(245, 245, 245),
			Enum.Material.Fabric,
			p
		)
		bloc(
			"Couette",
			Vector3.new(taille.X + 0.1, 0.3, taille.Z * 0.55),
			position + Vector3.new(0, taille.Y / 2 + 0.1, taille.Z * 0.2),
			objet.Couleur:Lerp(Color3.new(1, 1, 1), 0.3),
			Enum.Material.Fabric,
			p
		)
		p.Material = Enum.Material.Fabric
	end
	if objet.Categorie == "Meuble" and objet.Id == "plante" then
		p.Size = Vector3.new(1.2, 1.2, 1.2)
		p.Position = appart(objet.Position) + Vector3.new(0, 0.6, 0)
		p.Color = Color3.fromRGB(180, 100, 60)
		local f = bloc(
			"Feuilles",
			Vector3.new(2.4, 2.4, 2.4),
			appart(objet.Position) + Vector3.new(0, 2.4, 0),
			objet.Couleur,
			Enum.Material.Grass,
			p
		)
		f.Shape = Enum.PartType.Ball
	end
	if objet.Lumiere then
		p.Material = Enum.Material.Neon
		lumiere(p, objet.Lumiere, 16, 1.2)
	end
	if objet.Id == "lampe_bureau" then
		-- La lampe héritée clignote un peu
		task.spawn(function()
			local l = p:FindFirstChildOfClass("PointLight")
			while p.Parent and l do
				task.wait(math.random(30, 80) / 10)
				l.Enabled = false
				task.wait(0.08)
				l.Enabled = true
				task.wait(0.12)
				l.Enabled = false
				task.wait(0.06)
				l.Enabled = true
			end
		end)
	end
	return p
end

function Monde.AfficherAppart(possedes: { string })
	dossierObjets:ClearAllChildren()
	for _, categorie in Catalogue.CategoriesAGamme do
		local objet = Catalogue.Installe(possedes, categorie)
		if objet then
			creerObjet(objet, dossierObjets)
		end
	end
	for _, id in possedes do
		local objet = Catalogue.Obtenir(id)
		if objet and objet.Categorie == "Meuble" then
			creerObjet(objet, dossierObjets)
		end
	end
end

function Monde.AfficherCartons(cartons: { string })
	dossierCartons:ClearAllChildren()
	for i, id in cartons do
		local objet = Catalogue.Obtenir(id)
		if objet then
			local rangee = (i - 1) // 4
			local colonne = (i - 1) % 4
			local position = Vector3.new(-3 + colonne * 2, 0.4 + 0.8 + rangee * 1.6, -4.6)
			local carton = bloc(
				"Carton",
				Vector3.new(1.8, 1.6, 1.6),
				position,
				Color3.fromRGB(190, 145, 95),
				Enum.Material.Cardboard,
				dossierCartons
			)
			bloc(
				"Scotch",
				Vector3.new(1.82, 0.05, 0.35),
				position + Vector3.new(0, 0.8, 0),
				Color3.fromRGB(220, 190, 140),
				Enum.Material.SmoothPlastic,
				carton
			)
			prompt(carton, "Ouvrir le carton", objet.Nom, 8).Triggered:Connect(function(joueur)
				actions.OuvrirCarton(joueur, i)
			end)
		end
	end
end

-- Met à jour les étiquettes du magasin selon le niveau et ce que le joueur a déjà
function Monde.MettreAJourMagasin(abonnes: number, possedes: { string }, commandes: { string })
	local niveau = Niveaux.Pour(abonnes).Numero
	for id, etiquette in etiquettesMagasin do
		local objet = Catalogue.Obtenir(id)
		if not objet then
			continue
		end
		local dejaMieux = objet.Categorie ~= "Meuble"
			and Catalogue.MeilleureGamme(possedes, objet.Categorie) >= objet.Gamme
		local possede = table.find(possedes, id) ~= nil or table.find(commandes, id) ~= nil
		if possede or dejaMieux then
			etiquette.Prompt.ActionText = "Déjà à toi"
			etiquette.Prix.Text = "Déjà à toi"
			etiquette.Prix.TextColor3 = Color3.fromRGB(120, 220, 140)
		elseif niveau < objet.Niveau then
			etiquette.Prompt.ActionText = `Niveau {objet.Niveau} requis`
			etiquette.Prix.Text = `Niveau {objet.Niveau}`
			etiquette.Prix.TextColor3 = Color3.fromRGB(255, 110, 110)
		else
			etiquette.Prompt.ActionText = `Acheter ({objet.Prix} €)`
			etiquette.Prix.Text = `{objet.Prix} €`
			etiquette.Prix.TextColor3 = Color3.fromRGB(255, 210, 80)
		end
	end
end

function Monde.Construire(actionsDuJeu: Actions)
	actions = actionsDuJeu
	racine = Instance.new("Folder")
	racine.Name = "Monde"
	racine.Parent = workspace

	reglerAmbiance()
	construireRue()
	construireAppart()
	construireMagasin()

	dossierObjets = Instance.new("Folder")
	dossierObjets.Name = "ObjetsDuJoueur"
	dossierObjets.Parent = racine
	dossierCartons = Instance.new("Folder")
	dossierCartons.Name = "Cartons"
	dossierCartons.Parent = racine
end

return Monde
