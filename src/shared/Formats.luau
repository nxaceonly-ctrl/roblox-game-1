--!strict
-- Les formats de vidéo. Chaque format a ses lieux de tournage, ses mini-jeux, sa musique idéale,
-- ce qui marche en miniature, et trois réserves de titres : honnêtes, accrocheurs et putaclic.

export type Ton = "honnete" | "accrocheur" | "putaclic"

export type Format = {
	Id: string,
	Nom: string,
	Emoji: string,
	Description: string,
	Niveau: number,
	Heures: number, -- temps de tournage
	Energie: number, -- énergie dépensée (négatif = ça repose)
	Cout: number, -- argent dépensé (ingrédients…)
	BesoinOrdinateur: boolean,
	MicroMin: number?, -- gamme de micro minimale
	HeureMax: number?, -- dernière heure de départ possible (défi 24 h)
	Lieux: { string }, -- "bureau", "cuisine", "ville"
	MontageHeuresBase: number, -- heures de montage avec un ordinateur gamme 0, -0,5 h par gamme
	MultVues: number,
	MultArgent: number,
	MultBuzz: number,
	Durable: boolean?, -- les vues baissent moins vite (tutos)
	Jeux: { string }, -- mini-jeux de tournage possibles
	Manches: number?, -- nombre de mini-jeux d'affilée (défi 24 h : 2)
	Musique: string, -- musique idéale au montage
	Visages: { string }, -- expressions qui marchent en miniature
	FondCalme: boolean?, -- la miniature doit rester douce (ASMR)
	Mots: { string }, -- textes proposés pour la miniature
	NomsSeries: { string },
	Titres: { honnete: { string }, accrocheur: { string }, putaclic: { string } },
}

