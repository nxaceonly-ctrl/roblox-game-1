--!strict
-- Les paliers de déblocage. Depuis la v1.4, niveaux et titres ne font plus qu'un seul système :
-- le joueur ne voit que son TITRE (Grades). Certains titres débloquent du contenu : ce sont les
-- 10 « paliers » ci-dessous (le numéro sert seulement au code, pour comparer).

local Grades = require(script.Parent.Grades)

export type Niveau = {
	Numero: number,
	Abonnes: number,
	Titre: string, -- nom du titre qui débloque ce palier
	Grade: number, -- numéro du titre (Grades)
	Debloque: string,
}

-- palier → titre qui le débloque, et ce qu'il débloque
local PALIERS: { { Grade: number, Debloque: string } } = {
	{ Grade = 1, Debloque = "Shorts, petit boulot, magasin de base" },
	{ Grade = 3, Debloque = "Vidéos gaming, matériel gamme 2, le centre-ville" },
	{ Grade = 5, Debloque = "Plus de déco, la plage et la fête foraine" },
	{ Grade = 6, Debloque = "Matériel gamme 3" },
	{ Grade = 8, Debloque = "Caméra 4K, micro à bras, le quartier des villas" },
	{ Grade = 9, Debloque = "Déco premium" },
	{ Grade = 10, Debloque = "Matériel gamme 4" },
	{ Grade = 11, Debloque = "Station de montage" },
	{ Grade = 12, Debloque = "Studio insonorisé" },
	{ Grade = 15, Debloque = "Le trophée en or" },
}

local LISTE: { Niveau } = {}
for i, p in PALIERS do
	local g = Grades.Liste[p.Grade]
	LISTE[i] = { Numero = i, Abonnes = g.Abonnes, Titre = g.Nom, Grade = g.Numero, Debloque = p.Debloque }
end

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

-- Le titre à atteindre pour un palier, pour les messages : « Prometteur » (avec l'icône du palier)
function Niveaux.Nom(numero: number): string
	local n = LISTE[math.clamp(numero, 1, #LISTE)]
	local g = Grades.Liste[n.Grade]
	return `{Grades.Paliers[g.Palier].Icone} {g.Nom}`
end

-- Ce que débloque un titre (nil s'il ne débloque rien)
function Niveaux.DebloquePar(grade: number): string?
	for _, n in LISTE do
		if n.Grade == grade then
			return n.Debloque
		end
	end
	return nil
end

-- Progression vers le prochain TITRE, de 0 à 1 (la barre du haut de l'écran)
function Niveaux.Progression(abonnes: number): number
	return Grades.Progression(abonnes)
end

return Niveaux
