--!strict
-- La Banque du Port : hall à colonnes, guichets avec six caisses, salle de sécurité,
-- archives et une salle forte. Le bon code coupe la serrure électronique, mais il faut
-- ensuite PERCER la porte blindée (la perceuse se bloque : il faut la relancer),
-- sauf si l'artificier la fait sauter. Dans la salle forte : lingots et coffrets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Outils = require(script.Parent.Outils)

local SOL = Outils.SOL
local H = Outils.HAUTEUR_MUR
local HP = Outils.HAUTEUR_PORTE
local bloc = Outils.bloc
local deco = Outils.deco
local mur = Outils.mur

local VALEUR_CAISSE = 2500
local VALEUR_COFFRET = 2000
local VALEUR_LINGOTS = 6000

return function(modele: Model, L: Outils.L): Outils.Batiment
	local o = L(0, 0, 0)
	local pierre = Color3.fromRGB(215, 205, 185)

	-- Sol, toit, enseigne
	bloc(
		modele,
		"Sol",
		Vector3.new(90, 1, 70),
		CFrame.new(L(0, 0, 35)),
		Color3.fromRGB(200, 195, 185),
		Enum.Material.Marble
	)
	bloc(
		modele,
		"Toit",
		Vector3.new(92, 1, 72),
		CFrame.new(L(0, SOL + H + 0.5, 35)),
		Color3.fromRGB(70, 70, 75),
		Enum.Material.Concrete
	)
	Outils.enseigne(
		modele,
		Vector3.new(34, 4, 0.5),
		CFrame.lookAt(L(0, SOL + H - 1, -1.2), L(0, SOL + H - 1, -10)),
		"BANQUE DU PORT",
		Color3.fromRGB(255, 225, 150)
	)
	-- Fronton à colonnes sur la façade
	for _, x in { -14, -8, 8, 14 } do
		local c = bloc(
			modele,
			"ColonneFacade",
			Vector3.new(2.2, H, 2.2),
			CFrame.new(L(x, SOL + H / 2, -2.5)),
			pierre,
			Enum.Material.Marble
		)
		c:AddTag("Obstacle")
	end
	for i = 0, 2 do
		deco(
			modele,
			"Marche",
			Vector3.new(34 - i * 4, 0.4, 2),
			CFrame.new(L(0, 0.2 + i * 0.4, -6 + i * 1.5)),
			pierre,
			Enum.Material.Marble
		)
	end

	-- Murs extérieurs et intérieurs
	mur(modele, o, -45, 0, 45, 0, { { -5, 5 } }, nil, pierre)
	mur(modele, o, -45, 70, 45, 70, { { 30, 36 } }, nil, pierre)
	mur(modele, o, -45, 0, -45, 70, nil, nil, pierre)
	mur(modele, o, 45, 0, 45, 70, nil, nil, pierre)
	mur(modele, o, 20, 0, 20, 40, { { 6, 12 } }) -- salle de sécurité (porte côté hall)
	mur(modele, o, 20, 25, 45, 25) -- fond de la salle de sécurité
	mur(modele, o, -45, 40, 20, 40, { { -2, 4 } }) -- fond du hall
	mur(modele, o, 20, 40, 45, 40, { { 30, 36 } }) -- couloir de la salle de sécurité
	-- Salle forte : murs épais en acier
	local acier = Color3.fromRGB(120, 125, 135)
	mur(modele, o, -45, 48, -5, 48, { { -28, -22 } }, nil, acier, Enum.Material.DiamondPlate)
	mur(modele, o, -5, 48, -5, 70, nil, nil, acier, Enum.Material.DiamondPlate)

	-- Guichets : comptoir avec vitres, on passe par les côtés
	bloc(
		modele,
		"Guichets",
		Vector3.new(48, 4, 2),
		CFrame.new(L(-8, SOL + 2, 24)),
		Color3.fromRGB(90, 60, 40),
		Enum.Material.Wood
	):AddTag("Obstacle")
	for i = 0, 5 do
		local vitre = deco(
			modele,
			"VitreGuichet",
			Vector3.new(7.5, 4, 0.2),
			CFrame.new(L(-28 + i * 8, SOL + 6, 24)),
			Color3.fromRGB(190, 220, 240),
			Enum.Material.Glass
		)
		vitre.Transparency = 0.7
	end
	-- Caisses derrière les guichets
	local vitrines: { Model } = {}
	for i = 0, 5 do
		local x = -28 + i * 8
		local m = Instance.new("Model")
		m.Name = "Caisse"
		local bureau = bloc(
			m,
			"Bureau",
			Vector3.new(5, 3, 3),
			CFrame.new(L(x, SOL + 1.5, 30)),
			Color3.fromRGB(70, 50, 35),
			Enum.Material.Wood
		)
		local tiroir = bloc(
			m,
			"Tiroir",
			Vector3.new(2.4, 1, 1.6),
			CFrame.new(L(x, SOL + 3.5, 30)),
			Color3.fromRGB(40, 40, 45),
			Enum.Material.Metal
		)
		tiroir:SetAttribute("Disparait", true)
		local billets = deco(
			m,
			"Billets",
			Vector3.new(1.6, 0.4, 1),
			CFrame.new(L(x, SOL + 4.2, 30)),
			Color3.fromRGB(120, 200, 120),
			Enum.Material.SmoothPlastic
		)
		billets:SetAttribute("Disparait", true)
		m.Parent = modele
		table.insert(
			vitrines,
			Outils.butin(m, bureau, VALEUR_CAISSE, {
				Action = "Vider la caisse",
				Objet = "Guichet",
				Duree = 2.5,
				Bruit = 6,
			})
		)
	end

	-- Hall : colonnes, bancs, plantes, tapis
	for _, p in { { -30, 8 }, { -30, 18 }, { 0, 8 }, { 0, 18 } } do
		bloc(
			modele,
			"Colonne",
			Vector3.new(2, H, 2),
			CFrame.new(L(p[1], SOL + H / 2, p[2])),
			pierre,
			Enum.Material.Marble
		):AddTag("Obstacle")
	end
	deco(
		modele,
		"Tapis",
		Vector3.new(8, 0.06, 22),
		CFrame.new(L(0, SOL + 0.03, 12)),
		Color3.fromRGB(25, 50, 110),
		Enum.Material.Fabric
	)
	for _, x in { -38, -20 } do
		bloc(
			modele,
			"Banc",
			Vector3.new(8, 1.5, 2),
			CFrame.new(L(x, SOL + 0.75, 12)),
			Color3.fromRGB(80, 55, 40),
			Enum.Material.Wood
		)
	end

	-- Salle de sécurité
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
	Outils.texteSurface(ecrans, Enum.NormalId.Front, "SÉCURITÉ", Color3.fromRGB(120, 200, 255))
	local terminal = bloc(
		modele,
		"Terminal",
		Vector3.new(1.5, 1.2, 2),
		CFrame.new(L(40.5, SOL + 3.6, 12)),
		Color3.fromRGB(80, 200, 255),
		Enum.Material.Neon
	)

	-- Archives (fond à gauche) : rayonnages
	for _, x in { 2, 12, 22 } do
		bloc(
			modele,
			"Rayonnage",
			Vector3.new(2, 8, 14),
			CFrame.new(L(x, SOL + 4, 60)),
			Color3.fromRGB(110, 90, 70),
			Enum.Material.Wood
		):AddTag("Obstacle")
	end

	-- Salle forte : grande porte ronde, clavier, lingots, coffrets
	local porteCoffre = bloc(
		modele,
		"PorteCoffre",
		Vector3.new(6, HP, 1.6),
		CFrame.new(L(-25, SOL + HP / 2, 48)),
		Color3.fromRGB(150, 155, 165),
		Enum.Material.DiamondPlate
	)
	local volant = deco(
		modele,
		"Volant",
		Vector3.new(0.4, 4, 4),
		porteCoffre.CFrame * CFrame.new(0, 0, -0.9) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(200, 180, 90),
		Enum.Material.Metal
	)
	volant.Shape = Enum.PartType.Cylinder
	local clavier = bloc(
		modele,
		"Clavier",
		Vector3.new(1.2, 1.6, 0.3),
		CFrame.new(L(-19.5, SOL + 4.5, 47.3)),
		Color3.fromRGB(255, 80, 80),
		Enum.Material.Neon
	)
	local pilesOr: { BasePart } = {}
	for _, p in { { -40, 56 }, { -32, 56 }, { -40, 63 }, { -32, 63 }, { -24, 66 }, { -14, 66 } } do
		table.insert(pilesOr, Outils.pileOr(modele, L(p[1], 0, p[2]), VALEUR_LINGOTS))
	end
	-- Mur de coffrets individuels (à forcer une fois dans la salle forte)
	for _, z in { 54, 61 } do
		local m = Instance.new("Model")
		m.Name = "Coffrets"
		local casiers = bloc(
			m,
			"Casiers",
			Vector3.new(2, 8, 6),
			CFrame.new(L(-7, SOL + 4, z)),
			Color3.fromRGB(170, 160, 120),
			Enum.Material.Metal
		)
		for k = 0, 2 do
			deco(
				m,
				"Poignee",
				Vector3.new(0.3, 0.3, 4),
				CFrame.new(L(-8.1, SOL + 1.5 + k * 2.5, z)),
				Color3.fromRGB(40, 40, 45)
			)
		end
		m.Parent = modele
		table.insert(
			vitrines,
			Outils.butin(m, casiers, VALEUR_COFFRET, {
				Action = "Forcer les coffrets",
				Objet = "Coffrets privés",
				Duree = 3,
				Bruit = 8,
			})
		)
	end

	-- Lumières, gyrophares, toit, téléphones
	local lumieres = Outils.plafonniers(modele, L, {
		{ -25, 10 },
		{ 0, 10 },
		{ -25, 30 },
		{ 5, 30 },
		{ 32, 12 },
		{ 15, 55 },
		{ 35, 60 },
		{ -25, 58 },
		{ -10, 44 },
	})
	local alarmes = Outils.gyrophares(modele, L, { { -44.2, 20 }, { 19.2, 30 }, { 44.2, 55 }, { -6, 60 } })
	local toit = Outils.toit(modele, L, 90, 70, { 46.5, 62 }, { 25, 52 }, CFrame.new(L(44.3, SOL + 2, 66)), H)
	local telephones = Outils.telephones(modele, { L(-8, SOL + 4.1, 23), L(40, SOL + 4, 68.6) })

	local route = function(points: { { number } })
		return Outils.route(L, points)
	end
	local camera = function(x: number, z: number, cx: number, cz: number)
		return Outils.camera(L, x, z, cx, cz)
	end

	return {
		Nom = "Banque du Port",
		Objectifs = {
			"1. Le hacker pirate le terminal (salle de sécurité, à gauche en entrant)",
			"2. Videz les caisses derrière les guichets",
			"3. Code au clavier de la salle forte, puis PERCEUSE (relancez-la quand elle se bloque)",
			"4. Lingots et coffrets privés : déposez les sacs au van (zone bleue)",
		},
		Routes = {
			route({ { -40, 4 }, { 14, 4 }, { 14, 20 }, { -40, 20 } }), -- hall
			route({ { -36, 34 }, { 16, 34 } }), -- derrière les guichets
			route({ { -40, 44 }, { 40, 44 } }), -- couloir
			route({ { -60, -12 }, { 60, -12 } }), -- devant, dans la rue
			route({ { 24, 4 }, { 24, 21 } }), -- salle de sécurité
			route({ { -2, 52 }, { 40, 52 }, { 40, 66 }, { -2, 66 } }), -- archives
			route({ { -60, 82 }, { 60, 82 } }), -- derrière le bâtiment
			route({ { -30, 44 }, { -20, 44 } }), -- devant la salle forte
			route({ { -60, -12 }, { -60, 82 } }), -- côté gauche
			route({ { 60, -12 }, { 60, 82 } }), -- côté droit
		},
		RoutesCivils = {
			route({ { -40, 10 }, { -20, 14 }, { 10, 14 }, { -10, 6 } }),
			route({ { 0, 44 }, { 35, 44 }, { 35, 55 }, { 0, 55 } }),
		},
		NbCivils = 1,
		Cameras = {
			camera(-44, 1, 0, 15), -- hall
			camera(-44, 39, -10, 30), -- guichets
			camera(-6, 69, -25, 56), -- salle forte
			camera(19, 1, -20, 15), -- hall, autre angle
			camera(44, 24, 25, 5), -- salle de sécurité
			camera(44, 41, 0, 44), -- couloir
			camera(44, 69, 15, 55), -- archives
			camera(0, -1.2, 0, -30), -- façade
			camera(-44, 41, -25, 46), -- porte de la salle forte
		},
		Vitrines = vitrines,
		PorteCoffre = porteCoffre,
		Clavier = clavier,
		Terminal = terminal,
		PilesOr = pilesOr,
		Lumieres = lumieres,
		AlarmesMurales = alarmes,
		Trappe = toit.Trappe,
		Grille = toit.Grille,
		SortieTrappe = toit.SortieTrappe,
		SortieGrille = toit.SortieGrille,
		Telephones = telephones,
		estDansLeBatiment = function(position: Vector3): boolean
			local rel = position - o
			return rel.X > -45 and rel.X < 45 and rel.Z > 0 and rel.Z < 70 and rel.Y < SOL + H
		end,
		Lasers = {},
		MachinesASous = {},
		Perceuse = Config.Perceuse.Duree,
		GardesBonus = 1,
	}
end
