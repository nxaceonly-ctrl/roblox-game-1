--!strict
-- Sauvegarde de la partie avec le DataStore de Roblox.
-- Dans Studio, il faut activer « Accès aux services API » (Paramètres du jeu > Sécurité)
-- pour que la sauvegarde marche. Sans ça, la partie démarre quand même, sans sauvegarde.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)

export type Video = {
	Titre: string,
	Format: string,
	Etoiles: number,
	Buzz: boolean,
	VuesJour1: number, -- vues prévues pour la première nuit
	Age: number, -- nombre de nuits déjà passées
	VuesTotales: number,
	Jour: number, -- jour de publication
	-- ajouté au lot 1 (création)
	Ton: string?,
	CTR: number?,
	Serie: string?,
	Collab: string?,
	Fail: boolean?,
	MultAbo: number?,
	Durable: boolean?,
	Likes: number?,
	Dislikes: number?,
	-- ajouté au lot 2 (communauté)
	Commentaires: { Commentaire }?,
	Engagement: number?,
	Remaster: boolean?, -- remasterisée en salle de montage (+30 % de vues)
	Sem: number?, -- vraie semaine de publication (classement « vidéo de la semaine »)
	-- ajouté en v1.6 (gameplay)
	Num: number?, -- numéro de la vidéo (pour l'historique des statistiques)
	Heure: number?, -- heure de mise en ligne
	Retention: number?, -- part de la vidéo regardée (0 à 1)
	Exclu: boolean?, -- filmée pendant un événement de la ville
}

-- Résumé d'une vidéo gardé pour l'appli Statistiques (les 40 dernières), même quand elle ne fait plus de vues
export type Resume = {
	N: number, -- numéro
	T: string, -- titre
	F: string, -- format
	E: number, -- étoiles
	V: number, -- vues totales
	H: number, -- heure de mise en ligne
	R: number, -- rétention
	C: number, -- clics sur la miniature (%)
	J: number, -- jour
	B: boolean, -- buzz
}

export type Talent = {
	Id: string,
	Nom: string,
	Niche: string,
	Abonnes: number,
	Niveau: number, -- 1 à 5 : monte avec le coaching
	Depuis: number, -- jour de signature
	Coach: number, -- dernier jour de coaching
	Gains: number, -- ce qu'il t'a rapporté
}

export type Commentaire = {
	Id: number,
	Auteur: string,
	Texte: string,
	Genre: string, -- fan, question, critique, troll, spam, createur, rival
	Reponses: { string }, -- 3 réponses possibles
	Bonne: number, -- la meilleure réponse
	Statut: string, -- "", "repondu", "supprime"
	Like: boolean,
	Epingle: boolean,
}

export type Message = { De: string, Texte: string, Jour: number }

export type Serie = {
	Id: number,
	Nom: string,
	Format: string,
	Episodes: number,
	DernierJour: number,
	Fideles: number, -- spectateurs qui reviennent à chaque épisode
	Finie: boolean,
}

export type LienCreateur = {
	Affinite: number,
	Service: boolean,
	Parle: number, -- dernier jour où on a parlé
	Prochaine: number, -- jour de la prochaine collab possible
	Collabs: number,
}

export type Commande = {
	Id: string,
	JourLivraison: number,
}

export type Partie = {
	Version: number,
	Argent: number,
	Abonnes: number,
	VuesTotales: number,
	Jour: number,
	Heure: number,
	Energie: number,
	Possedes: { string }, -- objets installés dans l'appart
	Commandes: { Commande }, -- payées, pas encore livrées
	Cartons: { string }, -- livrés devant la porte, pas encore ouverts
	Videos: { Video }, -- vidéos qui font encore des vues
	NombreVideos: number,
	IntroVue: boolean,
	Tuto: number, -- étape du tutoriel
	MeilleureVideo: number,
	-- ajouté en v0.4 : la vie en ville
	Inspiration: number, -- idées en réserve : bonus d'étoiles sur la prochaine vidéo
	Forme: number, -- sport : +2 d'énergie max par point (10 au plus)
	Defis: { Jour: number, Ids: { string }, Faits: { string } },
	Compteurs: { [string]: number }, -- compteurs du jour (vidéos, idées, cafés…)
	Journee: { [string]: boolean }, -- ce qui ne se fait qu'une fois par jour
	IdeesJour: { number }, -- idées encore à ramasser aujourd'hui
	Quetes: { [string]: number }, -- étape de chaque quête de voisin
	-- ajouté au lot 1 : la création
	Confiance: number, -- confiance du public (0 à 100) : les titres putaclic la font baisser
	Series: { Serie },
	ProchaineSerie: number,
	Createurs: { [string]: LienCreateur },
	Collab: { Id: string, Jour: number }, -- collab promise (Id vide : aucune)
	LieuxFilmes: { [string]: number },
	DernierLieu: string,
	DernierDeballage: number, -- jour du dernier carton ouvert
	Exploits: { [string]: boolean }, -- choses faites au moins une fois
	Memes: number, -- vidéos ratées devenues virales
	-- ajouté au lot 2 : la communauté
	Lives: { Nombre: number, Record: number, Dernier: number },
	Selfies: number,
	MeetUp: { Jour: number, Fait: boolean },
	MeetUps: number,
	Rang: number, -- place au classement de la ville hier
	MeilleurRang: number,
	VuesSemaine: number,
	Semaine: number, -- numéro de la semaine en cours
	Drama: { Id: string, Etape: string, Jour: number, Prochain: number, Faits: { string } },
	Messages: { Message },
	ProchainCommentaire: number,
	-- ajouté au lot 3 : la ville
	Faim: number, -- 100 = rassasié
	Hygiene: number, -- 100 = tout propre
	Horloge: number, -- heure absolue (jour × 24 + heure) du dernier calcul des besoins
	Sac: { [string]: number }, -- objets achetés (sandwichs, croquettes…)
	Frigo: number, -- plats préparés dans le frigo
	Frais: boolean, -- produits frais du marché pour la prochaine vidéo cuisine
	Coupe: { Jour: number, Genre: string }, -- dernière visite chez le coiffeur
	Tenues: { string },
	Tenue: string,
	Animal: { Espece: string, Nom: string, Faim: number, Bonheur: number },
	Vehicules: { string },
	Livret: number, -- épargne à la banque
	Banque: { { Jour: number, Libelle: string, Montant: number } },
	Boulots: { [string]: { Niveau: number, Xp: number } },
	SportJusqua: number, -- abonnement à la salle de sport
	-- ajouté au lot 4 : la maison et la progression
	Logement: string, -- logement où l'on vit ("loft" ou "villa")
	Logements: { string }, -- logements achetés ("loft", "toit", "villa")
	Pieces: { string }, -- pièces construites (studio, montage…)
	Deco: { [string]: { X: number, Z: number, R: number } }, -- meubles déplacés (repère de l'appart)
	Theme: string,
	Themes: { string },
	Usure: { [string]: number }, -- usure du matériel par catégorie (0 à 100)
	Competences: { [string]: boolean },
	PointsDepenses: number,
	Accessoires: { string },
	Portes: { string }, -- accessoires portés
	Trophees: { string }, -- trophées reçus
	TropheesEnRoute: { string }, -- trophées livrés au prochain réveil
	Employes: { string },
	Look: { Cle: string, Jours: number, Jour: number }, -- même tenue plusieurs jours de suite
	RoomTour: { Jour: number, Note: number }, -- dernier room tour
	Nouveautes: number, -- changements dans la maison depuis le dernier room tour
	-- ajouté au lot 5 : business et fun
	Sponsor: {
		Offre: string, -- sponsor qui propose un contrat ("" : aucun)
		OffreJusqua: number,
		OffreMult: number, -- après négociation
		Negocie: boolean,
		Id: string, -- contrat en cours ("" : aucun)
		Faites: number,
		Fin: number,
		ParVideo: number,
		Prime: number,
		Remplis: number,
		Reputation: number, -- 0 à 5 : les marques se parlent entre elles
		Faches: { [string]: number }, -- marque fâchée jusqu'au jour…
		Gains: number,
	},
	Merch: {
		Cree: boolean,
		Nom: string,
		Couleur: string,
		Stock: { [string]: number },
		Prix: { [string]: number },
		Ventes: number,
		Hype: number,
		Gains: number,
		Hier: number, -- ventes de la dernière nuit
		HierArgent: number,
		Ruptures: { string },
	},
	Surprise: { Dernier: number, Panne: number, Copie: boolean, Tele: number },
	Chapitre: number, -- chapitre de l'histoire en cours (8 : fini)
	Succes: { string },
	Stats: { [string]: number }, -- compteurs pour toujours (buzz, achats, plage…)
	Connexion: { Dernier: number, Serie: number, Total: number }, -- vraie journée (jour UTC)
	Ceremonie: { Saison: number, Pepites: { string }, Nommes: number },
	Hebdo: { Num: number, Ids: { string }, Compte: { [string]: number }, Faits: { string }, Bonus: boolean },
	Exclusifs: { string },
	Fin: { Etape: number, Vue: boolean }, -- la fin cachée (10 M)
	-- ajouté en v1.0 : titres, classement, boutique Robux
	Grade: number, -- dernier titre fêté (0 : pas encore calculé)
	ClassementSemaine: { Num: number, Vues: number, Video: number? }, -- vues gagnées pendant la vraie semaine, meilleure vidéo de la semaine
	ClassementJour: { Num: number, Depart: number }, -- abonnés au début du vrai jour (UTC)
	Phrase: string, -- phrase de profil (Hall of Fame, carte de profil)
	Telephone: { Ordre: { string }, Caches: { string }, Fond: string }, -- écran d'accueil du téléphone
	Achats: {
		Recus: { string }, -- PurchaseId déjà accordés (les 100 derniers)
		Robux: number, -- Robux dépensés au total
		Viral: number, -- vidéos boostées restantes
		Passes: { [string]: boolean }, -- pass possédés (revérifiés à chaque connexion)
		Packs: { [string]: boolean }, -- packs à achat unique déjà pris
		Temp: { [string]: number }, -- boosts temporaires : type → jour de fin (exclu)
		Debut: number, -- os.time() de la première partie (offre de bienvenue)
		Cadeau: number, -- dernier jour où le cadeau VIP a été donné
		Idees: number, -- vidéos inspirées achetées (+1 étoile chacune)
		Journal: { Achat }, -- les 50 derniers achats Robux (lisibles dans l'appli Boutique)
	},
	-- ajouté en v1.3 : fiabilité
	Secours: { Dernier: number, Slot: number }, -- dernière copie de secours (os.time) et son emplacement
	Securite: { Alertes: number, Notes: { string }, Exclu: boolean }, -- anti-triche
	-- ajouté en v1.6 : gameplay
	Historique: { Resume }, -- les 40 dernières vidéos (appli Statistiques)
	Scoop: { Jour: number, Nom: string, Qualite: number, Utilise: boolean }, -- événement filmé aujourd'hui
	ScoopsVus: { [string]: number }, -- événement → dernier jour filmé
	Saison: { Id: string, Etape: number, Compte: number, Finie: boolean }, -- événement saisonnier (vrai calendrier)
	Saisons: { string }, -- saisons terminées (souvenirs)
	DefiCrea: { Id: string, Createur: string, Format: string, Etoiles: number, Fin: number, Prime: number }, -- défi lancé par un créateur
	DefisCrea: { Faits: number, Rates: number, Prochain: number },
	Prod: { Talents: { Talent }, Gains: number, Hier: number, Prochain: number, Offre: string }, -- la boîte de prod
	Reputation: number, -- 0 à 100 : l'image de la chaîne (rumeurs, haters)
	Haters: { Vague: number, Jusqua: number, Rumeur: string, RumeurJour: number },
	-- ajouté en v1.7 : social
	Social: {
		LikesRecus: number,
		Aimes: { [string]: number }, -- ami (userId) → dernier jour UTC où on l'a liké
		Cadeaux: { [string]: number }, -- ami → dernier jour UTC où on lui a offert un cadeau
		LikesDonnesJour: number,
		Parrain: number, -- userId du parrain (0 : aucun)
		Filleuls: number,
		Visites: number,
		Monde: { Num: number, Contrib: number, Reclames: { number } }, -- défi mondial de la semaine
	},
}

export type Achat = {
	Cle: string,
	Nom: string,
	Date: number, -- os.time()
	Robux: number,
	Details: string,
}

local Donnees = {}

function Donnees.Nouvelle(): Partie
	return {
		Version = 1,
		Argent = Config.ArgentDeDepart,
		Abonnes = 0,
		VuesTotales = 0,
		Jour = 1,
		Heure = Config.HeureReveil,
		Energie = Config.EnergieMax,
		Possedes = Catalogue.ObjetsDeDepart(),
		Commandes = {},
		Cartons = {},
		Videos = {},
		NombreVideos = 0,
		IntroVue = false,
		Tuto = 1,
		MeilleureVideo = 0,
		Inspiration = 0,
		Forme = 0,
		Defis = { Jour = 0, Ids = {}, Faits = {} },
		Compteurs = {},
		Journee = {},
		IdeesJour = {},
		Quetes = {},
		Confiance = 60,
		Series = {},
		ProchaineSerie = 1,
		Createurs = {},
		Collab = { Id = "", Jour = 0 },
		LieuxFilmes = {},
		DernierLieu = "",
		DernierDeballage = 0,
		Exploits = {},
		Memes = 0,
		Lives = { Nombre = 0, Record = 0, Dernier = 0 },
		Selfies = 0,
		MeetUp = { Jour = 0, Fait = false },
		MeetUps = 0,
		Rang = 0,
		MeilleurRang = 99,
		VuesSemaine = 0,
		Semaine = 1,
		Drama = { Id = "", Etape = "", Jour = 0, Prochain = 6, Faits = {} },
		Messages = {},
		ProchainCommentaire = 1,
		Faim = 90,
		Hygiene = 100,
		Horloge = 24 + Config.HeureReveil,
		Sac = {},
		Frigo = 2,
		Frais = false,
		Coupe = { Jour = 0, Genre = "" },
		Tenues = {},
		Tenue = "",
		Animal = { Espece = "", Nom = "", Faim = 0, Bonheur = 0 },
		Vehicules = {},
		Livret = 0,
		Banque = {},
		Boulots = {},
		SportJusqua = 0,
		Logement = "loft",
		Logements = { "loft" },
		Pieces = {},
		Deco = {},
		Theme = "neon",
		Themes = { "neon" },
		Usure = {},
		Competences = {},
		PointsDepenses = 0,
		Accessoires = {},
		Portes = {},
		Trophees = {},
		TropheesEnRoute = {},
		Employes = {},
		Look = { Cle = "", Jours = 0, Jour = 0 },
		RoomTour = { Jour = 0, Note = 0 },
		Nouveautes = 0,
		Sponsor = {
			Offre = "",
			OffreJusqua = 0,
			OffreMult = 1,
			Negocie = false,
			Id = "",
			Faites = 0,
			Fin = 0,
			ParVideo = 0,
			Prime = 0,
			Remplis = 0,
			Reputation = 3,
			Faches = {},
			Gains = 0,
		},
		Merch = {
			Cree = false,
			Nom = "",
			Couleur = "noir",
			Stock = {},
			Prix = {},
			Ventes = 0,
			Hype = 1,
			Gains = 0,
			Hier = 0,
			HierArgent = 0,
			Ruptures = {},
		},
		Surprise = { Dernier = 0, Panne = 0, Copie = false, Tele = 0 },
		Chapitre = 1,
		Succes = {},
		Stats = {},
		Connexion = { Dernier = 0, Serie = 0, Total = 0 },
		Ceremonie = { Saison = 0, Pepites = {}, Nommes = 0 },
		Hebdo = { Num = 0, Ids = {}, Compte = {}, Faits = {}, Bonus = false },
		Exclusifs = {},
		Fin = { Etape = 0, Vue = false },
		Grade = 0,
		ClassementSemaine = { Num = 0, Vues = 0, Video = 0 },
		ClassementJour = { Num = 0, Depart = 0 },
		Phrase = "",
		Telephone = { Ordre = {}, Caches = {}, Fond = "nuit" },
		Achats = {
			Recus = {},
			Robux = 0,
			Viral = 0,
			Passes = {},
			Packs = {},
			Temp = {},
			Debut = 0,
			Cadeau = 0,
			Idees = 0,
			Journal = {},
		},
		Secours = { Dernier = 0, Slot = 0 },
		Securite = { Alertes = 0, Notes = {}, Exclu = false },
		Historique = {},
		Scoop = { Jour = 0, Nom = "", Qualite = 0, Utilise = false },
		ScoopsVus = {},
		Saison = { Id = "", Etape = 0, Compte = 0, Finie = false },
		Saisons = {},
		DefiCrea = { Id = "", Createur = "", Format = "", Etoiles = 0, Fin = 0, Prime = 0 },
		DefisCrea = { Faits = 0, Rates = 0, Prochain = 0 },
		Prod = { Talents = {}, Gains = 0, Hier = 0, Prochain = 0, Offre = "" },
		Reputation = 70,
		Haters = { Vague = 0, Jusqua = 0, Rumeur = "", RumeurJour = 0 },
		Social = {
			LikesRecus = 0,
			Aimes = {},
			Cadeaux = {},
			LikesDonnesJour = 0,
			Parrain = 0,
			Filleuls = 0,
			Visites = 0,
			Monde = { Num = 0, Contrib = 0, Reclames = {} },
		},
	}
end

-- Complète une sauvegarde ancienne avec les champs ajoutés depuis
local function completer(brute: any): Partie
	local partie: any = Donnees.Nouvelle()
	if type(brute) == "table" then
		for cle, valeur in brute do
			if partie[cle] ~= nil and type(partie[cle]) == type(valeur) then
				if cle == "Achats" or cle == "Social" then
					-- sous-champs ajoutés après coup : on garde les valeurs par défaut manquantes
					for sous, v in valeur do
						partie[cle][sous] = v
					end
				else
					partie[cle] = valeur
				end
			end
		end
	end
	-- Ne garder que des objets qui existent encore dans le catalogue
	local valides = {}
	for _, id in partie.Possedes do
		if Catalogue.Obtenir(id) and not table.find(valides, id) then
			table.insert(valides, id)
		end
	end
	partie.Possedes = valides
	return partie
end

local store: DataStore? = nil
local secours: DataStore? = nil
do
	local ok, resultat = pcall(function()
		return DataStoreService:GetDataStore(Config.NomDataStore)
	end)
	if ok then
		store = resultat
		local ok2, res2 = pcall(function()
			return DataStoreService:GetDataStore(Config.NomSecours)
		end)
		if ok2 then
			secours = res2
		end
	else
		warn("[Sauvegarde] DataStore indisponible, la partie ne sera pas sauvegardée :", resultat)
	end
end

local function cle(userId: number): string
	return "joueur_" .. tostring(userId)
end

-- ---------------------------------------------------------------- verrou de session
-- La sauvegarde porte un « verrou » : l'identifiant du serveur qui joue la partie, et l'heure.
-- Un autre serveur n'ouvre pas la partie tant que le verrou est récent (le joueur revient trop vite,
-- ou un vieux serveur n'a pas fini de sauvegarder). Comme ça, deux serveurs ne s'écrasent jamais.

local VERROU_MAX = 5 * 60 -- un verrou plus vieux que ça est abandonné (serveur planté)

local function monServeur(): string
	return if game.JobId ~= "" then game.JobId else "studio"
end

local function verrouAilleurs(brute: any): boolean
	if type(brute) ~= "table" or type(brute._Verrou) ~= "table" then
		return false
	end
	local v = brute._Verrou
	return v.Job ~= monServeur() and type(v.Temps) == "number" and os.time() - v.Temps < VERROU_MAX
end

export type Chargement = "ok" | "sans_sauvegarde" | "verrouille"

-- Renvoie la partie du joueur, si elle peut être sauvegardée, et ce qui s'est passé.
-- « verrouille » : la partie est encore ouverte sur un autre serveur (il faut faire patienter le joueur).
function Donnees.Charger(userId: number): (Partie, boolean, Chargement)
	if not store then
		return Donnees.Nouvelle(), false, "sans_sauvegarde"
	end
	local bloque = false
	for essai = 1, 6 do
		local lue: any = nil
		local ok, erreur = pcall(function()
			(store :: DataStore):UpdateAsync(cle(userId), function(ancien: any)
				if verrouAilleurs(ancien) then
					bloque = true
					return nil -- on n'écrit rien
				end
				bloque = false
				lue = ancien
				local nouveau = if type(ancien) == "table" then ancien else {}
				nouveau._Verrou = { Job = monServeur(), Temps = os.time() }
				return nouveau
			end)
		end)
		if ok and not bloque then
			return completer(lue), true, "ok"
		end
		if not ok then
			warn(`[Sauvegarde] Échec du chargement (essai {essai}) :`, erreur)
		end
		-- verrou d'un autre serveur : il sauvegarde sûrement en ce moment, on attend un peu
		task.wait(if bloque then 5 else 1 + essai)
	end
	if bloque then
		return Donnees.Nouvelle(), false, "verrouille"
	end
	-- On ne sauvegarde pas pour ne pas écraser une vraie sauvegarde par une partie vide
	return Donnees.Nouvelle(), false, "sans_sauvegarde"
end

-- Sauvegarde. « liberer » enlève le verrou (le joueur part). Renvoie false et "verrou"
-- si un autre serveur a pris la partie entre-temps : ce serveur ne doit plus rien écrire.
function Donnees.Sauvegarder(userId: number, partie: Partie, liberer: boolean?): (boolean, string?)
	if not store then
		return false, "indisponible"
	end
	for essai = 1, 3 do
		local perdu = false
		local ok, erreur = pcall(function()
			(store :: DataStore):UpdateAsync(cle(userId), function(ancien: any)
				if verrouAilleurs(ancien) then
					perdu = true
					return nil
				end
				local copie: any = table.clone(partie :: any)
				copie._Verrou = if liberer then nil else { Job = monServeur(), Temps = os.time() }
				return copie
			end)
		end)
		if ok then
			if perdu then
				warn("[Sauvegarde] La partie est ouverte sur un autre serveur : sauvegarde annulée.")
				return false, "verrou"
			end
			return true
		end
		warn(`[Sauvegarde] Échec de la sauvegarde (essai {essai}) :`, erreur)
		task.wait(1 + essai)
	end
	return false, "erreur"
end

-- ---------------------------------------------------------------- copies de secours
-- 3 copies tournantes par joueur (une par jour au plus), dans un DataStore à part.
-- Chaque copie garde la date et un résumé pour choisir laquelle remettre.

local SLOTS = 3
local INTERVALLE = 20 * 3600

export type Copie = { Slot: number, Date: number, Jour: number, Abonnes: number, Argent: number, Videos: number }

local function cleSecours(userId: number, slot: number): string
	return `joueur_{userId}_{slot}`
end

-- À appeler après un chargement réussi : copie la partie telle qu'elle était à l'arrivée
function Donnees.Copier(userId: number, partie: Partie, force: boolean?): boolean
	if not secours or partie.NombreVideos == 0 and partie.Abonnes == 0 then
		return false
	end
	if not force and os.time() - partie.Secours.Dernier < INTERVALLE then
		return false
	end
	local slot = partie.Secours.Slot % SLOTS + 1
	local ok, erreur = pcall(function()
		(secours :: DataStore):SetAsync(cleSecours(userId, slot), {
			Date = os.time(),
			Partie = partie,
		})
	end)
	if not ok then
		warn("[Secours] copie impossible :", erreur)
		return false
	end
	partie.Secours = { Dernier = os.time(), Slot = slot }
	return true
end

-- Liste les copies de secours d'un joueur (la plus récente d'abord)
function Donnees.Copies(userId: number): { Copie }
	local liste: { Copie } = {}
	if not secours then
		return liste
	end
	for slot = 1, SLOTS do
		local ok, brute = pcall(function()
			return (secours :: DataStore):GetAsync(cleSecours(userId, slot))
		end)
		if ok and type(brute) == "table" and type(brute.Partie) == "table" then
			local pa = brute.Partie
			table.insert(liste, {
				Slot = slot,
				Date = tonumber(brute.Date) or 0,
				Jour = tonumber(pa.Jour) or 0,
				Abonnes = tonumber(pa.Abonnes) or 0,
				Argent = tonumber(pa.Argent) or 0,
				Videos = tonumber(pa.NombreVideos) or 0,
			})
		end
	end
	table.sort(liste, function(a, b)
		return a.Date > b.Date
	end)
	return liste
end

-- Relit une copie de secours (nil si elle n'existe pas)
function Donnees.LireCopie(userId: number, slot: number): Partie?
	if not secours then
		return nil
	end
	local ok, brute = pcall(function()
		return (secours :: DataStore):GetAsync(cleSecours(userId, slot))
	end)
	if ok and type(brute) == "table" and type(brute.Partie) == "table" then
		return completer(brute.Partie)
	end
	return nil
end

-- Remet une copie à la place de la sauvegarde d'un joueur qui n'est PAS en jeu sur ce serveur.
-- Refusé si sa partie est ouverte ailleurs.
function Donnees.RestaurerHorsLigne(userId: number, slot: number): (boolean, string)
	local copie = Donnees.LireCopie(userId, slot)
	if not copie or not store then
		return false, "copie introuvable"
	end
	local bloque = false
	local ok, erreur = pcall(function()
		(store :: DataStore):UpdateAsync(cle(userId), function(ancien: any)
			if verrouAilleurs(ancien) then
				bloque = true
				return nil
			end
			return copie
		end)
	end)
	if not ok then
		return false, tostring(erreur)
	end
	if bloque then
		return false, "le joueur est en jeu sur un autre serveur"
	end
	return true, "copie remise"
end

function Donnees.Completer(brute: any): Partie
	return completer(brute)
end

return Donnees
