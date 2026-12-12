--!strict
-- Les règles du jeu : filmer, acheter, travailler, dormir, ouvrir les cartons.
-- Le jeu est solo : un joueur par serveur (régler « Max Players » à 1 dans Studio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Donnees = require(script.Parent.Donnees)
local Monde = require(script.Parent.Monde)
local Activites = require(script.Parent.Activites)
local Studio = require(script.Parent.Studio)
local Communaute = require(script.Parent.Communaute)
local Live = require(script.Parent.Live)
local Fans = require(script.Parent.Fans)
local VieVille = require(script.Parent.VieVille)
local Progression = require(script.Parent.Progression)
local Gloire = require(script.Parent.Gloire)
local Maison = require(ReplicatedStorage.Shared.Maison)
local Grades = require(ReplicatedStorage.Shared.Grades)
local Classement = require(script.Parent.Classement)
local Titres = require(script.Parent.Titres)
local Robux = require(script.Parent.Robux)
local Securite = require(script.Parent.Securite)
local Admin = require(script.Parent.Admin)
local Couts = require(script.Parent.Couts)
local Evenements = require(script.Parent.Evenements)
local Production = require(script.Parent.Production)
local Social = require(script.Parent.Social)

type Partie = Donnees.Partie
type Session = {
	Partie: Partie,
	PeutSauver: boolean,
	Occupe: boolean,
	AttendReveil: BindableEvent?,
	MiniJeu: { Jeton: number, Fin: BindableEvent, Score: number }?,
}

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
local function remote(nom: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = nom
	r.Parent = Remotes
	return r
end
local Etat = remote("Etat")
local Notif = remote("Notif")
local Sommeil = remote("Sommeil")
local Reveil = remote("Reveil")
local Scene = remote("Scene")
local DebutTournage = remote("DebutTournage")
local FinTournage = remote("FinTournage")
local MenuTournage = remote("MenuTournage")
local IntroFinie = remote("IntroFinie")
local MiniJeu = remote("MiniJeu")
local Dialogue = remote("Dialogue")
local LiveRemote = remote("Live")
local ChoixRemote = remote("Choix")
local ActionTel = remote("ActionTel")
local BoutiqueRemote = remote("Boutique")
Remotes.Parent = ReplicatedStorage

local sessions: { [Player]: Session } = {}
local allonger: (Player, Partie) -> ()
local lever: (Player, Partie) -> ()

local Partie = {}

-- ---------------------------------------------------------------- outils

local function notifier(joueur: Player, texte: string, genre: string?)
	Notif:FireClient(joueur, texte, genre or "info")
end

local function idsCommandes(p: Partie): { string }
	local ids = {}
	for _, c in p.Commandes do
		table.insert(ids, c.Id)
	end
	return ids
end

local function energieMax(p: Partie): number
	local gammeLit = Catalogue.MeilleureGamme(p.Possedes, "Lit")
	return Config.EnergieMax
		+ (Catalogue.ConfortLit[gammeLit] or 0)
		+ p.Forme * 2
		+ Robux.EnergieBonus(p)
		+ Catalogue.Bonus(p.Possedes).Energie
end

local function gammes(p: Partie): { [string]: number }
	local g = {}
	for _, categorie in Catalogue.CategoriesAGamme do
		g[categorie] = Progression.GammeEffective(p, categorie, Catalogue.MeilleureGamme(p.Possedes, categorie))
	end
	return g
end

-- Le petit boulot de départ disparaît une fois le titre « Prometteur » atteint (palier 3) :
-- à ce stade, la chaîne rapporte plus, et les autres boulots de la ville restent là.
local PALIER_FIN_BOULOT = 3
local promptBoulot: ProximityPrompt? = nil
local function majBoulot(p: Partie)
	if not promptBoulot then
		local zone = workspace:FindFirstChild("ZoneTravail", true)
		promptBoulot = zone and zone:FindFirstChildOfClass("ProximityPrompt")
	end
	if promptBoulot then
		promptBoulot.Enabled = Niveaux.Pour(p.Abonnes).Numero < PALIER_FIN_BOULOT
	end
end

local function avancerTuto(p: Partie)
	local niveau = Niveaux.Pour(p.Abonnes).Numero
	if p.Tuto == 6 and niveau >= 2 then
		p.Tuto = 7
	end
end

local function envoyerEtat(joueur: Player)
	local session = sessions[joueur]
	if not session then
		return
	end
	local p = session.Partie
	avancerTuto(p)
	majBoulot(p)
	VieVille.Besoins(joueur, p)
	VieVille.MettreAJourMonde(p)
	Evenements.Afficher(joueur, p)
	Gloire.Verifier(joueur, p)
	Titres.Verifier(joueur, p, session.Occupe)
	local niveau = Niveaux.Pour(p.Abonnes)
	local grade = Grades.Pour(p.Abonnes)
	local gradeSuivant = Grades.Suivant(grade.Numero)
	local videos = {}
	for i = #p.Videos, math.max(1, #p.Videos - 4), -1 do
		local v = p.Videos[i]
		table.insert(videos, {
			Titre = v.Titre,
			Etoiles = v.Etoiles,
			Vues = v.VuesTotales,
			Buzz = v.Buzz,
			Format = v.Format,
			Ton = v.Ton,
			CTR = v.CTR,
			Likes = v.Likes,
			Dislikes = v.Dislikes,
			Fail = v.Fail,
			Serie = v.Serie,
			Collab = v.Collab,
			Heure = v.Heure,
			Retention = v.Retention,
			Exclu = v.Exclu,
		})
	end
	Etat:FireClient(joueur, {
		Argent = p.Argent,
		Abonnes = math.floor(p.Abonnes),
		VuesTotales = p.VuesTotales,
		Niveau = niveau.Numero,
		TitreNiveau = niveau.Titre,
		TelPerso = p.Telephone,
		Progression = Niveaux.Progression(p.Abonnes),
		Jour = p.Jour,
		Heure = p.Heure,
		Energie = p.Energie,
		EnergieMax = energieMax(p),
		Gammes = gammes(p),
		Cartons = #p.Cartons,
		Commandes = #p.Commandes,
		Tuto = p.Tuto,
		IntroVue = p.IntroVue,
		NombreVideos = p.NombreVideos,
		Videos = videos,
		Ville = Activites.EtatClient(p),
		Studio = Studio.EtatClient(p),
		Communaute = Communaute.EtatClient(p, joueur.DisplayName),
		Vie = VieVille.EtatClient(p),
		Maison = Progression.EtatClient(p),
		Carriere = Gloire.EtatClient(p),
		Grade = {
			Numero = grade.Numero,
			Nom = grade.Nom,
			Palier = grade.Palier,
			Progression = Grades.Progression(p.Abonnes),
			Suivant = if gradeSuivant then gradeSuivant.Nom else nil,
			SuivantAbonnes = if gradeSuivant then gradeSuivant.Abonnes else nil,
		},
		Boutique = Robux.EtatClient(p),
		Jeu = Evenements.EtatClient(p),
		Prod = Production.EtatClient(p),
		Social = Social.EtatClient(joueur, p),
		Historique = p.Historique,
	})
	if not session.Occupe then
		Monde.ReglerHeure(p.Heure)
	end
	Monde.MettreAJourMagasin(p.Abonnes, p.Possedes, idsCommandes(p))
end

local function sauvegarder(joueur: Player, liberer: boolean?)
	local session = sessions[joueur]
	if not session then
		return
	end
	Securite.Verifier(joueur, session.Partie)
	if session.PeutSauver then
		local ok, raison = Donnees.Sauvegarder(joueur.UserId, session.Partie, liberer)
		if not ok and raison == "verrou" then
			-- la partie a été ouverte sur un autre serveur : celui-ci ne doit plus rien écrire
			session.PeutSauver = false
			if joueur.Parent then
				joueur:Kick("Ta partie Creator Life a été ouverte ailleurs. Relance le jeu pour continuer.")
			end
			return
		end
	end
	task.spawn(Classement.Publier, joueur, session.Partie)
end

-- Livre tout de suite les commandes en attente (livraison express). Renvoie le nombre de colis.
local function livrerMaintenant(_joueur: Player, p: Partie): number
	local n = #p.Commandes
	for _, c in p.Commandes do
		table.insert(p.Cartons, c.Id)
	end
	p.Commandes = {}
	if n > 0 then
		Monde.AfficherCartons(p.Cartons)
		if p.Tuto == 4 then
			p.Tuto = 5
		end
	end
	return n
end

-- Dépense du temps et de l'énergie. Renvoie false (et prévient) si c'est impossible.
local function depenser(joueur: Player, p: Partie, heures: number, energie: number): boolean
	if p.Heure + heures > Config.HeureMax then
		notifier(joueur, "Il est trop tard pour ça. Va dormir, on verra demain.", "erreur")
		return false
	end
	if p.Energie < energie then
		notifier(
			joueur,
			`Tu es trop fatigué : il faut ⚡ {math.ceil(energie)} et il t'en reste {math.floor(p.Energie)}. Va dormir ou mange un morceau.`,
			"erreur"
		)
		return false
	end
	local ok = VieVille.PeutAgir(joueur, p, energie)
	if ok then
		-- on retient le coût de l'activité pour l'afficher sur son bouton
		local c = Activites.Courant[joueur]
		if c and os.clock() - c.T < 2 then
			Activites.Courant[joueur] = nil
			Couts.Noter(c.Id, heures, energie)
		end
	end
	return ok
end

-- ---------------------------------------------------------------- magasin

local function acheter(joueur: Player, id: string)
	local session = sessions[joueur]
	if not session or session.Occupe then
		return
	end
	local p = session.Partie
	local objet = Catalogue.Obtenir(id)
	if not objet or objet.Depart then
		return
	end
	if table.find(p.Possedes, id) or table.find(idsCommandes(p), id) or table.find(p.Cartons, id) then
		notifier(joueur, `Tu as déjà commandé « {objet.Nom} ».`, "erreur")
		return
	end
	if objet.Categorie ~= "Meuble" then
		local meilleure = Catalogue.MeilleureGamme(p.Possedes, objet.Categorie)
		for _, autre in idsCommandes(p) do
			local o = Catalogue.Obtenir(autre)
			if o and o.Categorie == objet.Categorie then
				meilleure = math.max(meilleure, o.Gamme)
			end
		end
		if meilleure >= objet.Gamme then
			notifier(joueur, "Tu as déjà mieux que ça.", "erreur")
			return
		end
	end
	local niveau = Niveaux.Pour(p.Abonnes).Numero
	if niveau < objet.Niveau then
		notifier(
			joueur,
			`Marco : « Celui-là, je te le vends quand tu seras {Niveaux.Liste[objet.Niveau].Titre}. »`,
			"erreur"
		)
		return
	end
	local prix = math.floor(objet.Prix * Progression.RemiseMagasin(p))
	if p.Argent < prix then
		notifier(joueur, `Pas assez d'argent : il te manque {prix - p.Argent} €.`, "erreur")
		return
	end

	p.Argent -= prix
	VieVille.Banque(p, `Électro Comptoir : {objet.Nom}`, -prix)
	table.insert(p.Commandes, { Id = id, JourLivraison = p.Jour + Config.DelaiLivraisonJours })
	if Robux.Express(p) then
		livrerMaintenant(joueur, p)
		notifier(joueur, "📦 Livraison express : ton carton t'attend déjà devant la porte !", "carton")
	end
	if p.Tuto == 3 then
		p.Tuto = 4
	end
	Activites.Compter(joueur, p, "achats")
	Monde.Vendeur("point")
	Scene:FireClient(joueur, "Achat", { Nom = objet.Nom, Prix = prix })
	envoyerEtat(joueur)
end

-- Le boulot chez Marco est maintenant un vrai mini-jeu de caisse (rendre la monnaie)
local function travailler(joueur: Player)
	local session = sessions[joueur]
	if not session or session.Occupe then
		return
	end
	if Niveaux.Pour(session.Partie.Abonnes).Numero >= PALIER_FIN_BOULOT then
		notifier(joueur, "Marco : « Plus besoin de bosser ici, ta chaîne paie mieux que moi ! »", "info")
		majBoulot(session.Partie)
		return
	end
	VieVille.Boulot(joueur, "caissier")
	Monde.Vendeur("cheer")
end

local function ouvrirCarton(joueur: Player, index: number)
	local session = sessions[joueur]
	if not session or session.Occupe then
		return
	end
	local p = session.Partie
	local id = p.Cartons[index]
	if not id then
		return
	end
	local objet = Catalogue.Obtenir(id)
	if not objet then
		table.remove(p.Cartons, index)
		return
	end
	session.Occupe = true
	Scene:FireClient(
		joueur,
		"Deballage",
		{ Id = id, Nom = objet.Nom, Carton = Monde.PositionCarton(index), Cible = Catalogue.CF(objet) }
	)
	task.wait(3.6)
	table.remove(p.Cartons, index)
	if not table.find(p.Possedes, id) then
		table.insert(p.Possedes, id)
	end
	p.DernierDeballage = p.Jour
	if table.find(Maison.Usure.Categories, objet.Categorie) then
		p.Usure[objet.Categorie] = 0
	end
	p.Nouveautes += 1
	if p.Tuto == 5 then
		p.Tuto = 6
	end
	Monde.AfficherAppart(p.Possedes)
	Monde.AfficherCartons(p.Cartons)
	task.wait(2.6)
	session.Occupe = false
	local ou = if objet.Categorie == "Meuble" or objet.Categorie == "Lit" then "dans l'appart" else "dans ton setup"
	notifier(joueur, `Carton ouvert : {objet.Nom} est installé {ou} !`, "carton")
	envoyerEtat(joueur)
end

-- ---------------------------------------------------------------- dormir

-- Couche le personnage sur le lit (sur le dos, tête vers la tête de lit)
local HAUTEUR_LIT = { 0.75, 2.05, 2.5 }
allonger = function(joueur: Player, p: Partie)
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoide or not racine then
		return
	end
	humanoide.Sit = false
	task.wait()
	local gamme = math.max(1, Catalogue.MeilleureGamme(p.Possedes, "Lit"))
	local lit = Progression.Lit(p)
	local dessus = lit * Vector3.new(0, HAUTEUR_LIT[gamme] or 1, 0.6)
	local cf = CFrame.fromMatrix(
		dessus + Vector3.new(0, 0.55, 0),
		lit:VectorToWorldSpace(Vector3.new(-1, 0, 0)),
		lit:VectorToWorldSpace(Vector3.new(0, 0, -1)),
		lit:VectorToWorldSpace(Vector3.new(0, -1, 0))
	)
	humanoide.PlatformStand = true
	racine.Anchored = true
	racine.CFrame = cf
end

lever = function(joueur: Player, p: Partie)
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoide or not racine then
		return
	end
	racine.CFrame = Progression.Lit(p) * CFrame.new(-4.5, 3, 3) * CFrame.Angles(0, math.rad(90), 0)
	racine.Anchored = false
	humanoide.PlatformStand = false
end

local function dormir(joueur: Player)
	local session = sessions[joueur]
	if not session or session.Occupe then
		return
	end
	session.Occupe = true
	local p = session.Partie
	allonger(joueur, p)

	local niveauAvant = Niveaux.Pour(p.Abonnes).Numero
	local vuesNuit, abonnesNuit, argentNuit = 0, 0, 0
	local gammeAmbiance = Catalogue.MeilleureGamme(p.Possedes, "Ambiance")
	local buzz: string? = nil
	local restantes = {}
	local fail: string? = nil
	local meilleureNuit = { Titre = "", Vues = 0 }
	local meubles = Catalogue.Bonus(p.Possedes) -- effets des meubles (canapé, plante, aquarium…)
	if meubles.Idee > 0 then
		p.Inspiration = math.min(6, p.Inspiration + meubles.Idee)
	end
	for _, video in p.Videos do
		local vues, abonnes = Studio.Nuit(p, video, gammeAmbiance)
		-- boutique : boosts de vues et d'abonnés
		vues = math.floor(vues * Robux.MultVues(p) * (1 + meubles.Vues))
		abonnes *= Robux.MultVues(p) * Robux.MultAbonnes(p) * (1 + meubles.Vues) * (1 + meubles.Abonnes)
		local format = Formats.Obtenir(video.Format)
		local multArgent = if format then format.MultArgent else 1
		video.VuesTotales += vues
		vuesNuit += vues
		if vues > meilleureNuit.Vues then
			meilleureNuit = { Titre = video.Titre, Vues = vues }
		end
		abonnesNuit += abonnes
		argentNuit += vues * Config.Vues.EurosParVue * multArgent
		if video.Fail and video.Age == 0 then
			fail = video.Titre
		end
		if video.Buzz and video.Age == 0 then
			buzz = video.Titre
		end
		if video.VuesTotales > p.MeilleureVideo then
			p.MeilleureVideo = video.VuesTotales
		end
		if video.Age == 0 and not video.Sem then
			video.Sem = Classement.Semaine()
		end
		if video.Sem == Classement.Semaine() then
			Classement.NoterVideo(p, video.VuesTotales)
		end
		if video.Age == 0 then
			Communaute.Commenter(p, video, vues)
		end
		Evenements.NoterVues(p, video)
		video.Age += 1
		local duree = if video.Durable then #Studio.CourbeDurable else #Config.Vues.Courbe
		if video.Age < duree then
			table.insert(restantes, video)
		end
	end
	-- On garde les vieilles vidéos dans l'historique d'affichage seulement si elles font encore des vues
	p.Videos = restantes
	if Progression.Employe(p, "sam") then
		argentNuit *= 1.15
	end
	argentNuit *= Robux.MultArgent(p)
	Classement.AjouterVues(p, vuesNuit)
	argentNuit = math.floor(argentNuit)
	p.Abonnes += abonnesNuit
	p.VuesTotales += vuesNuit
	p.Argent += argentNuit
	VieVille.Banque(p, "Revenus pub de la nuit", argentNuit)
	local merchNuit = Gloire.Nuit(joueur, p)
	local prodNuit = Production.Nuit(joueur, p)
	Social.Compter(joueur, p, "vues", vuesNuit)

	p.Jour += 1
	p.Heure = Config.HeureReveil
	local cadeauVip = Robux.CadeauDuMatin(p)
	p.Energie = energieMax(p)
	VieVille.Nuit(p)
	local salaires = Progression.Nuit(joueur, p)
	Activites.Preparer(joueur, p)
	Studio.Matin(joueur, p)
	Communaute.Matin(joueur, p, vuesNuit)
	Gloire.Matin(joueur, p)
	Evenements.Matin(joueur, p)

	-- Livraisons du matin
	local livres = 0
	local enAttente = {}
	for _, commande in p.Commandes do
		if commande.JourLivraison <= p.Jour then
			table.insert(p.Cartons, commande.Id)
			livres += 1
		else
			table.insert(enAttente, commande)
		end
	end
	p.Commandes = enAttente

	if p.Tuto == 2 then
		p.Tuto = 3
	end
	if p.Tuto == 4 and livres > 0 then
		p.Tuto = 5
	end

	local niveauApres = Niveaux.Pour(p.Abonnes)
	if niveauAvant < PALIER_FIN_BOULOT and niveauApres.Numero >= PALIER_FIN_BOULOT then
		task.delay(
			6,
			notifier,
			joueur,
			"Marco : « Fini la caisse ! Tu vis de ta chaîne maintenant. Bravo ! »",
			"defi"
		)
	end
	Monde.AfficherCartons(p.Cartons)
	-- la nuit passe : le ciel avance jusqu'au matin pendant la cinématique
	Monde.ReglerHeure(p.Heure, 7)
	local reveil = Instance.new("BindableEvent")
	session.AttendReveil = reveil
	Sommeil:FireClient(joueur, livres > 0, {
		Jour = p.Jour,
		Vues = vuesNuit,
		Abonnes = math.floor(p.Abonnes) - math.floor(p.Abonnes - abonnesNuit),
		Argent = argentNuit,
		Colis = livres,
		Buzz = buzz,
		Fail = fail,
		Salaires = salaires,
		Merch = merchNuit,
		Prod = if prodNuit > 0 then prodNuit else nil,
		PlanLit = { Progression.Lit(p) * Vector3.new(0, 11, 4.5), Progression.Lit(p) * Vector3.new(0, 1.5, 0) },
		NiveauAvant = niveauAvant,
		NiveauApres = niveauApres.Numero,
		TitreNiveau = niveauApres.Titre,
		Debloque = niveauApres.Debloque,
		TotalAbonnes = math.floor(p.Abonnes),
		Grade = Grades.Pour(p.Abonnes).Numero,
		ProgressionTitre = Grades.Progression(p.Abonnes),
		Meilleure = if meilleureNuit.Vues > 0 then meilleureNuit else nil,
		Cadeau = cadeauVip,
	})
	task.spawn(sauvegarder, joueur)
	-- on attend que le client ait fini la cinématique (ou 40 s au plus)
	task.delay(40, function()
		reveil:Fire()
	end)
	reveil.Event:Wait()
	session.AttendReveil = nil
	lever(joueur, p)
	session.Occupe = false
	envoyerEtat(joueur)
	task.delay(1.5, Communaute.ApresReveil, joueur, p)
	task.delay(4, Progression.ApresReveil, joueur, p)
	task.delay(9, Gloire.ApresReveil, joueur, p)
end

-- ---------------------------------------------------------------- joueurs

local function joueurArrive(joueur: Player)
	-- Jeu solo : un seul joueur par serveur
	if #Players:GetPlayers() > 1 then
		joueur:Kick(
			"Creator Life est un jeu solo : un seul joueur par serveur. Relance le jeu pour avoir ta propre ville."
		)
		return
	end
	local partie, peutSauver, chargement = Donnees.Charger(joueur.UserId)
	if not joueur.Parent then
		if peutSauver then
			-- parti pendant le chargement : on rend le verrou tout de suite
			Donnees.Sauvegarder(joueur.UserId, partie, true)
		end
		return
	end
	if chargement == "verrouille" then
		joueur:Kick(
			"Ta partie est encore en train de se sauvegarder sur un autre serveur. Attends une minute et relance le jeu : rien n'est perdu."
		)
		return
	end
	sessions[joueur] = { Partie = partie, PeutSauver = peutSauver, Occupe = false }
	Securite.Recaler(joueur, partie)
	if peutSauver then
		-- copie de secours de la partie telle qu'elle était à l'arrivée (une par jour au plus)
		task.spawn(Donnees.Copier, joueur.UserId, partie)
	end
	Robux.VerifierPass(joueur, partie)
	if partie.IntroVue then
		local voiture = workspace:FindFirstChild("VoitureParents", true)
		if voiture then
			voiture:Destroy()
		end
	end
	Monde.AfficherAppart(partie.Possedes)
	Progression.Afficher(partie)
	Monde.AfficherCartons(partie.Cartons)
	Activites.Preparer(joueur, partie)
	Monde.Foule(if partie.MeetUp.Jour == partie.Jour and not partie.MeetUp.Fait then 12 else 0)
	task.spawn(Gloire.Arrivee, joueur, partie)
	Social.Arrivee(joueur, partie)
	if not peutSauver then
		notifier(joueur, "Sauvegarde indisponible : ta partie ne sera pas gardée cette fois.", "erreur")
	end
	envoyerEtat(joueur)
	task.spawn(Classement.Publier, joueur, partie)
end

local function joueurPart(joueur: Player)
	Studio.Annuler(joueur)
	sauvegarder(joueur, true) -- rend le verrou : le joueur peut relancer tout de suite
	local session = sessions[joueur]
	if session then
		task.spawn(Classement.EcrireProfil, joueur, session.Partie)
	end
	sessions[joueur] = nil
end

function Partie.Demarrer()
	Monde.Construire({
		Acheter = acheter,
		Travailler = travailler,
		Dormir = dormir,
		Filmer = Studio.Menu,
		OuvrirCarton = ouvrirCarton,
	})

	-- titres, classement mondial, boutique Robux
	local function partieJoueur(joueur: Player): Partie?
		local s = sessions[joueur]
		return s and s.Partie
	end
	local function estVip(joueur: Player): boolean
		local p = partieJoueur(joueur)
		return p ~= nil and Robux.NiveauVip(p) > 0
	end
	Titres.Initialiser(partieJoueur)
	Classement.Initialiser({ Partie = partieJoueur, Vip = estVip })
	Robux.Initialiser({
		Partie = partieJoueur,
		PeutSauver = function(joueur)
			local s = sessions[joueur]
			return s ~= nil and s.PeutSauver
		end,
		Sauver = function(joueur)
			local s = sessions[joueur]
			return s ~= nil and s.PeutSauver and Donnees.Sauvegarder(joueur.UserId, s.Partie)
		end,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		EnergieMax = energieMax,
		Livrer = livrerMaintenant,
		AfficherCartons = function(p)
			Monde.AfficherCartons(p.Cartons)
		end,
		Banque = VieVille.Banque,
		Style = Titres.Style,
	})
	-- panneau de test (F8)
	Admin.Initialiser({
		Partie = partieJoueur,
		Remplacer = function(joueur, neuve)
			local s = sessions[joueur]
			if not s then
				return
			end
			s.Partie = neuve
			Securite.Recaler(joueur, neuve)
			if s.PeutSauver then
				Donnees.Sauvegarder(joueur.UserId, neuve, true)
			end
			s.PeutSauver = false -- plus rien n'écrit par-dessus avant la relance
			task.delay(3, function()
				if joueur.Parent then
					joueur:Kick("Partie remplacée depuis le panneau de test. Relance le jeu pour la charger.")
				end
			end)
		end,
		Dormir = dormir,
		EnvoyerEtat = envoyerEtat,
		Notifier = notifier,
		EnergieMax = energieMax,
		Sauver = function(joueur)
			local s = sessions[joueur]
			return s ~= nil and s.PeutSauver and (Donnees.Sauvegarder(joueur.UserId, s.Partie))
		end,
	})

	-- la création de vidéos (menu, tournage, montage, miniature, titre, séries, collabs)
	Studio.Initialiser({
		Partie = function(joueur)
			local s = sessions[joueur]
			return s and s.Partie
		end,
		Occupe = function(joueur)
			local s = sessions[joueur]
			return s == nil or s.Occupe
		end,
		SetOccupe = function(joueur, occupe)
			local s = sessions[joueur]
			if s then
				s.Occupe = occupe
			end
		end,
		Depenser = depenser,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Gammes = gammes,
		EnergieMax = energieMax,
		Asseoir = function(joueur)
			local perso = joueur.Character
			local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
			local siege = Monde.Siege()
			if humanoide and siege and siege.Occupant ~= humanoide then
				siege:Sit(humanoide)
			end
		end,
		ConsommerInspiration = function(p)
			-- carnet d'idées de la boutique : inspiration au maximum, sans toucher à la réserve
			if p.Achats.Idees > 0 then
				p.Achats.Idees -= 1
				return 1
			end
			return Activites.ConsommerInspiration(p)
		end,
		ApresVideo = function(joueur, p, formatId, lieu, etoiles)
			p.Stats["f_" .. formatId] = (p.Stats["f_" .. formatId] or 0) + 1 -- format préféré (boutique)
			Activites.ApresVideo(joueur, p, formatId, lieu, etoiles)
			Communaute.ApresVideo(joueur, p)
		end,
		Live = Live.Lancer,
		LiveRaison = function(p)
			return Gloire.Raison(p, "bureau") or Live.Raison(p)
		end,
		Compter = Activites.Compter,
		Dialogue = function(joueur, nom, texte)
			Dialogue:FireClient(joueur, nom, texte)
		end,
		Geste = Monde.Geste,
		EffetVille = VieVille.EffetTournage,
		Maison = {
			Lancement = Progression.Lancement,
			Effet = Progression.Effet,
			MultAbonnes = Progression.MultAbonnes,
			BonusCTR = Progression.BonusCTR,
			Plans = Progression.Plans,
			Placer = Progression.Placer,
		},
		Jeu = {
			Video = function(joueur, p, formatId, etoiles, lignes)
				return Evenements.Video(joueur, p, formatId, etoiles, lignes)
			end,
			ApresPublication = Evenements.ApresPublication,
		},
		Carriere = {
			MenuInfo = Gloire.MenuInfo,
			Raison = Gloire.Raison,
			Bonus = Gloire.Bonus,
			Video = Gloire.Video,
		},
		Remotes = {
			MenuTournage = MenuTournage,
			DebutTournage = DebutTournage,
			FinTournage = FinTournage,
			Scene = Scene,
		},
	})

	-- les activités de la ville (café, sport, voisins, idées…)
	-- fenêtre de choix (drama, meet-up…) : renvoie l'option choisie (0 si pas de réponse)
	local attentesChoix: { [Player]: { Jeton: number, Fin: BindableEvent, Index: number } } = {}
	local function choix(
		joueur: Player,
		titre: string,
		texte: string,
		options: { string },
		bloques: { boolean }?
	): number
		local fin = Instance.new("BindableEvent")
		local a = { Jeton = math.random(1, 1e9), Fin = fin, Index = 0 }
		attentesChoix[joueur] = a
		ChoixRemote:FireClient(joueur, a.Jeton, titre, texte, options, bloques or {})
		task.delay(90, function()
			fin:Fire()
		end)
		fin.Event:Wait()
		attentesChoix[joueur] = nil
		fin:Destroy()
		if bloques and bloques[a.Index] then
			return 0
		end
		return a.Index
	end
	ChoixRemote.OnServerEvent:Connect(Securite.Garde("Choix", 6, function(joueur, jeton, index)
		local a = attentesChoix[joueur]
		if a and jeton == a.Jeton and type(index) == "number" then
			a.Index = math.floor(index)
			a.Fin:Fire()
		end
	end))
	local function partieDe(joueur: Player): Partie?
		local s = sessions[joueur]
		return s and s.Partie
	end
	local function occupe(joueur: Player): boolean
		local s = sessions[joueur]
		return s == nil or s.Occupe
	end
	local function setOccupe(joueur: Player, o: boolean)
		local s = sessions[joueur]
		if s then
			s.Occupe = o
		end
	end
	local function avancer(_joueur: Player, p: Partie, heures: number, energie: number)
		p.Heure += heures
		p.Energie = math.max(0, p.Energie - energie)
	end
	local function scene(joueur: Player, nom: string, donnees: any)
		Scene:FireClient(joueur, nom, donnees)
	end
	local function dialogue(joueur: Player, nom: string, texte: string)
		Dialogue:FireClient(joueur, nom, texte)
	end
	local function miniJeu(joueur: Player, titre: string, jeu: string, facilite: number): number
		local s = sessions[joueur]
		if not s then
			return 0
		end
		local fin = Instance.new("BindableEvent")
		local attente = { Jeton = math.random(1, 1e9), Fin = fin, Score = 0 }
		s.MiniJeu = attente
		MiniJeu:FireClient(joueur, attente.Jeton, titre, jeu, facilite)
		local debut = os.clock()
		task.delay(40, function()
			fin:Fire()
		end)
		fin.Event:Wait()
		s.MiniJeu = nil
		fin:Destroy()
		if os.clock() - debut < Config.Tournage.DureeSecondes - 2 then
			return 0
		end
		return attente.Score
	end
	Communaute.Initialiser({
		Partie = partieDe,
		Occupe = occupe,
		SetOccupe = setOccupe,
		Depenser = depenser,
		Avancer = avancer,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Dialogue = dialogue,
		Choix = choix,
		MiniJeu = miniJeu,
		Scene = scene,
		Compter = Activites.Compter,
		Foule = Monde.Foule,
	})
	Evenements.Initialiser({
		Partie = partieDe,
		Occupe = occupe,
		SetOccupe = setOccupe,
		Depenser = depenser,
		Avancer = avancer,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Message = Communaute.Message,
		Banque = VieVille.Banque,
		MiniJeu = miniJeu,
		Compter = Activites.Compter,
		Scene = scene,
	})
	Social.Initialiser({
		Partie = partieDe,
		Occupe = occupe,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Message = Communaute.Message,
		Banque = VieVille.Banque,
		Choix = choix,
		VisiteAmi = Progression.VisiteAmi,
	})
	Production.Initialiser({
		Partie = partieDe,
		Occupe = occupe,
		Depenser = depenser,
		Avancer = avancer,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Message = Communaute.Message,
		Banque = VieVille.Banque,
		Compter = Activites.Compter,
	})
	Live.Initialiser({
		Partie = partieDe,
		SetOccupe = setOccupe,
		Depenser = depenser,
		Avancer = avancer,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Gammes = gammes,
		Asseoir = function(joueur)
			local perso = joueur.Character
			local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
			local siege = Monde.Siege()
			if humanoide and siege and siege.Occupant ~= humanoide then
				siege:Sit(humanoide)
			end
		end,
		Compter = Activites.Compter,
		Remote = LiveRemote,
		Plan = function(joueur)
			local s = sessions[joueur]
			if not s then
				return nil
			end
			return (Progression.Plans(s.Partie, "bureau"))
		end,
	})
	Fans.Demarrer({
		Partie = partieDe,
		Occupe = occupe,
		SetOccupe = setOccupe,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Dialogue = dialogue,
		Scene = scene,
		Compter = Activites.Compter,
		Avancer = avancer,
	}, workspace)
	VieVille.Initialiser({
		Partie = partieDe,
		Occupe = occupe,
		SetOccupe = setOccupe,
		Depenser = depenser,
		Avancer = avancer,
		EnergieMax = energieMax,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Dialogue = dialogue,
		Choix = choix,
		MiniJeu = miniJeu,
		Scene = scene,
		Compter = Activites.Compter,
		RemoteBoutique = BoutiqueRemote,
	})
	Progression.Initialiser({
		Partie = partieDe,
		Occupe = occupe,
		SetOccupe = setOccupe,
		Depenser = depenser,
		Avancer = avancer,
		EnergieMax = energieMax,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Dialogue = dialogue,
		Choix = choix,
		Scene = scene,
		Compter = Activites.Compter,
		Banque = VieVille.Banque,
		Habiller = VieVille.Habiller,
		Manger = VieVille.Manger,
		Teleporter = function(joueur, cf)
			local perso = joueur.Character
			if perso then
				local h = perso:FindFirstChildOfClass("Humanoid")
				if h then
					h.Sit = false
				end
				perso:PivotTo(cf)
			end
		end,
	})
	Gloire.Initialiser({
		NiveauVip = Robux.NiveauVip,
		Partie = partieDe,
		Occupe = occupe,
		SetOccupe = setOccupe,
		Depenser = depenser,
		Avancer = avancer,
		EnergieMax = energieMax,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Dialogue = dialogue,
		Choix = choix,
		Scene = scene,
		Banque = VieVille.Banque,
		Message = Communaute.Message,
		Habiller = VieVille.Habiller,
		A = Progression.A,
		AfficherExclusifs = function(p, pseudo)
			Monde.AfficherExclusifs(p.Exclusifs, pseudo, if p.Merch.Cree then p.Merch.Nom else nil, p.Merch.Couleur)
		end,
		Teleporter = function(joueur, cf)
			local perso = joueur.Character
			if perso then
				local h = perso:FindFirstChildOfClass("Humanoid")
				if h then
					h.Sit = false
				end
				perso:PivotTo(cf)
			end
		end,
	})
	local ACTIONS_VILLE = { vehicule = true, manger = true, nourrir = true, jouer = true, caresser = true }
	local FONDS_TEL = { nuit = true, aurore = true, ocean = true, foret = true, elyx = true, neon = true }
	local function listeIds(x: any): { string }
		local res = {}
		if type(x) == "table" then
			for _, v in x do
				if type(v) == "string" and #v <= 24 and #res < 40 then
					table.insert(res, v)
				end
			end
		end
		return res
	end
	ActionTel.OnServerEvent:Connect(Securite.Garde("ActionTel", 8, function(joueur, action, a, b)
		if action == "tel_perso" then
			local s = sessions[joueur]
			if s and type(a) == "table" then
				s.Partie.Telephone = {
					Ordre = listeIds(a.Ordre),
					Caches = listeIds(a.Caches),
					Fond = if type(a.Fond) == "string" and FONDS_TEL[a.Fond] then a.Fond else "nuit",
				}
			end
			return
		end
		if type(action) == "string" and ACTIONS_VILLE[action] then
			VieVille.Action(joueur, action, a)
		elseif type(action) == "string" and Progression.Actions[action] then
			Progression.Action(joueur, action, a, b)
		elseif type(action) == "string" and (Gloire.Actions :: any)[action] then
			Gloire.Action(joueur, action, a, b)
		elseif type(action) == "string" and (Production.Actions :: any)[action] then
			Production.Action(joueur, action, a)
		elseif type(action) == "string" and (Social.Actions :: any)[action] then
			Social.Action(joueur, action, a, b)
		else
			Communaute.Action(joueur, action, a, b)
		end
	end))

	Activites.Initialiser({
		Partie = function(joueur)
			local s = sessions[joueur]
			return s and s.Partie
		end,
		Occupe = function(joueur)
			local s = sessions[joueur]
			return s == nil or s.Occupe
		end,
		SetOccupe = function(joueur, occupe)
			local s = sessions[joueur]
			if s then
				s.Occupe = occupe
			end
		end,
		Depenser = depenser,
		Avancer = function(_joueur, p, heures, energie)
			p.Heure += heures
			p.Energie = math.max(0, p.Energie - energie)
		end,
		EnergieMax = energieMax,
		Notifier = notifier,
		EnvoyerEtat = envoyerEtat,
		Menu = Studio.Menu,
		Parler = Studio.Parler,
		MiniJeu = function(joueur, titre, jeu, facilite)
			local s = sessions[joueur]
			if not s then
				return 0
			end
			local fin = Instance.new("BindableEvent")
			local jeton = math.random(1, 1e9)
			local attente = { Jeton = jeton, Fin = fin, Score = 0 }
			s.MiniJeu = attente
			MiniJeu:FireClient(joueur, jeton, titre, jeu, facilite)
			local debut = os.clock()
			task.delay(40, function()
				fin:Fire()
			end)
			fin.Event:Wait()
			s.MiniJeu = nil
			fin:Destroy()
			-- un score rendu trop vite est ignoré
			if os.clock() - debut < Config.Tournage.DureeSecondes - 2 then
				return 0
			end
			return attente.Score
		end,
		Dialogue = function(joueur, nom, texte)
			Dialogue:FireClient(joueur, nom, texte)
		end,
		Geste = Monde.Geste,
		MeetUp = Communaute.MeetUp,
		Points = function()
			return Monde.Points
		end,
		Ville = function(joueur, id)
			return VieVille.Declencher(joueur, id) or Progression.Declencher(joueur, id)
		end,
		Manger = VieVille.Manger,
		ApresCompter = function(joueur, p, cle, n)
			Gloire.Compter(joueur, p, cle, n)
			Social.Compter(joueur, p, cle, n)
		end,
	})
	MiniJeu.OnServerEvent:Connect(Securite.Garde("MiniJeu", 4, function(joueur, jeton, score)
		local s = sessions[joueur]
		local attente = s and s.MiniJeu
		if attente and jeton == attente.Jeton then
			attente.Score = if type(score) == "number" and score == score then math.clamp(score, 0, 1) else 0
			attente.Fin:Fire()
		end
	end))
	Reveil.OnServerEvent:Connect(Securite.Garde("Reveil", 4, function(joueur)
		local session = sessions[joueur]
		if session and session.AttendReveil then
			session.AttendReveil:Fire()
		end
	end))
	IntroFinie.OnServerEvent:Connect(Securite.Garde("IntroFinie", 2, function(joueur)
		local session = sessions[joueur]
		if session and not session.Partie.IntroVue then
			session.Partie.IntroVue = true
			local voiture = workspace:FindFirstChild("VoitureParents", true)
			if voiture then
				voiture:Destroy()
			end
			envoyerEtat(joueur)
		end
	end))
	-- Le client redemande l'état quand son interface est prête
	Etat.OnServerEvent:Connect(Securite.Garde("Etat", 3, envoyerEtat))

	Couts.Initialiser()
	Players.PlayerAdded:Connect(joueurArrive)
	for _, joueur in Players:GetPlayers() do
		task.spawn(joueurArrive, joueur)
	end
	Players.PlayerRemoving:Connect(joueurPart)

	game:BindToClose(function()
		local restants = 0
		for joueur in sessions do
			restants += 1
			task.spawn(function()
				sauvegarder(joueur, true)
				restants -= 1
			end)
		end
		local debut = os.clock()
		while restants > 0 and os.clock() - debut < 25 do
			task.wait(0.2)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.SauvegardeAutoSecondes)
			for joueur in sessions do
				task.spawn(sauvegarder, joueur)
			end
		end
	end)
end

return Partie
