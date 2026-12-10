--!strict
-- La bijouterie Éclat : le premier casse. Boutique avec six vitrines, salle de sécurité
-- à gauche en entrant, couloir arrière et salle du coffre au fond à droite.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Decor = require(script.Parent.Parent.Decor)
local Outils = require(script.Parent.Outils)

local SOL = Outils.SOL
local HAUTEUR_MUR = Outils.HAUTEUR_MUR
local HAUTEUR_PORTE = Outils.HAUTEUR_PORTE
local bloc = Outils.bloc
local mur = Outils.mur
local texteSurface = Outils.texteSurface

return function(modele: Model, L: Outils.L): Outils.Batiment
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
	mur(modele, L(0, 0, 0), -45, 0, 45, 0, { { -5, 5 } })
	mur(modele, L(0, 0, 0), -45, 70, 45, 70, { { 30, 36 } })
	mur(modele, L(0, 0, 0), -45, 0, -45, 70)
	mur(modele, L(0, 0, 0), 45, 0, 45, 70)
	-- Murs intérieurs
	mur(modele, L(0, 0, 0), -45, 40, 20, 40, { { -2, 4 } }) -- fond de la boutique
	mur(modele, L(0, 0, 0), 20, 0, 20, 40, { { 17, 23 } }) -- salle de sécurité (porte côté boutique)
	mur(modele, L(0, 0, 0), 20, 25, 45, 25) -- fond de la salle de sécurité
	mur(modele, L(0, 0, 0), -45, 48, -15, 48, { { -33, -27 } }) -- salle du coffre
	mur(modele, L(0, 0, 0), -15, 48, -15, 70)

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
		table.insert(vitrines, Outils.vitrine(modele, p, Config.ValeurBijoux))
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
		table.insert(pilesOr, Outils.pileOr(modele, p, Config.ValeurOr))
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
		route({ { 60, -12 }, { 60, 82 } }), -- côté droit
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

	local decor = Decor.bijouterie(modele, L, SOL, HAUTEUR_MUR)

	return {
		Nom = "Bijouterie Éclat",
		Objectifs = {
			"1. Le hacker pirate le terminal (salle de sécurité, à gauche en entrant)",
			"2. Le voleur casse les vitrines et ouvre le coffre (au fond à droite)",
			"3. Déposez les sacs à l'arrière du van (zone bleue)",
		},
		Routes = routes,
		RoutesCivils = routesCivils,
		NbCivils = 1,
		Cameras = cameras,
		Vitrines = vitrines,
		PorteCoffre = porteCoffre,
		Clavier = clavier,
		Terminal = terminal,
		PilesOr = pilesOr,
		Lumieres = lumieres,
		AlarmesMurales = decor.AlarmesMurales,
		Trappe = decor.Trappe,
		Grille = decor.Grille,
		SortieTrappe = decor.SortieTrappe,
		SortieGrille = decor.SortieGrille,
		Telephones = telephones,
		estDansLeBatiment = function(position: Vector3): boolean
			local rel = position - L(0, 0, 0)
			return rel.X > -45 and rel.X < 45 and rel.Z > 0 and rel.Z < 70 and rel.Y < SOL + HAUTEUR_MUR
		end,
		Lasers = {},
		MachinesASous = {},
		GardesBonus = 0,
	}
end
