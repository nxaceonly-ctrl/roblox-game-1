--!strict
-- Les règles du jeu : filmer, acheter, travailler, dormir, ouvrir les cartons.
-- Le jeu est solo : un joueur par serveur (régler « Max Players » à 1 dans Studio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Donnees = require(script.Parent.Donnees)
local Monde = require(script.Parent.Monde)
local Activites = require(script.Parent.Activites)

type Partie = Donnees.Partie
type Session = {
	Partie: Partie,
	PeutSauver: boolean,
	Occupe: boolean,
	Tournage: { Format: string, Debut: number, Lieu: string? }?,
	AttendReveil: BindableEvent?,
	DernierJeu: string?,
	MiniJeu: { Jeton: number, Fin: BindableEvent, Score: number }?,
}

-- Les mini-jeux possibles pour chaque format (tirés au hasard, jamais deux fois le même de suite)
local JEUX_PAR_FORMAT: { [string]: { string } } = {
	short = { "bulles", "chat", "cadrage", "memoire" },
	vlog = { "cadrage", "chat", "bulles" },
	gaming = { "esquive", "rythme", "memoire" },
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
local IntroFinie = remote("IntroFinie")
local MiniJeu = remote("MiniJeu")
local Dialogue = remote("Dialogue")
Remotes.Parent = ReplicatedStorage

local sessions: { [Player]: Session } = {}
local allonger: (Player, Partie) -> ()
local lever: (Player) -> ()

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
	return Config.EnergieMax + (Catalogue.ConfortLit[gammeLit] or 0) + p.Forme * 2
end

local function gammes(p: Partie): { [string]: number }
	local g = {}
	for _, categorie in Catalogue.CategoriesAGamme do
		g[categorie] = Catalogue.MeilleureGamme(p.Possedes, categorie)
	end
	return g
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
	local niveau = Niveaux.Pour(p.Abonnes)
	local videos = {}
	for i = #p.Videos, math.max(1, #p.Videos - 4), -1 do
		local v = p.Videos[i]
		table.insert(videos, { Titre = v.Titre, Etoiles = v.Etoiles, Vues = v.VuesTotales, Buzz = v.Buzz })
	end
	Etat:FireClient(joueur, {
		Argent = p.Argent,
		Abonnes = math.floor(p.Abonnes),
		VuesTotales = p.VuesTotales,
		Niveau = niveau.Numero,
		TitreNiveau = niveau.Titre,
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
	})
	if not session.Occupe then
		Monde.ReglerHeure(p.Heure)
	end
	Monde.MettreAJourMagasin(p.Abonnes, p.Possedes, idsCommandes(p))
end

local function sauvegarder(joueur: Player)
	local session = sessions[joueur]
	if session and session.PeutSauver then
		Donnees.Sauvegarder(joueur.UserId, session.Partie)
	end
end

-- Dépense du temps et de l'énergie. Renvoie false (et prévient) si c'est impossible.
local function depenser(joueur: Player, p: Partie, heures: number, energie: number): boolean
	if p.Heure + heures > Config.HeureMax then
		notifier(joueur, "Il est trop tard pour ça. Va dormir, on verra demain.", "erreur")
		return false
	end
	if p.Energie < energie then
		notifier(joueur, "Tu es trop fatigué. Va dormir pour récupérer.", "erreur")
		return false
	end
	return true
end

local function formatHeure(h: number): string
	local heures = math.floor(h)
	local minutes = math.floor((h - heures) * 60 + 0.5)
	return string.format("%dh%02d", heures, minutes)
end

-- ---------------------------------------------------------------- filmer

local function filmer(joueur: Player, formatId: string, lieu: string?)
	local session = sessions[joueur]
	if not session or session.Occupe then
		return
	end
	local p = session.Partie
	local format = Formats.Obtenir(formatId)
	if not format then
		return
	end
	local niveau = Niveaux.Pour(p.Abonnes).Numero
	if niveau < format.Niveau then
		notifier(joueur, `Les vidéos « {format.Nom} » se débloquent au niveau {format.Niveau}.`, "erreur")
		return
	end
	local gammeOrdi = Catalogue.MeilleureGamme(p.Possedes, "Ordinateur")
	if format.BesoinOrdinateur and gammeOrdi < 1 then
		notifier(joueur, "Il te faut un ordinateur pour ça. Le vieux portable est au magasin d'en face.", "erreur")
		return
	end
	local heures = format.Heures + Formats.HeuresMontage(format, gammeOrdi)
	if not depenser(joueur, p, heures, format.Energie) then
		return
	end

	session.Occupe = true
	session.Tournage = { Format = formatId, Debut = os.clock(), Lieu = lieu }
	-- au bureau, le joueur s'assoit (le vlog se tourne debout, là où il est)
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	local siege = Monde.Siege()
	if formatId ~= "vlog" and humanoide and siege and siege.Occupant ~= humanoide then
		siege:Sit(humanoide)
	end
	-- Un bon micro et une bonne lumière rendent le mini-jeu plus facile
	local g = gammes(p)
	local facilite = math.clamp(((g.Micro or 0) + (g.Lumiere or 0) - 2) / 6, 0, 1)
	-- un mini-jeu différent de la dernière fois
	local jeux = table.clone(JEUX_PAR_FORMAT[formatId] or { "bulles" })
	local k = table.find(jeux, session.DernierJeu or "")
	if k and #jeux > 1 then
		table.remove(jeux, k)
	end
	local jeu = jeux[math.random(1, #jeux)]
	session.DernierJeu = jeu
	DebutTournage:FireClient(joueur, formatId, facilite, jeu)
end

local function calculerEtoiles(p: Partie, formatId: string, score: number, bonus: number): number
	local g = gammes(p)
	local setup = ((g.Camera or 0) + (g.Micro or 0) + (g.Lumiere or 0) + (g.Ordinateur or 0)) / 16
	local etoiles = 0.5 + 2.5 * score + 2 * setup + math.min(0.5, Catalogue.Style(p.Possedes) * 0.05) + bonus
	if formatId == "vlog" then
		etoiles += 0.25 -- la ville fait un beau décor, même avec un petit setup
	end
	if formatId == "gaming" then
		etoiles += math.max(0, (g.Ecran or 1) - 1) * 0.15
	end
	etoiles = math.clamp(etoiles, 1, 5)
	return math.floor(etoiles * 2 + 0.5) / 2
end

local function finTournage(joueur: Player, scoreRecu: unknown)
	local session = sessions[joueur]
	if not session or not session.Tournage then
		return
	end
	local tournage = session.Tournage
	session.Tournage = nil
	session.Occupe = false

	local p = session.Partie
	local format = Formats.Obtenir(tournage.Format)
	if not format then
		return
	end
	-- Le client ne peut pas tricher sur la durée ni sur le score
	local score = if type(scoreRecu) == "number" and scoreRecu == scoreRecu then math.clamp(scoreRecu, 0, 1) else 0
	if os.clock() - tournage.Debut < Config.Tournage.DureeSecondes - 2 then
		score = math.min(score, 0.2)
	end

	local gammeOrdi = Catalogue.MeilleureGamme(p.Possedes, "Ordinateur")
	local heures = format.Heures + Formats.HeuresMontage(format, gammeOrdi)
	p.Heure += heures
	p.Energie = math.max(0, p.Energie - format.Energie)

	local etoiles = calculerEtoiles(p, format.Id, score, Activites.ConsommerInspiration(p))
	local buzz = false
	if etoiles >= Config.Buzz.EtoilesMin then
		local chance = (
			Config.Buzz.ChanceDeBase + (etoiles - Config.Buzz.EtoilesMin) * 2 * Config.Buzz.ChanceParDemiEtoile
		) * format.MultBuzz
		buzz = math.random() < chance
	end
	local qualite = (etoiles / 3) ^ 1.6
	local alea = Config.Vues.AleaMin + math.random() * (Config.Vues.AleaMax - Config.Vues.AleaMin)
	local vues = (Config.Vues.Base + p.Abonnes * Config.Vues.ParAbonne) * qualite * format.MultVues * alea
	if buzz then
		vues *= Config.Buzz.Multiplicateur
	end

	local titre = format.Titres[math.random(1, #format.Titres)]
	p.NombreVideos += 1
	table.insert(p.Videos, {
		Titre = titre,
		Format = format.Id,
		Etoiles = etoiles,
		Buzz = buzz,
		VuesJour1 = math.max(1, math.floor(vues)),
		Age = 0,
		VuesTotales = 0,
		Jour = p.Jour,
	})
	if p.Tuto == 1 then
		p.Tuto = 2
	end
	Activites.ApresVideo(joueur, p, format.Id, tournage.Lieu, etoiles)

	notifier(
		joueur,
		`Vidéo publiée : « {titre} » ({etoiles} étoiles). Les vues arrivent pendant la nuit. Il est {formatHeure(
			p.Heure
		)}.`,
		"video"
	)
	envoyerEtat(joueur)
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
		notifier(joueur, `Marco : « Celui-là, je te le vends quand tu seras niveau {objet.Niveau}. »`, "erreur")
		return
	end
	if p.Argent < objet.Prix then
		notifier(joueur, `Pas assez d'argent : il te manque {objet.Prix - p.Argent} €.`, "erreur")
		return
	end

	p.Argent -= objet.Prix
	table.insert(p.Commandes, { Id = id, JourLivraison = p.Jour + Config.DelaiLivraisonJours })
	if p.Tuto == 3 then
		p.Tuto = 4
	end
	Monde.Vendeur("point")
	Scene:FireClient(joueur, "Achat", { Nom = objet.Nom, Prix = objet.Prix })
	envoyerEtat(joueur)
end

local function travailler(joueur: Player)
	local session = sessions[joueur]
	if not session or session.Occupe then
		return
	end
	local p = session.Partie
	if not depenser(joueur, p, Config.Boulot.Heures, Config.Boulot.Energie) then
		return
	end
	session.Occupe = true
	Scene:FireClient(joueur, "Travail", { Heures = Config.Boulot.Heures, Paye = Config.Boulot.Paye })
	task.wait(1.2)
	p.Heure += Config.Boulot.Heures
	p.Energie -= Config.Boulot.Energie
	p.Argent += Config.Boulot.Paye
	Monde.ReglerHeure(p.Heure, 3)
	task.wait(3.2)
	Monde.Vendeur("cheer")
	session.Occupe = false
	Activites.Compter(joueur, p, "travail")
	notifier(
		joueur,
		`Tu as tenu la caisse avec Marco : +{Config.Boulot.Paye} €. Il est {formatHeure(p.Heure)}.`,
		"argent"
	)
	envoyerEtat(joueur)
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
	local dessus = Lieux.A(Lieux.Lit.X, HAUTEUR_LIT[gamme] or 1, Lieux.Lit.Z + 0.6)
	local cf = CFrame.fromMatrix(
		dessus + Vector3.new(0, 0.55, 0),
		Vector3.new(-1, 0, 0),
		Vector3.new(0, 0, -1),
		Vector3.new(0, -1, 0)
	)
	humanoide.PlatformStand = true
	racine.Anchored = true
	racine.CFrame = cf
end

lever = function(joueur: Player)
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoide or not racine then
		return
	end
	racine.CFrame = CFrame.new(Lieux.A(10.5, 3, -9)) * CFrame.Angles(0, math.rad(90), 0)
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
	for _, video in p.Videos do
		local part = Config.Vues.Courbe[video.Age + 1] or 0
		local vues = math.floor(video.VuesJour1 * part + 0.5)
		local format = Formats.Obtenir(video.Format)
		local multArgent = if format then format.MultArgent else 1
		video.VuesTotales += vues
		vuesNuit += vues
		abonnesNuit += vues * Config.Vues.TauxAbonnement * (video.Etoiles / 3) * (1 + gammeAmbiance * 0.1)
		argentNuit += vues * Config.Vues.EurosParVue * multArgent
		if video.Buzz and video.Age == 0 then
			buzz = video.Titre
		end
		if video.VuesTotales > p.MeilleureVideo then
			p.MeilleureVideo = video.VuesTotales
		end
		video.Age += 1
		if video.Age < #Config.Vues.Courbe then
			table.insert(restantes, video)
		end
	end
	-- On garde les vieilles vidéos dans l'historique d'affichage seulement si elles font encore des vues
	p.Videos = restantes
	argentNuit = math.floor(argentNuit)
	p.Abonnes += abonnesNuit
	p.VuesTotales += vuesNuit
	p.Argent += argentNuit

	p.Jour += 1
	p.Heure = Config.HeureReveil
	p.Energie = energieMax(p)
	Activites.Preparer(joueur, p)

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
		NiveauAvant = niveauAvant,
		NiveauApres = niveauApres.Numero,
		TitreNiveau = niveauApres.Titre,
		Debloque = niveauApres.Debloque,
	})
	task.spawn(sauvegarder, joueur)
	-- on attend que le client ait fini la cinématique (ou 40 s au plus)
	task.delay(40, function()
		reveil:Fire()
	end)
	reveil.Event:Wait()
	session.AttendReveil = nil
	lever(joueur)
	session.Occupe = false
	envoyerEtat(joueur)
end

-- ---------------------------------------------------------------- joueurs

local function joueurArrive(joueur: Player)
	-- Jeu solo : un seul joueur par serveur
	if #Players:GetPlayers() > 1 then
		joueur:Kick(
			"Zéro Abonné est un jeu solo : un seul joueur par serveur. Relance le jeu pour avoir ta propre ville."
		)
		return
	end
	local partie, peutSauver = Donnees.Charger(joueur.UserId)
	if not joueur.Parent then
		return
	end
	sessions[joueur] = { Partie = partie, PeutSauver = peutSauver, Occupe = false, Tournage = nil }
	if partie.IntroVue then
		local voiture = workspace:FindFirstChild("VoitureParents", true)
		if voiture then
			voiture:Destroy()
		end
	end
	Monde.AfficherAppart(partie.Possedes)
	Monde.AfficherCartons(partie.Cartons)
	Activites.Preparer(joueur, partie)
	if not peutSauver then
		notifier(joueur, "Sauvegarde indisponible : ta partie ne sera pas gardée cette fois.", "erreur")
	end
	envoyerEtat(joueur)
end

local function joueurPart(joueur: Player)
	sauvegarder(joueur)
	sessions[joueur] = nil
end

function Partie.Demarrer()
	Monde.Construire({
		Acheter = acheter,
		Travailler = travailler,
		Dormir = dormir,
		Filmer = filmer,
		OuvrirCarton = ouvrirCarton,
	})

	FinTournage.OnServerEvent:Connect(finTournage)

	-- les activités de la ville (café, sport, voisins, idées…)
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
		Filmer = filmer,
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
		Points = function()
			return Monde.Points
		end,
	})
	MiniJeu.OnServerEvent:Connect(function(joueur, jeton, score)
		local s = sessions[joueur]
		local attente = s and s.MiniJeu
		if attente and jeton == attente.Jeton then
			attente.Score = if type(score) == "number" and score == score then math.clamp(score, 0, 1) else 0
			attente.Fin:Fire()
		end
	end)
	Reveil.OnServerEvent:Connect(function(joueur)
		local session = sessions[joueur]
		if session and session.AttendReveil then
			session.AttendReveil:Fire()
		end
	end)
	IntroFinie.OnServerEvent:Connect(function(joueur)
		local session = sessions[joueur]
		if session and not session.Partie.IntroVue then
			session.Partie.IntroVue = true
			local voiture = workspace:FindFirstChild("VoitureParents", true)
			if voiture then
				voiture:Destroy()
			end
			envoyerEtat(joueur)
		end
	end)
	-- Le client redemande l'état quand son interface est prête
	Etat.OnServerEvent:Connect(envoyerEtat)

	Players.PlayerAdded:Connect(joueurArrive)
	for _, joueur in Players:GetPlayers() do
		task.spawn(joueurArrive, joueur)
	end
	Players.PlayerRemoving:Connect(joueurPart)

	game:BindToClose(function()
		for joueur in sessions do
			sauvegarder(joueur)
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
