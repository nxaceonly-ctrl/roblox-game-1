--!strict
-- Le train blindé : un convoi arrêté pour la nuit dans une gare de marchandises.
-- Locomotive, wagon blindé (lingots, porte à code ou à faire sauter), wagon postal
-- (sacs de courrier, accès par le toit) et wagon des gardes. Le hacker coupe les
-- caméras depuis le poste d'aiguillage. ATTENTION : le train repart à l'heure prévue,
-- et ce qui est resté dedans est perdu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Outils = require(script.Parent.Outils)

local SOL = Outils.SOL
local HW = 11 -- hauteur des wagons
local bloc = Outils.bloc
local deco = Outils.deco
local mur = Outils.mur

local VALEUR_LINGOTS = 6000
local VALEUR_COURRIER = 1500

return function(modele: Model, L: Outils.L): Outils.Batiment
	local o = L(0, 0, 0)
	local train = Instance.new("Model")
	train.Name = "Train"
	train.Parent = modele

	-- Cour de la gare : sol, clôtures, quai
	bloc(
		modele,
		"Cour",
		Vector3.new(120, 1, 70),
		CFrame.new(L(0, 0, 35)),
		Color3.fromRGB(85, 85, 90),
		Enum.Material.Concrete
	)
	local cloture = Color3.fromRGB(110, 115, 120)
	mur(modele, o, -60, 0, 60, 0, { { -10, 10 } }, 8, cloture, Enum.Material.DiamondPlate)
	mur(modele, o, -60, 70, 60, 70, { { 30, 36 } }, 8, cloture, Enum.Material.DiamondPlate)
	for _, x in { -60, 60 } do
		mur(modele, o, x, 0, x, 30, nil, 8, cloture, Enum.Material.DiamondPlate)
		mur(modele, o, x, 50, x, 70, nil, 8, cloture, Enum.Material.DiamondPlate)
	end
	local panneau = bloc(
		modele,
		"PanneauGare",
		Vector3.new(24, 4, 0.5),
		CFrame.lookAt(L(0, 11, -0.5), L(0, 11, -10)),
		Color3.fromRGB(20, 40, 80)
	)
	Outils.texteSurface(panneau, Enum.NormalId.Front, "GARE DE FRET - ACCÈS INTERDIT", Color3.new(1, 1, 1))
	for _, x in { -11, 11 } do
		bloc(modele, "PilierPortail", Vector3.new(1, 13, 1), CFrame.new(L(x, 6.5, -0.5)), cloture, Enum.Material.Metal)
	end
	-- Quai : bande de sécurité jaune
	deco(
		modele,
		"BandeQuai",
		Vector3.new(110, 0.06, 1),
		CFrame.new(L(0, SOL + 0.03, 33)),
		Color3.fromRGB(255, 210, 40),
		Enum.Material.SmoothPlastic
	)
	-- Rails et traverses (de bout en bout de la rue)
	for _, z in { 38, 42 } do
		deco(
			modele,
			"Rail",
			Vector3.new(220, 0.3, 0.4),
			CFrame.new(L(0, SOL + 0.15, z)),
			Color3.fromRGB(150, 150, 155),
			Enum.Material.Metal
		)
	end
	for x = -108, 108, 4 do
		deco(
			modele,
			"Traverse",
			Vector3.new(1.2, 0.1, 7),
			CFrame.new(L(x, SOL + 0.05, 40)),
			Color3.fromRGB(80, 60, 45),
			Enum.Material.Wood
		)
	end
	-- Conteneurs empilés dans la cour (on peut s'y cacher)
	for _, c in { { -30, 58, 0 }, { -18, 60, 1 }, { 40, 58, 2 }, { 25, 14, 3 }, { 45, 16, 1 } } do
		local conteneur = bloc(
			modele,
			"Conteneur",
			Vector3.new(12, 6, 5),
			CFrame.new(L(c[1], SOL + 3, c[2])),
			({
				Color3.fromRGB(170, 60, 40),
				Color3.fromRGB(40, 90, 150),
				Color3.fromRGB(60, 130, 70),
				Color3.fromRGB(200, 150, 40),
			})[c[3] + 1],
			Enum.Material.CorrodedMetal
		)
		conteneur:AddTag("Obstacle")
	end

	-- Wagons (tous dans le modèle « Train », qui repart à la fin)
	local function wagon(x1: number, x2: number, couleur: Color3, materiau: Enum.Material, porte: { number }?)
		mur(train, o, x1, 35, x2, 35, if porte then { porte } else nil, HW, couleur, materiau)
		mur(train, o, x1, 45, x2, 45, nil, HW, couleur, materiau)
		mur(train, o, x1, 35, x1, 45, nil, HW, couleur, materiau)
		mur(train, o, x2, 35, x2, 45, nil, HW, couleur, materiau)
		bloc(
			train,
			"ToitWagon",
			Vector3.new(x2 - x1 + 1, 0.6, 11),
			CFrame.new(L((x1 + x2) / 2, SOL + HW + 0.3, 40)),
			couleur,
			materiau
		)
		deco(
			train,
			"Plancher",
			Vector3.new(x2 - x1, 0.1, 10),
			CFrame.new(L((x1 + x2) / 2, SOL + 0.35, 40)),
			Color3.fromRGB(70, 60, 50),
			Enum.Material.WoodPlanks
		)
		-- Roues (décor, le long du bas des flancs)
		for _, x in { x1 + 3, x1 + 6, x2 - 6, x2 - 3 } do
			for _, z in { 34.3, 45.7 } do
				local roue = deco(
					train,
					"Roue",
					Vector3.new(0.4, 2.4, 2.4),
					CFrame.new(L(x, SOL + 1.2, z)) * CFrame.Angles(0, math.rad(90), 0),
					Color3.fromRGB(30, 30, 32),
					Enum.Material.Metal
				)
				roue.Shape = Enum.PartType.Cylinder
			end
		end
	end
	local acier = Color3.fromRGB(90, 95, 100)
	wagon(6, 30, acier, Enum.Material.DiamondPlate, { 15, 21 }) -- wagon blindé
	wagon(-22, 2, Color3.fromRGB(150, 40, 35), Enum.Material.Metal, { -13, -7 }) -- wagon postal
	wagon(-50, -26, Color3.fromRGB(40, 70, 120), Enum.Material.Metal, { -41, -35 }) -- wagon des gardes
	local blinde = deco(
		train,
		"LogoBlinde",
		Vector3.new(8, 2, 0.2),
		CFrame.lookAt(L(10, SOL + 8, 34.3), L(10, SOL + 8, 0)),
		Color3.fromRGB(30, 30, 30)
	)
	Outils.texteSurface(blinde, Enum.NormalId.Front, "CONVOI 404", Color3.fromRGB(255, 200, 60))
	local postal = deco(
		train,
		"LogoPostal",
		Vector3.new(8, 2, 0.2),
		CFrame.lookAt(L(-18, SOL + 8, 34.3), L(-18, SOL + 8, 0)),
		Color3.fromRGB(255, 220, 60)
	)
	Outils.texteSurface(postal, Enum.NormalId.Front, "COURRIER", Color3.fromRGB(150, 40, 35))
	-- Attelages
	for _, x in { -24, 4, 32 } do
		deco(
			train,
			"Attelage",
			Vector3.new(4, 0.8, 1),
			CFrame.new(L(x, SOL + 2, 40)),
			Color3.fromRGB(40, 40, 40),
			Enum.Material.Metal
		)
	end
	-- Locomotive
	local loco = bloc(
		train,
		"Locomotive",
		Vector3.new(20, HW, 10),
		CFrame.new(L(44, SOL + HW / 2, 40)),
		Color3.fromRGB(200, 150, 30),
		Enum.Material.Metal
	)
	loco:AddTag("Obstacle")
	local cabine = deco(
		train,
		"Cabine",
		Vector3.new(0.2, 3, 8),
		CFrame.lookAt(L(54.1, SOL + 8, 40), L(60, SOL + 8, 40)),
		Color3.fromRGB(40, 60, 80),
		Enum.Material.Glass
	)
	cabine.Reflectance = 0.3
	for _, z in { 37, 43 } do
		local phare = deco(
			train,
			"Phare",
			Vector3.new(0.3, 1, 1),
			CFrame.new(L(54.2, SOL + 3, z)),
			Color3.fromRGB(255, 250, 220),
			Enum.Material.Neon
		)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Right
		l.Range = 50
		l.Angle = 50
		l.Brightness = 3
		l.Parent = phare
	end

	-- Wagon blindé : porte à code, lingots
	local porteCoffre = bloc(
		train,
		"PorteCoffre",
		Vector3.new(6, Outils.HAUTEUR_PORTE, 1.6),
		CFrame.new(L(18, SOL + Outils.HAUTEUR_PORTE / 2, 35)),
		Color3.fromRGB(130, 135, 140),
		Enum.Material.DiamondPlate
	)
	local clavier = bloc(
		train,
		"Clavier",
		Vector3.new(1.2, 1.6, 0.3),
		CFrame.new(L(23.5, SOL + 4.5, 34.3)),
		Color3.fromRGB(255, 80, 80),
		Enum.Material.Neon
	)
	local pilesOr: { BasePart } = {}
	for _, p in { { 9, 42 }, { 14, 42 }, { 19, 43 }, { 24, 42 }, { 27, 39 }, { 9, 38 } } do
		table.insert(pilesOr, Outils.pileOr(train, L(p[1], 0, p[2]), VALEUR_LINGOTS))
	end

	-- Wagon postal : sacs de courrier (valeurs déclarées...)
	local vitrines: { Model } = {}
	for _, p in { { -19, 42 }, { -3, 42 }, { -19, 38 }, { -3, 38 } } do
		local m = Instance.new("Model")
		m.Name = "SacsPostaux"
		local pile = bloc(
			m,
			"PileDeSacs",
			Vector3.new(3, 2, 3),
			CFrame.new(L(p[1], SOL + 1, p[2])),
			Color3.fromRGB(150, 130, 90),
			Enum.Material.Fabric
		)
		local dessus = deco(
			m,
			"SacDessus",
			Vector3.new(2, 1.2, 2),
			CFrame.new(L(p[1], SOL + 2.6, p[2])) * CFrame.Angles(0, math.rad(25), 0),
			Color3.fromRGB(170, 150, 100),
			Enum.Material.Fabric
		)
		dessus:SetAttribute("Disparait", true)
		m.Parent = train
		table.insert(
			vitrines,
			Outils.butin(m, pile, VALEUR_COURRIER, {
				Action = "Prendre les sacs postaux",
				Objet = "Courrier de valeur",
				Duree = 1.5,
				Bruit = 3,
			})
		)
	end
	-- Accès par le toit du wagon postal
	local echelle = Instance.new("TrussPart")
	echelle.Name = "EchelleWagon"
	echelle.Anchored = true
	echelle.Size = Vector3.new(2, HW + 2, 2)
	echelle.CFrame = CFrame.new(L(-10, SOL + (HW + 2) / 2, 46.6))
	echelle.Color = Color3.fromRGB(60, 60, 65)
	echelle.Parent = train
	local toitY = SOL + HW + 0.6
	local trappe = bloc(
		train,
		"TrappeAeration",
		Vector3.new(4, 0.4, 4),
		CFrame.new(L(-10, toitY + 0.2, 40)),
		Color3.fromRGB(120, 125, 130),
		Enum.Material.DiamondPlate
	)
	local grille = bloc(
		train,
		"GrilleAeration",
		Vector3.new(0.4, 3, 4),
		CFrame.new(L(-21.3, SOL + 2, 40)),
		Color3.fromRGB(150, 150, 155),
		Enum.Material.Metal
	)

	-- Wagon des gardes : couchettes, table, radio
	for _, x in { -45, -31 } do
		bloc(
			train,
			"Couchette",
			Vector3.new(8, 1.5, 3),
			CFrame.new(L(x, SOL + 1.5, 43)),
			Color3.fromRGB(60, 70, 90),
			Enum.Material.Fabric
		)
	end
	bloc(
		train,
		"TableGardes",
		Vector3.new(4, 3, 3),
		CFrame.new(L(-38, SOL + 1.5, 43)),
		Color3.fromRGB(90, 70, 50),
		Enum.Material.Wood
	)

	-- Poste d'aiguillage : terminal du hacker
	local brique = Color3.fromRGB(120, 70, 55)
	mur(modele, o, -48, 6, -36, 6, nil, 10, brique, Enum.Material.Brick)
	mur(modele, o, -48, 16, -36, 16, nil, 10, brique, Enum.Material.Brick)
	mur(modele, o, -48, 6, -48, 16, nil, 10, brique, Enum.Material.Brick)
	mur(modele, o, -36, 6, -36, 16, { { 9, 13 } }, 10, brique, Enum.Material.Brick)
	bloc(
		modele,
		"ToitPoste",
		Vector3.new(14, 0.6, 12),
		CFrame.new(L(-42, SOL + 10.3, 11)),
		Color3.fromRGB(60, 60, 65),
		Enum.Material.Slate
	)
	bloc(
		modele,
		"PupitreAiguillage",
		Vector3.new(3, 3, 7),
		CFrame.new(L(-45.5, SOL + 1.5, 11)),
		Color3.fromRGB(50, 55, 60),
		Enum.Material.Metal
	)
	local terminal = bloc(
		modele,
		"Terminal",
		Vector3.new(1.5, 1.2, 2),
		CFrame.new(L(-45, SOL + 3.6, 11)),
		Color3.fromRGB(80, 200, 255),
		Enum.Material.Neon
	)
	for k = 0, 3 do
		deco(
			modele,
			"Levier",
			Vector3.new(0.3, 2, 0.3),
			CFrame.new(L(-44, SOL + 3.5, 8.5 + k * 1.6)) * CFrame.Angles(0, 0, math.rad(20)),
			Color3.fromRGB(200, 40, 40),
			Enum.Material.Metal
		)
	end

	-- Projecteurs sur poteaux (lumières), gyrophares, caméras
	local lumieres: { PointLight } = {}
	local function poteau(x: number, z: number, hauteur: number)
		bloc(
			modele,
			"Poteau",
			Vector3.new(0.8, hauteur, 0.8),
			CFrame.new(L(x, SOL + hauteur / 2, z)),
			Color3.fromRGB(50, 50, 55),
			Enum.Material.Metal
		):AddTag("Obstacle")
	end
	for _, p in { { -55, 5 }, { 55, 5 }, { -55, 65 }, { 55, 65 }, { -20, 27 }, { 20, 27 } } do
		poteau(p[1], p[2], 16)
		local projecteur = deco(
			modele,
			"Projecteur",
			Vector3.new(3, 1, 2),
			CFrame.new(L(p[1], SOL + 16.5, p[2])),
			Color3.fromRGB(255, 240, 210),
			Enum.Material.Neon
		)
		local l = Instance.new("PointLight")
		l.Range = 40
		l.Brightness = 1.6
		l.Color = Color3.fromRGB(255, 240, 210)
		l.Parent = projecteur
		table.insert(lumieres, l)
	end
	local alarmes = Outils.gyrophares(modele, L, { { -55, 5 }, { 55, 5 }, { -20, 27 }, { 20, 27 } }, 15)
	local camera = function(x: number, z: number, cx: number, cz: number)
		poteau(x, z, 12)
		return Outils.camera(L, x, z, cx, cz, 12.5)
	end
	local cameras = {
		camera(-58, 32, -30, 30), -- quai, côté gauche
		camera(58, 32, 20, 30), -- quai, côté droit
		camera(0, 26, 18, 34), -- porte du wagon blindé
		camera(-58, 68, -20, 50), -- derrière le train
		camera(58, 68, 25, 52), -- derrière, autre côté
		camera(-34, 18, -42, 10), -- poste d'aiguillage
		camera(0, -1.2, 0, -30), -- portail
		camera(-30, 30, -38, 36), -- wagon des gardes
		camera(30, 30, 10, 22), -- cour
	}

	local telephones = Outils.telephones(modele, { L(-47.4, SOL + 4, 7) })
	-- La radio du wagon des gardes repart avec le train
	local radio = Outils.telephones(train, { L(-38, SOL + 3.6, 43) })
	table.insert(telephones, radio[1])

	local route = function(points: { { number } })
		return Outils.route(L, points)
	end

	return {
		Nom = "Train blindé",
		Objectifs = {
			"1. Le hacker pirate le terminal du poste d'aiguillage (à droite en entrant)",
			"2. Wagon postal : sacs de courrier (ou par le toit, échelle à l'arrière)",
			"3. Wagon blindé : code ou charge pour la porte, puis les lingots",
			"⚠ Le train repart à l'heure : ce qui reste dedans est perdu !",
		},
		Routes = {
			route({ { -50, 28 }, { 50, 28 } }), -- quai
			route({ { -55, 50 }, { 55, 50 } }), -- derrière le train
			route({ { -47, 38 }, { -29, 38 } }), -- wagon des gardes
			route({ { -60, -12 }, { 60, -12 } }), -- rue
			route({ { -52, 3 }, { -32, 3 }, { -32, 20 }, { -52, 20 } }), -- poste d'aiguillage
			route({ { -56, 4 }, { 57, 4 }, { 57, 66 }, { -56, 66 } }), -- tour de la cour
			route({ { -20, 40 }, { 0, 40 } }), -- wagon postal
			route({ { 4, 31 }, { 32, 31 } }), -- devant le wagon blindé
			route({ { -64, -12 }, { -64, 82 } }), -- côté gauche, dehors
			route({ { 20, 75 }, { 45, 75 } }), -- portail arrière
		},
		RoutesCivils = {
			route({ { -30, 22 }, { 30, 22 }, { 30, 26 }, { -30, 26 } }), -- un cheminot sur le quai
			route({ { -30, 54 }, { 30, 54 } }),
		},
		NbCivils = 1,
		Cameras = cameras,
		Vitrines = vitrines,
		PorteCoffre = porteCoffre,
		Clavier = clavier,
		Terminal = terminal,
		PilesOr = pilesOr,
		Lumieres = lumieres,
		AlarmesMurales = alarmes,
		Trappe = trappe,
		Grille = grille,
		SortieTrappe = CFrame.new(L(-10, SOL + 3, 40)),
		SortieGrille = CFrame.new(L(-10, toitY + 3.5, 42)),
		Telephones = telephones,
		estDansLeBatiment = function(position: Vector3): boolean
			local rel = position - o
			return rel.X > -60 and rel.X < 60 and rel.Z > 0 and rel.Z < 70 and rel.Y < 20
		end,
		Lasers = {},
		MachinesASous = {},
		DepartTrain = Config.Train.Depart,
		Train = train,
		Quai = CFrame.new(L(0, SOL + 3, 26)),
		GardesBonus = 0,
		SansVoisins = true,
	}
end
