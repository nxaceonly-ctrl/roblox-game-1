--!strict
-- Les lieux de casse qu'on peut choisir au QG (tableau des cibles).
-- Le bâtiment de chaque lieu est construit par src/server/Batiments/<Id>.luau.

export type Lieu = {
	Id: string,
	Nom: string,
	Difficulte: number, -- étoiles, pour l'affichage
	Resume: string,
	Couleur: Color3,
}

local Lieux = {}

Lieux.Liste = {
	{
		Id = "Bijouterie",
		Nom = "Bijouterie Éclat",
		Difficulte = 1,
		Resume = "Vitrines et petit coffre. Le casse pour apprendre.",
		Couleur = Color3.fromRGB(255, 210, 120),
	},
	{
		Id = "Banque",
		Nom = "Banque du Port",
		Difficulte = 3,
		Resume = "Caisses des guichets, puis salle forte à PERCER (la perceuse se bloque).",
		Couleur = Color3.fromRGB(120, 200, 255),
	},
	{
		Id = "Musee",
		Nom = "Musée des Beaux-Arts",
		Difficulte = 3,
		Resume = "LASERS à couper, grands tableaux à porter À DEUX.",
		Couleur = Color3.fromRGB(230, 230, 255),
	},
	{
		Id = "Casino",
		Nom = "Casino Lune d'Or",
		Difficulte = 4,
		Resume = "Beaucoup de clients. Jackpot des machines = diversion pour les gardes.",
		Couleur = Color3.fromRGB(255, 120, 200),
	},
	{
		Id = "Train",
		Nom = "Train blindé",
		Difficulte = 4,
		Resume = "Wagon blindé plein de lingots. Le train REPART à l'heure !",
		Couleur = Color3.fromRGB(255, 170, 60),
	},
} :: { Lieu }

function Lieux.trouver(id: string): Lieu
	for _, l in Lieux.Liste do
		if l.Id == id then
			return l
		end
	end
	return Lieux.Liste[1]
end

return Lieux
