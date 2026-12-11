--!strict
-- Les créateurs de la ville (PNJ). On les croise en ville, on sympathise (parler chaque jour, leur rendre
-- un service), puis on peut tourner une collab : leur public découvre ta chaîne.

export type Createur = {
	Id: string,
	Nom: string,
	Chaine: string,
	Niche: string, -- format de prédilection
	AbonnesBase: number,
	Croissance: number, -- par jour
	Ou: string, -- où le trouver
	Service: { Texte: string, Cle: string },
	Repliques: { string }, -- de la moins à la plus amicale
	Peau: Color3,
	Haut: Color3,
	Bas: Color3,
	Cheveux: Color3,
	CheveuxLongs: boolean?,
	Casquette: Color3?,
	Lunettes: boolean?,
	Rival: boolean?, -- Kévin Buzz : le rival (dramas)
}

local RGB = Color3.fromRGB

local LISTE: { Createur } = {
	{
		Id = "nina",
		Nom = "Nina",
		Chaine = "Nina en Balade",
		Niche = "vlog",
		AbonnesBase = 3000,
		Croissance = 0.03,
		Ou = "à la fontaine du parc",
		Service = { Texte = "Filme des vlogs dans 3 lieux différents de la ville", Cle = "spots3" },
		Repliques = {
			"Salut ! Toi aussi tu filmes ? Moi je fais des vlogs de balade.",
			"Le secret d'un bon vlog, c'est de changer de décor. Les gens adorent découvrir des coins.",
			"J'ai vu ton dernier vlog ! Le cadrage était propre.",
			"On fait une balade filmée ensemble quand tu veux !",
		},
		Peau = RGB(235, 195, 160),
		Haut = RGB(250, 170, 60),
		Bas = RGB(70, 90, 140),
		Cheveux = RGB(170, 70, 40),
		CheveuxLongs = true,
	},
	{
		Id = "momo",
		Nom = "Chef Momo",
		Chaine = "Momo Cuisine",
		Niche = "cuisine",
		AbonnesBase = 9000,
		Croissance = 0.025,
		Ou = "près du glacier du parc",
		Service = { Texte = "Fais une vidéo cuisine de 4 étoiles ou plus", Cle = "cuisine4" },
		Repliques = {
			"Mmh ? Un créateur ? Montre-moi d'abord que tu sais tenir une poêle.",
			"La cuisine, c'est du rythme : on prépare tout avant de filmer.",
			"Pas mal ta dernière recette ! Un peu trop de sel, mais pas mal.",
			"Toi et moi derrière les fourneaux, ça ferait un carton !",
		},
		Peau = RGB(120, 80, 55),
		Haut = RGB(245, 245, 245),
		Bas = RGB(40, 40, 45),
		Cheveux = RGB(20, 15, 10),
		Casquette = RGB(245, 245, 245),
	},
	{
		Id = "lina",
		Nom = "Lina",
		Chaine = "Lina Pixel",
		Niche = "gaming",
		AbonnesBase = 15000,
		Croissance = 0.03,
		Ou = "à la borne d'arcade du café",
		Service = { Texte = "Fais un score de 70 ou plus à la borne d'arcade", Cle = "arcade70" },
		Repliques = {
			"Tu bloques la borne, là. Tu joues ou pas ?",
			"Le vrai gaming, c'est commenter même quand tu perds. Surtout quand tu perds.",
			"Ok, t'as des réflexes. Respect.",
			"Duo ce soir ? Je ramène ma manette.",
		},
		Peau = RGB(245, 215, 190),
		Haut = RGB(120, 70, 200),
		Bas = RGB(30, 30, 40),
		Cheveux = RGB(240, 110, 170),
		CheveuxLongs = true,
		Lunettes = true,
	},
	{
		Id = "zoe",
		Nom = "Zoé",
		Chaine = "Zoé Murmure",
		Niche = "asmr",
		AbonnesBase = 22000,
		Croissance = 0.02,
		Ou = "sur un banc tranquille du parc",
		Service = { Texte = "Achète un micro de gamme 2 ou plus", Cle = "micro2" },
		Repliques = {
			"Chut… J'écoute les oiseaux. Tu les entends ?",
			"Un bon son, c'est 80 % d'une vidéo. Les gens zappent une image moche, pas un son moche.",
			"Ton son s'améliore, je l'entends d'ici.",
			"On fait un ASMR à deux voix ? Tout doucement…",
		},
		Peau = RGB(250, 225, 205),
		Haut = RGB(200, 225, 210),
		Bas = RGB(230, 230, 235),
		Cheveux = RGB(230, 210, 160),
		CheveuxLongs = true,
	},
	{
		Id = "prof",
		Nom = "Prof Octet",
		Chaine = "Octet Explique",
		Niche = "tuto",
		AbonnesBase = 30000,
		Croissance = 0.015,
		Ou = "devant la vitrine d'Électro Comptoir",
		Service = { Texte = "Publie un tuto avec un titre honnête", Cle = "tuto_honnete" },
		Repliques = {
			"Bonjour. Sais-tu pourquoi un bon titre vaut mieux qu'un titre racoleur ? Non ? Je m'en doutais.",
			"Un tuto honnête fait des vues pendant des années. Un titre putaclic, pendant une nuit.",
			"Ton travail est sérieux. J'apprécie.",
			"Un cours en duo ? Toi tu poses les questions, moi j'explique.",
		},
		Peau = RGB(200, 160, 120),
		Haut = RGB(90, 70, 50),
		Bas = RGB(60, 60, 70),
		Cheveux = RGB(120, 120, 125),
		Lunettes = true,
	},
	{
		Id = "max",
		Nom = "Max",
		Chaine = "Max Défis",
		Niche = "defi24h",
		AbonnesBase = 48000,
		Croissance = 0.02,
		Ou = "au mur de graffitis, sur la rampe de skate",
		Service = { Texte = "Atteins une forme de 5 (barres de sport du parc)", Cle = "forme5" },
		Repliques = {
			"Yo ! T'es qui toi ? Tu tiendrais pas 2 heures dans un de mes défis.",
			"Un défi, c'est une promesse : si tu dis 24 h, tu fais 24 h.",
			"T'as pris du muscle, toi ! Ça se voit.",
			"Défi à deux ? Le perdant paie les glaces !",
		},
		Peau = RGB(160, 110, 80),
		Haut = RGB(230, 50, 50),
		Bas = RGB(30, 30, 35),
		Cheveux = RGB(25, 20, 15),
		Casquette = RGB(20, 20, 20),
	},
	{
		Id = "kevin",
		Nom = "Kévin Buzz",
		Chaine = "KÉVIN BUZZ",
		Niche = "reaction",
		AbonnesBase = 80000,
		Croissance = 0.02,
		Ou = "rue des Lilas, côté sud",
		Rival = true,
		Service = {
			Texte = "Gagne son respect : règle un drama en l'appelant, ou dépasse ses abonnés",
			Cle = "kevin_respect",
		},
		Repliques = {
			"T'es qui, toi ? Ah oui, le petit nouveau. Mignon.",
			"Tu crois que tu peux me rattraper ? Continue de rêver.",
			"Bon. Ok. T'es pas si mauvais.",
			"On fait une réaction ensemble ? Mon public va halluciner.",
		},
		Peau = RGB(230, 190, 160),
		Haut = RGB(255, 210, 0),
		Bas = RGB(20, 20, 25),
		Cheveux = RGB(250, 240, 200),
		Lunettes = true,
	},
}

local PAR_ID: { [string]: Createur } = {}
for _, c in LISTE do
	PAR_ID[c.Id] = c
end

local Createurs = {}
Createurs.Liste = LISTE
Createurs.AffiniteCollab = 4 -- affinité minimale pour une collab
Createurs.RatioAbonnes = 0.04 -- il faut au moins 4 % de leurs abonnés
Createurs.Attente = 3 -- jours entre deux collabs avec le même créateur

function Createurs.Obtenir(id: string): Createur?
	return PAR_ID[id]
end

function Createurs.Abonnes(c: Createur, jour: number, bonus: number?): number
	return math.floor(c.AbonnesBase * (1 + c.Croissance) ^ math.min(jour - 1, 120) + (bonus or 0))
end

return Createurs
