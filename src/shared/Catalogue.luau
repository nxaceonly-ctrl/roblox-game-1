--!strict
-- Ce qu'on peut acheter au QG avec l'argent des casses.
--   Masques     : purement esthétiques (aucun avantage), certains se débloquent avec la notoriété.
--   Équipement  : petits avantages personnels.
--   Van         : améliorations du van ; pendant un casse, le van prend le meilleur niveau de l'équipe.

export type Masque = {
	Id: string,
	Nom: string,
	Prix: number,
	Couleur: Color3,
	Style: string,
	CassesRequis: number?, -- débloqué après ce nombre de casses réussis
}

export type Equipement = { Id: string, Nom: string, Prix: number, Description: string }

export type Amelioration = { Id: string, Nom: string, Prix: { number }, Description: string }

local Catalogue = {}

Catalogue.Masques = {
	{ Id = "Role", Nom = "Masque du rôle", Prix = 0, Couleur = Color3.new(1, 1, 1), Style = "Role" },
	{ Id = "Nuit", Nom = "Nuit noire", Prix = 1500, Couleur = Color3.fromRGB(25, 25, 30), Style = "Simple" },
	{ Id = "Renard", Nom = "Renard", Prix = 3000, Couleur = Color3.fromRGB(230, 120, 40), Style = "Oreilles" },
	{ Id = "Crane", Nom = "Crâne", Prix = 4500, Couleur = Color3.fromRGB(235, 235, 225), Style = "Crane" },
	{ Id = "Neon", Nom = "Néon cyan", Prix = 6000, Couleur = Color3.fromRGB(60, 230, 255), Style = "NeonTotal" },
	{ Id = "Clown", Nom = "Clown triste", Prix = 7500, Couleur = Color3.fromRGB(245, 245, 245), Style = "Clown" },
	{
		Id = "Or",
		Nom = "Masque en or",
		Prix = 15000,
		Couleur = Color3.fromRGB(255, 200, 60),
		Style = "Or",
		CassesRequis = 5,
	},
	{
		Id = "Fantome",
		Nom = "Fantôme",
		Prix = 0,
		Couleur = Color3.fromRGB(200, 220, 255),
		Style = "Fantome",
		CassesRequis = 3, -- et réservé à ceux qui ont réussi un casse sans aucune alerte
	},
} :: { Masque }

Catalogue.Equipements = {
	{
		Id = "Chaussures",
		Nom = "Chaussures silencieuses",
		Prix = 4000,
		Description = "Les gardes te repèrent 20 % moins vite.",
	},
	{
		Id = "Brouilleur",
		Nom = "Brouilleur de poche",
		Prix = 5000,
		Description = "Les caméras te repèrent 30 % moins vite.",
	},
	{
		Id = "Gilet",
		Nom = "Gilet rembourré",
		Prix = 6000,
		Description = "Les coups des gardes font 30 % de dégâts en moins.",
	},
	{
		Id = "Kit",
		Nom = "Kit de pro",
		Prix = 7000,
		Description = "Toutes tes actions (casser, pirater, relever...) vont 25 % plus vite.",
	},
} :: { Equipement }

Catalogue.Van = {
	{
		Id = "Blindage",
		Nom = "Blindage",
		Prix = { 5000, 10000, 20000 },
		Description = "+25 de résistance par niveau.",
	},
	{
		Id = "Moteur",
		Nom = "Moteur gonflé",
		Prix = { 4000, 9000, 18000 },
		Description = "+6 de vitesse maximale par niveau.",
	},
	{
		Id = "Pneus",
		Nom = "Pneus sport",
		Prix = { 3000, 7000, 14000 },
		Description = "Le van tourne mieux (+15 % par niveau).",
	},
} :: { Amelioration }

function Catalogue.masque(id: string): Masque?
	for _, m in Catalogue.Masques do
		if m.Id == id then
			return m
		end
	end
	return nil
end

function Catalogue.equipement(id: string): Equipement?
	for _, e in Catalogue.Equipements do
		if e.Id == id then
			return e
		end
	end
	return nil
end

function Catalogue.amelioration(id: string): Amelioration?
	for _, a in Catalogue.Van do
		if a.Id == id then
			return a
		end
	end
	return nil
end

return Catalogue
