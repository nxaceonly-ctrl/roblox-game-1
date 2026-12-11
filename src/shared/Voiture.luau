--!strict
-- Modèles de voitures (garées, qui roulent, celle des parents, la camionnette de livraison).
-- Le modèle est posé sur y = 0, l'avant vers +Z. Les roues s'appellent « Roue » (pour les faire tourner).

local Outils = require(script.Parent.Outils)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

export type Genre = "Citadine" | "Berline" | "Camionnette"

local Voiture = {}

Voiture.Couleurs = {
	RGB(180, 30, 40),
	RGB(30, 60, 130),
	RGB(230, 230, 235),
	RGB(25, 25, 28),
	RGB(120, 125, 130),
	RGB(40, 110, 90),
	RGB(220, 170, 40),
	RGB(90, 50, 110),
}

local function roue(m: Model, x: number, z: number, diametre: number)
	local p = Outils.P({
		Nom = "Roue",
		Taille = V(0.9, diametre, diametre),
		CF = CFrame.new(x, diametre / 2, z),
		Couleur = RGB(25, 25, 25),
		Mat = M.Rubber,
		Parent = m,
		Forme = Enum.PartType.Cylinder,
	})
	local jante = Outils.P({
		Nom = "Jante",
		Taille = V(0.92, diametre * 0.55, diametre * 0.55),
		CF = p.CFrame,
		Couleur = RGB(180, 180, 188),
		Mat = M.Metal,
		Parent = p,
		Forme = Enum.PartType.Cylinder,
	})
	jante.Name = "Jante"
end

local function phares(m: Model, largeur: number, avantZ: number, arriereZ: number, y: number)
	for _, x in { -largeur / 2 + 0.5, largeur / 2 - 0.5 } do
		local phare = Outils.P({
			Nom = "Phare",
			Taille = V(0.9, 0.4, 0.1),
			CF = CFrame.new(x, y, avantZ + 0.04),
			Couleur = RGB(255, 250, 230),
			Mat = M.Neon,
			Parent = m,
		})
		local l = Outils.Lumiere(phare, "Spot", RGB(255, 245, 220), 28, 2, Enum.NormalId.Front, 45, false)
		Outils.Nocturne(l)
		Outils.P({
			Nom = "FeuArriere",
			Taille = V(0.8, 0.35, 0.1),
			CF = CFrame.new(x, y + 0.1, arriereZ - 0.04),
			Couleur = RGB(200, 20, 30),
			Mat = M.Neon,
			Parent = m,
		})
	end
end

local function vitre(m: Model, taille: Vector3, cf: CFrame)
	local v =
		Outils.P({ Nom = "Vitre", Taille = taille, CF = cf, Couleur = RGB(30, 40, 55), Mat = M.Glass, Parent = m })
	v.Transparency = 0.25
	v.Reflectance = 0.15
end

