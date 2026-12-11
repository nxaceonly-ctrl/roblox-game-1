--!strict
-- Saisons et météo. Une saison dure 7 jours (printemps, été, automne, hiver, puis on recommence).
-- La météo de chaque jour est tirée à l'avance : le téléphone peut donc afficher les prévisions.

export type Temps = "soleil" | "nuages" | "pluie" | "orage" | "neige" | "brouillard"

local Meteo = {}

Meteo.Saisons = { "Printemps", "Été", "Automne", "Hiver" }
Meteo.Emojis = {
	soleil = "☀",
	nuages = "⛅",
	pluie = "🌧",
	orage = "⛈",
	neige = "❄",
	brouillard = "🌫",
} :: { [string]: string }
Meteo.Noms = {
	soleil = "Grand soleil",
	nuages = "Nuageux",
	pluie = "Pluie",
	orage = "Orage",
	neige = "Neige",
	brouillard = "Brouillard",
} :: { [string]: string }

-- probabilités par saison
local TIRAGES: { [string]: { { any } } } = {
	Printemps = { { "soleil", 0.45 }, { "nuages", 0.3 }, { "pluie", 0.25 } },
	["Été"] = { { "soleil", 0.65 }, { "nuages", 0.15 }, { "orage", 0.2 } },
	Automne = { { "nuages", 0.35 }, { "pluie", 0.35 }, { "brouillard", 0.2 }, { "soleil", 0.1 } },
	Hiver = { { "neige", 0.4 }, { "nuages", 0.3 }, { "soleil", 0.15 }, { "brouillard", 0.15 } },
}

function Meteo.Saison(jour: number): string
	return Meteo.Saisons[math.floor((jour - 1) / 7) % 4 + 1]
end

-- jour dans la saison (1 à 7)
function Meteo.JourSaison(jour: number): number
	return (jour - 1) % 7 + 1
end

function Meteo.DuJour(jour: number): Temps
	if jour <= 2 then
		return "soleil" -- un beau début de partie
	end
	local r = Random.new(jour * 4231 + 7):NextNumber()
	local cumul = 0
	for _, t in TIRAGES[Meteo.Saison(jour)] do
		cumul += t[2]
		if r <= cumul then
			return t[1]
		end
	end
	return "nuages"
end

function Meteo.Dehors(temps: string): boolean
	return temps == "soleil" or temps == "nuages"
end

-- Effet du temps sur un tournage (étoiles en plus ou en moins, et la phrase qui l'explique)
function Meteo.Effet(jour: number, formatId: string, exterieur: boolean): (number, string?)
	local t = Meteo.DuJour(jour)
	if formatId == "asmr" and (t == "pluie" or t == "orage") then
		return 0.5, "🌧 Le bruit de la pluie, parfait pour l'ASMR : +0,5 étoile"
	end
	if not exterieur then
		return 0, nil
	end
	if t == "neige" then
		return 0.5, "❄ Images sous la neige : +0,5 étoile"
	elseif t == "orage" then
		return -0.5, "⛈ L'orage gâche les images : -0,5 étoile"
	elseif t == "pluie" then
		return -0.25, "🌧 Il pleut sur l'objectif : -0,25 étoile"
	elseif t == "brouillard" then
		return 0.25, "🌫 Ambiance brouillard mystérieuse : +0,25 étoile"
	elseif t == "soleil" and Meteo.Saison(jour) == "Été" then
		return 0.25, "☀ Lumière d'été : +0,25 étoile"
	end
	return 0, nil
end

-- Les événements de la ville
export type Evenement = { Id: string, Nom: string, Emoji: string, Lieu: string, Heures: string }
Meteo.Evenements = {
	marche = {
		Id = "marche",
		Nom = "Marché du samedi",
		Emoji = "🧺",
		Lieu = "Grande Place (centre-ville)",
		Heures = "8 h - 14 h",
	},
	concert = {
		Id = "concert",
		Nom = "Concert sur la Grande Place",
		Emoji = "🎸",
		Lieu = "Grande Place (centre-ville)",
		Heures = "19 h - 24 h",
	},
	foire = {
		Id = "foire",
		Nom = "Fête foraine",
		Emoji = "🎡",
		Lieu = "Près de la plage",
		Heures = "toute la journée",
	},
} :: { [string]: Evenement }

function Meteo.EvenementsDuJour(jour: number): { string }
	local liste = {}
	if jour % 7 == 6 then
		table.insert(liste, "marche")
	end
	if jour % 5 == 3 then
		table.insert(liste, "concert")
	end
	if Meteo.Saison(jour) == "Été" then
		table.insert(liste, "foire")
	end
	return liste
end

function Meteo.Actif(jour: number, id: string): boolean
	return table.find(Meteo.EvenementsDuJour(jour), id) ~= nil
end

return Meteo
