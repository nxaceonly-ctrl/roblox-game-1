--!strict
-- Décor de la bijouterie (intérieur, façade, toit) et de la rue commune à tous les lieux : tout ce qui rend le lieu vivant mais ne sert pas
-- directement au gameplay (colonnes, lustres, plantes, bâtiments voisins, flaques...).
-- Contient aussi l'accès par le toit : échelle, trappe et conduit d'aération.

local Decor = {}

export type Resultat = {
	AlarmesMurales: { BasePart },
	Trappe: BasePart,
	Grille: BasePart,
	SortieTrappe: CFrame, -- où l'on arrive en descendant par l'aération
	SortieGrille: CFrame, -- où l'on arrive en remontant sur le toit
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

local function deco(
	parent: Instance,
	nom: string,
	taille: Vector3,
	cframe: CFrame,
	couleur: Color3,
	mat: Enum.Material?
): Part
	local p = bloc(parent, nom, taille, cframe, couleur, mat)
	p.CanCollide = false
	p.CanQuery = false
	return p
end

local function enseigne(parent: Instance, taille: Vector3, cframe: CFrame, texte: string, couleur: Color3)
	local p = bloc(parent, "EnseigneNeon", taille, cframe, Color3.fromRGB(15, 15, 20))
	p.CanCollide = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = texte
	t.Parent = gui
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = 18
	l.Brightness = 1.5
	l.Parent = p
end

local function plante(parent: Instance, position: Vector3)
	deco(
		parent,
		"Pot",
		Vector3.new(2, 2, 2),
		CFrame.new(position + Vector3.new(0, 1, 0)),
		Color3.fromRGB(90, 60, 45),
		Enum.Material.Slate
	)
	for i = 0, 2 do
		local feuille = deco(
			parent,
			"Feuillage",
			Vector3.new(2.6 - i * 0.5, 2.6 - i * 0.5, 2.6 - i * 0.5),
			CFrame.new(position + Vector3.new(0, 3 + i * 1.3, 0)),
			Color3.fromRGB(40, 110 + i * 15, 50),
			Enum.Material.Grass
		)
		feuille.Shape = Enum.PartType.Ball
	end
end

-- L(x, y, z) : position dans le repère de la bijouterie. sol : hauteur du sol, h : hauteur des murs.
function Decor.bijouterie(modele: Model, L: (number, number, number) -> Vector3, sol: number, h: number): Resultat
	local dossier = Instance.new("Folder")
	dossier.Name = "Decor"
	dossier.Parent = modele

	-------------------------------------------------------------------------
	-- Intérieur de la boutique
	-------------------------------------------------------------------------
	-- Tapis rouge de l'entrée
	deco(
		dossier,
		"Tapis",
		Vector3.new(7, 0.06, 34),
		CFrame.new(L(0, sol + 0.03, 19)),
		Color3.fromRGB(120, 20, 30),
		Enum.Material.Fabric
	)
	-- Colonnes en marbre avec anneaux dorés
	for _, p in { { -15, 10 }, { -15, 30 }, { 2, 10 }, { 2, 30 } } do
		local colonne = bloc(
			dossier,
			"Colonne",
			Vector3.new(2, h, 2),
			CFrame.new(L(p[1], sol + h / 2, p[2])),
			Color3.fromRGB(235, 230, 220),
			Enum.Material.Marble
		)
		colonne:AddTag("Obstacle")
		for _, y in { 0.6, h - 0.6 } do
			deco(
				dossier,
				"AnneauDore",
				Vector3.new(2.4, 0.5, 2.4),
				CFrame.new(L(p[1], sol + y, p[2])),
				Color3.fromRGB(220, 180, 70),
				Enum.Material.Foil
			)
		end
	end
	-- Lustres en cristal
	for _, p in { { -22, 22 }, { -2, 22 } } do
		local centre = L(p[1], sol + h - 3, p[2])
		deco(
			dossier,
			"ChaineLustre",
			Vector3.new(0.2, 2.5, 0.2),
			CFrame.new(centre + Vector3.new(0, 1.8, 0)),
			Color3.fromRGB(200, 170, 80),
			Enum.Material.Foil
		)
		local couronne = deco(
			dossier,
			"CouronneLustre",
			Vector3.new(4, 0.3, 4),
			CFrame.new(centre),
			Color3.fromRGB(220, 180, 70),
			Enum.Material.Foil
		)
		for i = 0, 7 do
			local a = i * math.pi / 4
			local cristal = deco(
				dossier,
				"Cristal",
				Vector3.new(0.4, 1.2, 0.4),
				CFrame.new(centre + Vector3.new(math.cos(a) * 1.8, -0.8, math.sin(a) * 1.8)),
				Color3.fromRGB(210, 235, 255),
				Enum.Material.Neon
			)
			cristal.Transparency = 0.2
		end
		local l = Instance.new("PointLight")
		l.Range = 22
		l.Brightness = 1.2
		l.Color = Color3.fromRGB(255, 245, 225)
		l.Parent = couronne
	end
	-- Présentoirs muraux (décor) et miroir sur le mur de droite de la boutique
	for _, z in { 10, 20, 30 } do
		deco(
			dossier,
			"PresentoirMural",
			Vector3.new(1.4, 5, 6),
			CFrame.new(L(-43.8, sol + 4.5, z)),
			Color3.fromRGB(50, 35, 28),
			Enum.Material.Wood
		)
		local vitre = deco(
			dossier,
			"VitrePresentoir",
			Vector3.new(0.1, 3.6, 5.6),
			CFrame.new(L(-43.05, sol + 4.8, z)),
			Color3.fromRGB(200, 230, 255),
			Enum.Material.Glass
		)
		vitre.Transparency = 0.5
		for k = -1, 1 do
			deco(
				dossier,
				"Montre",
				Vector3.new(0.3, 0.5, 0.5),
				CFrame.new(L(-43.3, sol + 4.6, z + k * 1.6)),
				Color3.fromRGB(230, 200, 90),
				Enum.Material.Neon
			)
		end
	end
	local miroir = deco(
		dossier,
		"Miroir",
		Vector3.new(6, 7, 0.2),
		CFrame.new(L(-30, sol + 6, 39.3)),
		Color3.fromRGB(200, 210, 220),
		Enum.Material.Glass
	)
	miroir.Reflectance = 0.8
	-- Caisse enregistreuse sur le comptoir
	deco(
		dossier,
		"Caisse",
		Vector3.new(1.8, 1, 1.4),
		CFrame.new(L(-8, sol + 4, 6)),
		Color3.fromRGB(40, 40, 45),
		Enum.Material.Metal
	)
	deco(
		dossier,
		"EcranCaisse",
		Vector3.new(1.2, 0.8, 0.1),
		CFrame.new(L(-8, sol + 4.9, 6.4)) * CFrame.Angles(math.rad(-20), 0, 0),
		Color3.fromRGB(80, 220, 140),
		Enum.Material.Neon
	)
	-- Plantes
	for _, p in { { -42, 3 }, { 17, 3 }, { -42, 37 } } do
		plante(dossier, L(p[1], sol, p[2]))
	end

	-------------------------------------------------------------------------
	-- Salle de sécurité, couloir arrière, salle du coffre
	-------------------------------------------------------------------------
	for i, z in { 4, 8 } do
		local baie = bloc(
			dossier,
			"BaieServeurs",
			Vector3.new(2, 8, 3),
			CFrame.new(L(21.6, sol + 4, z)),
			Color3.fromRGB(25, 25, 30),
			Enum.Material.Metal
		)
		baie:AddTag("Obstacle")
		for k = 0, 5 do
			deco(
				dossier,
				"Diode",
				Vector3.new(0.1, 0.15, 0.4),
				CFrame.new(L(22.65, sol + 1.5 + k * 1.1, z + ((k + i) % 3 - 1) * 0.8)),
				if (k + i) % 2 == 0 then Color3.fromRGB(60, 255, 120) else Color3.fromRGB(80, 160, 255),
				Enum.Material.Neon
			)
		end
	end
	for _, p in { { 18, 48 }, { 21.2, 48 }, { 18, 51.2 } } do
		local carton = bloc(
			dossier,
			"Carton",
			Vector3.new(3, 2.5, 3),
			CFrame.new(L(p[1], sol + 1.25, p[2])),
			Color3.fromRGB(170, 130, 80),
			Enum.Material.Cardboard
		)
		carton:AddTag("Obstacle")
	end
	deco(
		dossier,
		"Carton",
		Vector3.new(2.6, 2, 2.6),
		CFrame.new(L(19.5, sol + 3.5, 49.5)) * CFrame.Angles(0, 0.4, 0),
		Color3.fromRGB(160, 120, 75),
		Enum.Material.Cardboard
	)
	-- Mur de coffres individuels au fond de la salle du coffre
	deco(
		dossier,
		"CoffresIndividuels",
		Vector3.new(26, 10, 0.6),
		CFrame.new(L(-30, sol + 5.5, 69.1)),
		Color3.fromRGB(150, 155, 165),
		Enum.Material.DiamondPlate
	)
	for i = 0, 12 do
		deco(
			dossier,
			"Separation",
			Vector3.new(0.15, 10, 0.1),
			CFrame.new(L(-43 + i * 2.1666, sol + 5.5, 68.75)),
			Color3.fromRGB(40, 40, 45)
		)
	end
	for j = 0, 4 do
		deco(
			dossier,
			"Separation",
			Vector3.new(26, 0.15, 0.1),
			CFrame.new(L(-30, sol + 0.5 + j * 2.5, 68.75)),
			Color3.fromRGB(40, 40, 45)
		)
	end

	-- Gyrophares d'alarme (ils tournent et s'allument en Alerte)
	local alarmes: { BasePart } = {}
	for _, p in { { -44.2, 20 }, { 19.2, 35 }, { 44.2, 50 }, { -16, 60 } } do
		local x = p[1]
		local socle = deco(
			dossier,
			"SocleAlarme",
			Vector3.new(0.6, 0.6, 0.6),
			CFrame.new(L(x, sol + h - 1.5, p[2])),
			Color3.fromRGB(40, 40, 40)
		)
		local gyro = deco(
			dossier,
			"GyrophareAlarme",
			Vector3.new(0.9, 0.9, 0.9),
			socle.CFrame * CFrame.new(0, -0.7, 0),
			Color3.fromRGB(90, 10, 10),
			Enum.Material.Glass
		)
		local l = Instance.new("SpotLight")
		l.Color = Color3.fromRGB(255, 30, 30)
		l.Range = 30
		l.Angle = 40
		l.Brightness = 6
		l.Enabled = false
		l.Parent = gyro
		table.insert(alarmes, gyro)
	end

	-------------------------------------------------------------------------
	-- Accès par le toit
	-------------------------------------------------------------------------
	-- Échelle de secours contre le mur extérieur droit (TrussPart : on y grimpe)
	local echelle = Instance.new("TrussPart")
	echelle.Name = "EchelleSecours"
	echelle.Anchored = true
	echelle.Size = Vector3.new(2, h + 4, 2)
	echelle.CFrame = CFrame.new(L(-46.5, sol + (h + 4) / 2, 62))
	echelle.Color = Color3.fromRGB(60, 60, 65)
	echelle.Parent = dossier
	-- Rebord et climatiseurs sur le toit
	local toitY = sol + h + 1
	for _, c in { { 0, -0.2, 92, 1 }, { 0, 70.2, 92, 1 }, { -45.6, 35, 1, 72 }, { 45.6, 35, 1, 72 } } do
		bloc(
			dossier,
			"Rebord",
			Vector3.new(c[3], 1.6, c[4]),
			CFrame.new(L(c[1], toitY + 0.8, c[2])),
			Color3.fromRGB(80, 80, 85),
			Enum.Material.Concrete
		)
	end
	for _, p in { { -20, 20 }, { 25, 40 } } do
		local clim = bloc(
			dossier,
			"Climatiseur",
			Vector3.new(6, 3.5, 5),
			CFrame.new(L(p[1], toitY + 1.75, p[2])),
			Color3.fromRGB(170, 170, 175),
			Enum.Material.Metal
		)
		clim:AddTag("Obstacle")
		deco(
			dossier,
			"Ventilateur",
			Vector3.new(0.3, 3, 3),
			CFrame.new(L(p[1], toitY + 3.6, p[2])) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(40, 40, 45),
			Enum.Material.Metal
		).Shape =
			Enum.PartType.Cylinder
	end
	local trappe = bloc(
		dossier,
		"TrappeAeration",
		Vector3.new(4, 0.6, 4),
		CFrame.new(L(10, toitY + 0.3, 58)),
		Color3.fromRGB(120, 125, 130),
		Enum.Material.DiamondPlate
	)
	deco(
		dossier,
		"GrilleTrappe",
		Vector3.new(3, 0.1, 3),
		CFrame.new(L(10, toitY + 0.65, 58)),
		Color3.fromRGB(30, 30, 30),
		Enum.Material.Metal
	)
	local grille = bloc(
		dossier,
		"GrilleAeration",
		Vector3.new(0.4, 3, 4),
		CFrame.new(L(44.3, sol + 2, 60)),
		Color3.fromRGB(150, 150, 155),
		Enum.Material.Metal
	)
	for k = -1, 1 do
		deco(
			dossier,
			"Lamelle",
			Vector3.new(0.1, 0.2, 3.6),
			CFrame.new(L(44.05, sol + 2 + k * 0.8, 60)),
			Color3.fromRGB(30, 30, 30)
		)
	end
	deco(
		dossier,
		"BoucheAeration",
		Vector3.new(3, 0.3, 3),
		CFrame.new(L(10, sol + h - 0.2, 58)),
		Color3.fromRGB(150, 150, 155),
		Enum.Material.Metal
	)

	-------------------------------------------------------------------------
	-- Façade et rue
	-------------------------------------------------------------------------
	-- Auvent rayé au-dessus de l'entrée
	for i = 0, 5 do
		deco(
			dossier,
			"Auvent",
			Vector3.new(2, 0.3, 4),
			CFrame.new(L(-5 + i * 2 + 1, sol + 11, -2)) * CFrame.Angles(math.rad(-15), 0, 0),
			if i % 2 == 0 then Color3.fromRGB(120, 20, 30) else Color3.fromRGB(230, 220, 200),
			Enum.Material.Fabric
		)
	end
	-- Fausses vitrines sur la façade
	for _, x in { -28, 26 } do
		local v = deco(
			dossier,
			"VitrineFacade",
			Vector3.new(14, 6, 0.2),
			CFrame.new(L(x, sol + 5, -0.65)),
			Color3.fromRGB(30, 35, 50),
			Enum.Material.Glass
		)
		v.Reflectance = 0.35
		deco(
			dossier,
			"CadreVitrine",
			Vector3.new(14.6, 0.5, 0.4),
			CFrame.new(L(x, sol + 8.2, -0.7)),
			Color3.fromRGB(220, 180, 70),
			Enum.Material.Foil
		)
	end
	return {
		AlarmesMurales = alarmes,
		Trappe = trappe,
		Grille = grille,
		SortieTrappe = CFrame.new(L(10, sol + 3, 58)),
		SortieGrille = CFrame.new(L(10, toitY + 3.5, 62)),
	}
