--!strict
-- Lot 5 : business et fun. Les données partagées : sponsors (marques inventées), merch,
-- événements surprises, histoire en chapitres, succès, récompense du jour, cérémonie,
-- défis de la semaine et objets exclusifs.

local Carriere = {}

-- ---------------------------------------------------------------- sponsors (marques fictives)

export type Sponsor = {
	Id: string,
	Nom: string,
	Emoji: string,
	Produit: string,
	Formats: { string }, -- formats où le placement passe bien
	Niveau: number,
	ParVideo: number, -- payé par vidéo sponsorisée
	Prime: number, -- prime quand le contrat est rempli
	Videos: number, -- vidéos demandées
	Jours: number, -- délai
	Douteux: boolean?, -- produit louche : beaucoup d'argent mais la confiance chute
}

Carriere.Sponsors = {
	{
		Id = "boost",
		Nom = "Boost'Up",
		Emoji = "🥤",
		Produit = "une boisson énergisante",
		Formats = { "gaming", "defi24h", "vlog" },
		Niveau = 2,
		ParVideo = 40,
		Prime = 80,
		Videos = 2,
		Jours = 4,
	},
	{
		Id = "croustix",
		Nom = "Croustix",
		Emoji = "🍟",
		Produit = "des chips au goût bizarre",
		Formats = { "reaction", "cuisine", "unboxing" },
		Niveau = 2,
		ParVideo = 35,
		Prime = 70,
		Videos = 2,
		Jours = 4,
	},
	{
		Id = "pixelpad",
		Nom = "PixelPad",
		Emoji = "🎮",
		Produit = "une manette sans fil",
		Formats = { "gaming", "unboxing", "tuto" },
		Niveau = 3,
		ParVideo = 90,
		Prime = 200,
		Videos = 3,
		Jours = 6,
	},
	{
		Id = "nuage",
		Nom = "Nuage+",
		Emoji = "☁",
		Produit = "un stockage en ligne",
		Formats = { "tuto", "vlog", "gaming" },
		Niveau = 4,
		ParVideo = 160,
		Prime = 400,
		Videos = 3,
		Jours = 6,
	},
	{
		Id = "lumina",
		Nom = "Lumina Skin",
		Emoji = "🧴",
		Produit = "une crème pour la peau",
		Formats = { "asmr", "vlog", "short" },
		Niveau = 4,
		ParVideo = 140,
		Prime = 350,
		Videos = 3,
		Jours = 6,
	},
	{
		Id = "vroum",
		Nom = "Vroum Auto",
		Emoji = "🚗",
		Produit = "une citadine électrique",
		Formats = { "vlog", "defi24h", "roomtour" },
		Niveau = 6,
		ParVideo = 600,
		Prime = 2000,
		Videos = 3,
		Jours = 7,
	},
	{
		Id = "cryptomax",
		Nom = "CryptoMax",
		Emoji = "🪙",
		Produit = "une appli de « placement miracle »",
		Formats = { "tuto", "short", "reaction" },
		Niveau = 3,
		ParVideo = 300,
		Prime = 600,
		Videos = 2,
		Jours = 5,
		Douteux = true,
	},
} :: { Sponsor }

function Carriere.Sponsor(id: string): Sponsor?
	for _, s in Carriere.Sponsors do
		if s.Id == id then
			return s
		end
	end
	return nil
end

-- ---------------------------------------------------------------- merch

export type Produit = { Id: string, Nom: string, Emoji: string, CoutUnite: number, PrixConseille: number, Niveau: number }