local LISTE: { Format } = {
	{
		Id = "short",
		Nom = "Short",
		Emoji = "📱",
		Description = "Une minute, vertical, efficace. Peu de vues mais beaucoup de chances de buzzer.",
		Niveau = 1,
		Heures = 1,
		Energie = 15,
		Cout = 0,
		BesoinOrdinateur = false,
		Lieux = { "bureau", "ville" },
		MontageHeuresBase = 0,
		MultVues = 0.7,
		MultArgent = 0.3,
		MultBuzz = 2,
		Jeux = { "bulles", "chat", "cadrage", "memoire" },
		Musique = "drole",
		Visages = { "rire", "choque" },
		Mots = { "ATTENDS…", "POV", "1 MIN" },
		NomsSeries = { "Seul dans l'appart", "Une minute de ma vie", "Les galères du jour" },
		Titres = {
			honnete = {
				"Ma première journée seul dans l'appart",
				"3 astuces pour survivre seul",
				"J'essaie la recette de ma mère",
				"Visite de mon appart (il est vide)",
			},
			accrocheur = {
				"Ce que personne ne dit sur le fait de vivre seul",
				"Le bruit bizarre de mon frigo",
				"J'ai parlé au voisin pour la première fois",
				"POV : tes parents partent au soleil",
			},
			putaclic = {
				"MON APPART EST HANTÉ ?! (preuve en vidéo)",
				"Mes parents m'ont ABANDONNÉ (pas clickbait)",
				"J'ai trouvé un truc ILLÉGAL dans ma cave",
				"Ne regarde PAS cette vidéo à 3 h du matin",
			},
		},
	},
	{
		Id = "vlog",
		Nom = "Vlog en ville",
		Emoji = "🎒",
		Description = "Tu te filmes au téléphone dans les coins sympas de la ville. Chaque nouveau décor plaît.",
		Niveau = 1,
		Heures = 1.5,
		Energie = 20,
		Cout = 0,
		BesoinOrdinateur = false,
		Lieux = { "ville" },
		MontageHeuresBase = 0,
		MultVues = 1.0,
		MultArgent = 0.7,
		MultBuzz = 1.6,
		Jeux = { "cadrage", "chat", "bulles" },
		Musique = "chill",
		Visages = { "cool", "rire" },
		Mots = { "MA VILLE", "SPOT SECRET", "VLOG" },
		NomsSeries = { "Les secrets du quartier", "Ma ville en 10 spots", "Balade du dimanche" },
		Titres = {
			honnete = {
				"Une journée tranquille dans mon quartier",
				"Visite de ma nouvelle ville",
				"Je demande aux voisins leur meilleur conseil",
				"Je joue au basket contre un enfant de 10 ans",
			},
			accrocheur = {
				"Le spot caché que personne ne connaît",
				"Une journée au parc (il s'est passé un truc)",
				"J'ai suivi la police du quartier (rien ne s'est passé)",
				"Je teste le café le plus stylé du quartier",
			},
			putaclic = {
				"J'ai été ARRÊTÉ par la police ?! (vlog)",
				"Ce quartier cache un SECRET TERRIFIANT",
				"On m'a VOLÉ en plein vlog !!",
				"Le parc est INTERDIT la nuit… voici pourquoi",
			},
		},
	},
	{
		Id = "cuisine",
		Nom = "Cuisine",
		Emoji = "🍳",
		Description = "Une recette filmée dans ta cuisine. Ingrédients : 8 €. Le public adore les ratés.",
		Niveau = 1,
		Heures = 1.5,
		Energie = 15,
		Cout = 8,
		BesoinOrdinateur = false,
		Lieux = { "cuisine" },
		MontageHeuresBase = 0,
		MultVues = 0.9,
		MultArgent = 0.8,
		MultBuzz = 1.3,
		Jeux = { "memoire", "timing", "bulles" },
		Musique = "chill",
		Visages = { "rire", "cool" },
		Mots = { "FAIT MAISON", "3 €", "RATÉ ?" },
		NomsSeries = { "La cuisine de survie", "Recettes à 5 €", "Je cuisine comme maman" },
		Titres = {
			honnete = {
				"Des pâtes au pesto maison, version étudiant",
				"La recette de crêpes de ma mère",
				"Un repas complet pour 5 €",
				"Je cuisine avec ce qui reste dans le frigo",
			},
			accrocheur = {
				"Le croque-monsieur parfait existe (et il est simple)",
				"Je refais le plat du café d'en bas",
				"3 recettes que tout le monde rate",
				"J'ai cuisiné pour mes voisins",
			},
			putaclic = {
				"J'ai failli BRÛLER l'appart (recette ratée)",
				"Cette recette est INTERDITE dans 12 pays",
				"Les chefs DÉTESTENT cette astuce",
				"J'ai mangé la chose la plus BIZARRE du monde",
			},
		},
	},
	{
		Id = "unboxing",
		Nom = "Unboxing",
		Emoji = "📦",
		Description = "Tu ouvres et testes ce que tu viens de recevoir. Il faut un carton ouvert hier ou aujourd'hui.",
		Niveau = 2,
		Heures = 1,
		Energie = 15,
		Cout = 0,
		BesoinOrdinateur = false,
		Lieux = { "bureau" },
		MontageHeuresBase = 1,
		MultVues = 1.1,
		MultArgent = 1.0,
		MultBuzz = 1.2,
		Jeux = { "bulles", "cadrage", "chat" },
		Musique = "epique",
		Visages = { "choque", "cool" },
		Mots = { "ÇA VAUT LE COUP ?", "NOUVEAU !", "TEST" },
		NomsSeries = { "J'améliore mon setup", "Ça vaut le prix ?", "Unboxing du vendredi" },
		Titres = {
			honnete = {
				"J'ouvre mon nouveau matériel",
				"Mon avis honnête après une journée",
				"Ça vaut vraiment le prix ?",
				"Mon setup s'améliore enfin",
			},
			accrocheur = {
				"Je ne m'attendais pas à ça en l'ouvrant",
				"J'ai tout misé sur ce carton",
				"Le meilleur achat de ma vie ?",
				"Unboxing : la surprise à la fin",
			},
			putaclic = {
				"J'ai reçu un colis MYSTÈRE (il y avait QUOI ?!)",
				"ARNAQUE ?! J'ouvre le colis devant vous",
				"Le carton le plus CHER de ma vie (je regrette)",
				"Ne commande JAMAIS ça au magasin d'en face",
			},
		},
	},
	{
		Id = "gaming",
		Nom = "Vidéo gaming",
		Emoji = "🎮",
		Description = "Tu joues et tu commentes. Il faut un ordinateur. Un grand écran aide.",
		Niveau = 2,
		Heures = 2,
		Energie = 30,
		Cout = 0,
		BesoinOrdinateur = true,
		Lieux = { "bureau" },
		MontageHeuresBase = 3,
		MultVues = 1.3,
		MultArgent = 1.2,
		MultBuzz = 1,
		Jeux = { "esquive", "rythme", "memoire" },
		Musique = "epique",
		Visages = { "choque", "cool" },
		Mots = { "IMPOSSIBLE", "RECORD", "100 JOURS" },
		NomsSeries = { "100 jours sur une île de cubes", "Le donjon sans fin", "Speedrun raté" },
		Titres = {
			honnete = {
				"Je finis Course de Pingouins sans tomber",
				"Le boss le plus dur de Donjon Carré",
				"Je teste le jeu le plus étrange du moment",
				"Partie détente sur Ferme Pixel",
			},
			accrocheur = {
				"J'ai construit une ville entière en une nuit",
				"Speedrun raté (mais drôle)",
				"Défi : gagner sans sauter",
				"100 jours sur une île de cubes",
			},
			putaclic = {
				"J'ai CASSÉ le jeu (les devs sont furieux)",
				"Ce bug m'a rendu RICHE en 5 minutes",
				"Le joueur le plus NUL du monde (c'est moi)",
				"J'ai trouvé la fin SECRÈTE que personne n'a vue",
			},
		},
	},
	{
		Id = "reaction",
		Nom = "Réaction",
		Emoji = "😮",
		Description = "Tu réagis aux vidéos du moment. Le sujet du jour compte double. Il faut un ordinateur.",
		Niveau = 2,
		Heures = 1.5,
		Energie = 20,
		Cout = 0,
		BesoinOrdinateur = true,
		Lieux = { "bureau" },
		MontageHeuresBase = 1.5,
		MultVues = 1.2,
		MultArgent = 0.9,
		MultBuzz = 1.2,
		Jeux = { "chat", "memoire", "bulles" },
		Musique = "drole",
		Visages = { "choque", "rire" },
		Mots = { "JE RÉAGIS", "NON…", "WTF ?!" },
		NomsSeries = { "Je réagis à vos vidéos", "Le pire d'Internet", "Réaction du lundi" },
		Titres = {
			honnete = {
				"Je réagis à vos premières vidéos",
				"Je découvre les vidéos du moment",
				"Je réagis aux créateurs de ma ville",
				"Je regarde mes vieilles vidéos (gênant)",
			},
			accrocheur = {
				"Les vidéos les plus bizarres de la semaine",
				"Je n'aurais pas dû regarder ça",
				"Je réagis à la vidéo dont tout le monde parle",
				"Essaie de ne pas rire (impossible)",
			},
			putaclic = {
				"Cette vidéo va être SUPPRIMÉE (regardez vite)",
				"Je réagis au plus gros SCANDALE de la ville",
				"J'ai PLEURÉ en regardant ça…",
				"Il a VRAIMENT fait ça en live ?!",
			},
		},
	},
	{
		Id = "tuto",
		Nom = "Tuto",
		Emoji = "🧠",
		Description = "Tu expliques quelque chose. Peu de vues au début, mais elles durent très longtemps.",
		Niveau = 3,
		Heures = 2,
		Energie = 25,
		Cout = 0,
		BesoinOrdinateur = true,
		Lieux = { "bureau" },
		MontageHeuresBase = 2,
		MultVues = 0.8,
		MultArgent = 1.4,
		MultBuzz = 0.6,
		Durable = true,
		Jeux = { "memoire", "timing", "cadrage" },
		Musique = "chill",
		Visages = { "serieux", "cool" },
		Mots = { "FACILE", "EN 5 MIN", "ÉTAPE PAR ÉTAPE" },
		NomsSeries = { "Débuter sur Internet", "Les bases du montage", "Astuces de créateur" },
		Titres = {
			honnete = {
				"Comment bien éclairer ses vidéos",
				"Débuter le montage, étape par étape",
				"Comment j'organise mes journées de créateur",
				"Bien régler son micro en 5 minutes",
			},
			accrocheur = {
				"L'astuce qui a changé mes vidéos",
				"5 erreurs que font tous les débutants",
				"Comment j'ai eu mes 1 000 premiers abonnés",
				"Le secret des bonnes miniatures",
			},
			putaclic = {
				"Devenir CÉLÈBRE en 24 h (méthode secrète)",
				"Gagne 1 000 € par jour avec ton téléphone",
				"Ils te MENTENT sur les algorithmes",
				"L'astuce que les gros créateurs CACHENT",
			},
		},
	},
	{
		Id = "asmr",
		Nom = "ASMR",
		Emoji = "🎧",
		Description = "Chuchotements et petits bruits. Ça repose (+10 énergie). Il faut un micro de gamme 2.",
		Niveau = 3,
		Heures = 1.5,
		Energie = -10,
		Cout = 0,
		BesoinOrdinateur = false,
		MicroMin = 2,
		Lieux = { "bureau" },
		MontageHeuresBase = 1,
		MultVues = 1.0,
		MultArgent = 1.1,
		MultBuzz = 0.8,
		Jeux = { "rythme", "timing", "memoire" },
		Musique = "aucune",
		Visages = { "neutre", "aucun" },
		FondCalme = true,
		Mots = { "chut…", "dors bien", "" },
		NomsSeries = { "Les sons de l'appart", "Dodo en 10 minutes", "Pluie et chuchotements" },
		Titres = {
			honnete = {
				"ASMR : les bruits de mon bureau",
				"Chuchotements pour bien dormir",
				"Le son de la pluie sur la verrière",
				"ASMR : je range mon setup",
			},
			accrocheur = {
				"Tu vas t'endormir en 5 minutes",
				"Le son le plus satisfaisant du monde",
				"ASMR pour les nuits sans sommeil",
				"Des frissons garantis",
			},
			putaclic = {
				"Cet ASMR est INTERDIT aux moins de 12 ans",
				"99 % des gens S'ENDORMENT avant la fin",
				"Le son qui a CASSÉ mon micro",
				"J'ai entendu une VOIX dans l'enregistrement…",
			},
		},
	},
	{
		Id = "defi24h",
		Nom = "Défi 24 h",
		Emoji = "⏱",
		Description = "Un gros défi en deux manches. Ça prend 6 h, à commencer avant 14 h. Énorme potentiel de buzz.",
		Niveau = 4,
		Heures = 6,
		Energie = 50,
		Cout = 15,
		BesoinOrdinateur = false,
		HeureMax = 14,
		Lieux = { "bureau", "ville" },
		MontageHeuresBase = 2,
		MultVues = 1.8,
		MultArgent = 1.3,
		MultBuzz = 2.5,
		Jeux = { "esquive", "rythme", "timing", "memoire", "chat" },
		Manches = 2,
		Musique = "epique",
		Visages = { "choque", "rire" },
		Mots = { "24 H", "DÉFI", "J'AI CRAQUÉ" },
		NomsSeries = { "Les défis impossibles", "24 h pour…", "Je dis oui à tout" },
		Titres = {
			honnete = {
				"24 h sans téléphone",
				"24 h à ne manger que des glaces",
				"Je dis oui à tout pendant une journée",
				"24 h dans mon setup sans sortir",
			},
			accrocheur = {
				"24 h pour gagner 100 € en ville",
				"Le défi qui a mal tourné",
				"Je laisse mes abonnés choisir ma journée",
				"24 h dans le parc (j'ai craqué)",
			},
			putaclic = {
				"24 H ENFERMÉ DANS MA CAVE (c'était horrible)",
				"J'ai survécu 24 h dans un magasin LA NUIT",
				"24 h sans DORMIR (je finis à l'hôpital ?)",
				"Ce défi aurait pu MAL FINIR…",
			},
		},
	},
	{
		Id = "roomtour",
		Nom = "Room tour",
		Emoji = "🏠",
		Description = "Tu fais visiter ta maison. Plus elle est belle (note de la maison), plus ça plaît. Encore mieux après une nouveauté.",
		Niveau = 3,
		Heures = 1.5,
		Energie = 15,
		Cout = 0,
		BesoinOrdinateur = true,
		Lieux = { "bureau" },
		MontageHeuresBase = 1.5,
		MultVues = 1.1,
		MultArgent = 1,
		MultBuzz = 0.9,
		Jeux = { "cadrage", "bulles" },
		Musique = "chill",
		Visages = { "cool", "choque" },
		Mots = { "MA MAISON", "ROOM TOUR", "AVANT / APRÈS" },
		NomsSeries = { "Ma maison de créateur", "Avant / après" },
		Titres = {
			honnete = {
				"Room tour : je vous montre où je vis",
				"Visite de mon setup et de mon appart",
				"Ma déco, pièce par pièce",
			},
			accrocheur = {
				"J'ai transformé mon appart (avant / après)",
				"Mon setup de rêve est ENFIN fini",
				"Vous ne reconnaîtrez pas ma maison",
			},
			putaclic = {
				"Ma maison à 10 MILLIONS (visite secrète)",
				"J'ai une pièce SECRÈTE chez moi",
				"Ce qu'il y a VRAIMENT chez un créateur",
			},
		},
	},
}

