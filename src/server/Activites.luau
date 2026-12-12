--!strict
-- Tout ce qu'on peut faire en ville en plus de filmer, acheter, travailler et dormir :
-- café, croque, glace, frigo, sport, basket, borne d'arcade, vlogs, idées à ramasser,
-- les voisins et leurs quêtes, et les 3 défis du jour.

local CollectionService = game:GetService("CollectionService")

local Donnees = require(script.Parent.Donnees)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
	EnergieMax: (p: Partie) -> number,
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Menu: (joueur: Player, lieu: string) -> (),
	Parler: (joueur: Player, p: Partie, id: string) -> (),
	MeetUp: (joueur: Player) -> (),
	MiniJeu: (joueur: Player, titre: string, jeu: string, facilite: number) -> number,
	Dialogue: (joueur: Player, nom: string, texte: string) -> (),
	Geste: (idVoisin: string, animation: string) -> (),
	Points: () -> any,
	Ville: (joueur: Player, id: string) -> boolean,
	Manger: (p: Partie, faim: number) -> (),
	ApresCompter: ((joueur: Player, p: Partie, cle: string, n: number?) -> ())?,
}

local Activites = {}
local ctx: Contexte

-- ---------------------------------------------------------------- défis du jour

type Defi = { Id: string, Texte: string, Cle: string, Objectif: number, AbonnesMin: number? }

local DEFIS: { Defi } = {
	{ Id = "videos2", Texte = "Publier 2 vidéos", Cle = "videos", Objectif = 2 },
	{ Id = "idees3", Texte = "Trouver 3 idées en ville", Cle = "idees", Objectif = 3 },
	{ Id = "cafe", Texte = "Prendre un café au Café des Créateurs", Cle = "cafe", Objectif = 1 },
	{ Id = "sport", Texte = "Faire du sport au parc", Cle = "sport", Objectif = 1 },
	{ Id = "basket", Texte = "Réussir 3 paniers au basket", Cle = "paniers", Objectif = 3 },
	{ Id = "arcade", Texte = "Jouer à la borne d'arcade", Cle = "arcade", Objectif = 1 },
	{ Id = "vlog", Texte = "Tourner un vlog en ville", Cle = "vlog", Objectif = 1 },
	{ Id = "voisins", Texte = "Parler à 2 voisins", Cle = "voisins", Objectif = 2 },
	{ Id = "travail", Texte = "Faire un petit boulot", Cle = "travail", Objectif = 1 },
	{ Id = "etoiles4", Texte = "Faire une vidéo 4 étoiles ou plus", Cle = "etoiles4", Objectif = 1 },
	{ Id = "glace", Texte = "Manger une glace au parc", Cle = "glace", Objectif = 1 },
	{ Id = "createur", Texte = "Parler à un créateur de la ville", Cle = "createurs", Objectif = 1 },
	{ Id = "tendance", Texte = "Publier une vidéo d'un format en tendance", Cle = "tendance", Objectif = 1 },
	{ Id = "serie", Texte = "Publier un épisode de série", Cle = "serie", Objectif = 1 },
	{ Id = "live", Texte = "Faire un live", Cle = "live", Objectif = 1, AbonnesMin = 60 },
	{
		Id = "reponses",
		Texte = "Répondre gentiment à 3 commentaires",
		Cle = "reponses",
		Objectif = 3,
		AbonnesMin = 10,
	},
	{ Id = "moderation", Texte = "Supprimer 2 trolls ou spams", Cle = "moderation", Objectif = 2, AbonnesMin = 10 },
	{ Id = "selfies", Texte = "Faire 2 selfies avec des fans", Cle = "selfies", Objectif = 2, AbonnesMin = 150 },
	{ Id = "miniature", Texte = "Faire une miniature à 8 % de clics", Cle = "miniature8", Objectif = 1 },
	{ Id = "plage", Texte = "Profiter de la plage", Cle = "plage", Objectif = 1, AbonnesMin = 250 },
	{ Id = "coiffeur", Texte = "Passer chez le coiffeur", Cle = "coiffeur", Objectif = 1, AbonnesMin = 50 },
}
local DEFIS_PAR_ID: { [string]: Defi } = {}
for _, d in DEFIS do
	DEFIS_PAR_ID[d.Id] = d
