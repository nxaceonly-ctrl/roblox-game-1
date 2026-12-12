--!strict
-- Les titres (grades) du créateur. On en change en gagnant des abonnés.
-- Ils sont rangés par paliers (Bronze → Légende) : chaque palier a sa couleur et son emblème.
-- Le titre s'affiche au-dessus de la tête, dans le profil et au classement.

export type Palier = {
	Id: string,
	Nom: string,
	Couleur: Color3,
	Couleur2: Color3, -- seconde couleur du dégradé
	Icone: string,
}

export type Grade = {
	Numero: number,
	Nom: string,
	Abonnes: number,
	Palier: string,
	Phrase: string, -- dite pendant la cinématique de promotion
}

local RGB = Color3.fromRGB

local PALIERS: { [string]: Palier } = {
	bronze = {
		Id = "bronze",
		Nom = "Bronze",
		Couleur = RGB(214, 140, 84),
		Couleur2 = RGB(140, 80, 44),
		Icone = "🥉",
	},
	argent = {
		Id = "argent",
		Nom = "Argent",
		Couleur = RGB(214, 224, 240),
		Couleur2 = RGB(130, 144, 170),
		Icone = "🥈",
	},
	["or"] = {
		Id = "or",
		Nom = "Or",
		Couleur = RGB(255, 205, 70),
		Couleur2 = RGB(200, 130, 20),
		Icone = "🥇",
	},
	platine = {
		Id = "platine",
		Nom = "Platine",
		Couleur = RGB(110, 240, 220),
		Couleur2 = RGB(40, 150, 170),
		Icone = "💠",
	},
	diamant = {
		Id = "diamant",
		Nom = "Diamant",
		Couleur = RGB(120, 190, 255),
		Couleur2 = RGB(150, 90, 255),
		Icone = "💎",
	},
	legende = {
		Id = "legende",
		Nom = "Légende",
		Couleur = RGB(255, 50, 70),
		Couleur2 = RGB(120, 0, 20),
		Icone = "👑",
	},
}

local LISTE: { Grade } = {
	{ Numero = 1, Nom = "Débutant", Abonnes = 0, Palier = "bronze", Phrase = "Tout le monde commence quelque part." },
	{ Numero = 2, Nom = "Novice", Abonnes = 10, Palier = "bronze", Phrase = "Tes dix premiers abonnés. Ça compte." },
	{ Numero = 3, Nom = "Apprenti", Abonnes = 50, Palier = "bronze", Phrase = "Tu apprends vite." },
	{ Numero = 4, Nom = "Amateur", Abonnes = 150, Palier = "argent", Phrase = "Les gens commencent à revenir." },
	{ Numero = 5, Nom = "Prometteur", Abonnes = 250, Palier = "argent", Phrase = "On parle de toi dans le quartier." },
	{
		Numero = 6,
		Nom = "Créateur",
		Abonnes = 1000,
		Palier = "argent",
		Phrase = "Mille abonnés. Tu es un vrai créateur.",
	},
	{ Numero = 7, Nom = "Talent", Abonnes = 2500, Palier = "or", Phrase = "Ton style se reconnaît." },
	{ Numero = 8, Nom = "Créateur confirmé", Abonnes = 5000, Palier = "or", Phrase = "Les marques te remarquent." },
	{ Numero = 9, Nom = "Influenceur", Abonnes = 10000, Palier = "or", Phrase = "Dix mille personnes t'écoutent." },
	{ Numero = 10, Nom = "Star montante", Abonnes = 25000, Palier = "platine", Phrase = "Tu montes, et vite." },
	{ Numero = 11, Nom = "Star du web", Abonnes = 50000, Palier = "platine", Phrase = "On te reconnaît dans la rue." },
	{ Numero = 12, Nom = "Vedette", Abonnes = 100000, Palier = "platine", Phrase = "Cent mille. Le bouton d'argent." },
	{ Numero = 13, Nom = "Célébrité", Abonnes = 250000, Palier = "diamant", Phrase = "Ta vie devient publique." },
	{ Numero = 14, Nom = "Icône", Abonnes = 500000, Palier = "diamant", Phrase = "Tu inspires une génération." },
	{ Numero = 15, Nom = "Phénomène", Abonnes = 1000000, Palier = "diamant", Phrase = "Un million. Le bouton d'or." },
	{ Numero = 16, Nom = "Légende", Abonnes = 2500000, Palier = "legende", Phrase = "Ton nom restera." },
	{ Numero = 17, Nom = "Mythe vivant", Abonnes = 5000000, Palier = "legende", Phrase = "On raconte ton histoire." },
	{
		Numero = 18,
		Nom = "Créateur ultime",
		Abonnes = 10000000,
		Palier = "legende",
		Phrase = "Le sommet. Personne au-dessus.",
	},
}

