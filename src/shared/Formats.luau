--!strict
-- Les formats de vidéo : Short et gaming au bureau, vlog dans les coins sympas de la ville.
-- Test de matériel, live et collab arriveront dans les lots suivants.

export type Format = {
	Id: string,
	Nom: string,
	Niveau: number,
	Heures: number, -- temps de tournage
	Energie: number,
	BesoinOrdinateur: boolean,
	MontageHeuresBase: number, -- heures de montage avec un ordinateur gamme 0, -0,5 h par gamme
	MultVues: number,
	MultArgent: number,
	MultBuzz: number,
	Titres: { string },
}

local LISTE: { Format } = {
	{
		Id = "short",
		Nom = "Short",
		Niveau = 1,
		Heures = 1,
		Energie = 15,
		BesoinOrdinateur = false,
		MontageHeuresBase = 0,
		MultVues = 0.7,
		MultArgent = 0.3,
		MultBuzz = 2,
		Titres = {
			"Ma première journée seul dans l'appart",
			"Je réagis à mon ancienne chambre",
			"3 astuces pour survivre seul",
			"Le bruit bizarre de mon frigo",
			"J'essaie la recette de ma mère",
			"Visite de mon appart (il est vide)",
			"Ce que personne ne dit sur le fait de vivre seul",
			"J'ai parlé au voisin pour la première fois",
		},
	},
	{
		Id = "vlog",
		Nom = "Vlog en ville",
		Niveau = 1,
		Heures = 1.5,
		Energie = 20,
		BesoinOrdinateur = false,
		MontageHeuresBase = 0,
		MultVues = 1.0,
		MultArgent = 0.7,
		MultBuzz = 1.6,
		Titres = {
			"Je teste le café le plus stylé du quartier",
			"Une journée au parc (il s'est passé un truc)",
			"Je demande aux voisins leur meilleur conseil",
			"Visite de ma nouvelle ville",
			"Le mur de graffitis caché du quartier",
			"J'ai suivi la police du quartier (rien ne s'est passé)",
			"Je joue au basket contre un enfant de 10 ans",
		},
	},
	{
		Id = "gaming",
		Nom = "Vidéo gaming",
		Niveau = 2,
		Heures = 2,
		Energie = 30,
		BesoinOrdinateur = true,
		MontageHeuresBase = 3,
		MultVues = 1.3,
		MultArgent = 1.2,
		MultBuzz = 1,
		Titres = {
			"Je finis Course de Pingouins sans tomber",
			"Le boss le plus dur de Donjon Carré",
			"J'ai construit une ville entière en une nuit",
			"Speedrun raté (mais drôle)",
			"Je teste le jeu le plus étrange du moment",
			"100 jours sur une île de cubes",
			"Défi : gagner sans sauter",
		},
	},
}

local PAR_ID: { [string]: Format } = {}
for _, f in LISTE do
	PAR_ID[f.Id] = f
end

local Formats = {}
Formats.Liste = LISTE

function Formats.Obtenir(id: string): Format?
	return PAR_ID[id]
end

function Formats.HeuresMontage(format: Format, gammeOrdinateur: number): number
	if format.MontageHeuresBase <= 0 then
		return 0
	end
	return math.max(0.5, format.MontageHeuresBase - 0.5 * gammeOrdinateur)
end

return Formats
