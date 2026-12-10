--!strict
-- Construit les lieux du jeu à partir du code : le QG (lobby) et la bijouterie.
-- Pas besoin de modéliser quoi que ce soit dans Studio : une place vide suffit.
-- Plus tard, on pourra remplacer ces blocs par de vrais modèles faits à la main.

local Lighting = game:GetService("Lighting")
local Decor = require(script.Parent.Decor)
local Workspace = game:GetService("Workspace")

local Carte = {}

local SOL = 0.5 -- hauteur du dessus des sols
local HAUTEUR_MUR = 14
local HAUTEUR_PORTE = 10

export type Plan = {
	Modele: Model,
	Origine: Vector3,
	Routes: { { Vector3 } },
	Cameras: { { Position: Vector3, Cible: Vector3 } },
	Vitrines: { Model },
	PorteCoffre: BasePart,
	Clavier: BasePart,
	Terminal: BasePart,
	PilesOr: { BasePart },
	ZoneFuite: BasePart,
	ParkingVan: CFrame,
	DepartVan: CFrame,
	Barrages: { CFrame },
	LargeurRoute: number,
	ZSortie: number,
	estSurLaRoute: (position: Vector3) -> boolean,
	Departs: { CFrame },
	Lumieres: { PointLight },
	AlarmesMurales: { BasePart },
	Trappe: BasePart,
	Grille: BasePart,
	SortieTrappe: CFrame,
	SortieGrille: CFrame,
	Cellule: CFrame,
	PorteCellule: BasePart,
	SortieCellule: CFrame,
	RoutesCivils: { { Vector3 } },
	Telephones: { BasePart },
	estDansLeBatiment: (position: Vector3) -> boolean,
}

export type QG = {
	Modele: Model,
	Boutique: BasePart,
	ZoneDepart: BasePart,
	Apparition: SpawnLocation,
	Panneau: TextLabel,
}

