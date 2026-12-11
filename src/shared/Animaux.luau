--!strict
-- Les animaux de compagnie (adoptés au refuge du centre-ville).
-- Le modèle est posé sur y = 0, la tête vers -Z.

local Outils = require(script.Parent.Outils)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

export type Espece = { Id: string, Nom: string, Emoji: string, Prix: number, Noms: { string }, Couleur: Color3 }

local LISTE: { Espece } = {
	{
		Id = "chat",
		Nom = "Chat",
		Emoji = "🐱",
		Prix = 40,
		Noms = { "Moustache", "Pixel", "Biscotte", "Nuage" },
		Couleur = RGB(235, 150, 70),
	},
	{
		Id = "chien",
		Nom = "Chien",
		Emoji = "🐶",
		Prix = 60,
		Noms = { "Turbo", "Cookie", "Rocky", "Patate" },
		Couleur = RGB(170, 120, 70),
	},
	{
		Id = "lapin",
		Nom = "Lapin",
		Emoji = "🐰",
		Prix = 30,
		Noms = { "Caramel", "Flocon", "Pompon", "Noisette" },
		Couleur = RGB(235, 230, 225),
	},
}

local PAR_ID: { [string]: Espece } = {}
for _, e in LISTE do
	PAR_ID[e.Id] = e
end

local Animaux = {}
Animaux.Liste = LISTE

function Animaux.Obtenir(id: string): Espece?
	return PAR_ID[id]
end

local function piece(m: Model, nom: string, taille: Vector3, cf: CFrame, couleur: Color3, forme: Enum.PartType?): Part
	local p = Outils.P({
		Nom = nom,
		Taille = taille,
		CF = cf,
		Couleur = couleur,
		Mat = M.Fabric,
		Parent = m,
		Collision = false,
	})
	if forme then
		p.Shape = forme
	end
	return p
end

function Animaux.Construire(id: string): Model
	local e = PAR_ID[id] or LISTE[1]
	local m = Instance.new("Model")
	m.Name = "Animal"
	local c = e.Couleur
	local fonce = c:Lerp(Color3.new(0, 0, 0), 0.35)
	local oeil = RGB(20, 20, 20)
	if e.Id == "chat" then
		piece(m, "Corps", V(1.0, 0.9, 1.8), CFrame.new(0, 0.95, 0.1), c, Enum.PartType.Ball)
		local tete = piece(m, "Tete", V(0.95, 0.9, 0.9), CFrame.new(0, 1.55, -0.85), c, Enum.PartType.Ball)
		for _, x in { -0.25, 0.25 } do
			local oreille = Outils.Coin({
				Nom = "Oreille",
				Taille = V(0.12, 0.4, 0.3),
				CF = tete.CFrame * CFrame.new(x, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0),
				Couleur = fonce,
				Parent = m,
			})
			oreille.CanCollide = false
			piece(m, "Oeil", V(0.12, 0.14, 0.05), tete.CFrame * CFrame.new(x * 0.8, 0.1, -0.44), oeil)
			for _, z in { -0.4, 0.5 } do
				piece(m, "Patte", V(0.22, 0.6, 0.22), CFrame.new(x * 1.3, 0.3, z), fonce)
			end
		end
		piece(m, "Queue", V(0.16, 0.16, 1.2), CFrame.new(0, 1.4, 1.2) * CFrame.Angles(math.rad(-40), 0, 0), fonce).Name =
			"Queue"
	elseif e.Id == "chien" then
		piece(m, "Corps", V(1.1, 1.0, 2.0), CFrame.new(0, 1.2, 0.1), c)
		local tete = piece(m, "Tete", V(0.9, 0.9, 0.9), CFrame.new(0, 1.9, -1.05), c)
		piece(
			m,
			"Museau",
			V(0.55, 0.45, 0.5),
			tete.CFrame * CFrame.new(0, -0.15, -0.6),
			c:Lerp(Color3.new(1, 1, 1), 0.3)
		)
		piece(m, "Truffe", V(0.2, 0.15, 0.1), tete.CFrame * CFrame.new(0, -0.02, -0.87), oeil)
		for _, x in { -0.45, 0.45 } do
			piece(m, "Oreille", V(0.15, 0.6, 0.4), tete.CFrame * CFrame.new(x, 0.05, 0.1), fonce)
			piece(m, "Oeil", V(0.12, 0.14, 0.05), tete.CFrame * CFrame.new(x * 0.5, 0.2, -0.46), oeil)
			for _, z in { -0.6, 0.7 } do
				piece(m, "Patte", V(0.28, 0.8, 0.28), CFrame.new(x * 0.8, 0.4, z), c)
			end
		end
		piece(m, "Queue", V(0.15, 0.15, 0.9), CFrame.new(0, 1.7, 1.3) * CFrame.Angles(math.rad(-45), 0, 0), c).Name =
			"Queue"
		piece(m, "Collier", V(0.95, 0.2, 0.95), tete.CFrame * CFrame.new(0, -0.5, 0.2), RGB(220, 40, 60))
	else
		piece(m, "Corps", V(0.9, 0.9, 1.2), CFrame.new(0, 0.6, 0.1), c, Enum.PartType.Ball)
		local tete = piece(m, "Tete", V(0.7, 0.7, 0.7), CFrame.new(0, 1.05, -0.5), c, Enum.PartType.Ball)
		for _, x in { -0.15, 0.15 } do
			piece(m, "Oreille", V(0.16, 0.9, 0.1), tete.CFrame * CFrame.new(x, 0.65, 0.05), c)
			piece(m, "Oeil", V(0.1, 0.12, 0.05), tete.CFrame * CFrame.new(x * 1.4, 0.08, -0.33), oeil)
		end
		piece(m, "Queue", V(0.35, 0.35, 0.35), CFrame.new(0, 0.75, 0.7), RGB(255, 255, 255), Enum.PartType.Ball).Name =
			"Queue"
	end
	m.WorldPivot = CFrame.identity
	return m
end

return Animaux