Carriere.Produits = {
	{ Id = "tshirt", Nom = "T-shirt", Emoji = "👕", CoutUnite = 6, PrixConseille = 20, Niveau = 3 },
	{ Id = "hoodie", Nom = "Sweat à capuche", Emoji = "🧥", CoutUnite = 14, PrixConseille = 45, Niveau = 3 },
	{ Id = "casquette", Nom = "Casquette", Emoji = "🧢", CoutUnite = 5, PrixConseille = 18, Niveau = 3 },
	{ Id = "mug", Nom = "Mug", Emoji = "☕", CoutUnite = 3, PrixConseille = 12, Niveau = 3 },
	{ Id = "gourde", Nom = "Gourde", Emoji = "🧃", CoutUnite = 5, PrixConseille = 16, Niveau = 5 },
	{ Id = "peluche", Nom = "Peluche mascotte", Emoji = "🧸", CoutUnite = 9, PrixConseille = 30, Niveau = 6 },
} :: { Produit }

Carriere.NomsMarque =
	{ "ZÉRO LIMITE", "PIXEL GANG", "NUIT BLANCHE", "TEAM VIRAL", "LES INCROYABLES", "BRUT DE CHAÎNE" }
Carriere.CouleursMerch = {
	{ Id = "noir", Nom = "Noir", Couleur = Color3.fromRGB(25, 25, 28) },
	{ Id = "blanc", Nom = "Blanc", Couleur = Color3.fromRGB(240, 240, 240) },
	{ Id = "rouge", Nom = "Rouge", Couleur = Color3.fromRGB(220, 40, 60) },
	{ Id = "violet", Nom = "Violet", Couleur = Color3.fromRGB(139, 108, 255) },
	{ Id = "turquoise", Nom = "Turquoise", Couleur = Color3.fromRGB(46, 211, 183) },
}

function Carriere.Produit(id: string): Produit?
	for _, x in Carriere.Produits do
		if x.Id == id then
			return x
		end
	end
	return nil
end

-- ---------------------------------------------------------------- événements surprises

export type Surprise = {
	Id: string,
	Titre: string,
	Texte: string,
	Options: { string },
	Niveau: number,
}

Carriere.Surprises = {
	{
		Id = "repartage",
		Titre = "📲 Une star te repartage !",
		Texte = "Une grosse créatrice a partagé ta dernière vidéo dans ses stories. Ton compteur s'affole !",
		Options = { "La remercier publiquement", "Faire comme si de rien n'était" },
		Niveau = 2,
	},
	{
		Id = "panne",
		Titre = "📡 Panne d'Internet",
		Texte = "La box est morte. Pas de vidéo au bureau ni de live aujourd'hui… sauf si tu paies le dépanneur express (60 €).",
		Options = { "Payer le dépanneur (60 €)", "Tourner dehors aujourd'hui" },
		Niveau = 1,
	},
	{
		Id = "journaliste",
		Titre = "🎙 Un journaliste t'appelle",
		Texte = "Le journal de la ville veut faire ton portrait. Il te demande : « Le secret de ton succès ? »",
		Options = {
			"« Le travail, tous les jours. »",
			"« Mes abonnés, ils sont incroyables. »",
			"« Franchement ? La chance. »",
		},
		Niveau = 3,
	},
	{
		Id = "copie",
		Titre = "😠 On a copié ta vidéo !",
		Texte = "Une chaîne a re-uploadé ta vidéo sans te citer. Elle fait plus de vues que toi.",
		Options = { "Signaler la copie", "Faire une vidéo pour en parler", "Laisser tomber" },
		Niveau = 3,
	},
	{
		Id = "fuite",
		Titre = "💧 Fuite d'eau chez toi",
		Texte = "Le plombier doit passer : 80 €. Sinon, ton setup risque de prendre l'eau.",
		Options = { "Appeler le plombier (80 €)", "Mettre une bassine et prier" },
		Niveau = 1,
	},
	{
		Id = "tele",
		Titre = "📺 Invitation à la télé !",
		Texte = "La matinale de la télé t'invite en direct, tout de suite. Ça prend 3 h et un peu d'énergie, mais tout le pays va te voir.",
		Options = { "Y aller (3 h, -15 énergie)", "Refuser poliment" },
		Niveau = 5,
	},
	{
		Id = "colis",
		Titre = "📦 Un colis mystère",
		Texte = "Un abonné t'a envoyé un colis avec un mot : « Ouvre-le en vidéo ! »",
		Options = { "L'ouvrir avec les fans (inspiration +2)", "L'ouvrir tranquille" },
		Niveau = 2,
	},
} :: { Surprise }