local PAR_ID: { [string]: Format } = {}
for _, f in LISTE do
	PAR_ID[f.Id] = f
end

local Formats = {}
Formats.Liste = LISTE

-- Effets du ton du titre : vues, abonnés, pouces rouges, confiance du public
Formats.Tons = {
	honnete = { Nom = "Honnête", Vues = 1.0, Abonnes = 1.15, Pouces = 1, Confiance = 2 },
	accrocheur = { Nom = "Accrocheur", Vues = 1.25, Abonnes = 1.0, Pouces = 2, Confiance = 0 },
	putaclic = { Nom = "Putaclic", Vues = 1.6, Abonnes = 0.6, Pouces = 7, Confiance = -5 },
} :: { [string]: { Nom: string, Vues: number, Abonnes: number, Pouces: number, Confiance: number } }

Formats.Musiques = {
	{ Id = "chill", Nom = "Chill" },
	{ Id = "epique", Nom = "Épique" },
	{ Id = "drole", Nom = "Drôle" },
	{ Id = "aucune", Nom = "Sans musique" },
}

function Formats.Obtenir(id: string): Format?
	return PAR_ID[id]
end

function Formats.HeuresMontage(format: Format, gammeOrdinateur: number): number
	if format.MontageHeuresBase <= 0 then
		return 0
	end
	return math.max(0.5, format.MontageHeuresBase - 0.5 * gammeOrdinateur)