end

local RECOMPENSE_DEFI = { Argent = 25, Abonnes = 5 }
local BONUS_TOUS = 50

local function tirerDefis(p: Partie)
	local pioche = {}
	for _, d in DEFIS do
		if p.Abonnes >= (d.AbonnesMin or 0) then
			table.insert(pioche, d)
		end
	end
	local choisis = {}
	-- le premier jour, des défis faciles qui font découvrir la ville
	if p.Jour <= 1 then
		choisis = { "cafe", "idees3", "vlog" }
	else
		for _ = 1, 3 do
			local i = math.random(1, #pioche)
			table.insert(choisis, pioche[i].Id)
			table.remove(pioche, i)
		end
	end
	p.Defis = { Jour = p.Jour, Ids = choisis, Faits = {} }
end

-- Ajoute n au compteur du jour et valide les défis atteints
function Activites.Compter(joueur: Player, p: Partie, cle: string, n: number?)
	p.Compteurs[cle] = (p.Compteurs[cle] or 0) + (n or 1)
	if ctx.ApresCompter then
		ctx.ApresCompter(joueur, p, cle, n)
	end
	local defis = p.Defis
	for _, id in defis.Ids do
		local d = DEFIS_PAR_ID[id]
		if d and d.Cle == cle and not table.find(defis.Faits, id) and p.Compteurs[cle] >= d.Objectif then
			table.insert(defis.Faits, id)
			p.Argent += RECOMPENSE_DEFI.Argent
			p.Abonnes += RECOMPENSE_DEFI.Abonnes
			ctx.Notifier(
				joueur,
				`Défi réussi : {d.Texte} ! +{RECOMPENSE_DEFI.Argent} € et +{RECOMPENSE_DEFI.Abonnes} abonnés.`,
				"defi"
			)
			if #defis.Faits == #defis.Ids then
				p.Argent += BONUS_TOUS
				ctx.Notifier(joueur, `Tous les défis du jour sont faits ! Bonus : +{BONUS_TOUS} €.`, "defi")
			end
		end
	end
end

-- ---------------------------------------------------------------- idées à ramasser

local IDEES_PAR_JOUR = 5
local ideesModeles: { [number]: Model } = {}

local function afficherIdees(p: Partie)
	local points = ctx.Points()
	if not points then
		return
	end
	for i, pos in points.Idees do
		local active = table.find(p.IdeesJour, i) ~= nil
		local existant = ideesModeles[i]
		if active and not existant then
			local m = Instance.new("Model")
			m.Name = "Idee"
			local ampoule = Instance.new("Part")
			ampoule.Name = "Ampoule"
			ampoule.Shape = Enum.PartType.Ball
			ampoule.Size = Vector3.new(1.4, 1.4, 1.4)
			ampoule.Material = Enum.Material.Neon
			ampoule.Color = Color3.fromRGB(255, 220, 90)
			ampoule.Anchored = true
			ampoule.CanCollide = false
			ampoule.CFrame = pos.CFrame
			ampoule.Parent = m
			local culot = Instance.new("Part")
			culot.Name = "Culot"
			culot.Size = Vector3.new(0.7, 0.6, 0.7)
			culot.Color = Color3.fromRGB(160, 160, 170)
			culot.Material = Enum.Material.Metal
			culot.Anchored = true
			culot.CanCollide = false
			culot.CFrame = pos.CFrame * CFrame.new(0, -0.9, 0)
			culot.Parent = m
			local lumiere = Instance.new("PointLight")
			lumiere.Color = Color3.fromRGB(255, 220, 120)
			lumiere.Range = 10
			lumiere.Brightness = 1.5
			lumiere.Parent = ampoule
			local eclat = Instance.new("Sparkles")
			eclat.SparkleColor = Color3.fromRGB(255, 230, 120)
			eclat.Parent = ampoule
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "Ramasser l'idée"
			pp.ObjectText = "Idée de vidéo"
			pp.HoldDuration = 0
			pp.RequiresLineOfSight = false
			pp.MaxActivationDistance = 8
			pp:SetAttribute("Activite", "idee_" .. i)
			pp.Parent = ampoule
			CollectionService:AddTag(ampoule, "Idee")
			m.Parent = pos.Parent
			ideesModeles[i] = m
			pp.Triggered:Connect(function(joueur)
				Activites.Declencher(joueur, "idee_" .. i)
			end)
		elseif not active and existant then
			existant:Destroy()
			ideesModeles[i] = nil
		end
	end
end

local function tirerIdees(p: Partie)
	local points = ctx.Points()
	local n = if points then #points.Idees else 0
	local indices = {}
	for i = 1, n do
		table.insert(indices, i)
	end
	p.IdeesJour = {}
	for _ = 1, math.min(IDEES_PAR_JOUR, n) do
		local k = math.random(1, #indices)
		table.insert(p.IdeesJour, indices[k])
		table.remove(indices, k)
	end
end

-- ---------------------------------------------------------------- objets des quêtes

local function afficherObjetsQuetes(p: Partie)
	local points = ctx.Points()
	if not points then
		return
	end
	local cache = CFrame.new(0, -50, 0)
	if p.Quetes.lefevre == 1 then
		points.Chat:PivotTo(points.CachettesChat[(p.Jour % #points.CachettesChat) + 1])
	else
		points.Chat:PivotTo(cache)
	end
	if p.Quetes.moreau == 1 then
		points.Velo:PivotTo(points.CachettesVelo[(p.Jour % #points.CachettesVelo) + 1])
	else
		points.Velo:PivotTo(cache)
	end
end

-- ---------------------------------------------------------------- journée

-- Appelé au chargement et à chaque réveil : défis, idées, objets des quêtes
function Activites.Preparer(_joueur: Player, p: Partie)
	if p.Defis.Jour ~= p.Jour then
		tirerDefis(p)
		tirerIdees(p)
		p.Compteurs = {}
		p.Journee = {}
	end
	afficherIdees(p)
	afficherObjetsQuetes(p)
end

-- Bonus d'étoiles apporté par l'inspiration (consommée par la vidéo)
function Activites.ConsommerInspiration(p: Partie): number
	local bonus = math.min(p.Inspiration, 4) * 0.25
	p.Inspiration = 0
	return bonus
end

-- Une fois par jour ?
local function premiereFois(p: Partie, cle: string): boolean
	if p.Journee[cle] then
		return false
	end
	p.Journee[cle] = true
	return true
end

-- Ce que le client affiche
function Activites.EtatClient(p: Partie): any
	local defis = {}
	for _, id in p.Defis.Ids do
		local d = DEFIS_PAR_ID[id]
		if d then
			local fait = table.find(p.Defis.Faits, id) ~= nil
			local compte = math.min(p.Compteurs[d.Cle] or 0, d.Objectif)
			table.insert(defis, {
				Texte = if d.Objectif > 1 then `{d.Texte} ({compte}/{d.Objectif})` else d.Texte,
				Fait = fait,
			})
		end
	end
	return { Defis = defis, Inspiration = p.Inspiration, Forme = p.Forme, Idees = #p.IdeesJour }
end

-- ---------------------------------------------------------------- voisins et quêtes

local function recompense(joueur: Player, p: Partie, argent: number, abonnes: number, texte: string)
	p.Argent += argent
	p.Abonnes += abonnes
	local morceaux = {}
	if argent > 0 then
		table.insert(morceaux, `+{argent} €`)
	end
	if abonnes > 0 then
		table.insert(morceaux, `+{abonnes} abonnés`)
	end
	ctx.Notifier(joueur, `{texte} {table.concat(morceaux, " et ")}`, "quete")
end

local CONSEILS_ALBERT = {
	"De mon temps, on racontait des histoires au coin du feu. Toi, raconte-les à la caméra, c'est pareil.",
	"Une bonne histoire, c'est un début, un problème et une fin. Le reste, c'est de la sauce.",
	"Les gens n'aiment pas les gens parfaits. Ils aiment les gens vrais. Rate, et montre-le !",
	"Regarde autour de toi : la fontaine, les pigeons, la boulangère… tout est une idée.",
	"Le secret, c'est la régularité. Un peu chaque jour, comme mes mots croisés.",
	"Fais rire, fais pleurer, mais ne fais jamais bâiller.",
}

local function parler(joueur: Player, p: Partie, id: string)
	if premiereFois(p, "parle_" .. id) then
		Activites.Compter(joueur, p, "voisins")
	end
	local q = p.Quetes
	ctx.Geste(id, "wave")
	if id == "lefevre" then
		local nom = "Mme Lefèvre"
		if (q.lefevre or 0) == 0 then
			q.lefevre = 1
			afficherObjetsQuetes(p)
			ctx.Dialogue(
				joueur,
				nom,
				"Oh, tu es le petit du 12 ? Mon chat Moustache a encore filé ! Il est roux, avec un collier rouge. Tu peux m'aider à le retrouver ?"
			)
		elseif q.lefevre == 1 then
			ctx.Dialogue(
				joueur,
				nom,
				"Toujours pas de Moustache… Il aime les coins calmes : l'aire de jeux du parc, les jardins, l'arrière-cour…"
			)
		elseif q.lefevre == 2 then
			q.lefevre = 3
			afficherObjetsQuetes(p)
			ctx.Dialogue(
				joueur,
				nom,
				"MOUSTACHE ! Oh merci, merci ! Tiens, pour toi. Et je vais parler de ta chaîne à tout mon club de lecture !"
			)
			recompense(joueur, p, 40, 15, "Mme Lefèvre te remercie :")
		else
			ctx.Dialogue(
				joueur,
				nom,
				"Moustache dort sur le radiateur. Grâce à toi ! Mon club de lecture regarde tes vidéos, tu sais."
			)
		end
	elseif id == "diallo" then
		local nom = "M. Diallo"
		if (q.diallo or 0) == 0 then
			q.diallo = 1
			ctx.Dialogue(
				joueur,
				nom,
				"Salut voisin ! J'ai un colis pour Inès, la patronne du Café des Créateurs, sur la grande rue. Tu peux lui apporter ? Je suis coincé ici avec ma voiture."
			)
		elseif q.diallo == 1 then
			ctx.Dialogue(
				joueur,
				nom,
				"Le colis pour Inès, c'est au Café des Créateurs, juste à côté de ton immeuble."
			)
		elseif q.diallo == 2 then
			q.diallo = 3
			ctx.Dialogue(
				joueur,
				nom,
				"Elle l'a eu ? Super ! Tiens, un petit quelque chose. Et passe le bonjour à ta mère !"
			)
			recompense(joueur, p, 30, 10, "M. Diallo te remercie :")
		else
			ctx.Dialogue(
				joueur,
				nom,
				"Ah, mon livreur préféré ! Tu sais que mon fils regarde tes Shorts en boucle ?"
			)
		end
	elseif id == "ines" then
		local nom = "Inès"
		if q.diallo == 1 then
			q.diallo = 2
			ctx.Dialogue(
				joueur,
				nom,
				"Le colis de M. Diallo ! Mes nouvelles tasses, enfin. Merci, va lui dire que c'est bon !"
			)
			return
		end
		if (q.ines or 0) == 0 then
			q.ines = 1
			ctx.Dialogue(
				joueur,
				nom,
				"Bienvenue au Café des Créateurs ! Ici, tout le monde a une chaîne. Tourne un vlog dans mon café et je t'offre ton café tous les matins."
			)
		elseif q.ines == 1 then
			ctx.Dialogue(joueur, nom, "Alors, ce vlog ? Mets-toi au fond de la salle et lance-toi !")
		elseif q.ines == 2 then
			q.ines = 3
			ctx.Dialogue(
				joueur,
				nom,
				"J'ai vu ton vlog, il est trop bien ! Promis : ton café est gratuit, maintenant."
			)
			recompense(joueur, p, 25, 10, "Inès est fan :")
		else
			ctx.Dialogue(joueur, nom, "Toujours un café pour mon créateur préféré !")
		end
	elseif id == "jules" then
		local nom = "Jules"
		if (q.jules or 0) == 0 then
			q.jules = 1
			ctx.Dialogue(
				joueur,
				nom,
				"T'es le gars des vidéos ?! Trop bien ! Tu sais tirer au basket ? Montre-moi : fais un super score au panier !"
			)
		elseif q.jules == 1 then
			ctx.Dialogue(joueur, nom, "Allez, le panier est juste là ! Il faut au moins 3 paniers sur 5.")
		elseif q.jules == 2 then
			q.jules = 3
			ctx.Dialogue(joueur, nom, "TROP FORT ! Je vais le dire à toute ma classe, ils vont tous s'abonner !")
			ctx.Geste(id, "cheer")
			recompense(joueur, p, 0, 25, "Toute la classe de Jules s'abonne :")
		else
			ctx.Dialogue(joueur, nom, "Toute ma classe regarde tes vidéos ! Tu fais une vidéo avec moi un jour ?")
		end
	elseif id == "moreau" then
		local nom = "Agente Moreau"
		if (q.moreau or 0) == 0 then
			q.moreau = 1
			afficherObjetsQuetes(p)
			ctx.Dialogue(
				joueur,
				nom,
				"Bonjour ! On m'a signalé un vélo bleu volé dans le quartier. Si tu le vois en te baladant, ramène-le-moi."
			)
		elseif q.moreau == 1 then
			ctx.Dialogue(
				joueur,
				nom,
				"Un vélo bleu… Regarde dans les coins un peu cachés : derrière les murs, au bout des rues, dans le parc."
			)
		elseif q.moreau == 2 then
			q.moreau = 3
			afficherObjetsQuetes(p)
			ctx.Dialogue(joueur, nom, "Bravo, citoyen ! Le propriétaire va être ravi. Voici la récompense promise.")
			recompense(joueur, p, 50, 10, "La police te remercie :")
		else
			ctx.Dialogue(joueur, nom, "Le quartier est calme grâce à toi. Continue comme ça !")
		end
	elseif id == "sami" then
		local nom = "Sami"
		if (q.sami or 0) == 0 then
			q.sami = 1
			ctx.Dialogue(
				joueur,
				nom,
				"Hé, voisin ! Moi aussi je fais des vidéos. Le mur de graffitis sur l'avenue, c'est LE spot. Tournes-y un vlog et on en parle."
			)
		elseif q.sami == 1 then
			ctx.Dialogue(joueur, nom, "Le mur de graffitis est juste un peu plus bas sur l'avenue, en face du parc.")
		elseif q.sami == 2 then
			q.sami = 3
			p.Inspiration = math.min(6, p.Inspiration + 2)
			ctx.Dialogue(
				joueur,
				nom,
				"Ton vlog au mur est stylé ! Je le partage sur ma chaîne. Et tiens, deux idées pour tes prochaines vidéos."
			)
			recompense(joueur, p, 0, 20, "Sami partage ton vlog :")
		else
			ctx.Dialogue(joueur, nom, "On fera une collab un jour. Quand tu seras plus gros que moi, haha !")
		end
	elseif id == "albert" then
		local nom = "Albert"
		local conseil = CONSEILS_ALBERT[math.random(1, #CONSEILS_ALBERT)]
		if premiereFois(p, "albert") then
			p.Inspiration = math.min(6, p.Inspiration + 1)
			ctx.Dialogue(joueur, nom, conseil .. " (+1 idée)")
		else
			ctx.Dialogue(joueur, nom, conseil)
		end
	end
	ctx.EnvoyerEtat(joueur)
end

-- Appelé après chaque vidéo publiée
function Activites.ApresVideo(joueur: Player, p: Partie, formatId: string, lieu: string?, etoiles: number)
	Activites.Compter(joueur, p, "videos")
	if etoiles >= 4 then
		Activites.Compter(joueur, p, "etoiles4")
	end
	if formatId == "vlog" then
		Activites.Compter(joueur, p, "vlog")
		if lieu == "vlog_cafe" and p.Quetes.ines == 1 then
			p.Quetes.ines = 2
			ctx.Notifier(joueur, "Inès a vu ton vlog : va lui parler au café !", "quete")
		elseif lieu == "vlog_graffiti" and p.Quetes.sami == 1 then
			p.Quetes.sami = 2
			ctx.Notifier(joueur, "Sami a vu ton vlog : va lui parler devant la Résidence des Glycines !", "quete")
		end
	end
end

-- ---------------------------------------------------------------- activités

local function manger(
	joueur: Player,
	p: Partie,
	prix: number,
	energie: number,
	heures: number,
	texte: string,
	cle: string?
)
	if p.Argent < prix then
		ctx.Notifier(joueur, `Pas assez d'argent : il faut {prix} €.`, "erreur")
		return
	end
	if not ctx.Depenser(joueur, p, heures, 0) then
		return
	end
	p.Argent -= prix
	local avant = p.Energie
	ctx.Avancer(joueur, p, heures, 0)
	p.Energie = math.min(ctx.EnergieMax(p), p.Energie + energie)
	ctx.Manger(p, energie * 1.2)
	ctx.Notifier(joueur, `{texte} (+{math.floor(p.Energie - avant)} énergie, faim rassasiée)`, "argent")
	if cle then
		Activites.Compter(joueur, p, cle)
	end
	ctx.EnvoyerEtat(joueur)
end

local function jouer(joueur: Player, p: Partie, titre: string, jeu: string, heures: number, energie: number): number?
	if not ctx.Depenser(joueur, p, heures, energie) then
		return nil
	end
	ctx.SetOccupe(joueur, true)
	local score = ctx.MiniJeu(joueur, titre, jeu, 0.3)
	ctx.SetOccupe(joueur, false)
	ctx.Avancer(joueur, p, heures, energie)
	return score
end

-- activité en cours de lancement (pour noter son coût, voir Couts)
Activites.Courant = {} :: { [Player]: { Id: string, T: number } }

function Activites.Declencher(joueur: Player, id: string)
	Activites.Courant[joueur] = { Id = id, T = os.clock() }
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) then
		return
	end

	if id:sub(1, 7) == "voisin_" then
		parler(joueur, p, id:sub(8))
		return
	end

	if id:sub(1, 5) == "idee_" then
		local i = tonumber(id:sub(6))
		local k = i and table.find(p.IdeesJour, i)
		if not k then
			return
		end
		table.remove(p.IdeesJour, k)
		p.Inspiration = math.min(6, p.Inspiration + 1)
		afficherIdees(p)
		ctx.Notifier(
			joueur,
			`Idée trouvée ! Inspiration : {p.Inspiration}. Ta prochaine vidéo aura un bonus.`,
			"idee"
		)
		Activites.Compter(joueur, p, "idees")
		ctx.EnvoyerEtat(joueur)
		return
	end

	-- la vie en ville (boutiques, boulots, plage, fête foraine, frigo, douche…) passe d'abord
	if ctx.Ville(joueur, id) then
		return
	end

	if id:sub(1, 5) == "vlog_" or id == "cuisine" or id == "studio" then
		ctx.Menu(joueur, id)
		return
	end

	if id == "meetup" then
		ctx.MeetUp(joueur)
		return
	end

	if id:sub(1, 9) == "createur_" then
		ctx.Parler(joueur, p, id:sub(10))
		return
	end

	if id == "objet_chat" and p.Quetes.lefevre == 1 then
		p.Quetes.lefevre = 2
		afficherObjetsQuetes(p)
		ctx.Notifier(joueur, "Tu as attrapé Moustache ! Ramène-le à Mme Lefèvre, rue des Lilas.", "quete")
		ctx.EnvoyerEtat(joueur)
	elseif id == "objet_velo" and p.Quetes.moreau == 1 then
		p.Quetes.moreau = 2
		afficherObjetsQuetes(p)
		ctx.Notifier(joueur, "Tu as retrouvé le vélo ! Ramène-le à l'agente Moreau, au commissariat.", "quete")
		ctx.EnvoyerEtat(joueur)
	elseif id == "cafe" then
		local gratuit = (p.Quetes.ines or 0) >= 3 and premiereFois(p, "cafe_offert")
		manger(
			joueur,
			p,
			if gratuit then 0 else 3,
			25,
			0.25,
			if gratuit then "Café offert par Inès !" else "Un bon café bien serré.",
			"cafe"
		)
		ctx.Geste("ines", "point")
	elseif id == "croque" then
		manger(joueur, p, 6, 40, 0.5, "Un croque-monsieur tout chaud.", nil)
	elseif id == "glace" then
		manger(joueur, p, 4, 15, 0.25, "Une glace vanille-chocolat.", "glace")
	elseif id == "frigo" then
		if not premiereFois(p, "frigo") then
			ctx.Notifier(joueur, "Le frigo est vide… Le café d'en bas fait des croques !", "erreur")
			return
		end
		manger(joueur, p, 0, 20, 0.5, "Tu te fais des pâtes avec ce qui reste.", nil)
	elseif id == "sport" then
		if not ctx.Depenser(joueur, p, 1, 15) then
			return
		end
		ctx.Avancer(joueur, p, 1, 15)
		if premiereFois(p, "sport") and p.Forme < 10 then
			p.Forme += 1
			ctx.Notifier(joueur, `Séance de sport ! Forme {p.Forme}/10 : énergie max +2.`, "argent")
		else
			ctx.Notifier(joueur, "Encore une séance ! (la forme ne monte qu'une fois par jour)", "info")
		end
		Activites.Compter(joueur, p, "sport")
		ctx.EnvoyerEtat(joueur)
	elseif id == "basket" then
		local score = jouer(joueur, p, "Basket", "timing", 0.5, 8)
		if not score then
			return
		end
		local paniers = math.floor(score * 5 + 0.5)
		ctx.Notifier(joueur, `{paniers} panier(s) sur 5 !`, "info")
		Activites.Compter(joueur, p, "paniers", paniers)
		if p.Quetes.jules == 1 and paniers >= 3 then
			p.Quetes.jules = 2
			ctx.Notifier(joueur, "Jules a tout vu ! Va lui parler.", "quete")
		end
		ctx.EnvoyerEtat(joueur)
	elseif id == "arcade" then
		if p.Argent < 1 then
			ctx.Notifier(joueur, "Il faut 1 € pour jouer.", "erreur")
			return
		end
		p.Argent -= 1
		local score = jouer(joueur, p, "Borne d'arcade", "esquive", 0.5, 5)
		if not score then
			p.Argent += 1
			return
		end
		Activites.Compter(joueur, p, "arcade")
		if score >= 0.7 then
			p.Exploits.arcade70 = true
		end
		if score >= 0.6 and premiereFois(p, "arcade_idee") then
			p.Inspiration = math.min(6, p.Inspiration + 1)
			ctx.Notifier(
				joueur,
				`Score de {math.floor(score * 100)} ! Ça te donne une idée de vidéo (+1 inspiration).`,
				"idee"
			)
		else
			ctx.Notifier(joueur, `Score de {math.floor(score * 100)} à la borne.`, "info")
		end
		ctx.EnvoyerEtat(joueur)
	end
end

function Activites.Initialiser(contexte: Contexte)
	ctx = contexte
	local function brancher(pp: Instance)
		if pp:IsA("ProximityPrompt") then
			local id = pp:GetAttribute("Activite")
			if type(id) == "string" and id:sub(1, 5) ~= "idee_" then
				pp.Triggered:Connect(function(joueur)
					Activites.Declencher(joueur, id)
				end)
			end
		end
	end
	for _, pp in CollectionService:GetTagged("Activite") do
		brancher(pp)
	end
	CollectionService:GetInstanceAddedSignal("Activite"):Connect(brancher)
	game:GetService("Players").PlayerRemoving:Connect(function(joueur)
		Activites.Courant[joueur] = nil
	end)
end

return Activites