-- ---------------------------------------------------------------- histoire en chapitres

export type Objectif = { Texte: string, Cle: string, Valeur: number }
export type Chapitre = {
	Numero: number,
	Titre: string,
	Intro: string, -- message reçu au début du chapitre
	Objectifs: { Objectif },
	Recompense: number,
	Fin: string, -- message à la fin du chapitre
}

Carriere.Chapitres = {
	{
		Numero = 1,
		Titre = "Les premiers pas",
		Intro = "Maman : « Alors, cette première vidéo ? Papa a installé l'appli pour te suivre ! »",
		Objectifs = {
			{ Texte = "Publier 3 vidéos", Cle = "videos", Valeur = 3 },
			{ Texte = "Atteindre 10 abonnés", Cle = "abonnes", Valeur = 10 },
			{ Texte = "Acheter quelque chose chez Électro Comptoir", Cle = "achats", Valeur = 1 },
		},
		Recompense = 100,
		Fin = "Papa : « 10 abonnés ! C'est 10 de plus que moi. Bravo mon grand. »",
	},
	{
		Numero = 2,
		Titre = "Se faire un nom",
		Intro = "Inès (du café) : « Tout le quartier parle de toi. Il paraît qu'il y a d'autres créateurs en ville… »",
		Objectifs = {
			{ Texte = "Atteindre 250 abonnés", Cle = "abonnes", Valeur = 250 },
			{ Texte = "Faire une collab", Cle = "collabs", Valeur = 1 },
			{ Texte = "Faire un live", Cle = "lives", Valeur = 1 },
		},
		Recompense = 300,
		Fin = "Maman : « On t'a vu en live ! Papa a écrit dans le chat mais il a mis des majuscules partout. »",
	},
	{
		Numero = 3,
		Titre = "Créateur à plein temps",
		Intro = "Marco : « Tu bosses encore à ma caisse ? Avec tes vues, tu pourrais vivre de ta chaîne, non ? »",
		Objectifs = {
			{ Texte = "Atteindre 1 000 abonnés", Cle = "abonnes", Valeur = 1000 },
			{ Texte = "Signer un contrat de sponsor", Cle = "contrats", Valeur = 1 },
			{ Texte = "Avoir 2 000 € d'un coup", Cle = "argent", Valeur = 2000 },
		},
		Recompense = 800,
		Fin = "Papa : « Un sponsor ! On a acheté la boisson. Elle est horrible, mais on est fiers. »",
	},
	{
		Numero = 4,
		Titre = "Une marque à ton nom",
		Intro = "Sam (un inconnu) : « Salut ! Je suis manager. Tes fans veulent porter tes couleurs : lance ton merch ! »",
		Objectifs = {
			{ Texte = "Atteindre 10 000 abonnés", Cle = "abonnes", Valeur = 10000 },
			{ Texte = "Lancer ta marque de merch", Cle = "merch", Valeur = 1 },
			{ Texte = "Vendre 50 articles", Cle = "ventes", Valeur = 50 },
		},
		Recompense = 3000,
		Fin = "Maman : « On porte ton sweat sur la plage. Les gens nous demandent où on l'a eu ! »",
	},
	{
		Numero = 5,
		Titre = "La star de la ville",
		Intro = "La mairie : « Vous êtes invité(e) à la cérémonie des Pépites d'Or, à la fin de la saison. »",
		Objectifs = {
			{ Texte = "Atteindre 100 000 abonnés", Cle = "abonnes", Valeur = 100000 },
			{ Texte = "Gagner une Pépite d'Or", Cle = "pepites", Valeur = 1 },
			{ Texte = "Habiter la villa", Cle = "villa", Valeur = 1 },
		},
		Recompense = 15000,
		Fin = "Papa : « Une villa ?! On peut venir ? Ah non, on est au soleil. On garde l'idée. »",
	},
	{
		Numero = 6,
		Titre = "La légende",
		Intro = "Un message sans nom : « Continue. Quelqu'un t'attend au bout du chemin. »",
		Objectifs = {
			{ Texte = "Atteindre 1 000 000 d'abonnés", Cle = "abonnes", Valeur = 1000000 },
			{ Texte = "Recevoir le bouton d'or", Cle = "or", Valeur = 1 },
			{ Texte = "Débloquer 25 succès", Cle = "succes", Valeur = 25 },
		},
		Recompense = 50000,
		Fin = "… : « 1 million. On t'a toujours regardé. Plus que 9 millions et on se revoit. »",
	},
	{
		Numero = 7,
		Titre = "De zéro à 10 millions",
		Intro = "Le chemin final : 10 millions d'abonnés. On dit qu'au bout, il y a une surprise.",
		Objectifs = {
			{ Texte = "Atteindre 10 000 000 d'abonnés", Cle = "abonnes", Valeur = 10000000 },
		},
		Recompense = 0,
		Fin = "",
	},
	-- ---- Saison 2 de l'histoire : après les 10 millions (idée 33)
	{
		Numero = 8,
		Titre = "Saison 2 · Le producteur",
		Intro = "Sam (manager) : « 10 millions. Et maintenant ? On construit quelque chose de plus grand que toi : une boîte de prod. »",
		Objectifs = {
			{ Texte = "Signer 2 talents dans ta boîte de prod", Cle = "talents", Valeur = 2 },
			{ Texte = "Qu'un talent passe 10 000 abonnés", Cle = "talent_10000", Valeur = 1 },
		},
		Recompense = 100000,
		Fin = "Maman : « Tu fais grandir les autres maintenant. Ça, c'est la vraie réussite. »",
	},
	{
		Numero = 9,
		Titre = "Saison 2 · Chasseur de scoops",
		Intro = "Inès (du café) : « Il se passe toujours un truc en ville. Les gens veulent le voir sur TA chaîne en premier. »",
		Objectifs = {
			{ Texte = "Filmer 5 scoops en ville", Cle = "scoops", Valeur = 5 },
			{ Texte = "Avoir une réputation de 75 ou plus", Cle = "reputation", Valeur = 75 },
		},
		Recompense = 120000,
		Fin = "Papa : « On t'a vu au journal télé ! Enfin, ta vidéo passait au journal. Pareil. »",
	},
	{
		Numero = 10,
		Titre = "Saison 2 · Entre créateurs",
		Intro = "Nina : « Les créateurs de la ville ont un jeu : se lancer des défis. Tu joues ? »",
		Objectifs = {
			{ Texte = "Relever 5 défis de créateurs", Cle = "defiscrea", Valeur = 5 },
			{ Texte = "Atteindre 15 000 000 d'abonnés", Cle = "abonnes", Valeur = 15000000 },
		},
		Recompense = 150000,
		Fin = "Nina : « Tu es officiellement le/la boss des défis. On organise un tournoi l'an prochain ! »",
	},
	{
		Numero = 11,
		Titre = "Saison 2 · Toute l'année",
		Intro = "La mairie : « La ville vous propose d'animer ses fêtes de saison. Toute la ville regarde ! »",
		Objectifs = {
			{ Texte = "Terminer un événement de saison (Noël, Halloween…)", Cle = "saisons", Valeur = 1 },
			{ Texte = "Atteindre 20 000 000 d'abonnés", Cle = "abonnes", Valeur = 20000000 },
		},
		Recompense = 200000,
		Fin = "La mairie : « Merci pour cette fête inoubliable. Votre nom est gravé sur la place. »",
	},
	{
		Numero = 12,
		Titre = "Saison 2 · Le vieux rival",
		Intro = "Kévin Buzz : « … On peut parler ? Sans caméra, pour une fois. »",
		Objectifs = {
			{ Texte = "Te réconcilier avec Kévin Buzz", Cle = "paix", Valeur = 1 },
			{ Texte = "Faire 8 collabs au total", Cle = "collabs", Valeur = 8 },
			{ Texte = "Atteindre 30 000 000 d'abonnés", Cle = "abonnes", Valeur = 30000000 },
		},
		Recompense = 300000,
		Fin = "Kévin Buzz : « Respect. Vraiment. Bon… on refait une collab ? Mais c'est moi qui choisis la musique. »",
	},
	{
		Numero = 13,
		Titre = "Saison 2 · L'héritage",
		Intro = "Un message sans nom : « Tu te souviens de l'appart vide, le premier jour ? Regarde où tu en es. »",
		Objectifs = {
			{ Texte = "Qu'un de tes talents passe 1 000 000 d'abonnés", Cle = "talent_1000000", Valeur = 1 },
			{ Texte = "Atteindre 50 000 000 d'abonnés", Cle = "abonnes", Valeur = 50000000 },
		},
		Recompense = 500000,
		Fin = "Maman et Papa : « On a gardé ta première lettre. On la relit souvent. On est fiers de toi. »",
	},
} :: { Chapitre }

