--!strict
-- Le Casino Lune d'Or : grande salle de jeu (roulettes, blackjack, bar, machines à sous),
-- cage du caissier avec les caisses de jetons, salle de sécurité, et salle de comptage
-- pleine de liasses derrière une porte à code. Beaucoup de clients restent tard :
-- ils paniquent et courent aux téléphones. Faire sauter le JACKPOT d'une machine
-- attire les gardes du coin (diversion).

local Outils = require(script.Parent.Outils)

local SOL = Outils.SOL
local H = Outils.HAUTEUR_MUR
local HP = Outils.HAUTEUR_PORTE
local bloc = Outils.bloc
local deco = Outils.deco
local mur = Outils.mur

local VALEUR_JETONS = 2500
local VALEUR_LIASSES = 5000

return function(modele: Model, L: Outils.L): Outils.Batiment
	local o = L(0, 0, 0)
	local murCasino = Color3.fromRGB(60, 25, 45)
	local or_ = Color3.fromRGB(255, 200, 70)

	bloc(
		modele,
		"Sol",
		Vector3.new(90, 1, 70),
		CFrame.new(L(0, 0, 35)),
		Color3.fromRGB(110, 20, 35),
		Enum.Material.Fabric
	)
	bloc(
		modele,
		"Toit",
		Vector3.new(92, 1, 72),
		CFrame.new(L(0, SOL + H + 0.5, 35)),
		Color3.fromRGB(50, 40, 55),
		Enum.Material.Concrete
	)
	Outils.enseigne(
		modele,
		Vector3.new(38, 5, 0.5),
		CFrame.lookAt(L(0, SOL + H - 1, -1.2), L(0, SOL + H - 1, -10)),
		"CASINO LUNE D'OR",
		or_
	)
	-- Bandeaux néon sur la façade
	for i, y in { 3, 9 } do
		local bandeau = deco(
			modele,
			"BandeauNeon",
			Vector3.new(88, 0.4, 0.3),
			CFrame.new(L(0, SOL + y, -0.8)),
			if i == 1 then Color3.fromRGB(255, 60, 180) else Color3.fromRGB(60, 220, 255),
			Enum.Material.Neon
		)
		bandeau:AddTag("Clignotant")
	end
	-- Tapis rouge et poteaux à cordon devant l'entrée
	deco(
		modele,
		"TapisEntree",
		Vector3.new(10, 0.06, 12),
		CFrame.new(L(0, 0.53, -7)),
		Color3.fromRGB(150, 20, 30),
		Enum.Material.Fabric
	)

	-- Murs
	mur(modele, o, -45, 0, 45, 0, { { -6, 6 } }, nil, murCasino)
	mur(modele, o, -45, 70, 45, 70, { { 30, 36 } }, nil, murCasino)
	mur(modele, o, -45, 0, -45, 70, nil, nil, murCasino)
	mur(modele, o, 45, 0, 45, 70, nil, nil, murCasino)
	mur(modele, o, 20, 0, 20, 48, { { 14, 19 }, { 34, 40 } }, nil, murCasino) -- cage et sécurité
	mur(modele, o, 20, 22, 45, 22, nil, nil, murCasino)
	mur(modele, o, -45, 48, 45, 48, { { -25, -19 }, { 10, 16 } }, nil, murCasino) -- fond de la salle
	mur(modele, o, 0, 48, 0, 70, nil, nil, murCasino) -- comptage | bureau

	-- Salle de jeu : roulettes et tables de blackjack
	for _, p in { { -25, 14 }, { -25, 32 } } do
		local table_ = bloc(
			modele,
			"Roulette",
			Vector3.new(3, 9, 9),
			CFrame.new(L(p[1], SOL + 1.5, p[2])) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(30, 110, 60),
			Enum.Material.Fabric
		)
		table_.Shape = Enum.PartType.Cylinder
		table_:AddTag("Obstacle")
		local roue = deco(
			modele,
			"Roue",
			Vector3.new(0.4, 3.5, 3.5),
			CFrame.new(L(p[1], SOL + 3.2, p[2])) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(120, 60, 30),
			Enum.Material.Wood
		)
		roue.Shape = Enum.PartType.Cylinder
	end
	for _, p in { { -6, 14 }, { -6, 32 } } do
		bloc(
			modele,
			"Blackjack",
			Vector3.new(8, 3, 5),
			CFrame.new(L(p[1], SOL + 1.5, p[2])),
			Color3.fromRGB(25, 90, 55),
			Enum.Material.Fabric
		):AddTag("Obstacle")
		for k = -1, 1 do
			deco(
				modele,
				"Jetons",
				Vector3.new(0.6, 0.5, 0.6),
				CFrame.new(L(p[1] + k * 2, SOL + 3.25, p[2] - 1)),
				Color3.fromHSV((k + 2) / 5, 0.8, 0.9),
				Enum.Material.SmoothPlastic
			)
		end
	end
	-- Bar
	bloc(
		modele,
		"Bar",
		Vector3.new(2.5, 4, 16),
		CFrame.new(L(14, SOL + 2, 36)),
		Color3.fromRGB(70, 40, 30),
		Enum.Material.Wood
	):AddTag("Obstacle")
	for k = 0, 4 do
		local bouteille = deco(
			modele,
			"Bouteille",
			Vector3.new(0.5, 1.4, 0.5),
			CFrame.new(L(18.8, SOL + 6, 30 + k * 3)),
			Color3.fromHSV(k / 6, 0.7, 0.8),
			Enum.Material.Glass
		)
		bouteille.Transparency = 0.3
	end
	-- Lustres néon au plafond
	for _, p in { { -25, 23 }, { -6, 23 } } do
		local lustre = deco(
			modele,
			"LustreNeon",
			Vector3.new(6, 0.3, 6),
			CFrame.new(L(p[1], SOL + H - 1, p[2])),
			Color3.fromRGB(255, 120, 220),
			Enum.Material.Neon
		)
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 140, 220)
		l.Range = 24
		l.Brightness = 1.5
		l.Parent = lustre
	end

	-- Machines à sous (jackpot = diversion)
	local machines: { BasePart } = {}
	local function machine(position: Vector3, regard: Vector3)
		local cf = CFrame.lookAt(position + Vector3.new(0, SOL + 3, 0), regard + Vector3.new(0, SOL + 3, 0))
		local corps =
			bloc(modele, "MachineASous", Vector3.new(3, 6, 2.5), cf, Color3.fromRGB(180, 30, 50), Enum.Material.Metal)
		corps:AddTag("Obstacle")
		local ecran = deco(
			modele,
			"EcranMachine",
			Vector3.new(2.2, 1.6, 0.1),
			cf * CFrame.new(0, 0.9, -1.3),
			Color3.fromRGB(255, 220, 90),
			Enum.Material.Neon
		)
		Outils.texteSurface(ecran, Enum.NormalId.Front, "7 7 7", Color3.fromRGB(200, 20, 40))
		deco(
			modele,
			"Levier",
			Vector3.new(0.3, 2, 0.3),
			cf * CFrame.new(1.7, 0.8, 0),
			Color3.fromRGB(200, 200, 210),
			Enum.Material.Metal
		)
		table.insert(machines, corps)
	end
	for _, z in { 8, 16, 24, 32, 40 } do
		machine(L(-43, 0, z), L(0, 0, z))
	end
	for _, x in { -40, -32, -6 } do
		machine(L(x, 0, 46.5), L(x, 0, 0))
	end

	-- Cage du caissier : caisses de jetons
	local vitrines: { Model } = {}
	for i, p in { { 28, 5 }, { 36, 5 }, { 28, 15 }, { 36, 15 } } do
		local m = Instance.new("Model")
		m.Name = "CaisseJetons"
		local bureau = bloc(
			m,
			"Comptoir",
			Vector3.new(5, 3, 3),
			CFrame.new(L(p[1], SOL + 1.5, p[2])),
			Color3.fromRGB(60, 40, 30),
			Enum.Material.Wood
		)
		for k = -1, 1 do
			local pile = bloc(
				m,
				"PileJetons",
				Vector3.new(0.8, 0.6 + ((i + k) % 3) * 0.4, 0.8),
				CFrame.new(L(p[1] + k * 1.4, SOL + 3.4, p[2])),
				Color3.fromHSV(((i + k) % 5) / 5, 0.8, 0.95),
				Enum.Material.SmoothPlastic
			)
			pile.CanCollide = false
			pile:SetAttribute("Disparait", true)
		end
		m.Parent = modele
		table.insert(
			vitrines,
			Outils.butin(m, bureau, VALEUR_JETONS, {
				Action = "Rafler les jetons",
				Objet = "Caisse du casino",
				Duree = 2,
				Bruit = 8,
			})
		)
	end

	-- Salle de sécurité
	bloc(
		modele,
		"Bureau",
		Vector3.new(4, 3, 10),
		CFrame.new(L(41, SOL + 1.5, 35)),
		Color3.fromRGB(50, 50, 60),
		Enum.Material.Metal
	)
	local ecrans = bloc(
		modele,
		"Ecrans",
		Vector3.new(0.4, 5, 10),
		CFrame.lookAt(L(44.2, SOL + 6, 35), L(0, SOL + 6, 35)),
		Color3.fromRGB(20, 30, 40)
	)
	Outils.texteSurface(ecrans, Enum.NormalId.Front, "SURVEILLANCE", Color3.fromRGB(120, 200, 255))
	local terminal = bloc(
		modele,
		"Terminal",
		Vector3.new(1.5, 1.2, 2),
		CFrame.new(L(40.5, SOL + 3.6, 35)),
		Color3.fromRGB(80, 200, 255),
		Enum.Material.Neon
	)

	-- Salle de comptage : liasses de billets
	local porteCoffre = bloc(
		modele,
		"PorteCoffre",
		Vector3.new(6, HP, 1.6),
		CFrame.new(L(-22, SOL + HP / 2, 48)),
		Color3.fromRGB(110, 115, 125),
		Enum.Material.DiamondPlate
	)
	local clavier = bloc(
		modele,
		"Clavier",
		Vector3.new(1.2, 1.6, 0.3),
		CFrame.new(L(-17.5, SOL + 4.5, 47.3)),
		Color3.fromRGB(255, 80, 80),
		Enum.Material.Neon
	)
	local pilesOr: { BasePart } = {}
	for _, p in { { -38, 56 }, { -28, 56 }, { -38, 64 }, { -28, 64 }, { -10, 62 } } do
		local liasses = Outils.pileOr(modele, L(p[1], 0, p[2]), VALEUR_LIASSES, Color3.fromRGB(110, 190, 110))
		liasses.Name = "Liasses"
		liasses.Material = Enum.Material.SmoothPlastic
		table.insert(pilesOr, liasses)
	end
	for _, p in { { -33, 60 }, { -12, 55 } } do
		bloc(
			modele,
			"TableComptage",
			Vector3.new(8, 3, 3),
			CFrame.new(L(p[1], SOL + 1.5, p[2])),
			Color3.fromRGB(90, 90, 95),
			Enum.Material.Metal
		):AddTag("Obstacle")
	end

	-- Bureau du directeur (fond à gauche)
	bloc(
		modele,
		"BureauDirecteur",
		Vector3.new(8, 3, 4),
		CFrame.new(L(14, SOL + 1.5, 62)),
		Color3.fromRGB(80, 45, 30),
		Enum.Material.Wood
	):AddTag("Obstacle")

	local lumieres = Outils.plafonniers(modele, L, {
		{ -35, 8 },
		{ -15, 8 },
		{ 5, 8 },
		{ -35, 40 },
		{ -15, 40 },
		{ 5, 40 },
		{ 32, 10 },
		{ 32, 35 },
		{ -22, 60 },
		{ 22, 60 },
	}, nil, Color3.fromRGB(255, 215, 170))
	local alarmes = Outils.gyrophares(modele, L, { { -44.2, 20 }, { 19.2, 30 }, { 44.2, 12 }, { -1, 60 } })
	local toit = Outils.toit(modele, L, 90, 70, { 46.5, 62 }, { 25, 58 }, CFrame.new(L(44.3, SOL + 2, 66)), H)
	local telephones = Outils.telephones(modele, { L(14, SOL + 4.1, 30), L(40, SOL + 4, 69.4), L(-44.4, SOL + 4, 4) })

	local route = function(points: { { number } })
		return Outils.route(L, points)
	end
	local camera = function(x: number, z: number, cx: number, cz: number)
		return Outils.camera(L, x, z, cx, cz)
	end

	return {
		Nom = "Casino Lune d'Or",
		Objectifs = {
			"1. Le hacker pirate le terminal (salle de surveillance, à gauche au fond)",
			"2. Raflez les caisses de jetons (cage du caissier, à gauche en entrant)",
			"3. Code de la salle de comptage (fond à droite) pour les liasses",
			"Astuce : faire sauter le jackpot d'une machine attire les gardes",
		},
		Routes = {
			route({ { -38, 4 }, { 10, 4 }, { 10, 44 }, { -38, 44 } }), -- tour de la salle
			route({ { 24, 3 }, { 24, 19 }, { 42, 19 }, { 42, 3 } }), -- cage du caissier
			route({ { -15, 6 }, { -15, 40 } }), -- allée centrale
			route({ { -60, -12 }, { 60, -12 } }), -- rue
			route({ { 24, 26 }, { 24, 45 } }), -- sécurité
			route({ { 4, 52 }, { 40, 52 }, { 40, 66 }, { 4, 66 } }), -- bureau
			route({ { -60, 82 }, { 60, 82 } }), -- derrière
			route({ { -40, 52 }, { -5, 52 } }), -- salle de comptage
			route({ { -36, 23 }, { 8, 23 } }), -- entre les tables
			route({ { -60, -12 }, { -60, 82 } }),
		},
		RoutesCivils = {
			route({ { -36, 8 }, { -36, 24 }, { -18, 24 }, { -18, 40 } }),
			route({ { -12, 6 }, { 8, 6 }, { 8, 24 }, { -12, 24 } }),
			route({ { 10, 30 }, { 10, 42 }, { -2, 40 }, { 4, 28 } }),
			route({ { -38, 40 }, { -15, 42 }, { -15, 26 }, { -38, 26 } }),
		},
		NbCivils = 3,
		Cameras = {
			camera(-44, 1, -15, 20), -- salle, coin avant
			camera(-44, 47, -15, 25), -- salle, fond
			camera(44, 1, 32, 12), -- cage du caissier
			camera(19, 1, -10, 25), -- salle, autre angle
			camera(44, 23, 30, 40), -- sécurité
			camera(-1, 69, -22, 58), -- comptage
			camera(44, 69, 20, 55), -- bureau
			camera(0, -1.2, 0, -30), -- façade
			camera(19, 47, 0, 30), -- bar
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
		MachinesASous = machines,
		GardesBonus = 1,
	}
end
