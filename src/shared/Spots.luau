--!strict
-- Les lieux de tournage. Chaque nouveau décor donne un bonus ; refilmer au même endroit lasse le public.
-- Dehors, l'heure dorée (17 h à 20 h) embellit les images.

export type Spot = {
	Id: string,
	Nom: string,
	Emoji: string,
	Exterieur: boolean,
	Ideal: { string }, -- formats qui y sont meilleurs (+0,25 étoile)
	Indice: string, -- où le trouver
}

local LISTE: { Spot } = {
	{
		Id = "bureau",
		Nom = "Ton coin setup",
		Emoji = "🖥",
		Exterieur = false,
		Ideal = { "gaming", "tuto", "reaction" },
		Indice = "Dans ton appart",
	},
	{
		Id = "cuisine",
		Nom = "Ta cuisine",
		Emoji = "🍳",
		Exterieur = false,
		Ideal = { "cuisine" },
		Indice = "Dans ton appart",
	},
	{
		Id = "vlog_parc",
		Nom = "La fontaine du parc",
		Emoji = "⛲",
		Exterieur = true,
		Ideal = { "vlog" },
		Indice = "Parc des Tilleuls",
	},
	{
		Id = "vlog_graffiti",
		Nom = "Le mur de graffitis",
		Emoji = "🎨",
		Exterieur = true,
		Ideal = { "vlog", "short" },
		Indice = "Avenue du Parc",
	},
	{
		Id = "vlog_cafe",
		Nom = "Le Café des Créateurs",
		Emoji = "☕",
		Exterieur = false,
		Ideal = { "vlog" },
		Indice = "En bas de chez toi",
	},
	{
		Id = "vlog_basket",
		Nom = "Le terrain de basket",
		Emoji = "🏀",
		Exterieur = true,
		Ideal = { "defi24h", "short" },
		Indice = "Dans le parc",
	},
	{
		Id = "vlog_glacier",
		Nom = "Le glacier du parc",
		Emoji = "🍦",
		Exterieur = true,
		Ideal = { "vlog", "short" },
		Indice = "Au fond du parc",
	},
	{
		Id = "vlog_police",
		Nom = "Devant le commissariat",
		Emoji = "🚓",
		Exterieur = true,
		Ideal = { "vlog" },
		Indice = "Rue des Lilas, côté sud",
	},
	{
		Id = "vlog_lilas",
		Nom = "La rue des Lilas",
		Emoji = "🏡",
		Exterieur = true,
		Ideal = { "vlog", "defi24h" },
		Indice = "La rue des maisons",
	},
	{
		Id = "vlog_magasin",
		Nom = "La vitrine d'Électro Comptoir",
		Emoji = "🛒",
		Exterieur = true,
		Ideal = { "short", "vlog" },
		Indice = "En face de chez toi",
	},
	{
		Id = "vlog_concert",
		Nom = "Le concert de la place",
		Emoji = "🎤",
		Exterieur = true,
		Ideal = { "vlog", "reaction", "short" },
		Indice = "Centre-ville, les soirs de concert",
	},
	{
		Id = "vlog_marche",
		Nom = "Le marché du dimanche",
		Emoji = "🧺",
		Exterieur = true,
		Ideal = { "cuisine", "vlog" },
		Indice = "Centre-ville, le samedi",
	},
	{
		Id = "vlog_foire",
		Nom = "La fête foraine",
		Emoji = "🎡",
		Exterieur = true,
		Ideal = { "defi24h", "vlog", "short" },
		Indice = "À la plage, en été",
	},
	{
		Id = "vlog_plage",
		Nom = "La plage",
		Emoji = "🏖",
		Exterieur = true,
		Ideal = { "vlog", "asmr", "short" },
		Indice = "Prends le bus ou roule vers l'est",
	},
	{
		Id = "vlog_villas",
		Nom = "Le quartier des villas",
		Emoji = "🏰",
		Exterieur = true,
		Ideal = { "vlog", "reaction" },
		Indice = "Au bout de la rue des Lilas",
	},
	{
		Id = "studio",
		Nom = "Ton studio fond vert",
		Emoji = "🟩",
		Exterieur = false,
		Ideal = { "tuto", "reaction", "unboxing", "asmr", "short" },
		Indice = "L'ancien débarras du loft",
	},
	{
		Id = "vlog_toit",
		Nom = "Ton toit-terrasse",
		Emoji = "🌇",
		Exterieur = true,
		Ideal = { "vlog", "cuisine", "asmr" },
		Indice = "Ascenseur du loft",
	},
	{
		Id = "vlog_piscine",
		Nom = "Le bord de ta piscine",
		Emoji = "🏊",
		Exterieur = true,
		Ideal = { "vlog", "defi24h", "short" },
		Indice = "Ta villa",
	},
}

local PAR_ID: { [string]: Spot } = {}
for _, s in LISTE do
	PAR_ID[s.Id] = s
end

local Spots = {}
Spots.Liste = LISTE

function Spots.Obtenir(id: string): Spot?
	return PAR_ID[id]
end

-- "bureau", "cuisine" ou "ville"
function Spots.Genre(id: string): string
	if id == "bureau" or id == "cuisine" then
		return id
	elseif id == "studio" then
		return "bureau" -- le studio accepte les formats d'intérieur
	end
	return "ville"
end

return Spots