-- ---------------------------------------------------------------- succès

export type Succes = { Id: string, Nom: string, Emoji: string, Texte: string, Cle: string, Valeur: number }

Carriere.Succes = {
	{ Id = "v1", Nom = "Action !", Emoji = "🎬", Texte = "Publier ta première vidéo", Cle = "videos", Valeur = 1 },
	{ Id = "v25", Nom = "Régulier", Emoji = "📅", Texte = "Publier 25 vidéos", Cle = "videos", Valeur = 25 },
	{
		Id = "v100",
		Nom = "Machine à vidéos",
		Emoji = "🏭",
		Texte = "Publier 100 vidéos",
		Cle = "videos",
		Valeur = 100,
	},
	{
		Id = "a100",
		Nom = "Une salle de classe",
		Emoji = "🧑‍🏫",
		Texte = "100 abonnés",
		Cle = "abonnes",
		Valeur = 100,
	},
	{ Id = "a1k", Nom = "Un petit village", Emoji = "🏘", Texte = "1 000 abonnés", Cle = "abonnes", Valeur = 1000 },
	{ Id = "a10k", Nom = "Un stade", Emoji = "🏟", Texte = "10 000 abonnés", Cle = "abonnes", Valeur = 10000 },
	{
		Id = "a100k",
		Nom = "Une grande ville",
		Emoji = "🌆",
		Texte = "100 000 abonnés",
		Cle = "abonnes",
		Valeur = 100000,
	},
	{ Id = "a1m", Nom = "Un pays", Emoji = "🗺", Texte = "1 000 000 d'abonnés", Cle = "abonnes", Valeur = 1000000 },
	{ Id = "buzz", Nom = "Ça buzze !", Emoji = "🔥", Texte = "Faire buzzer une vidéo", Cle = "buzz", Valeur = 1 },
	{
		Id = "fail",
		Nom = "Accident heureux",
		Emoji = "😂",
		Texte = "Une vidéo ratée devient un mème",
		Cle = "memes",
		Valeur = 1,
	},
	{
		Id = "cinq",
		Nom = "Chef-d'œuvre",
		Emoji = "⭐",
		Texte = "Faire une vidéo 5 étoiles",
		Cle = "etoiles5",
		Valeur = 1,
	},
	{ Id = "live10", Nom = "En direct !", Emoji = "🔴", Texte = "Faire 10 lives", Cle = "lives", Valeur = 10 },
	{
		Id = "collab3",
		Nom = "Esprit d'équipe",
		Emoji = "🤝",
		Texte = "Faire 3 collabs",
		Cle = "collabs",
		Valeur = 3,
	},
	{
		Id = "selfie20",
		Nom = "Star de la rue",
		Emoji = "📸",
		Texte = "Faire 20 selfies avec des fans",
		Cle = "selfies",
		Valeur = 20,
	},
	{ Id = "meetup", Nom = "La foule", Emoji = "👥", Texte = "Organiser un meet-up", Cle = "meetups", Valeur = 1 },
	{
		Id = "top1",
		Nom = "Numéro un",
		Emoji = "🥇",
		Texte = "Être n°1 du classement de la ville",
		Cle = "rang1",
		Valeur = 1,
	},
	{
		Id = "drame",
		Nom = "Paix des braves",
		Emoji = "🕊",
		Texte = "Te réconcilier avec Kévin Buzz",
		Cle = "paix",
		Valeur = 1,
	},
	{
		Id = "plage",
		Nom = "Les pieds dans le sable",
		Emoji = "🏖",
		Texte = "Aller à la plage",
		Cle = "plage",
		Valeur = 1,
	},
	{ Id = "animal", Nom = "Meilleur ami", Emoji = "🐾", Texte = "Adopter un animal", Cle = "animal", Valeur = 1 },
	{
		Id = "vehicule",
		Nom = "En route",
		Emoji = "🛵",
		Texte = "Acheter un véhicule",
		Cle = "vehicules",
		Valeur = 1,
	},
	{
		Id = "livret",
		Nom = "Fourmi",
		Emoji = "🐜",
		Texte = "Avoir 1 000 € sur le livret",
		Cle = "livret",
		Valeur = 1000,
	},
	{
		Id = "toit",
		Nom = "Tout là-haut",
		Emoji = "🌇",
		Texte = "Acheter le toit-terrasse",
		Cle = "toit",
		Valeur = 1,
	},
	{ Id = "villa", Nom = "La belle vie", Emoji = "🏰", Texte = "Habiter la villa", Cle = "villa", Valeur = 1 },
	{
		Id = "theme",
		Nom = "Décorateur",
		Emoji = "🎨",
		Texte = "Posséder 4 thèmes de setup",
		Cle = "themes",
		Valeur = 4,
	},
	{
		Id = "skills",
		Nom = "Expert",
		Emoji = "✨",
		Texte = "Apprendre 6 compétences",
		Cle = "competences",
		Valeur = 6,
	},
	{
		Id = "equipe",
		Nom = "Patron",
		Emoji = "💼",
		Texte = "Avoir 3 employés en même temps",
		Cle = "employes",
		Valeur = 3,
	},
	{
		Id = "sponsor",
		Nom = "Partenariat",
		Emoji = "🤝",
		Texte = "Remplir un contrat de sponsor",
		Cle = "sponsors",
		Valeur = 1,
	},
	{ Id = "merch", Nom = "Ma marque", Emoji = "👕", Texte = "Lancer ton merch", Cle = "merch", Valeur = 1 },
	{
		Id = "ventes500",
		Nom = "Rupture de stock",
		Emoji = "📦",
		Texte = "Vendre 500 articles de merch",
		Cle = "ventes",
		Valeur = 500,
	},
	{
		Id = "pepite",
		Nom = "Pépite d'Or",
		Emoji = "🏅",
		Texte = "Gagner une Pépite d'Or",
		Cle = "pepites",
		Valeur = 1,
	},
	{
		Id = "serie7",
		Nom = "Fidèle au poste",
		Emoji = "🗓",
		Texte = "Se connecter 7 jours de suite",
		Cle = "connexion",
		Valeur = 7,
	},
	{
		Id = "hebdo",
		Nom = "Semaine parfaite",
		Emoji = "🏆",
		Texte = "Réussir les 3 défis d'une semaine",
		Cle = "semaines",
		Valeur = 1,
	},
	{ Id = "fin", Nom = "À la maison", Emoji = "❤", Texte = "Retrouver tes parents", Cle = "fin", Valeur = 1 },
} :: { Succes }

