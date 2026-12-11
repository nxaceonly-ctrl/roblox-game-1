--!strict
-- Les 10 niveaux de créateur. On monte de niveau avec les abonnés.

export type Niveau = {
	Numero: number,
	Abonnes: number,
	Titre: string,
	Debloque: string,
}

local LISTE: { Niveau } = {
	{ Numero = 1, Abonnes = 0, Titre = "Débutant", Debloque = "Shorts, petit boulot, magasin de base" },
	{ Numero = 2, Abonnes = 50, Titre = "Curieux", Debloque = "Vidéos gaming, matériel gamme 2, le centre-ville" },
	{ Numero = 3, Abonnes = 250, Titre = "Prometteur", Debloque = "Plus de déco, la plage et la fête foraine" },
	{ Numero = 4, Abonnes = 1000, Titre = "Créateur", Debloque = "Matériel gamme 3" },
	{ Numero = 5, Abonnes = 5000, Titre = "Confirmé", Debloque = "Caméra 4K, micro à bras, le quartier des villas" },
	{ Numero = 6, Abonnes = 10000, Titre = "Reconnu", Debloque = "Déco premium" },
	{ Numero = 7, Abonnes = 25000, Titre = "Influent", Debloque = "Matériel gamme 4" },
	{ Numero = 8, Abonnes = 50000, Titre = "Célèbre", Debloque = "Station de montage" },
	{ Numero = 9, Abonnes = 100000, Titre = "Star locale", Debloque = "Studio insonorisé" },
	{ Numero = 10, Abonnes = 1000000, Titre = "Légende", Debloque = "Le trophée en or" },
}

local Niveaux = {}

Niveaux.Liste = LISTE
Niveaux.Max = #LISTE

function Niveaux.Pour(abonnes: number): Niveau
	local actuel = LISTE[1]
	for _, niveau in LISTE do
		if abonnes >= niveau.Abonnes then
			actuel = niveau
		end
	end
	return actuel
end

function Niveaux.Suivant(numero: number): Niveau?
	return LISTE[numero + 1]
end

-- Progression entre le niveau actuel et le suivant, de 0 à 1
function Niveaux.Progression(abonnes: number): number
	local actuel = Niveaux.Pour(abonnes)
	local suivant = Niveaux.Suivant(actuel.Numero)
	if not suivant then
		return 1
	end
	return math.clamp((abonnes - actuel.Abonnes) / (suivant.Abonnes - actuel.Abonnes), 0, 1)
end

return Niveaux