local function bloc(
	parent: Instance,
	nom: string,
	taille: Vector3,
	cframe: CFrame,
	couleur: Color3,
	materiau: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function texteSurface(part: BasePart, face: Enum.NormalId, texte: string, couleur: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = couleur or Color3.new(1, 1, 1)
	label.Text = texte
	label.Parent = gui
	return label
end

-- Mur droit (aligné sur X ou sur Z), avec des ouvertures de porte et un linteau au-dessus.
local function mur(
	parent: Instance,
	origine: Vector3,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	portes: { { number } }?,
	hauteur: number?,
	couleur: Color3?
)
	local h = hauteur or HAUTEUR_MUR
	local c = couleur or Color3.fromRGB(205, 200, 190)
	local surX = z1 == z2
	local debut = if surX then math.min(x1, x2) else math.min(z1, z2)
	local fin = if surX then math.max(x1, x2) else math.max(z1, z2)

	local function morceau(a: number, b: number, bas: number, haut: number)
		if b - a <= 0.01 then
			return
		end
		local milieu = (a + b) / 2
		local longueur = b - a + 1
		local pos = if surX
			then origine + Vector3.new(milieu, (bas + haut) / 2, z1)
			else origine + Vector3.new(x1, (bas + haut) / 2, milieu)
		local taille = if surX then Vector3.new(longueur, haut - bas, 1) else Vector3.new(1, haut - bas, longueur)
		local m = bloc(parent, "Mur", taille, CFrame.new(pos), c, Enum.Material.Concrete)
		m:AddTag("Obstacle")
	end

	local curseur = debut
	for _, porte in portes or ({} :: { { number } }) do
		morceau(curseur, porte[1] - 0.5, SOL, SOL + h)
		morceau(porte[1] - 0.5, porte[2] + 0.5, SOL + HAUTEUR_PORTE, SOL + h)
		curseur = porte[2] + 0.5
	end
	morceau(curseur, fin, SOL, SOL + h)
end

function Carte.ambiance()
	Lighting.ClockTime = 0.5 -- minuit
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(60, 62, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(80, 85, 115)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 1 -- reflets sur le sol mouillé, le marbre et le verre
	Lighting.GlobalShadows = true

	-- Brume de nuit pluvieuse
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.38
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(70, 80, 110)
	atmosphere.Decay = Color3.fromRGB(40, 40, 60)
	atmosphere.Glare = 0
	atmosphere.Haze = 1.6
	atmosphere.Parent = Lighting

	-- Halo autour des néons et des lampes
	local halo = Lighting:FindFirstChild("HaloNeons") or Instance.new("BloomEffect")
	halo.Name = "HaloNeons"
	if halo:IsA("BloomEffect") then
		halo.Intensity = 0.7
		halo.Size = 28
		halo.Threshold = 1.4
	end
	halo.Parent = Lighting

	-- Teinte bleutée de la nuit (le joueur la fait virer au rouge en Alerte)
	local teinte = Lighting:FindFirstChild("TeinteNuit") or Instance.new("ColorCorrectionEffect")
	teinte.Name = "TeinteNuit"
	if teinte:IsA("ColorCorrectionEffect") then
		teinte.TintColor = Color3.fromRGB(215, 222, 255)
		teinte.Saturation = -0.08
		teinte.Contrast = 0.12
	end
	teinte.Parent = Lighting

	-- Nuages bas
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local nuages = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		nuages.Cover = 0.85
		nuages.Density = 0.6
		nuages.Color = Color3.fromRGB(60, 62, 75)
		nuages.Parent = terrain
	end
end

-------------------------------------------------------------------------------
-- QG
-------------------------------------------------------------------------------

function Carte.construireQG(): QG
	local modele = Instance.new("Model")
	modele.Name = "QG"
	local o = Vector3.zero

	bloc(modele, "Sol", Vector3.new(80, 1, 80), CFrame.new(o), Color3.fromRGB(60, 60, 70), Enum.Material.Concrete)
	mur(modele, o, -40, -40, 40, -40, nil, 12, Color3.fromRGB(45, 45, 55))
	mur(modele, o, -40, 40, 40, 40, nil, 12, Color3.fromRGB(45, 45, 55))
	mur(modele, o, -40, -40, -40, 40, nil, 12, Color3.fromRGB(45, 45, 55))
	mur(modele, o, 40, -40, 40, 40, nil, 12, Color3.fromRGB(45, 45, 55))

	-- Lumières du QG
	for _, pos in
		{ Vector3.new(-20, 11, -20), Vector3.new(20, 11, -20), Vector3.new(-20, 11, 20), Vector3.new(20, 11, 20) }
	do
		local lampe = bloc(
			modele,
			"Lampe",
			Vector3.new(4, 0.4, 4),
			CFrame.new(pos),
			Color3.fromRGB(255, 230, 180),
			Enum.Material.Neon
		)
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 40
		lumiere.Brightness = 1.5
		lumiere.Color = Color3.fromRGB(255, 230, 180)
		lumiere.Parent = lampe
	end

	-- Zone de départ
	local zone = bloc(
		modele,
		"ZoneDepart",
		Vector3.new(0.4, 18, 18),
		CFrame.new(0, SOL + 0.1, -18) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(60, 255, 120),
		Enum.Material.Neon
	)
	zone.Shape = Enum.PartType.Cylinder
	zone.Transparency = 0.35
	zone.CanCollide = false
	zone.CanQuery = false

	-- Grand panneau d'information
	local tableau = bloc(
		modele,
		"Tableau",
		Vector3.new(36, 10, 0.5),
		CFrame.lookAt(Vector3.new(0, 7, -39), Vector3.new(0, 7, 0)),
		Color3.fromRGB(20, 20, 30)
	)
	local panneau = texteSurface(tableau, Enum.NormalId.Front, "OPÉRATION MINUIT")
	panneau.TextColor3 = Color3.fromRGB(255, 230, 120)

	-- Tableau des rôles sur le mur de gauche
	local roles = bloc(
		modele,
		"TableauRoles",
		Vector3.new(30, 9, 0.5),
		CFrame.lookAt(Vector3.new(-39, 6.5, 0), Vector3.new(0, 6.5, 0)),
		Color3.fromRGB(20, 20, 30)
	)
	texteSurface(
		roles,
		Enum.NormalId.Front,
		"LES RÔLES\n3 joueurs : Hacker, Voleur, Guetteur/Tireur\n4 : + Chauffeur   5 : + Artificier\n6 : + Infiltré   7 : + Médecin\n8 : + Tireur d'élite",
		Color3.fromRGB(220, 220, 255)
	)

	-- Point d'apparition
	local apparition = Instance.new("SpawnLocation")
	apparition.Name = "ApparitionQG"
	apparition.Anchored = true
	apparition.Size = Vector3.new(10, 1, 10)
	apparition.CFrame = CFrame.new(0, 0.1, 22)
	apparition.Neutral = true
	apparition.Duration = 0
	apparition.Color = Color3.fromRGB(80, 80, 100)
	apparition.Material = Enum.Material.Concrete
	apparition.TopSurface = Enum.SurfaceType.Smooth
	apparition.Parent = modele

	-- Boutique : comptoir et étagères à droite du QG
	local comptoir = bloc(
		modele,
		"ComptoirBoutique",
		Vector3.new(3, 3.5, 16),
		CFrame.new(32, SOL + 1.75, 0),
		Color3.fromRGB(70, 45, 35),
		Enum.Material.Wood
	)
	local panneauBoutique = bloc(
		modele,
		"PanneauBoutique",
		Vector3.new(16, 4, 0.5),
		CFrame.lookAt(Vector3.new(39, 8, 0), Vector3.new(0, 8, 0)),
		Color3.fromRGB(20, 20, 30)
	)
	texteSurface(
		panneauBoutique,
		Enum.NormalId.Front,
		"BOUTIQUE : masques, équipement, van",
		Color3.fromRGB(120, 255, 160)
	)
	for i = 0, 2 do
		bloc(
			modele,
			"Etagere",
			Vector3.new(1.5, 0.4, 14),
			CFrame.new(38.5, 2.5 + i * 2.2, 0),
			Color3.fromRGB(90, 60, 45),
			Enum.Material.Wood
		)
		for k = -2, 2 do
			local objet = bloc(
				modele,
				"Marchandise",
				Vector3.new(1, 1, 1),
				CFrame.new(38.5, 3.2 + i * 2.2, k * 2.6),
				Color3.fromHSV(((i * 5 + k) % 7) / 7, 0.6, 0.9),
				Enum.Material.SmoothPlastic
			)
			objet.CanCollide = false
		end
	end

	modele.Parent = Workspace

	-- On désactive les autres points d'apparition de la place (ex. celui du modèle Baseplate)
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpawnLocation") and d ~= apparition then
			d.Enabled = false
		end
	end

	return {
		Modele = modele,
		Boutique = comptoir,
		ZoneDepart = zone,
		Apparition = apparition,
		Panneau = panneau,
	}
end

-------------------------------------------------------------------------------
-- Bijouterie
-------------------------------------------------------------------------------

local ORIGINE_BIJOUTERIE = Vector3.new(0, 0, 300)
local LARGEUR_ROUTE = 44
local Z_SORTIE = -900 -- fin de la route de fuite (en coordonnées de la bijouterie)

local function vitrine(parent: Instance, position: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Vitrine"
	local socle = bloc(
		m,
		"Socle",
		Vector3.new(6, 3, 3),
		CFrame.new(position + Vector3.new(0, SOL + 1.5, 0)),
		Color3.fromRGB(60, 40, 30),
		Enum.Material.Wood
	)
	local verre = bloc(
		m,
		"Verre",
		Vector3.new(6, 2, 3),
		CFrame.new(position + Vector3.new(0, SOL + 4, 0)),
		Color3.fromRGB(200, 230, 255),
		Enum.Material.Glass
	)
	verre.Transparency = 0.6
	verre.CanQuery = false -- les gardes voient à travers
	for i = -1, 1 do
		local bijou = bloc(
			m,
			"Bijou",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(position + Vector3.new(i * 1.8, SOL + 3.5, 0)) * CFrame.Angles(0, math.rad(45), math.rad(45)),
			if i == 0 then Color3.fromRGB(90, 220, 255) else Color3.fromRGB(255, 215, 80),
			Enum.Material.Neon
		)
		bijou.CanCollide = false
		bijou.CanQuery = false
	end
	m.PrimaryPart = socle
	m.Parent = parent
	return m
end

function Carte.construireBijouterie(): Plan
	local o = ORIGINE_BIJOUTERIE
	local modele = Instance.new("Model")
	modele.Name = "Bijouterie"

	local function L(x: number, y: number, z: number): Vector3
		return o + Vector3.new(x, y, z)
	end

	-- Rue et trottoirs
	bloc(
		modele,
		"Rue",
		Vector3.new(220, 1, 200),
		CFrame.new(L(0, -0.1, 35)),
		Color3.fromRGB(40, 40, 45),
		Enum.Material.Asphalt
	)
	bloc(
		modele,
		"Trottoir",
		Vector3.new(100, 1, 6),
		CFrame.new(L(0, 0.1, -3.5)),
		Color3.fromRGB(120, 120, 120),
		Enum.Material.Concrete
	)

	-- Sol et toit du bâtiment
	bloc(
		modele,
		"Sol",
		Vector3.new(90, 1, 70),
		CFrame.new(L(0, 0, 35)),
		Color3.fromRGB(225, 220, 210),
		Enum.Material.Marble
	)
	bloc(
		modele,
		"Toit",
		Vector3.new(92, 1, 72),
		CFrame.new(L(0, SOL + HAUTEUR_MUR + 0.5, 35)),
		Color3.fromRGB(70, 70, 75),
		Enum.Material.Concrete
	)

	-- Enseigne
	local enseigne = bloc(
		modele,
		"Enseigne",
		Vector3.new(30, 4, 0.5),
		CFrame.lookAt(L(0, SOL + HAUTEUR_MUR - 1, -1), L(0, SOL + HAUTEUR_MUR - 1, -10)),
		Color3.fromRGB(30, 20, 40)
	)
	texteSurface(enseigne, Enum.NormalId.Front, "BIJOUTERIE ÉCLAT", Color3.fromRGB(255, 210, 120))

	-- Murs extérieurs : entrée principale devant, porte de service derrière
	mur(modele, o, -45, 0, 45, 0, { { -5, 5 } })
	mur(modele, o, -45, 70, 45, 70, { { 30, 36 } })
	mur(modele, o, -45, 0, -45, 70)
	mur(modele, o, 45, 0, 45, 70)
	-- Murs intérieurs
	mur(modele, o, -45, 40, 20, 40, { { -2, 4 } }) -- fond de la boutique
	mur(modele, o, 20, 0, 20, 40, { { 17, 23 } }) -- salle de sécurité (porte côté boutique)
	mur(modele, o, 20, 25, 45, 25) -- fond de la salle de sécurité
	mur(modele, o, -45, 48, -15, 48, { { -33, -27 } }) -- salle du coffre
	mur(modele, o, -15, 48, -15, 70)

	-- Éclairage intérieur
	local lumieres: { PointLight } = {}
	for _, p in
		{
			L(-25, 0, 12),
			L(0, 0, 12),
			L(-25, 0, 30),
			L(0, 0, 30),
			L(32, 0, 12),
			L(10, 0, 55),
			L(35, 0, 40),
			L(-30, 0, 60),
		}
	do
		local plafonnier = bloc(
			modele,
			"Plafonnier",
			Vector3.new(3, 0.3, 3),
			CFrame.new(p + Vector3.new(0, SOL + HAUTEUR_MUR - 0.3, 0)),
			Color3.fromRGB(255, 240, 210),
			Enum.Material.Neon
		)
		plafonnier.CanQuery = false
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 26
		lumiere.Brightness = 1.2
		lumiere.Color = Color3.fromRGB(255, 240, 210)
		lumiere.Parent = plafonnier
		table.insert(lumieres, lumiere)
	end

	-- Comptoir d'accueil
	bloc(
		modele,
		"Comptoir",
		Vector3.new(12, 3.5, 2),
		CFrame.new(L(-12, SOL + 1.75, 6)),
		Color3.fromRGB(90, 60, 40),
		Enum.Material.Wood
	)

	-- Vitrines
	local vitrines = {}
	for _, p in { L(-35, 0, 14), L(-22, 0, 14), L(8, 0, 14), L(-35, 0, 30), L(-22, 0, 30), L(8, 0, 30) } do
		table.insert(vitrines, vitrine(modele, p))
	end

	-- Salle de sécurité : bureau, écrans, terminal du hacker
	bloc(
		modele,
		"Bureau",
		Vector3.new(4, 3, 10),
		CFrame.new(L(41, SOL + 1.5, 12)),
		Color3.fromRGB(50, 50, 60),
		Enum.Material.Metal
	)
	local ecrans = bloc(
		modele,
		"Ecrans",
		Vector3.new(0.4, 5, 10),
		CFrame.lookAt(L(44.2, SOL + 6, 12), L(0, SOL + 6, 12)),
		Color3.fromRGB(20, 30, 40)
	)
	texteSurface(ecrans, Enum.NormalId.Front, "SÉCURITÉ", Color3.fromRGB(120, 200, 255))
	local terminal = bloc(
		modele,
		"Terminal",
		Vector3.new(1.5, 1.2, 2),
		CFrame.new(L(40.5, SOL + 3.6, 12)),
		Color3.fromRGB(80, 200, 255),
		Enum.Material.Neon
	)

	-- Salle du coffre : porte blindée, clavier, piles d'or
	local porteCoffre = bloc(
		modele,
		"PorteCoffre",
		Vector3.new(6, HAUTEUR_PORTE, 1.6),
		CFrame.new(L(-30, SOL + HAUTEUR_PORTE / 2, 48)),
		Color3.fromRGB(110, 115, 125),
		Enum.Material.DiamondPlate
	)
	local clavier = bloc(
		modele,
		"Clavier",
		Vector3.new(1.2, 1.6, 0.3),
		CFrame.new(L(-25.5, SOL + 4.5, 47.3)),
		Color3.fromRGB(255, 80, 80),
		Enum.Material.Neon
	)
	local pilesOr: { BasePart } = {}
	for _, p in { L(-38, 0, 58), L(-28, 0, 58), L(-38, 0, 65), L(-22, 0, 65) } do
		local pile = bloc(
			modele,
			"PileOr",
			Vector3.new(3, 1.6, 2),
			CFrame.new(p + Vector3.new(0, SOL + 0.8, 0)),
			Color3.fromRGB(255, 200, 40),
			Enum.Material.Foil
		)
		table.insert(pilesOr, pile)
	end

	-- Zone où se gare le van de l'équipe
	local zoneFuite = bloc(
		modele,
		"ZoneFuite",
		Vector3.new(0.4, 26, 26),
		CFrame.new(L(30, 0.6, -24)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(80, 170, 255),
		Enum.Material.Neon
	)
	zoneFuite.Shape = Enum.PartType.Cylinder
	zoneFuite.Transparency = 0.7
	zoneFuite.CanCollide = false
	zoneFuite.CanQuery = false

	-- Fourgon de police garé dans la rue, avec une cage pour les joueurs arrêtés
	local fourgon: Part = bloc(
		modele,
		"FourgonPolice",
		Vector3.new(9, 8, 16),
		CFrame.new(L(-62, SOL + 5, -45)),
		Color3.fromRGB(235, 235, 240),
		Enum.Material.Metal
	)
	bloc(
		modele,
		"BandePolice",
		Vector3.new(9.1, 1.2, 16.1),
		CFrame.new(L(-62, SOL + 4, -45)),
		Color3.fromRGB(30, 60, 170),
		Enum.Material.SmoothPlastic
	)
	texteSurface(fourgon, Enum.NormalId.Right, "POLICE", Color3.fromRGB(30, 60, 170))
	fourgon:AddTag("Obstacle")
	for i, couleur in { Color3.fromRGB(255, 40, 40), Color3.fromRGB(40, 80, 255) } do
		local gyro = bloc(
			modele,
			"Gyrophare",
			Vector3.new(2, 0.8, 1),
			CFrame.new(L(-62 + (i * 2 - 3) * 1.5, SOL + 9.4, -40)),
			couleur,
			Enum.Material.Neon
		)
		local l = Instance.new("PointLight")
		l.Color = couleur
		l.Range = 14
		l.Brightness = 2
		l.Parent = gyro
	end
	local centreCage = L(-62, SOL, -30)
	bloc(
		modele,
		"SolCage",
		Vector3.new(10, 0.4, 10),
		CFrame.new(centreCage + Vector3.new(0, 0.2, 0)),
		Color3.fromRGB(60, 60, 70),
		Enum.Material.DiamondPlate
	)
	bloc(
		modele,
		"ToitCage",
		Vector3.new(10, 0.4, 10),
		CFrame.new(centreCage + Vector3.new(0, 9, 0)),
		Color3.fromRGB(60, 60, 70),
		Enum.Material.DiamondPlate
	)
	local porteCellule: BasePart
	for _, cote in { { 5, 0, 0.4, 10 }, { -5, 0, 0.4, 10 }, { 0, 5, 10, 0.4 }, { 0, -5, 10, 0.4 } } do
		local grille = bloc(
			modele,
			"GrilleCage",
			Vector3.new(cote[3], 9, cote[4]),
			CFrame.new(centreCage + Vector3.new(cote[1], 4.5, cote[2])),
			Color3.fromRGB(150, 150, 160),
			Enum.Material.DiamondPlate
		)
		grille.Transparency = 0.55
		grille:AddTag("Obstacle")
		if cote[1] == 5 then
			grille.Name = "PorteCage"
			porteCellule = grille
		end
	end

	-- Téléphones d'urgence : un civil qui en atteint un appelle la police
	local telephones: { BasePart } = {}
	for _, p in { L(-12, SOL + 4.1, 6), L(40, SOL + 4, 68.6) } do
		local tel = bloc(
			modele,
			"Telephone",
			Vector3.new(1.2, 1.2, 0.6),
			CFrame.new(p),
			Color3.fromRGB(200, 30, 30),
			Enum.Material.Neon
		)
		tel.CanCollide = false
		table.insert(telephones, tel)
	end

	-- Route de fuite : une avenue qui part de la rue vers la sortie de la ville
	local longueurRoute = -60 - Z_SORTIE + 40
	local centreRoute = (-60 + Z_SORTIE - 40) / 2
	bloc(
		modele,
		"Avenue",
		Vector3.new(LARGEUR_ROUTE, 1, longueurRoute),
		CFrame.new(L(0, -0.1, centreRoute)),
		Color3.fromRGB(38, 38, 42),
		Enum.Material.Asphalt
	)
	-- Marquage au sol
	for z = -80, Z_SORTIE, -24 do
		local ligne = bloc(
			modele,
			"Marquage",
			Vector3.new(0.6, 0.05, 10),
			CFrame.new(L(0, 0.42, z)),
			Color3.fromRGB(230, 230, 210),
			Enum.Material.SmoothPlastic
		)
		ligne.CanCollide = false
	end
	-- Immeubles des deux côtés (ils bornent la route)
	local hasard = Random.new(7)
	for z = -70, Z_SORTIE - 20, -46 do
		for _, cote in { -1, 1 } do
			local hauteur = hasard:NextInteger(22, 60)
			local immeuble = bloc(
				modele,
				"Immeuble",
				Vector3.new(30, hauteur, 42),
				CFrame.new(L(cote * (LARGEUR_ROUTE / 2 + 15), hauteur / 2, z - 23)),
				Color3.fromRGB(hasard:NextInteger(45, 80), hasard:NextInteger(45, 70), hasard:NextInteger(50, 85)),
				Enum.Material.Brick
			)
			immeuble:AddTag("Obstacle")
			-- Quelques fenêtres allumées
			for _ = 1, 3 do
				local f = bloc(
					modele,
					"Fenetre",
					Vector3.new(0.2, 3, 4),
					CFrame.new(
						L(
							cote * (LARGEUR_ROUTE / 2 + 0.05),
							hasard:NextInteger(6, math.max(7, hauteur - 4)),
							z - hasard:NextInteger(5, 40)
						)
					),
					Color3.fromRGB(255, 220, 140),
					Enum.Material.Neon
				)
				f.CanCollide = false
			end
		end
		-- Lampadaire
		local lampadaire = bloc(
			modele,
			"Lampadaire",
			Vector3.new(0.6, 14, 0.6),
			CFrame.new(L(LARGEUR_ROUTE / 2 - 2, 7, z)),
			Color3.fromRGB(40, 40, 45),
			Enum.Material.Metal
		)
		lampadaire:AddTag("Obstacle")
		local tete = bloc(
			modele,
			"Ampoule",
			Vector3.new(2, 0.5, 1.2),
			CFrame.new(L(LARGEUR_ROUTE / 2 - 3.5, 14, z)),
			Color3.fromRGB(255, 210, 140),
			Enum.Material.Neon
		)
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 40
		lumiere.Brightness = 1.4
		lumiere.Color = Color3.fromRGB(255, 200, 130)
		lumiere.Parent = tete
	end
	-- Voitures garées qui gênent le passage
	for _, place in { { -14, -200 }, { 14, -470 }, { -14, -560 }, { 14, -780 } } do
		local voiture = bloc(
			modele,
			"VoitureGaree",
			Vector3.new(6, 4, 12),
			CFrame.new(L(place[1], 2.4, place[2])),
			Color3.fromRGB(hasard:NextInteger(60, 200), hasard:NextInteger(30, 90), hasard:NextInteger(30, 90)),
			Enum.Material.Metal
		)
		voiture:AddTag("Obstacle")
	end
	-- Portique de sortie de la ville
	for _, x in { -LARGEUR_ROUTE / 2 + 1, LARGEUR_ROUTE / 2 - 1 } do
		bloc(modele, "PilierSortie", Vector3.new(2, 18, 2), CFrame.new(L(x, 9, Z_SORTIE)), Color3.fromRGB(30, 90, 50))
	end
	local panneauSortie = bloc(
		modele,
		"PanneauSortie",
		Vector3.new(LARGEUR_ROUTE, 5, 0.6),
		CFrame.lookAt(L(0, 17, Z_SORTIE), L(0, 17, Z_SORTIE + 10)),
		Color3.fromRGB(30, 110, 60)
	)
	texteSurface(panneauSortie, Enum.NormalId.Front, "AUTOROUTE - SORTIE DE LA VILLE", Color3.new(1, 1, 1))

	-- Rondes des gardes (dans l'ordre où on les ajoute quand l'équipe grandit)
	local function route(points: { { number } }): { Vector3 }
		local r = {}
		for _, pt in points do
			table.insert(r, L(pt[1], SOL, pt[2]))
		end
		return r
	end
	local routes = {
		route({ { -40, 5 }, { 14, 5 }, { 14, 35 }, { -40, 35 } }), -- tour de la boutique
		route({ { -10, 44 }, { 40, 44 }, { 40, 66 }, { -10, 66 } }), -- couloir arrière
		route({ { -60, -12 }, { 60, -12 } }), -- devant, dans la rue
		route({ { -40, 22 }, { 14, 22 } }), -- allée centrale
		route({ { 24, 4 }, { 24, 21 } }), -- salle de sécurité
		route({ { -41, 52 }, { -19, 52 } }), -- salle du coffre
		route({ { -60, 82 }, { 60, 82 } }), -- derrière le bâtiment
		route({ { -60, -12 }, { -60, 82 } }), -- côté gauche
	}

	-- Trajets des civils (agents d'entretien de nuit)
	local routesCivils = {
		route({ { -40, 20 }, { -28, 22 }, { -10, 22 }, { -28, 37 } }),
		route({ { 0, 55 }, { 35, 55 }, { 35, 62 }, { 0, 62 } }),
	}

	-- Caméras : position au plafond et point visé au centre de leur balayage
	local function camera(x: number, z: number, cx: number, cz: number)
		return { Position = L(x, SOL + 12, z), Cible = L(cx, SOL + 1, cz) }
	end
	local cameras = {
		camera(-44, 1, 0, 25), -- boutique, coin avant gauche
		camera(44, 41, 5, 60), -- couloir arrière
		camera(-44, 69, -25, 50), -- coffre
		camera(19, 1, -25, 25), -- boutique, coin avant droit
		camera(44, 24, 25, 5), -- salle de sécurité
		camera(-44, 39, 0, 15), -- boutique, fond
		camera(-14, 69, 25, 45), -- couloir arrière, autre angle
		camera(0, -1.2, 0, -30), -- façade
	}

	-- Points d'arrivée de l'équipe (dans la rue, côté gauche)
	local departs = {}
	for i = 0, 7 do
		local p = L(-30 + (i % 4) * 4, SOL + 3, -30 - math.floor(i / 4) * 4)
		table.insert(departs, CFrame.lookAt(p, L(0, SOL + 3, 0)))
	end

	local decor = Decor.bijouterie(modele, L, SOL, HAUTEUR_MUR)

	modele.Parent = Workspace

	return {
		Modele = modele,
		Origine = o,
		AlarmesMurales = decor.AlarmesMurales,
		Trappe = decor.Trappe,
		Grille = decor.Grille,
		SortieTrappe = decor.SortieTrappe,
		SortieGrille = decor.SortieGrille,
		Routes = routes,
		Cameras = cameras,
		Vitrines = vitrines,
		PorteCoffre = porteCoffre,
		Clavier = clavier,
		Terminal = terminal,
		PilesOr = pilesOr,
		ZoneFuite = zoneFuite,
		ParkingVan = CFrame.new(L(30, SOL, -24)),
		DepartVan = CFrame.new(L(0, SOL, -420)),
		Barrages = { CFrame.new(L(0, SOL, -330)), CFrame.new(L(0, SOL, -640)) },
		LargeurRoute = LARGEUR_ROUTE,
		ZSortie = o.Z + Z_SORTIE,
		estSurLaRoute = function(position: Vector3): boolean
			local rel = position - o
			local rue = rel.X > -108 and rel.X < 108 and rel.Z > -64 and rel.Z < 133
			local route = math.abs(rel.X) < LARGEUR_ROUTE / 2 - 3 and rel.Z <= -60 and rel.Z > Z_SORTIE - 40
			return rue or route
		end,
		Departs = departs,
		Lumieres = lumieres,
		Cellule = CFrame.new(centreCage + Vector3.new(0, 3, 0)),
		PorteCellule = porteCellule,
		SortieCellule = CFrame.new(centreCage + Vector3.new(9, 3, 0)),
		RoutesCivils = routesCivils,
		Telephones = telephones,
		estDansLeBatiment = function(position: Vector3): boolean
			local rel = position - o
			return rel.X > -45 and rel.X < 45 and rel.Z > 0 and rel.Z < 70 and rel.Y < SOL + HAUTEUR_MUR
		end,
	}
end

return Carte