-- ---------------------------------------------------------------- récompense du jour (vraie journée)

Carriere.RecompensesJour =
	{
		{ Texte = "50 €", Argent = 50 },
		{ Texte = "+1 inspiration", Inspiration = 1 },
		{ Texte = "100 €", Argent = 100 },
		{ Texte = "+2 inspiration", Inspiration = 2 },
		{ Texte = "200 €", Argent = 200 },
		{ Texte = "+25 énergie", Energie = 25 },
		{ Texte = "🎁 Cadeau exclusif + 500 €", Argent = 500, Exclusif = true },
	} :: { { Texte: string, Argent: number?, Inspiration: number?, Energie: number?, Exclusif: boolean? } }

-- ---------------------------------------------------------------- objets exclusifs

export type Exclusif = { Id: string, Nom: string, Emoji: string, Texte: string }

Carriere.Exclusifs = {
	{
		Id = "theme_hebdo",
		Nom = "Thème « Aurore »",
		Emoji = "🌌",
		Texte = "Un thème de setup vert-violet qui ondule.",
	},
	{
		Id = "neon_nom",
		Nom = "Néon à ton nom",
		Emoji = "💡",
		Texte = "Ton pseudo en néon derrière toi en vidéo (+0,1 ★).",
	},
	{ Id = "casquette_or", Nom = "Casquette dorée", Emoji = "🧢", Texte = "Une casquette en or, rien que ça." },
	{ Id = "tapis_rouge", Nom = "Tapis rouge", Emoji = "🟥", Texte = "Un tapis de star devant ton bureau." },
	{ Id = "statue", Nom = "Statue de toi", Emoji = "🗿", Texte = "Une petite statue de toi sur le bureau." },
} :: { Exclusif }

