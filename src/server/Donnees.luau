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
	}
end

-- Complète une sauvegarde ancienne avec les champs ajoutés depuis
local function completer(brute: any): Partie
	local partie: any = Donnees.Nouvelle()
	if type(brute) == "table" then
		for cle, valeur in brute do
			if partie[cle] ~= nil and type(partie[cle]) == type(valeur) then
				partie[cle] = valeur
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
do
	local ok, resultat = pcall(function()
		return DataStoreService:GetDataStore(Config.NomDataStore)
	end)
	if ok then
		store = resultat
	else
		warn("[Sauvegarde] DataStore indisponible, la partie ne sera pas sauvegardée :", resultat)
	end
end

local function cle(userId: number): string
	return "joueur_" .. tostring(userId)
end

-- Renvoie la partie du joueur, et si elle peut être sauvegardée sans risque
function Donnees.Charger(userId: number): (Partie, boolean)
	if not store then
		return Donnees.Nouvelle(), false
	end
	for essai = 1, 3 do
		local ok, resultat = pcall(function()
			return (store :: DataStore):GetAsync(cle(userId))
		end)
		if ok then
			return completer(resultat), true
		end
		warn(`[Sauvegarde] Échec du chargement (essai {essai}) :`, resultat)
		task.wait(1 + essai)
	end
	-- On ne sauvegarde pas pour ne pas écraser une vraie sauvegarde par une partie vide
	return Donnees.Nouvelle(), false
end

function Donnees.Sauvegarder(userId: number, partie: Partie): boolean
	if not store then
		return false
	end
	for essai = 1, 3 do
		local ok, erreur = pcall(function()
			(store :: DataStore):SetAsync(cle(userId), partie)
		end)
		if ok then
			return true
		end
		warn(`[Sauvegarde] Échec de la sauvegarde (essai {essai}) :`, erreur)
		task.wait(1 + essai)
	end
	return false
end

return Donnees