end

-- Décor de la rue, commun à tous les lieux : bâtiments voisins, lampadaires, feu, voitures, flaques.
function Decor.rue(modele: Model, L: (number, number, number) -> Vector3, avecVoisins: boolean)
	local dossier = Instance.new("Folder")
	dossier.Name = "DecorRue"
	dossier.Parent = modele

	-- Bâtiments voisins avec enseignes néon
	local voisins = {
		{ X = -86, Couleur = Color3.fromRGB(70, 55, 60), Texte = "CAFÉ LUNA", Neon = Color3.fromRGB(255, 120, 200) },
		{ X = 82, Couleur = Color3.fromRGB(55, 65, 70), Texte = "PHARMACIE +", Neon = Color3.fromRGB(80, 255, 120) },
	}
	if not avecVoisins then
		voisins = {}
	end
	for _, v in voisins do
		local batiment =
			bloc(dossier, "Voisin", Vector3.new(36, 26, 60), CFrame.new(L(v.X, 13, 35)), v.Couleur, Enum.Material.Brick)
		batiment:AddTag("Obstacle")
		enseigne(dossier, Vector3.new(20, 3.5, 0.4), CFrame.lookAt(L(v.X, 10, 4.6), L(v.X, 10, -10)), v.Texte, v.Neon)
		for k = 0, 3 do
			local f = deco(
				dossier,
				"FenetreVoisin",
				Vector3.new(4, 3, 0.2),
				CFrame.new(L(v.X - 12 + k * 8, 19, 4.8)),
				Color3.fromRGB(255, 215, 140),
				Enum.Material.Neon
			)
			f.Transparency = if (k + math.floor(v.X)) % 3 == 0 then 0.85 else 0.1
		end
	end
	-- Lampadaires de la rue
	for _, x in { -40, -18, 18, 40 } do
		local poteau = bloc(
			dossier,
			"Lampadaire",
			Vector3.new(0.6, 14, 0.6),
			CFrame.new(L(x, 7, -7)),
			Color3.fromRGB(40, 40, 45),
			Enum.Material.Metal
		)
		poteau:AddTag("Obstacle")
		local ampoule = deco(
			dossier,
			"Ampoule",
			Vector3.new(2, 0.5, 1.2),
			CFrame.new(L(x, 14, -8.2)),
			Color3.fromRGB(255, 210, 140),
			Enum.Material.Neon
		)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Range = 30
		l.Angle = 110
		l.Brightness = 2.5
		l.Color = Color3.fromRGB(255, 200, 130)
		l.Shadows = true
		l.Parent = ampoule
	end
	-- Feu tricolore qui clignote à l'orange (attribut lu par l'ambiance côté joueur)
	bloc(
		dossier,
		"PoteauFeu",
		Vector3.new(0.5, 10, 0.5),
		CFrame.new(L(-24, 5, -58)),
		Color3.fromRGB(30, 30, 30),
		Enum.Material.Metal
	):AddTag("Obstacle")
	local feu = deco(
		dossier,
		"FeuOrange",
		Vector3.new(0.8, 0.8, 0.8),
		CFrame.new(L(-24, 9.5, -58.5)),
		Color3.fromRGB(255, 160, 30),
		Enum.Material.Neon
	)
	feu:AddTag("Clignotant")
	-- Voitures garées dans la rue
	for _, p in { { -95, -40, 0 }, { 88, -48, 90 }, { 96, 100, 0 } } do
		local voiture = bloc(
			dossier,
			"VoitureGaree",
			Vector3.new(6, 4, 12),
			CFrame.new(L(p[1], 2.4, p[2])) * CFrame.Angles(0, math.rad(p[3]), 0),
			Color3.fromRGB(math.random(40, 200), math.random(40, 120), math.random(40, 120)),
			Enum.Material.Metal
		)
		voiture:AddTag("Obstacle")
		deco(
			dossier,
			"VitresVoiture",
			Vector3.new(5.2, 1.6, 6),
			voiture.CFrame * CFrame.new(0, 2.6, 0.5),
			Color3.fromRGB(30, 40, 55),
			Enum.Material.Glass
		)
	end
	-- Flaques d'eau (il pleut)
	for _, p in { { -10, -20, 8 }, { 25, -45, 12 }, { -50, 10, 6 }, { 60, -10, 9 }, { 5, -90, 10 }, { -8, -250, 12 } } do
		local flaque = deco(
			dossier,
			"Flaque",
			Vector3.new(p[3], 0.05, p[3] * 0.6),
			CFrame.new(L(p[1], 0.45, p[2])),
			Color3.fromRGB(25, 30, 40),
			Enum.Material.Glass
		)
		flaque.Reflectance = 0.6
		flaque.Transparency = 0.2
	end
end

return Decor
