--!strict
-- Les véhicules qu'on peut acheter (appli Garage du téléphone, livrés le lendemain).
-- On les « enfourche » : le modèle est soudé au personnage, qui va beaucoup plus vite.
-- Les modèles sont posés sur y = 0, l'avant vers -Z (comme le regard du personnage).

local Outils = require(script.Parent.Outils)
local Voiture = require(script.Parent.Voiture)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

export type Vehicule = {
	Id: string,
	Nom: string,
	Emoji: string,
	Prix: number,
	Niveau: number,
	Vitesse: number,
	Assis: boolean, -- pose assise (scooter, voiture) ou debout (trottinette)
	Description: string,
}

local LISTE: { Vehicule } = {
	{
		Id = "velo",
		Nom = "Vélo de ville",
		Emoji = "🚲",
		Prix = 150,
		Niveau = 1,
		Vitesse = 28,
		Assis = true,
		Description = "Le plus simple. Parfait pour livrer.",
	},
	{
		Id = "trottinette",
		Nom = "Trottinette électrique",
		Emoji = "🛴",
		Prix = 320,
		Niveau = 2,
		Vitesse = 34,
		Assis = false,
		Description = "Silencieuse et rapide.",
	},
	{
		Id = "scooter",
		Nom = "Scooter",
		Emoji = "🛵",
		Prix = 1200,
		Niveau = 4,
		Vitesse = 46,
		Assis = true,
		Description = "La ville en 2 minutes. Livraisons express.",
	},
	{
		Id = "voiture",
		Nom = "Citadine",
		Emoji = "🚗",
		Prix = 6000,
		Niveau = 6,
		Vitesse = 62,
		Assis = true,
		Description = "Ta première voiture. La classe.",
	},
}

local PAR_ID: { [string]: Vehicule } = {}
for _, v in LISTE do
	PAR_ID[v.Id] = v
end

local Vehicules = {}
Vehicules.Liste = LISTE

function Vehicules.Obtenir(id: string): Vehicule?
	return PAR_ID[id]
end

local function b(m: Model, nom: string, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material?): Part
	return Outils.P({ Nom = nom, Taille = taille, CF = cf, Couleur = couleur, Mat = mat, Parent = m, Collision = false })
end

local function roue(m: Model, z: number, diametre: number, y: number?)
	local p = b(m, "Roue", V(0.25, diametre, diametre), CFrame.new(0, y or diametre / 2, z), RGB(25, 25, 28), M.Rubber)
	p.Shape = Enum.PartType.Cylinder
	local jante = b(m, "Jante", V(0.27, diametre * 0.55, diametre * 0.55), p.CFrame, RGB(200, 200, 205), M.Metal)
	jante.Shape = Enum.PartType.Cylinder
end

function Vehicules.Construire(id: string): Model
	local m = Instance.new("Model")
	m.Name = "Vehicule_" .. id
	if id == "velo" then
		local cadre = RGB(40, 150, 200)
		roue(m, -1.7, 2.2)
		roue(m, 1.7, 2.2)
		b(m, "Cadre", V(0.18, 0.18, 3.2), CFrame.new(0, 1.9, 0) * CFrame.Angles(math.rad(8), 0, 0), cadre, M.Metal)
		b(m, "Tube", V(0.18, 1.9, 0.18), CFrame.new(0, 1.6, 0.6) * CFrame.Angles(math.rad(-15), 0, 0), cadre, M.Metal)
		b(m, "Selle", V(0.5, 0.18, 0.9), CFrame.new(0, 2.6, 0.75), RGB(30, 30, 30), M.Fabric)
		b(
			m,
			"Fourche",
			V(0.15, 1.8, 0.15),
			CFrame.new(0, 1.9, -1.55) * CFrame.Angles(math.rad(15), 0, 0),
			cadre,
			M.Metal
		)
		b(m, "Guidon", V(1.8, 0.14, 0.14), CFrame.new(0, 2.85, -1.35), RGB(30, 30, 30), M.Metal)
		b(m, "Panier", V(1.1, 0.6, 0.8), CFrame.new(0, 2.5, -2.0), RGB(150, 110, 60), M.WoodPlanks)
	elseif id == "trottinette" then
		roue(m, -1.4, 0.8)
		roue(m, 1.4, 0.8)
		b(m, "Plateau", V(0.8, 0.2, 2.8), CFrame.new(0, 0.55, 0), RGB(30, 30, 34), M.SmoothPlastic)
		b(
			m,
			"Colonne",
			V(0.16, 3.3, 0.16),
			CFrame.new(0, 2.1, -1.35) * CFrame.Angles(math.rad(-8), 0, 0),
			RGB(230, 230, 235),
			M.Metal
		)
		b(m, "Guidon", V(1.6, 0.14, 0.14), CFrame.new(0, 3.75, -1.6), RGB(30, 30, 30), M.Metal)
		local led = b(m, "Led", V(0.5, 0.15, 0.1), CFrame.new(0, 2.6, -1.6), RGB(46, 211, 183), M.Neon)
		led.CastShadow = false
	elseif id == "scooter" then
		local coque = RGB(230, 70, 60)
		roue(m, -1.9, 1.6)
		roue(m, 1.7, 1.6)
		b(m, "Plancher", V(1.4, 0.3, 2.2), CFrame.new(0, 0.9, 0.1), RGB(35, 35, 38), M.SmoothPlastic)
		b(m, "Coque", V(1.5, 1.4, 1.6), CFrame.new(0, 1.6, 1.4), coque, M.SmoothPlastic)
		b(m, "Selle", V(1.1, 0.35, 1.8), CFrame.new(0, 2.45, 1.2), RGB(30, 30, 30), M.Fabric)
		b(
			m,
			"Tablier",
			V(1.4, 2.2, 0.35),
			CFrame.new(0, 2.0, -1.2) * CFrame.Angles(math.rad(-12), 0, 0),
			coque,
			M.SmoothPlastic
		)
		b(m, "Guidon", V(2.0, 0.2, 0.2), CFrame.new(0, 3.4, -1.45), RGB(30, 30, 30), M.Metal)
		local phare = b(m, "Phare", V(0.6, 0.4, 0.2), CFrame.new(0, 3.1, -1.6), RGB(255, 245, 210), M.Neon)
		Outils.Lumiere(phare, "Spot", RGB(255, 240, 200), 30, 2, Enum.NormalId.Front, 60)
		b(m, "TopCase", V(1.2, 0.9, 1.0), CFrame.new(0, 2.9, 2.4), RGB(40, 40, 44), M.SmoothPlastic)
	else
		local voiture = Voiture.Construire("Citadine", RGB(240, 200, 60))
		for _, p in voiture:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = false
			end
		end
		-- l'avant des voitures est vers +Z : on la retourne
		voiture:PivotTo(CFrame.Angles(0, math.pi, 0))
		for _, e in voiture:GetChildren() do
			e.Parent = m
		end
		voiture:Destroy()
	end
	m.WorldPivot = CFrame.identity
	return m
end

return Vehicules
