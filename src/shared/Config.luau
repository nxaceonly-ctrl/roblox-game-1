--!strict
-- Réglages du jeu, partagés entre le serveur et le client.
-- Tous les chiffres d'équilibrage sont ici pour pouvoir les ajuster facilement.

local Config = {
	NomDuJeu = "Creator Life",
	Version = "1.9",
	-- Générique de fin : le nom affiché sur chaque rôle (change-le ici si besoin)
	Credits = {
		Nom = "Seven",
		Roles = {
			"Réalisation",
			"Scénario",
			"Game design",
			"Direction artistique",
			"Programmation",
			"Mise en scène & caméras",
			"Production exécutive",
		},
	},
	-- Badges Roblox des succès : mets ici l'Id du badge créé sur le site (0 = pas de badge)
	Badges = {} :: { [string]: number },

	-- Départ
	ArgentDeDepart = 300,

	-- Journée : le temps n'avance que quand on agit
	HeureReveil = 8,
	HeureMax = 24,
	EnergieMax = 100,

	-- Petit boulot au magasin (en attendant les mini-jeux de boulots)
	Boulot = {
		Heures = 4,
		Energie = 35,
		Paye = 60,
	},

	-- Mini-jeu de tournage
	Tournage = {
		DureeSecondes = 15,
	},

	-- Vues et abonnés
	Vues = {
		Base = 20, -- vues de base d'une vidéo, même à 0 abonné
		ParAbonne = 0.6, -- vues en plus par abonné le premier jour
		-- Part des vues du premier jour faite les jours suivants
		Courbe = { 1, 0.6, 0.35, 0.2, 0.1 },
		EurosParVue = 0.1,
		TauxAbonnement = 0.1, -- part des vues qui s'abonnent (pour une vidéo 3 étoiles)
		AleaMin = 0.7,
		AleaMax = 1.3,
	},

	-- Buzz
	Buzz = {
		EtoilesMin = 3.5, -- en dessous, aucune chance de buzz
		ChanceDeBase = 0.04, -- à 3,5 étoiles
		ChanceParDemiEtoile = 0.03,
		Multiplicateur = 10,
	},

	-- Nombre de jours que dure un colis avant livraison
	DelaiLivraisonJours = 1,

	-- Sauvegarde
	NomDataStore = "ZeroAbonne_v1",
	NomSecours = "CL_Secours_v1", -- copies de secours (3 par joueur)
	-- Panneau de test (F8) : le créateur du jeu y a toujours accès, dans Studio tout le monde.
	-- Ajoute ici les UserId d'autres testeurs.
	Admins = {} :: { number },
	SauvegardeAutoSecondes = 60,
}

return table.freeze(Config)