end

function Formats.Titre(format: Format, ton: string, graine: number): string
	local liste = (format.Titres :: any)[ton] or format.Titres.honnete
	return liste[(graine % #liste) + 1]
end

-- ---------------------------------------------------------------- rythme et rétention (idée 35)
-- Au montage, on choisit le rythme des coupes. Chaque format a son rythme idéal.
Formats.Rythmes = {
	{ Id = "pose", Nom = "Posé", Emoji = "🐢", Texte = "Plans longs, on prend le temps d'expliquer." },
	{ Id = "dynamique", Nom = "Dynamique", Emoji = "🎬", Texte = "Une coupe toutes les 3 secondes, ça bouge." },
	{ Id = "rapide", Nom = "Ultra-rapide", Emoji = "⚡", Texte = "Jump cuts, zooms, zéro temps mort." },
}
Formats.RythmeIdeal = {
	short = "rapide",
	vlog = "dynamique",
	cuisine = "dynamique",
	unboxing = "dynamique",
	gaming = "rapide",
	reaction = "rapide",
	tuto = "pose",
	asmr = "pose",
	defi24h = "dynamique",
	roomtour = "pose",
} :: { [string]: string }

-- Rétention : part moyenne de la vidéo regardée (0,15 à 0,95). Calculée pareil côté client
-- (aperçu de la courbe au montage) et côté serveur (vues).
function Formats.Retention(
	formatId: string,
	montage: number,
	rythme: string?,
	musiqueOk: boolean,
	tournage: number
): number
	local ideal = Formats.RythmeIdeal[formatId] or "dynamique"
	local r = 0.2 + 0.35 * montage + 0.15 * tournage
	if rythme == ideal then
		r += 0.2
	elseif rythme == "dynamique" or ideal == "dynamique" then
		r += 0.08 -- à côté, mais pas l'opposé
	end
	if musiqueOk then
		r += 0.08
	end
	return math.clamp(r, 0.15, 0.95)
end

-- Courbe de rétention (10 points, de 100 % au début à la fin de la vidéo)
function Formats.Courbe(retention: number): { number }
	local pts = {}
	for i = 0, 9 do
		local x = i / 9
		-- décroissance rapide au début (l'accroche), puis plus douce ; aire ≈ rétention
		local k = math.clamp((1 - retention) * 3.2, 0.2, 3)
		table.insert(pts, math.clamp(math.exp(-k * x) * (1 - 0.15 * x), 0.03, 1))
	end
	return pts
end

-- ---------------------------------------------------------------- heure de publication (idée 27)
-- Le public n'est pas devant son écran à toute heure.
export type Creneau = { De: number, A: number, Mult: number, Nom: string }
Formats.Creneaux = {
	{ De = 0, A = 7, Mult = 0.75, Nom = "en pleine nuit" },
	{ De = 7, A = 12, Mult = 0.9, Nom = "le matin" },
	{ De = 12, A = 14, Mult = 1.05, Nom = "à la pause déj" },
	{ De = 14, A = 17, Mult = 0.95, Nom = "l'après-midi" },
	{ De = 17, A = 21, Mult = 1.2, Nom = "en prime time" },
	{ De = 21, A = 24, Mult = 1.0, Nom = "le soir" },
} :: { Creneau }

function Formats.Creneau(heure: number): Creneau
	local h = heure % 24
	for _, c in Formats.Creneaux do
		if h >= c.De and h < c.A then
			return c
		end
	end
	return Formats.Creneaux[1]
end

-- Les formats ont leur public : les Shorts marchent tard, les tutos le matin…
Formats.HeureFavorite = {
	short = 22,
	vlog = 18,
	cuisine = 12,
	unboxing = 18,
	gaming = 20,
	reaction = 19,
	tuto = 9,
	asmr = 23,
	defi24h = 18,
	roomtour = 15,
} :: { [string]: number }

function Formats.MultHeure(formatId: string, heure: number): (number, string)
	local c = Formats.Creneau(heure)
	local m = c.Mult
	local fav = Formats.HeureFavorite[formatId]
	if fav then
		local ecart = math.abs(((heure - fav + 12) % 24) - 12)
		if ecart <= 1.5 then
			m += 0.1
		end
	end
	return m, c.Nom
end

return Formats