-- ---------------------------------------------------------------- défis de la semaine

export type DefiSemaine = { Id: string, Texte: string, Cle: string, Objectif: number, AbonnesMin: number? }

Carriere.DefisSemaine = {
	{ Id = "s_videos", Texte = "Publier 8 vidéos", Cle = "videos", Objectif = 8 },
	{ Id = "s_etoiles", Texte = "Faire 3 vidéos 4 étoiles ou plus", Cle = "etoiles4", Objectif = 3 },
	{ Id = "s_formats", Texte = "Tourner une vidéo en tendance 3 fois", Cle = "tendance", Objectif = 3 },
	{ Id = "s_vlogs", Texte = "Tourner 4 vlogs en ville", Cle = "vlog", Objectif = 4 },
	{ Id = "s_boulot", Texte = "Faire 3 petits boulots", Cle = "travail", Objectif = 3 },
	{ Id = "s_live", Texte = "Faire 2 lives", Cle = "live", Objectif = 2, AbonnesMin = 60 },
	{ Id = "s_selfies", Texte = "Faire 6 selfies avec des fans", Cle = "selfies", Objectif = 6, AbonnesMin = 150 },
	{ Id = "s_reponses", Texte = "Répondre à 10 commentaires", Cle = "reponses", Objectif = 10, AbonnesMin = 10 },
	{ Id = "s_sport", Texte = "Faire 4 séances de sport", Cle = "sport", Objectif = 4 },
	{ Id = "s_idees", Texte = "Trouver 10 idées en ville", Cle = "idees", Objectif = 10 },
	{ Id = "s_sponsor", Texte = "Publier 2 vidéos sponsorisées", Cle = "sponso", Objectif = 2, AbonnesMin = 250 },
} :: { DefiSemaine }

-- ---------------------------------------------------------------- cérémonie des Pépites d'Or

Carriere.Categories = {
	{ Id = "revelation", Nom = "Révélation de l'année", Critere = "abonnes" },
	{ Id = "qualite", Nom = "Meilleure qualité", Critere = "etoiles" },
	{ Id = "communaute", Nom = "Prix du public", Critere = "confiance" },
}
Carriere.DureeSaison = 28 -- une cérémonie tous les 28 jours (4 saisons météo)

return Carriere
