--!strict
-- Réglages partagés entre le serveur et le client (ReplicatedStorage > Shared).
-- Tous les chiffres d'équilibrage du prototype sont ici : on peut les changer sans toucher au reste.

local Config = {
	GameName = "Opération Minuit", -- nom de travail, pas encore définitif
	Version = "0.9.0",

	-- Équipe
	MinJoueurs = 3,
	MaxJoueurs = 8,
	-- Dans Roblox Studio uniquement : autorise un casse à 1 ou 2 joueurs pour tester.
	-- Le jeu publié reste réservé aux équipes de 3 à 8.
	TestSoloDansStudio = true,

	-- Déroulement
	DecompteDepart = 10, -- secondes sur la zone de départ avant de partir
	DureeResultats = 12, -- secondes d'affichage des résultats avant le retour au QG
	DureeMaxCasse = 15 * 60, -- au-delà, la police arrive quoi qu'il arrive

	-- Déplacement
	VitesseNormale = 16,
	SautNormal = 7.2,
	MalusSac = 0.30, -- -30 % de vitesse avec un sac
	MalusSacVoleur = 0.15, -- le voleur porte mieux le butin
	MalusCorps = 0.45, -- porter un garde assommé

	-- Jauge d'alarme (0 à 100)
	Alarme = {
		SeuilSuspicion = 35,
		SeuilAlerte = 100,
		BaisseParSeconde = 4, -- quand personne n'est vu (sauf en Alerte, qui ne redescend pas)
		HausseGardeParSeconde = 30, -- garde qui voit un joueur de près
		HausseCameraParSeconde = 18,
		BonusSac = 1.5, -- on est plus suspect avec un sac de butin
		BruitVitrine = 10,
		MauvaisCode = 15,
	},

	-- Vision
	Garde = {
		Vitesse = 7, -- en ronde
		VitesseEnquete = 10, -- va voir ce qu'il a aperçu
		VitessePoursuite = 15, -- un joueur sans sac (16) peut le distancer, pas un joueur chargé
		Portee = 30,
		AngleVue = 100,
		Degats = 15, -- par coup de matraque (100 PV)
		DelaiCoup = 0.9,
		PorteeCoup = 4.5,
		OubliPoursuite = 10, -- secondes sans voir sa cible avant d'abandonner la poursuite
		RayonAlerte = 80, -- en Alerte, chaque garde fonce sur le suspect le plus proche dans ce rayon
	},
	Camera = { Portee = 42, AngleVue = 60, Balayage = 40, VitesseBalayage = 0.35 },

	-- Combat
	DelaiArrestation = 30, -- secondes à terre avant d'être arrêté
	Taser = { PorteeMin = 6, PorteeMax = 18, Paralysie = 2, Degats = 5, Recharge = 6 },
	Renforts = { Rayon = 60, Delai = 8 }, -- un garde qui enquête appelle ses collègues proches
	CorpsTrouveParSeconde = 45, -- hausse de l'alarme quand un garde ou une caméra voit un collègue assommé
	Civil = { Vitesse = 6, VitesseFuite = 13, Portee = 26, AngleVue = 120 },

	-- Van et fuite
	Van = {
		Resistance = 100,
		VitesseMax = 70,
		VitesseMarcheArriere = 18,
		Acceleration = 30,
		RalentissementLibre = 15,
		Braquage = 1.8, -- radians par seconde à pleine vitesse
		ChocMin = 12, -- en dessous de cette vitesse, un choc n'abîme pas le van
		DegatsChoc = 0.5, -- dégâts par stud/s au-dessus de ChocMin
		DureeArrivee = 7, -- cinématique d'arrivée
	},
	Police = {
		VoituresPoursuite = 2, -- +1 à partir de 5 joueurs
		Vitesse = 74,
		Braquage = 2.2,
		DegatsContact = 14, -- par seconde quand une voiture colle au van
	},
	-- Sons (identifiants de la boutique Roblox, à remplir : voir le README)
	Sons = {
		Sirene = "",
		Alarme = "",
		MusiqueCalme = "",
		MusiqueTension = "",
		MusiqueAlerte = "",
		Verre = "",
		Explosion = "",
		Pluie = "",
		Jackpot = "",
		Perceuse = "",
	},

	-- Rôles
	DureeCoupureCameras = 60, -- secondes de caméras coupées après un piratage
	DureeMarquage = 12, -- secondes pendant lesquelles un garde marqué reste visible par tous
	PorteeMarquage = 250,
	DelaiCharge = 5, -- secondes entre la pose de la charge et l'explosion

	-- Butin
	ValeurBijoux = 2000,
	ValeurOr = 5000,
	BonusSilencieux = 0.25, -- +25 % si l'alarme n'a jamais atteint Alerte

	-- Lieux de casse (lot 6)
	Perceuse = { -- banque : perçage de la salle forte après le bon code
		Duree = 45, -- secondes de perçage effectif
		BlocageMin = 10, -- la perceuse se bloque toutes les 10 à 18 s
		BlocageMax = 18,
		Relance = 3, -- secondes pour la relancer
		BruitParSeconde = 0.4, -- alarme ajoutée pendant qu'elle tourne
	},
	Lasers = { -- musée
		Alarme = 45, -- alarme ajoutée quand on traverse un laser
		Coupure = 75, -- secondes de lasers coupés après le disjoncteur
		Recharge = 20, -- délai avant de pouvoir recouper
	},
	Lourd = { -- tableaux du musée : on les porte à deux
		DistanceAide = 10, -- un coéquipier à moins de 10 studs aide à porter
		MalusSeul = 0.65, -- -65 % de vitesse si on le porte seul
	},
	Jackpot = { -- casino : diversion
		Rayon = 80, -- les gardes en ronde dans ce rayon viennent voir
		Duree = 6,
	},
	Train = {
		Depart = 6 * 60, -- secondes avant que le train reparte
		Avertissement = 60,
	},
}

return table.freeze(Config)