function Voiture.Construire(genre: Genre, couleur: Color3, texte: string?): Model
	local m = Instance.new("Model")
	m.Name = "Voiture"

	if genre == "Camionnette" then
		local L, l = 13, 5.6
		Outils.P({
			Nom = "Chassis",
			Taille = V(l, 1.0, L),
			Pos = V(0, 1.4, 0),
			Couleur = RGB(40, 40, 44),
			Mat = M.Metal,
			Parent = m,
		})
		local caisse = Outils.P({
			Nom = "Caisse",
			Taille = V(l, 5.4, 8.6),
			Pos = V(0, 4.6, -2.2),
			Couleur = couleur,
			Mat = M.SmoothPlastic,
			Parent = m,
		})
		Outils.P({
			Nom = "Cabine",
			Taille = V(l, 3.4, 4.0),
			Pos = V(0, 3.6, 4.4),
			Couleur = couleur,
			Mat = M.SmoothPlastic,
			Parent = m,
		})
		Outils.Coin({
			Nom = "Capot",
			Taille = V(l, 1.8, 1.4),
			CF = CFrame.new(0, 6.2, 5.0) * CFrame.Angles(0, math.rad(180), 0),
			Couleur = couleur,
			Parent = m,
		})
		vitre(m, V(l - 0.4, 1.6, 0.1), CFrame.new(0, 4.4, 6.42) * CFrame.Angles(math.rad(-8), 0, 0))
		for _, x in { -l / 2 - 0.02, l / 2 + 0.02 } do
			vitre(m, V(0.1, 1.4, 2.2), CFrame.new(x, 4.4, 4.6))
		end
		if texte then
			for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
				Outils.Texte(caisse, face, texte, RGB(255, 255, 255), Enum.Font.GothamBlack, nil, 20)
			end
		end
		Outils.P({
			Nom = "PareChoc",
			Taille = V(l + 0.2, 0.6, 0.4),
			Pos = V(0, 1.3, 6.5),
			Couleur = RGB(30, 30, 30),
			Parent = m,
		})
		phares(m, l, 6.45, -6.5, 2.4)
		for _, x in { -l / 2 + 0.4, l / 2 - 0.4 } do
			roue(m, x, 4.2, 2.4)
			roue(m, x, -4.0, 2.4)
		end
	else
		local berline = genre == "Berline"
		local L = if berline then 12 else 10
		local l = 5.2
		local hBas = 1.6
		Outils.P({
			Nom = "Carrosserie",
			Taille = V(l, hBas, L),
			Pos = V(0, 0.9 + hBas / 2, 0),
			Couleur = couleur,
			Mat = M.SmoothPlastic,
			Parent = m,
			Reflet = 0.05,
		})
		local longueurToit = if berline then 5.2 else 4.6
		local zToit = if berline then -0.6 else -0.9
		local toit = Outils.P({
			Nom = "Toit",
			Taille = V(l - 0.5, 0.25, longueurToit),
			Pos = V(0, 4.35, zToit),
			Couleur = couleur,
			Mat = M.SmoothPlastic,
			Parent = m,
			Reflet = 0.05,
		})
		local hVitres = 4.35 - (0.9 + hBas)
		local yVitres = 0.9 + hBas + hVitres / 2
		-- pare-brise et lunette arrière inclinés
		local avantToit = zToit + longueurToit / 2
		local arriereToit = zToit - longueurToit / 2
		vitre(
			m,
			V(l - 0.6, hVitres / math.cos(math.rad(35)), 0.1),
			CFrame.new(0, yVitres, avantToit + 0.7) * CFrame.Angles(math.rad(-35), 0, 0)
		)
		vitre(
			m,
			V(l - 0.6, hVitres / math.cos(math.rad(30)), 0.1),
			CFrame.new(0, yVitres, arriereToit - 0.6) * CFrame.Angles(math.rad(30), 0, 0)
		)
		for _, x in { -l / 2 + 0.28, l / 2 - 0.28 } do
			vitre(m, V(0.1, hVitres - 0.1, longueurToit), CFrame.new(x, yVitres, zToit))
			Outils.P({
				Nom = "Retro",
				Taille = V(0.5, 0.35, 0.3),
				Pos = V(x + (if x > 0 then 0.4 else -0.4), yVitres - 0.3, avantToit + 0.6),
				Couleur = couleur,
				Parent = m,
			})
		end
		Outils.P({
			Nom = "Montant",
			Taille = V(l - 0.45, hVitres, 0.25),
			Pos = V(0, yVitres, zToit),
			Couleur = couleur,
			Parent = m,
		})
		toit.Name = "Toit"
		Outils.P({
			Nom = "PareChocAvant",
			Taille = V(l + 0.1, 0.6, 0.4),
			Pos = V(0, 1.1, L / 2),
			Couleur = RGB(30, 30, 30),
			Parent = m,
		})
		Outils.P({
			Nom = "PareChocArriere",
			Taille = V(l + 0.1, 0.6, 0.4),
			Pos = V(0, 1.1, -L / 2),
			Couleur = RGB(30, 30, 30),
			Parent = m,
		})
		Outils.P({
			Nom = "Calandre",
			Taille = V(2.2, 0.5, 0.05),
			Pos = V(0, 1.9, L / 2 + 0.02),
			Couleur = RGB(20, 20, 20),
			Mat = M.DiamondPlate,
			Parent = m,
		})
		local plaque = Outils.P({
			Nom = "Plaque",
			Taille = V(1.6, 0.4, 0.05),
			Pos = V(0, 1.15, -L / 2 - 0.23),
			Couleur = RGB(240, 240, 240),
			Parent = m,
		})
		Outils.Texte(plaque, Enum.NormalId.Back, "ZA-007-CR", RGB(20, 20, 60), Enum.Font.Code)
		phares(m, l, L / 2, -L / 2, 2.0)
		local empattement = L / 2 - 1.9
		for _, x in { -l / 2 + 0.35, l / 2 - 0.35 } do
			roue(m, x, empattement, 2.1)
			roue(m, x, -empattement, 2.1)
		end
	end

	m.WorldPivot = CFrame.identity
	return m
end

-- Voiture de police : berline blanche, bande bleue, rampe de gyrophares (Gyro_Bleu, Gyro_Rouge)
function Voiture.Police(): Model
	local m = Voiture.Construire("Berline", RGB(245, 246, 248))
	m.Name = "VoiturePolice"
	for _, x in { -2.63, 2.63 } do
		local bande = Outils.P({
			Nom = "Bande",
			Taille = V(0.05, 0.5, 11.6),
			Pos = V(x, 2.2, 0),
			Couleur = RGB(30, 70, 170),
			Parent = m,
		})
		Outils.Texte(
			bande,
			if x < 0 then Enum.NormalId.Left else Enum.NormalId.Right,
			"POLICE",
			RGB(255, 255, 255),
			Enum.Font.GothamBlack
		)
	end
	Outils.P({ Nom = "Rampe", Taille = V(3.6, 0.3, 0.9), Pos = V(0, 4.6, -0.6), Couleur = RGB(30, 30, 34), Parent = m })
	Outils.P({
		Nom = "Gyro_Bleu",
		Taille = V(1.5, 0.4, 0.8),
		Pos = V(-0.9, 4.9, -0.6),
		Couleur = RGB(40, 90, 255),
		Mat = M.Neon,
		Parent = m,
	})
	Outils.P({
		Nom = "Gyro_Rouge",
		Taille = V(1.5, 0.4, 0.8),
		Pos = V(0.9, 4.9, -0.6),
		Couleur = RGB(255, 40, 50),
		Mat = M.Neon,
		Parent = m,
	})
	m.WorldPivot = CFrame.identity
	return m
end

return Voiture
