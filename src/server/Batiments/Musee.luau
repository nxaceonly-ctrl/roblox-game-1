--!strict
-- Le Musée des Beaux-Arts : hall d'accueil, galerie des peintures, galerie des antiquités,
-- réserve fermée par un clavier. Des LASERS barrent les galeries (certains montent et
-- descendent) : les franchir fait hurler l'alarme. Le hacker peut les couper un moment
-- au disjoncteur du local technique. Les grands tableaux se décrochent et se portent À DEUX.

local Outils = require(script.Parent.Outils)

local SOL = Outils.SOL
local H = 16 -- plafonds hauts
local HP = Outils.HAUTEUR_PORTE
local bloc = Outils.bloc
local deco = Outils.deco
local mur = Outils.mur

local VALEUR_TABLEAU = 8000
local VALEUR_ANTIQUE = 2500
local VALEUR_STATUETTE = 5000

return function(modele: Model, L: Outils.L): Outils.Batiment
	local o = L(0, 0, 0)
	local blanc = Color3.fromRGB(235, 232, 225)

	bloc(
		modele,
		"Sol",
		Vector3.new(90, 1, 70),
		CFrame.new(L(0, 0, 35)),
		Color3.fromRGB(120, 85, 60),
		Enum.Material.WoodPlanks
	)
	bloc(
		modele,
		"Toit",
		Vector3.new(92, 1, 72),
		CFrame.new(L(0, SOL + H + 0.5, 35)),
		Color3.fromRGB(70, 70, 75),
		Enum.Material.Concrete
	)
	-- Verrière au-dessus de la grande galerie
	local verriere = deco(
		modele,
		"Verriere",
		Vector3.new(30, 0.3, 20),
		CFrame.new(L(-27, SOL + H + 1.1, 34)),
		Color3.fromRGB(150, 190, 230),
		Enum.Material.Glass
	)
	verriere.Transparency = 0.5
	Outils.enseigne(
		modele,
		Vector3.new(40, 4, 0.5),
		CFrame.lookAt(L(0, SOL + H - 1.5, -1.2), L(0, SOL + H - 1.5, -10)),
		"MUSÉE DES BEAUX-ARTS",
		Color3.fromRGB(240, 240, 255)
	)
	-- Banderoles d'exposition sur la façade
	for i, x in { -30, 30 } do
		local b = deco(
			modele,
			"Banderole",
			Vector3.new(6, 10, 0.2),
			CFrame.new(L(x, SOL + 8, -0.8)),
			if i == 1 then Color3.fromRGB(150, 30, 40) else Color3.fromRGB(30, 60, 130),
			Enum.Material.Fabric
		)
		Outils.texteSurface(b, Enum.NormalId.Front, if i == 1 then "MAÎTRES\nANCIENS" else "TRÉSORS\nANTIQUES")
	end

	-- Murs
	mur(modele, o, -45, 0, 45, 0, { { -5, 5 } }, H, blanc)
	mur(modele, o, -45, 70, 45, 70, { { 30, 36 } }, H, blanc)
	mur(modele, o, -45, 0, -45, 70, nil, H, blanc)
	mur(modele, o, 45, 0, 45, 70, nil, H, blanc)
	mur(modele, o, -45, 20, 20, 20, { { -30, -24 }, { 2, 8 } }, H, blanc) -- hall -> galeries
	mur(modele, o, -10, 20, -10, 48, { { 30, 36 } }, H, blanc) -- entre les deux galeries
	mur(modele, o, 20, 0, 20, 70, { { 8, 14 } }, H, blanc) -- aile de sécurité
	mur(modele, o, 20, 25, 45, 25, { { 30, 36 } }, H, blanc) -- sécurité -> local technique
	mur(modele, o, -45, 48, 20, 48, { { -6, 0 } }, H, blanc) -- fond des galeries
	mur(modele, o, -15, 48, -15, 70, { { 56, 62 } }, H, blanc) -- fond de la réserve

	-- Hall : billetterie, plan du musée, cordons
	bloc(
		modele,
		"Billetterie",
		Vector3.new(12, 3.5, 2),
		CFrame.new(L(-20, SOL + 1.75, 10)),
		Color3.fromRGB(60, 45, 35),
		Enum.Material.Wood
	):AddTag("Obstacle")
	local plan = deco(
		modele,
		"PlanMusee",
		Vector3.new(8, 5, 0.2),
		CFrame.lookAt(L(12, SOL + 5, 19.3), L(12, SOL + 5, 0)),
		Color3.fromRGB(30, 30, 35)
	)
	Outils.texteSurface(plan, Enum.NormalId.Front, "← PEINTURES   ANTIQUITÉS →", Color3.fromRGB(255, 230, 150))

	-- Galerie des peintures (ouest) : 4 grands tableaux à porter à deux
	local vitrines: { Model } = {}
	local tableaux = {
		{ Pos = L(-44.3, 0, 30), Regard = L(0, 0, 30), Couleur = Color3.fromRGB(200, 120, 50) },
		{ Pos = L(-44.3, 0, 40), Regard = L(0, 0, 40), Couleur = Color3.fromRGB(60, 110, 170) },
		{ Pos = L(-27, 0, 47.4), Regard = L(-27, 0, 0), Couleur = Color3.fromRGB(150, 60, 110) },
		{ Pos = L(-10.7, 0, 42), Regard = L(-50, 0, 42), Couleur = Color3.fromRGB(80, 150, 80) },
	}
	for i, t in tableaux do
		local m = Instance.new("Model")
		m.Name = "Tableau"
		local base = CFrame.lookAt(t.Pos + Vector3.new(0, SOL + 7, 0), t.Regard + Vector3.new(0, SOL + 7, 0))
		local cadre = bloc(m, "Cadre", Vector3.new(8, 6, 0.4), base, Color3.fromRGB(200, 160, 60), Enum.Material.Foil)
		cadre.CanCollide = false
		local toile = bloc(
			m,
			"Toile",
			Vector3.new(7, 5, 0.1),
			base * CFrame.new(0, 0, -0.25),
			t.Couleur,
			Enum.Material.SmoothPlastic
		)
		toile.CanCollide = false
		toile:SetAttribute("Disparait", true)
		-- Quelques formes peintes
		for k = 1, 3 do
			local forme = deco(
				m,
				"Peinture",
				Vector3.new(1 + k * 0.6, 0.8 + k * 0.4, 0.05),
				base * CFrame.new(-2.5 + k * 1.5, -1 + (k % 2) * 1.6, -0.32),
				Color3.fromHSV(((i * 3 + k) % 7) / 7, 0.5, 0.9)
			)
			forme:SetAttribute("Disparait", true)
		end
		local cartel = deco(
			m,
			"Cartel",
			Vector3.new(1.2, 0.6, 0.1),
			base * CFrame.new(5, -2.5, -0.25),
			Color3.fromRGB(240, 240, 230)
		)
		cartel.Name = "Cartel"
		m.Parent = modele
		table.insert(
			vitrines,
			Outils.butin(m, cadre, VALEUR_TABLEAU, {
				Action = "Décrocher le tableau (à deux)",
				Objet = "Tableau de maître",
				Duree = 4,
				Bruit = 10,
				Lourd = true,
			})
		)
	end
	-- Banquettes au milieu de la galerie
	bloc(
		modele,
		"Banquette",
		Vector3.new(8, 1.5, 3),
		CFrame.new(L(-27, SOL + 0.75, 34)),
		Color3.fromRGB(110, 30, 40),
		Enum.Material.Fabric
	)

	-- Galerie des antiquités (est) : vitrines et une statue
	local couleursAntiques = {
		{ Color3.fromRGB(230, 190, 70), Color3.fromRGB(60, 200, 160), Color3.fromRGB(230, 190, 70) },
		{ Color3.fromRGB(200, 120, 60), Color3.fromRGB(240, 220, 120), Color3.fromRGB(200, 120, 60) },
	}
	for i, p in { { -2, 28 }, { 12, 28 }, { -2, 42 }, { 12, 42 } } do
		local v = Outils.vitrine(modele, L(p[1], 0, p[2]), VALEUR_ANTIQUE, couleursAntiques[(i % 2) + 1])
		v:SetAttribute("Objet", "Objets antiques")
		table.insert(vitrines, v)
	end
	local socle =
		bloc(modele, "SocleStatue", Vector3.new(4, 2, 4), CFrame.new(L(5, SOL + 1, 35)), blanc, Enum.Material.Marble)
	socle:AddTag("Obstacle")
	deco(modele, "Statue", Vector3.new(2, 6, 2), CFrame.new(L(5, SOL + 5, 35)), blanc, Enum.Material.Marble)
	deco(modele, "TeteStatue", Vector3.new(1.6, 1.6, 1.6), CFrame.new(L(5, SOL + 8.8, 35)), blanc, Enum.Material.Marble).Shape =
		Enum.PartType.Ball

	-- Réserve (fond, à droite) : statuettes en or derrière une porte à code
	local porteCoffre = bloc(
		modele,
		"PorteCoffre",
		Vector3.new(6, HP, 1.6),
		CFrame.new(L(-3, SOL + HP / 2, 48)),
		Color3.fromRGB(110, 115, 125),
		Enum.Material.DiamondPlate
	)
	local clavier = bloc(
		modele,
		"Clavier",
		Vector3.new(1.2, 1.6, 0.3),
		CFrame.new(L(1.5, SOL + 4.5, 47.3)),
		Color3.fromRGB(255, 80, 80),
		Enum.Material.Neon
	)
	local pilesOr: { BasePart } = {}
	for _, p in { { -10, 56 }, { 4, 56 }, { -10, 64 }, { 4, 64 }, { 14, 60 } } do
		local pile = Outils.pileOr(modele, L(p[1], 0, p[2]), VALEUR_STATUETTE)
		pile.Name = "Statuette"
		pile.Size = Vector3.new(2, 3, 2)
		pile.CFrame = pile.CFrame * CFrame.new(0, 0.7, 0)
		table.insert(pilesOr, pile)
	end
	-- Caisses de transport dans la réserve (décor)
	for _, p in { { -38, 55 }, { -30, 64 }, { -40, 66 } } do
		bloc(
			modele,
			"CaisseTransport",
			Vector3.new(5, 4, 4),
			CFrame.new(L(p[1], SOL + 2, p[2])),
			Color3.fromRGB(150, 120, 80),
			Enum.Material.WoodPlanks
		):AddTag("Obstacle")
	end

	-- Aile de sécurité : terminal (caméras) et local technique (disjoncteur des lasers)
	bloc(
		modele,
		"Bureau",
		Vector3.new(4, 3, 10),
		CFrame.new(L(41, SOL + 1.5, 12)),
		Color3.fromRGB(50, 50, 60),
		Enum.Material.Metal
	)
	local terminal = bloc(
		modele,
		"Terminal",
		Vector3.new(1.5, 1.2, 2),
		CFrame.new(L(40.5, SOL + 3.6, 12)),
		Color3.fromRGB(80, 200, 255),
		Enum.Material.Neon
	)
	local disjoncteur = bloc(
		modele,
		"Disjoncteur",
		Vector3.new(0.6, 4, 3),
		CFrame.new(L(44.2, SOL + 4, 40)),
		Color3.fromRGB(255, 170, 40),
		Enum.Material.Neon
	)
	local armoire = bloc(
		modele,
		"ArmoireElectrique",
		Vector3.new(1.2, 8, 6),
		CFrame.new(L(44.3, SOL + 4, 48)),
		Color3.fromRGB(70, 75, 80),
		Enum.Material.Metal
	)
	Outils.texteSurface(armoire, Enum.NormalId.Left, "⚡ LASERS", Color3.fromRGB(255, 200, 60))

	-- Lasers : {A, B, mobile}. Les mobiles montent et descendent.
	local function laser(ax: number, az: number, bx: number, bz: number, y: number, mobile: boolean): Outils.Laser
		return { A = L(ax, SOL + y, az), B = L(bx, SOL + y, bz), Mobile = mobile }
	end
	local lasers = {
		laser(-31, 20.6, -23, 20.6, 1.2, false), -- porte de la galerie des peintures (on saute)
		laser(-44, 26, -11, 26, 3, true),
		laser(-44, 44, -11, 36, 1.5, true),
		laser(1, 20.6, 9, 20.6, 1.2, false), -- porte de la galerie des antiquités
		laser(-9, 35, 19, 35, 3.5, true),
		laser(-9, 22, 19, 46, 1.4, false),
		laser(-5, 47.4, 1, 47.4, 2, true), -- devant la réserve
	}

	local lumieres = Outils.plafonniers(modele, L, {
		{ -20, 10 },
		{ 5, 10 },
		{ -35, 28 },
		{ -20, 40 },
		{ 0, 30 },
		{ 12, 42 },
		{ 32, 12 },
		{ 32, 50 },
		{ -30, 60 },
		{ 0, 60 },
	}, H)
	local alarmes = Outils.gyrophares(modele, L, { { -44.2, 10 }, { -11, 40 }, { 19.2, 30 }, { -16, 60 } }, H)
	local toit = Outils.toit(modele, L, 90, 70, { 46.5, 62 }, { 32, 62 }, CFrame.new(L(44.3, SOL + 2, 66)), H)
	local telephones = Outils.telephones(modele, { L(-20, SOL + 4.1, 10), L(25, SOL + 4, 69.4) })

	local route = function(points: { { number } })
		return Outils.route(L, points)
	end
	local camera = function(x: number, z: number, cx: number, cz: number)
		return Outils.camera(L, x, z, cx, cz, 14)
	end

	return {
		Nom = "Musée des Beaux-Arts",
		Objectifs = {
			"1. Hacker : caméras au terminal (aile droite), LASERS au disjoncteur (local technique)",
			"2. Les tableaux se décrochent et se portent à DEUX (seul, on se traîne)",
			"3. Vitrines antiques, puis code de la réserve pour les statuettes en or",
			"4. Déposez tout à l'arrière du van (zone bleue)",
		},
		Routes = {
			route({ { -40, 4 }, { 15, 4 }, { 15, 16 }, { -40, 16 } }), -- hall
			route({ { -40, 24 }, { -14, 24 }, { -14, 44 }, { -40, 44 } }), -- galerie des peintures
			route({ { -6, 24 }, { 16, 24 }, { 16, 44 }, { -6, 44 } }), -- galerie des antiquités
			route({ { -60, -12 }, { 60, -12 } }), -- rue
			route({ { 24, 4 }, { 24, 21 } }), -- sécurité
			route({ { 26, 30 }, { 40, 30 }, { 40, 66 }, { 26, 66 } }), -- aile technique
			route({ { -60, 82 }, { 60, 82 } }), -- derrière
			route({ { -40, 52 }, { -20, 52 }, { -20, 66 }, { -40, 66 } }), -- réserve arrière
			route({ { -60, -12 }, { -60, 82 } }),
			route({ { 60, -12 }, { 60, 82 } }),
		},
		RoutesCivils = {
			route({ { -30, 6 }, { 10, 6 }, { 10, 14 }, { -30, 14 } }),
			route({ { 28, 32 }, { 40, 32 }, { 40, 64 } }),
		},
		NbCivils = 1,
		Cameras = {
			camera(-44, 21, -25, 35), -- galerie des peintures
			camera(19, 21, 3, 35), -- galerie des antiquités
			camera(-44, 1, -10, 10), -- hall
			camera(-11, 47, -30, 30), -- peintures, autre angle
			camera(44, 24, 25, 5), -- sécurité
			camera(-14, 69, 0, 56), -- réserve
			camera(44, 69, 30, 45), -- aile technique
			camera(0, -1.2, 0, -30), -- façade
			camera(-9, 21, 10, 44), -- antiquités, autre angle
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
		Lasers = lasers,
		Disjoncteur = disjoncteur,
		MachinesASous = {},
		GardesBonus = 0,
	}
end