local Grades = {}

Grades.Liste = LISTE
Grades.Paliers = PALIERS
Grades.Max = #LISTE

-- Les classements mondiaux (un OrderedDataStore chacun)
export type Tableau = { Cle: string, Nom: string, Court: string, Icone: string, Unite: string, Ecran: boolean }
Grades.Classements = {
	{ Cle = "abonnes", Nom = "Abonnés", Court = "Abonnés", Icone = "👥", Unite = "abonnés", Ecran = true },
	{ Cle = "vues", Nom = "Vues totales", Court = "Vues", Icone = "👁", Unite = "vues", Ecran = true },
	{
		Cle = "semaine",
		Nom = "Cette semaine",
		Court = "Semaine",
		Icone = "🔥",
		Unite = "vues cette semaine",
		Ecran = true,
	},
	{
		Cle = "videosem",
		Nom = "Vidéo de la semaine",
		Court = "Top vidéo",
		Icone = "🏆",
		Unite = "vues sur une vidéo de la semaine",
		Ecran = true,
	},
	{
		Cle = "jour",
		Nom = "Progression du jour",
		Court = "Du jour",
		Icone = "🚀",
		Unite = "abonnés gagnés aujourd'hui",
		Ecran = true,
	},
	{
		Cle = "video",
		Nom = "Meilleure vidéo",
		Court = "Record",
		Icone = "🎬",
		Unite = "vues sur une vidéo",
		Ecran = true,
	},
	{ Cle = "fortune", Nom = "Fortune", Court = "Fortune", Icone = "💰", Unite = "€", Ecran = true },
	{ Cle = "amis", Nom = "Entre amis", Court = "Amis", Icone = "👫", Unite = "abonnés", Ecran = false },
} :: { Tableau }

-- Classements affichés sur l'écran géant du Hall of Fame
Grades.Ecran = {} :: { Tableau }
for _, t in Grades.Classements do
	if t.Ecran then
		table.insert(Grades.Ecran, t)
	end
end

function Grades.Pour(abonnes: number): Grade
	local actuel = LISTE[1]
	for _, g in LISTE do
		if abonnes >= g.Abonnes then
			actuel = g
		end
	end
	return actuel
end

function Grades.Palier(grade: Grade): Palier
	return PALIERS[grade.Palier]
end

function Grades.Suivant(numero: number): Grade?
	return LISTE[numero + 1]
end

-- Progression vers le titre suivant, de 0 à 1
function Grades.Progression(abonnes: number): number
	local actuel = Grades.Pour(abonnes)
	local suivant = Grades.Suivant(actuel.Numero)
	if not suivant then
		return 1
	end
	return math.clamp((abonnes - actuel.Abonnes) / (suivant.Abonnes - actuel.Abonnes), 0, 1)
end

-- 15000 → « 15 000 »
function Grades.Nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

-- 12 500 → « 12,5 k » ; 3 400 000 → « 3,4 M »
function Grades.Court(x: number): string
	x = math.floor(x)
	local function f(v: number, s: string): string
		local t = string.format("%.1f", v):gsub("%.0$", ""):gsub("%.", ",")
		return t .. s
	end
	if x >= 1e9 then
		return f(x / 1e9, " Md")
	elseif x >= 1e6 then
		return f(x / 1e6, " M")
	elseif x >= 1e4 then
		return f(x / 1e3, " k")
	end
	local s = tostring(x)
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

return Grades
