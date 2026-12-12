--!strict
-- La boutique Robux : argent, VIP, packs youtubeur, boosts temporaires, objets à usage unique,
-- offres du jour, style (cosmétiques) et pass permanents.
--
-- COMMENT LA BRANCHER (une seule fois, sur le Creator Hub) :
--   1. Publie le jeu, puis va sur create.roblox.com > ton expérience > Monétisation.
--   2. « Produits de développeur » : crée un produit par entrée de Produits.Developpeur,
--      avec le prix indiqué (Robux), puis copie son Id dans le champ Id ci-dessous.
--   3. « Passes » : crée un pass par entrée de Produits.Pass, mets-le en vente au prix
--      indiqué, puis copie son Id dans le champ Id ci-dessous.
-- Tant qu'un Id vaut 0, l'article s'affiche « Bientôt » et ne peut pas être acheté.
--
-- Prix de référence (site Roblox, 2026) : 500 Robux ≈ 5,99 €, 1 000 ≈ 11,99 €, 2 000 ≈ 23,99 €.
-- Les packs d'argent visent donc à peu près 5 €, 10 €, 25 €, 50 € et 100 €.
-- Règles Roblox : aucun article au contenu aléatoire, aucun prix en vraie monnaie affiché dans le jeu.

export type Developpeur = {
	Cle: string,
	Id: number,
	Robux: number,
	Nom: string,
	Description: string,
	Icone: string,
	Onglet: string, -- argent, pack, temp, conso, offre
	Argent: number?,
	Bonus: number?, -- % offert en plus (affiché sur la carte)
	Etiquette: string?, -- « POPULAIRE », « MEILLEURE OFFRE »…
	Objets: { string }?, -- objets du magasin livrés tout de suite (ou remboursés s'ils sont déjà là)
	Theme: string?, -- thème de setup offert
	Viral: number?, -- vidéos boostées par l'algorithme
	Idees: number?, -- vidéos avec l'inspiration au maximum (+1 étoile)
	Temp: { [string]: number }?, -- boosts temporaires : type → nombre de nuits
	Unique: boolean?, -- ne s'achète qu'une fois
	Groupe: string?, -- articles uniques qui comptent comme un seul (le starter en promo et à plein tarif)
	Limite: string?, -- « debut » : 72 premières heures ; « starter » : 24 premières heures ; « apres_starter » : ensuite
	PrixBarre: number?, -- prix normal affiché barré (promo)
	Contenu: { string }?, -- lignes affichées sur la carte
	Pour: { number }?, -- offres du jour : paliers de titre concernés { min, max } (voir Niveaux)
	Souvenir: string?, -- souvenir de saison gardé (packs de saison)
}

export type Pass = {
	Cle: string,
	Id: number,
	Robux: number,
	Nom: string,
	Description: string,
	Avantages: { string },
	Icone: string,
	Couleur: Color3,
	Onglet: string, -- vip, style, pass
	RangVip: number?,
}

local RGB = Color3.fromRGB

local Produits = {}

-- Les onglets de la boutique, dans l'ordre
Produits.Onglets = {
	{ Cle = "une", Nom = "À la une", Icone = "⭐" },
	{ Cle = "argent", Nom = "Argent", Icone = "💰" },
	{ Cle = "vip", Nom = "VIP", Icone = "👑" },
	{ Cle = "pack", Nom = "Packs youtubeur", Icone = "🎒" },
	{ Cle = "temp", Nom = "Boosts", Icone = "⏳" },
	{ Cle = "conso", Nom = "Coups de pouce", Icone = "⚡" },
	{ Cle = "style", Nom = "Style", Icone = "✨" },
	{ Cle = "pass", Nom = "Pass", Icone = "🔓" },
}

-- Boosts temporaires (en nuits de jeu)
Produits.Temporaires = {
	argent = { Nom = "Argent ×2", Icone = "💸" },
	abonnes = { Nom = "Abonnés ×2", Icone = "👥" },
	vues = { Nom = "Vues +50 %", Icone = "👁" },
} :: { [string]: { Nom: string, Icone: string } }

Produits.Developpeur = {
	-- ---------------------------------------------------------------- argent
	{
		Cle = "argent_1",
		Id = 0,
		Robux = 400,
		Nom = "Petit coup de pouce",
		Description = "De quoi t'offrir un vrai PC de bureau et un micro.",
		Icone = "💵",
		Onglet = "argent",
		Argent = 2500,
	},
	{
		Cle = "argent_2",
		Id = 0,
		Robux = 800,
		Nom = "Liasse de billets",
		Description = "Un setup gamme 3 complet, sans attendre.",
		Icone = "💰",
		Onglet = "argent",
		Argent = 5500,
		Bonus = 10,
	},
	{
		Cle = "argent_3",
		Id = 0,
		Robux = 2000,
		Nom = "Mallette du créateur",
		Description = "La caméra cinéma ou la station de montage tout de suite.",
		Icone = "💼",
		Onglet = "argent",
		Argent = 15000,
		Bonus = 20,
		Etiquette = "POPULAIRE",
	},
	{
		Cle = "argent_4",
		Id = 0,
		Robux = 4000,
		Nom = "Coffre-fort",
		Description = "Le toit-terrasse, le studio insonorisé et tout le matériel.",
		Icone = "🔐",
		Onglet = "argent",
		Argent = 32000,
		Bonus = 28,
	},
	{
		Cle = "argent_5",
		Id = 0,
		Robux = 8000,
		Nom = "Fortune de star",
		Description = "Assez pour la villa. Vis comme une légende dès maintenant.",
		Icone = "🏦",
		Onglet = "argent",
		Argent = 70000,
		Bonus = 40,
		Etiquette = "MEILLEURE OFFRE",
	},

	-- ---------------------------------------------------------------- packs youtubeur
	-- Pack Starter : DEUX produits à créer sur le Creator Hub (un produit a un prix fixe).
	-- Pendant les 24 premières heures du joueur, on montre celui à 3 Robux (100 barré),
	-- ensuite celui à 100 Robux. Les deux comptent comme un seul achat (Groupe = "starter").
	{
		Cle = "starter_promo",
		Id = 0,
		Robux = 3,
		Nom = "Pack Starter",
		Description = "Offre nouveaux créateurs : -97 % pendant tes 24 premières heures !",
		Icone = "⭐",
		Onglet = "pack",
		Etiquette = "-97 %",
		Objets = { "micro_usb", "anneau_led" },
		Argent = 500,
		Viral = 1,
		Idees = 1,
		Unique = true,
		Groupe = "starter",
		Limite = "starter",
		PrixBarre = 100,
		Contenu = { "Micro USB et anneau LED", "+500 €", "1 vidéo boostée 🚀 · 1 vidéo inspirée 💡" },
	},
	{
		Cle = "starter",
		Id = 0,
		Robux = 100,
		Nom = "Pack Starter",
		Description = "Le petit coup de pouce pour bien démarrer ta chaîne.",
		Icone = "⭐",
		Onglet = "pack",
		Objets = { "micro_usb", "anneau_led" },
		Argent = 500,
		Viral = 1,
		Idees = 1,
		Unique = true,
		Groupe = "starter",
		Limite = "apres_starter",
		Contenu = { "Micro USB et anneau LED", "+500 €", "1 vidéo boostée 🚀 · 1 vidéo inspirée 💡" },
	},
	{
		Cle = "pack_debut",
		Id = 0,
		Robux = 149,
		Nom = "Pack Premier Pas",
		Description = "L'offre de bienvenue : seulement pendant tes 3 premiers jours.",
		Icone = "🎁",
		Onglet = "pack",
		Etiquette = "BIENVENUE",
		Objets = { "webcam_hd", "micro_usb", "anneau_led", "un_ecran" },
		Argent = 1000,
		Viral = 3,
		Unique = true,
		Limite = "debut",
		Contenu = { "Webcam HD, micro USB, anneau LED, écran", "+1 000 €", "3 vidéos boostées 🚀" },
	},
	{
		Cle = "pack_gamer",
		Id = 0,
		Robux = 599,
		Nom = "Pack Gamer",
		Description = "Tout pour lancer ta chaîne gaming.",
		Icone = "🎮",
		Onglet = "pack",
		Objets = { "pc_gamer", "deux_ecrans", "panneaux_led" },
		Theme = "gamer",
		Argent = 2000,
		Unique = true,
		Contenu = { "PC gamer, deux écrans, panneaux LED", "Thème Gamer RGB", "+2 000 €" },
	},
	{
		Cle = "pack_vlog",
		Id = 0,
		Robux = 599,
		Nom = "Pack Vlogueur",
		Description = "Filme la ville comme un pro.",
		Icone = "🎥",
		Onglet = "pack",
		Objets = { "camera_4k", "drone_mini", "micro_bras" },
		Theme = "cosy",
		Argent = 2000,
		Unique = true,
		Contenu = { "Caméra 4K, mini drone, micro à bras", "Thème Cosy bois", "+2 000 €" },
	},
	{
		Cle = "pack_streamer",
		Id = 0,
		Robux = 899,
		Nom = "Pack Streamer",
		Description = "Le setup des lives qui cartonnent.",
		Icone = "🎙",
		Onglet = "pack",
		Etiquette = "POPULAIRE",
		Objets = { "micro_studio", "deux_ecrans", "fond_lumineux", "panneaux_led" },
		Theme = "cyber",
		Argent = 3000,
		Unique = true,
		Contenu = { "Micro studio, 2 écrans, fond lumineux, LED", "Thème Cyberpunk", "+3 000 €" },
	},
	{
		Cle = "pack_pro",
		Id = 0,
		Robux = 1999,
		Nom = "Pack Studio Pro",
		Description = "Le matériel des plus grands, d'un coup.",
		Icone = "🏆",
		Onglet = "pack",
		Etiquette = "ULTIME",
		Objets = { "camera_cinema", "station_montage", "eclairage_studio", "trois_ecrans", "panneaux_acoustiques" },
		Theme = "luxe",
		Argent = 10000,
		Viral = 3,
		Unique = true,
		Contenu = {
			"Caméra cinéma, station de montage",
			"Éclairage studio, 3 écrans, acoustique",
			"Thème Studio luxe · +10 000 € · 3 boosts 🚀",
		},
	},

	-- ---------------------------------------------------------------- packs de saison (idée 44)
	-- Visibles seulement pendant l'événement de saison (vrai calendrier, voir Evenements.Saisons).
	{
		Cle = "pack_noel",
		Id = 0,
		Robux = 399,
		Nom = "Pack de Noël",
		Description = "Seulement pendant Noël en ville.",
		Icone = "🎄",
		Onglet = "pack",
		Etiquette = "NOËL",
		Argent = 6000,
		Viral = 2,
		Temp = { vues = 3 },
		Limite = "saison_noel",
		Souvenir = "Pull de Noël du créateur",
		Contenu = {
			"+6 000 € · 2 vidéos boostées 🚀",
			"Vues +50 % pendant 3 nuits",
			"Souvenir : Pull de Noël du créateur",
		},
	},
	{
		Cle = "pack_halloween",
		Id = 0,
		Robux = 399,
		Nom = "Pack d'Halloween",
		Description = "Seulement pendant Halloween en ville.",
		Icone = "🎃",
		Onglet = "pack",
		Etiquette = "HALLOWEEN",
		Argent = 6000,
		Viral = 2,
		Temp = { abonnes = 3 },
		Limite = "saison_halloween",
		Souvenir = "Citrouille lumineuse",
		Contenu = {
			"+6 000 € · 2 vidéos boostées 🚀",
			"Abonnés ×2 pendant 3 nuits",
			"Souvenir : Citrouille lumineuse",
		},
	},
	{
		Cle = "pack_ete",
		Id = 0,
		Robux = 399,
		Nom = "Pack de l'été",
		Description = "Seulement pendant le Festival d'été.",
		Icone = "🏖",
		Onglet = "pack",
		Etiquette = "ÉTÉ",
		Argent = 6000,
		Viral = 2,
		Temp = { argent = 3 },
		Limite = "saison_ete",
		Souvenir = "Lunettes de soleil dorées",
		Contenu = {
			"+6 000 € · 2 vidéos boostées 🚀",
			"Argent ×2 pendant 3 nuits",
			"Souvenir : Lunettes de soleil dorées",
		},
	},
	{
		Cle = "pack_printemps",
		Id = 0,
		Robux = 399,
		Nom = "Pack du printemps",
		Description = "Seulement pendant la Fête du printemps.",
		Icone = "🌸",
		Onglet = "pack",
		Etiquette = "PRINTEMPS",
		Argent = 6000,
		Viral = 2,
		Idees = 3,
		Limite = "saison_printemps",
		Souvenir = "Couronne de fleurs",
		Contenu = {
			"+6 000 € · 2 vidéos boostées 🚀",
			"3 vidéos inspirées 💡",
			"Souvenir : Couronne de fleurs",
		},
	},

	-- ---------------------------------------------------------------- boosts temporaires
	{
		Cle = "temp_argent",
		Id = 0,
		Robux = 79,
		Nom = "Argent ×2",
		Description = "Tes vidéos rapportent le double pendant 3 nuits.",
		Icone = "💸",
		Onglet = "temp",
		Temp = { argent = 3 },
	},
	{
		Cle = "temp_abonnes",
		Id = 0,
		Robux = 99,
		Nom = "Abonnés ×2",
		Description = "Deux fois plus d'abonnés pendant 3 nuits.",
		Icone = "👥",
		Onglet = "temp",
		Temp = { abonnes = 3 },
	},
	{
		Cle = "temp_vues",
		Id = 0,
		Robux = 79,
		Nom = "Vues +50 %",
		Description = "Toutes tes vidéos font +50 % de vues pendant 3 nuits.",
		Icone = "👁",
		Onglet = "temp",
		Temp = { vues = 3 },
	},
	{
		Cle = "temp_mega",
		Id = 0,
		Robux = 249,
		Nom = "Méga boost",
		Description = "Les trois boosts en même temps, pendant 5 nuits.",
		Icone = "🔥",
		Onglet = "temp",
		Etiquette = "MEILLEURE OFFRE",
		Temp = { argent = 5, abonnes = 5, vues = 5 },
	},

	-- ---------------------------------------------------------------- coups de pouce
	{
		Cle = "energie",
		Id = 0,
		Robux = 25,
		Nom = "Café serré",
		Description = "Ton énergie remonte au maximum, tout de suite.",
		Icone = "☕",
		Onglet = "conso",
	},
	{
		Cle = "repas",
		Id = 0,
		Robux = 19,
		Nom = "Repas livré",
		Description = "Faim et hygiène au maximum, +20 d'énergie.",
		Icone = "🍱",
		Onglet = "conso",
	},
	{
		Cle = "livraison",
		Id = 0,
		Robux = 35,
		Nom = "Livraison immédiate",
		Description = "Toutes tes commandes arrivent devant ta porte maintenant.",
		Icone = "🚚",
		Onglet = "conso",
	},
	{
		Cle = "idees",
		Id = 0,
		Robux = 29,
		Nom = "Carnet d'idées",
		Description = "Tes 3 prochaines vidéos ont l'inspiration au maximum : +1 étoile.",
		Icone = "💡",
		Onglet = "conso",
		Idees = 3,
	},
	{
		Cle = "viral",
		Id = 0,
		Robux = 99,
		Nom = "Coup de pouce de l'algorithme",
		Description = "Tes 3 prochaines vidéos : +50 % de vues et 3× plus de chances de buzz.",
		Icone = "🚀",
		Onglet = "conso",
		Viral = 3,
	},

	-- ---------------------------------------------------------------- offres du jour (2 par jour, en rotation)
	-- Chaque offre vise des paliers de titre (Pour = { min, max }) : un débutant ne voit pas
	-- les mêmes offres qu'une star.
	{
		Cle = "offre_premiers",
		Id = 0,
		Robux = 149,
		Nom = "Premier vrai setup",
		Description = "Webcam HD, micro USB, anneau LED, PC de bureau et 500 €.",
		Icone = "🎬",
		Onglet = "offre",
		Objets = { "webcam_hd", "micro_usb", "anneau_led", "pc_bureau" },
		Argent = 500,
		Pour = { 1, 3 },
	},
	{
		Cle = "offre_drone",
		Id = 0,
		Robux = 249,
		Nom = "Vue du ciel",
		Description = "Mini drone et drone pro 4K : tes vlogs vus d'en haut.",
		Icone = "🚁",
		Onglet = "offre",
		Objets = { "drone_mini", "drone_pro" },
		Pour = { 3, 6 },
	},
	{
		Cle = "offre_cinema",
		Id = 0,
		Robux = 899,
		Nom = "Qualité cinéma",
		Description = "Caméra cinéma, éclairage studio et micro studio.",
		Icone = "🎥",
		Onglet = "offre",
		Objets = { "camera_cinema", "eclairage_studio", "micro_studio" },
		Pour = { 7, 10 },
	},
	{
		Cle = "offre_fortune",
		Id = 0,
		Robux = 1499,
		Nom = "Coffre de la star",
		Description = "Plus d'argent que le pack à 2 000 Robux, pour moins cher.",
		Icone = "💎",
		Onglet = "offre",
		Argent = 18000,
		Pour = { 7, 10 },
	},
	{
		Cle = "offre_argent",
		Id = 0,
		Robux = 600,
		Nom = "Billets du jour",
		Description = "Plus d'argent que le pack à 800 Robux, pour moins cher.",
		Icone = "💶",
		Onglet = "offre",
		Argent = 6000,
		Pour = { 4, 10 },
	},
	{
		Cle = "offre_trio",
		Id = 0,
		Robux = 179,
		Nom = "Trio de boosts",
		Description = "Argent ×2, abonnés ×2 et vues +50 % pendant 2 nuits.",
		Icone = "🎯",
		Onglet = "offre",
		Temp = { argent = 2, abonnes = 2, vues = 2 },
		Pour = { 1, 10 },
	},
	{
		Cle = "offre_kit",
		Id = 0,
		Robux = 349,
		Nom = "Kit créateur express",
		Description = "Panneaux LED, micro à bras et 1 500 €.",
		Icone = "🧰",
		Onglet = "offre",
		Objets = { "panneaux_led", "micro_bras" },
		Argent = 1500,
		Pour = { 3, 6 },
	},
	{
		Cle = "offre_idees",
		Id = 0,
		Robux = 99,
		Nom = "Nuit d'inspiration",
		Description = "5 vidéos inspirées (+1 étoile) et 2 vidéos boostées par l'algorithme.",
		Icone = "🌙",
		Onglet = "offre",
		Idees = 5,
		Viral = 2,
		Pour = { 1, 10 },
	},
} :: { Developpeur }

Produits.Pass = {
	-- ---------------------------------------------------------------- VIP (chaque niveau inclut le précédent)
	{
		Cle = "vip",
		Id = 0,
		Robux = 399,
		Nom = "VIP",
		Description = "Le statut de créateur reconnu.",
		Avantages = {
			"👑 Couronne et nom doré",
			"+10 % d'argent sur chaque vidéo",
			"+10 d'énergie max",
			"🎁 300 € offerts chaque matin",
		},
		Icone = "👑",
		Couleur = RGB(255, 200, 69),
		Onglet = "vip",
		RangVip = 1,
	},
	{
		Cle = "vip_plus",
		Id = 0,
		Robux = 999,
		Nom = "VIP+",
		Description = "Tout le VIP, en plus fort.",
		Avantages = {
			"💜 Nom violet brillant « VIP+ »",
			"+25 % d'argent sur chaque vidéo",
			"+20 d'énergie max",
			"🎁 1 000 € offerts chaque matin",
			"📦 Livraison express incluse",
		},
		Icone = "💜",
		Couleur = RGB(170, 110, 255),
		Onglet = "vip",
		RangVip = 2,
	},
	{
		Cle = "vip_legende",
		Id = 0,
		Robux = 2499,
		Nom = "VIP Légende",
		Description = "Le rang le plus haut d'ELYX Studio.",
		Avantages = {
			"❤‍🔥 Nom rouge ELYX animé + aura de star",
			"+50 % d'argent sur chaque vidéo",
			"+30 d'énergie max",
			"🎁 3 000 € offerts chaque matin",
			"📦 Livraison express · 🎨 Thème ELYX",
		},
		Icone = "🔥",
		Couleur = RGB(255, 50, 70),
		Onglet = "vip",
		RangVip = 3,
	},

	-- ---------------------------------------------------------------- style
	{
		Cle = "aura",
		Id = 0,
		Robux = 149,
		Nom = "Aura de star",
		Description = "Des étincelles dorées flottent autour de toi.",
		Avantages = { "✨ Aura dorée permanente" },
		Icone = "✨",
		Couleur = RGB(255, 220, 120),
		Onglet = "style",
	},
	{
		Cle = "trainee",
		Id = 0,
		Robux = 99,
		Nom = "Traînée néon",
		Description = "Laisse une traînée de lumière quand tu cours.",
		Avantages = { "🌈 Traînée aux couleurs de ton palier" },
		Icone = "💫",
		Couleur = RGB(46, 211, 183),
		Onglet = "style",
	},
	{
		Cle = "nom_arc",
		Id = 0,
		Robux = 129,
		Nom = "Nom arc-en-ciel",
		Description = "Ton nom change de couleur en boucle.",
		Avantages = { "🌈 Nom animé au-dessus de ta tête" },
		Icone = "🌈",
		Couleur = RGB(255, 120, 200),
		Onglet = "style",
	},
	{
		Cle = "theme_elyx",
		Id = 0,
		Robux = 199,
		Nom = "Thème ELYX",
		Description = "Rouge et noir, la signature du studio.",
		Avantages = { "🎨 Thème de setup exclusif", "+0,25 étoile en gaming, réaction et shorts" },
		Icone = "🎨",
		Couleur = RGB(225, 30, 50),
		Onglet = "style",
	},

	-- ---------------------------------------------------------------- pass de jeu
	{
		Cle = "argent_x2",
		Id = 0,
		Robux = 699,
		Nom = "Revenus ×2",
		Description = "Les pubs paient le double, pour toujours.",
		Avantages = { "×2 sur l'argent des vidéos chaque nuit" },
		Icone = "💸",
		Couleur = RGB(46, 211, 183),
		Onglet = "pass",
	},
	{
		Cle = "charisme",
		Id = 0,
		Robux = 799,
		Nom = "Charisme",
		Description = "Les gens s'abonnent plus facilement.",
		Avantages = { "+20 % d'abonnés pour toujours" },
		Icone = "😎",
		Couleur = RGB(255, 90, 140),
		Onglet = "pass",
	},
	{
		Cle = "express",
		Id = 0,
		Robux = 249,
		Nom = "Livraison express",
		Description = "Plus besoin d'attendre le lendemain.",
		Avantages = { "Chaque achat arrive tout de suite devant ta porte" },
		Icone = "📦",
		Couleur = RGB(255, 138, 61),
		Onglet = "pass",
	},
	{
		Cle = "endurance",
		Id = 0,
		Robux = 199,
		Nom = "Endurance",
		Description = "Tu tiens plus longtemps chaque jour.",
		Avantages = { "+30 d'énergie max" },
		Icone = "⚡",
		Couleur = RGB(139, 108, 255),
		Onglet = "pass",
	},
} :: { Pass }

-- Infos par niveau de VIP (0 = pas VIP)
Produits.Vip = {
	[0] = { Argent = 1, Energie = 0, Cadeau = 0, Express = false },
	[1] = { Argent = 1.1, Energie = 10, Cadeau = 300, Express = false },
	[2] = { Argent = 1.25, Energie = 20, Cadeau = 1000, Express = true },
	[3] = { Argent = 1.5, Energie = 30, Cadeau = 3000, Express = true },
}

Produits.DureeDebut = 72 * 3600 -- Pack Premier Pas : 72 h après la première partie
Produits.DureeStarter = 24 * 3600 -- Pack Starter à 3 Robux : 24 h après la première partie

-- Clé qui dit si un article unique est déjà pris
function Produits.CleUnique(d: Developpeur): string
	return d.Groupe or d.Cle
end

function Produits.ParId(id: number): Developpeur?
	if id == 0 then
		return nil
	end
	for _, d in Produits.Developpeur do
		if d.Id == id then
			return d
		end
	end
	return nil
end

function Produits.ParCle(cle: string): Developpeur?
	for _, d in Produits.Developpeur do
		if d.Cle == cle then
			return d
		end
	end
	return nil
end

function Produits.PassParCle(cle: string): Pass?
	for _, p in Produits.Pass do
		if p.Cle == cle then
			return p
		end
	end
	return nil
end

function Produits.PassParId(id: number): Pass?
	if id == 0 then
		return nil
	end
	for _, p in Produits.Pass do
		if p.Id == id then
			return p
		end
	end
	return nil
end

-- Les 2 offres du jour (même rotation pour tout le monde, change à minuit UTC)
-- Les 2 offres du jour, choisies parmi celles qui visent le palier du joueur (1 à 10)
function Produits.OffresDuJour(jourUtc: number, palier: number?): { string }
	local offres = {}
	local n0 = palier or 1
	for _, d in Produits.Developpeur do
		local pour = d.Pour or { 1, 10 }
		if d.Onglet == "offre" and n0 >= pour[1] and n0 <= pour[2] then
			table.insert(offres, d.Cle)
		end
	end
	local n = #offres
	if n == 0 then
		return {}
	elseif n == 1 then
		return { offres[1] }
	end
	local a = jourUtc % n + 1
	local b = (jourUtc + 2) % n + 1
	if b == a then
		b = a % n + 1
	end
	return { offres[a], offres[b] }
end

return Produits
