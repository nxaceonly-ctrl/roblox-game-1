--!strict
-- La communauté : commentaires sous les vidéos, classement des créateurs de la ville,
-- dramas avec Kévin Buzz, meet-up de fans au parc, messages du téléphone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Createurs = require(ReplicatedStorage.Shared.Createurs)
local Pseudos = require(ReplicatedStorage.Shared.Pseudos)
local Donnees = require(script.Parent.Donnees)

type Partie = Donnees.Partie
type Video = Donnees.Video

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Dialogue: (joueur: Player, nom: string, texte: string) -> (),
	Choix: (joueur: Player, titre: string, texte: string, options: { string }, bloques: { boolean }?) -> number,
	MiniJeu: (joueur: Player, titre: string, jeu: string, facilite: number) -> number,
	Scene: (joueur: Player, nom: string, donnees: any) -> (),
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	Foule: (combien: number) -> (), -- fait venir (ou repartir, 0) la foule du meet-up
}

local Communaute = {}
local ctx: Contexte

local function niveau(p: Partie): number
	return Niveaux.Pour(p.Abonnes).Numero
end

function Communaute.Message(p: Partie, de: string, texte: string)
	table.insert(p.Messages, 1, { De = de, Texte = texte, Jour = p.Jour })
	while #p.Messages > 20 do
		table.remove(p.Messages)
	end
end

-- ---------------------------------------------------------------- commentaires

type Modele = { Textes: { string }, Reponses: { string }, Bonne: number }

local MODELES: { [string]: Modele } = {
	fan = {
		Textes = {
			"Trop bien cette vidéo !",
			"Je suis là depuis le début 💪",
			"Tu mérites tellement plus d'abonnés",
			"J'ai ri du début à la fin",
			"Meilleure chaîne de la ville, point.",
			"Ta voix est trop apaisante",
		},
		Reponses = { "Merci beaucoup, ça me touche ❤", "Ok.", "Abonne-toi alors !" },
		Bonne = 1,
	},
	question = {
		Textes = {
			"C'est quoi ta caméra ?",
			"Tu fais une suite quand ?",
			"Comment tu fais tes miniatures ?",
			"Tu montes avec quel logiciel ?",
			"Tu peux faire un tuto là-dessus ?",
		},
		Reponses = { "Bonne question ! Je réponds en vidéo bientôt 😉", "Cherche sur Internet.", "Secret 🤫" },
		Bonne = 1,
	},
	critique = {
		Textes = {
			"Le son était un peu faible",
			"Un peu long au milieu, non ?",
			"Bof, j'ai connu mieux sur ta chaîne",
			"La lumière est trop sombre",
		},
		Reponses = {
			"Merci pour le retour, je corrige ça !",
			"Si t'aimes pas, regarde pas.",
			"Les autres ont aimé, eux.",
		},
		Bonne = 1,
	},
	mensonge = {
		Textes = {
			"Le titre ne correspond PAS à la vidéo 👎",
			"Encore un titre mensonger…",
			"Clickbait. Je me désabonne.",
		},
		Reponses = {
			"Tu as raison, je ferai plus attention aux titres.",
			"C'est le jeu, l'algorithme veut ça.",
			"Personne te force à cliquer.",
		},
		Bonne = 1,
	},
	troll = {
		Textes = Pseudos.Trolls,
		Reponses = {
			"😂 Bonne journée à toi aussi",
			"Tu dis ça mais t'es là",
			"Moi au moins je crée, toi tu fais quoi ?",
		},
		Bonne = 1,
	},
	spam = {
		Textes = {
			"Gagne 500 € par jour sur mon site !!! 💰💰",
			"Abonne-toi à moi je m'abonne à toi",
			"ABONNÉS GRATUITS >>> lien dans ma bio",
		},
		Reponses = { "Non merci.", "Ok je m'abonne", "Arnaque !" },
		Bonne = 1,
	},
	meme = {
		Textes = {
			"😂 Le « euh euh » au milieu, je suis MORT",
			"Qui est là grâce au mème ? 🙋",
			"Cette vidéo est devenue culte 😂",
		},
		Reponses = { "Je ne m'en remettrai jamais 😂 Merci d'être là !", "Arrêtez svp.", "C'était fait exprès." },
		Bonne = 1,
	},
}

local function nouveauCommentaire(p: Partie, genre: string, auteur: string?, texte: string?): Donnees.Commentaire
	local m = MODELES[genre] or MODELES.fan
	local c: Donnees.Commentaire = {
		Id = p.ProchainCommentaire,
		Auteur = auteur or Pseudos.Au(),
		Texte = texte or m.Textes[math.random(1, #m.Textes)],
		Genre = genre,
		Reponses = m.Reponses,
		Bonne = m.Bonne,
		Statut = "",
		Like = false,
		Epingle = false,
	}
	p.ProchainCommentaire += 1
	return c
end

-- Les commentaires arrivent pendant la première nuit d'une vidéo
function Communaute.Commenter(p: Partie, video: Video, vues: number)
	local liste: { Donnees.Commentaire } = {}
	local n = 3 + math.min(3, math.floor(math.log10(vues + 1)))
	local genres = {}
	if video.Fail then
		table.insert(genres, "meme")
	end
	if video.Ton == "putaclic" then
		table.insert(genres, "mensonge")
	end
	if video.Etoiles < 3 then
		table.insert(genres, "critique")
	end
	-- un créateur ami passe dire un mot
	for id, l in p.Createurs do
		local c = Createurs.Obtenir(id)
		if c and l.Affinite >= 2 and not c.Rival and math.random() < 0.35 then
			local cc = nouveauCommentaire(p, "fan", `{c.Nom} 🎥`, `Trop bien ! On se fait une collab bientôt ?`)
			cc.Genre = "createur"
			cc.Reponses = { `Carrément {c.Nom} ! Merci ❤`, "On verra.", "Pas le temps." }
			table.insert(liste, cc)
			break
		end
	end
	if p.Drama.Etape ~= "" and p.Drama.Etape ~= "fini" then
		local cc = nouveauCommentaire(p, "troll", "Kévin Buzz ✔", "Mignon. Vraiment. 🙂")
		cc.Genre = "rival"
		cc.Reponses = { "Merci Kévin, ça me motive 😄", "Occupe-toi de ta chaîne.", "T'es jaloux ?" }
		table.insert(liste, cc)
	end
	local vague = p.Haters.Jusqua >= p.Jour
	while #genres + #liste < n do
		local r = math.random()
		if vague and r < 0.4 then
			r = 0.8 -- vague de haters : beaucoup plus de trolls
		end
		table.insert(
			genres,
			if r < 0.45
				then "fan"
				elseif r < 0.65 then "question"
				elseif r < 0.78 then "critique"
				elseif r < 0.92 then "troll"
				else "spam"
		)
	end
	for _, g in genres do
		table.insert(liste, nouveauCommentaire(p, g))
	end
	video.Commentaires = liste
	video.Engagement = video.Engagement or 0
end

local function trouverCommentaire(p: Partie, id: number): (Video?, Donnees.Commentaire?)
	for _, v in p.Videos do
		for _, c in (v.Commentaires or {}) :: { Donnees.Commentaire } do
			if c.Id == id then
				return v, c
			end
		end
	end
	return nil, nil
end

local function engager(v: Video, n: number)
	v.Engagement = math.max(0, (v.Engagement or 0) + n)
end

local function actionCommentaire(joueur: Player, p: Partie, action: string, id: number, choix: number?)
	local v, c = trouverCommentaire(p, id)
	if not v or not c or c.Statut == "supprime" then
		return
	end
	local mauvais = c.Genre == "troll" or c.Genre == "spam"
	if action == "like" and not c.Like then
		c.Like = true
		engager(v, if mauvais then 0 else 1)
		if c.Genre == "createur" then
			p.Confiance = math.min(100, p.Confiance + 1)
		end
	elseif action == "repondre" and c.Statut == "" and type(choix) == "number" then
		c.Statut = "repondu"
		local bonne = choix == c.Bonne
		if c.Genre == "rival" then
			if bonne then
				p.Confiance = math.min(100, p.Confiance + 3)
				ctx.Notifier(joueur, "Réponse classe à Kévin : le public apprécie (+3 confiance).", "quete")
			else
				p.Confiance = math.max(0, p.Confiance - 3)
				ctx.Notifier(joueur, "Tu as nourri le drama… (-3 confiance)", "erreur")
			end
		elseif mauvais then
			-- répondre à un troll, c'est le nourrir (sauf avec humour)
			p.Confiance = math.clamp(p.Confiance + (if bonne then 0 else -2), 0, 100)
			engager(v, if bonne then 1 else 0)
		elseif bonne then
			engager(v, 2)
			p.Confiance = math.min(100, p.Confiance + 1)
			ctx.Compter(joueur, p, "reponses")
		else
			p.Confiance = math.max(0, p.Confiance - 1)
		end
	elseif action == "epingler" then
		for _, autre in (v.Commentaires or {}) :: { Donnees.Commentaire } do
			autre.Epingle = false
		end
		c.Epingle = true
		if mauvais or c.Genre == "rival" then
			p.Confiance = math.max(0, p.Confiance - 3)
			ctx.Notifier(joueur, "Épingler ce genre de commentaire… pas terrible (-3 confiance).", "erreur")
		else
			engager(v, 3)
		end
	elseif action == "supprimer" then
		c.Statut = "supprime"
		if mauvais then
			p.Confiance = math.min(100, p.Confiance + 1)
			ctx.Compter(joueur, p, "moderation")
		elseif c.Genre == "critique" or c.Genre == "mensonge" or c.Genre == "rival" then
			p.Confiance = math.max(0, p.Confiance - 3)
			ctx.Notifier(joueur, "Supprimer une critique ? Les gens l'ont remarqué… (-3 confiance)", "erreur")
		else
			p.Confiance = math.max(0, p.Confiance - 2)
		end
	end
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- classement de la ville

local PETITES_CHAINES = {
	{ Nom = "Léa Dessine", Base = 900, Croissance = 0.03 },
	{ Nom = "Les Frères Bricole", Base = 2500, Croissance = 0.02 },
	{ Nom = "Mamie Tricot", Base = 6000, Croissance = 0.01 },
	{ Nom = "Tom Skate", Base = 400, Croissance = 0.04 },
	{ Nom = "Jardin de Paulette", Base = 1500, Croissance = 0.015 },
	{ Nom = "Rap du Quartier", Base = 12000, Croissance = 0.02 },
	{ Nom = "Chef Étudiant", Base = 200, Croissance = 0.05 },
}

function Communaute.Classement(p: Partie, nomJoueur: string): { { Nom: string, Abonnes: number, Joueur: boolean } }
	local liste = {}
	for _, c in Createurs.Liste do
		table.insert(liste, { Nom = c.Chaine, Abonnes = Createurs.Abonnes(c, p.Jour), Joueur = false })
	end
	for _, c in PETITES_CHAINES do
		table.insert(liste, {
			Nom = c.Nom,
			Abonnes = math.floor(c.Base * (1 + c.Croissance) ^ math.min(p.Jour - 1, 120)),
			Joueur = false,
		})
	end
	table.insert(liste, { Nom = nomJoueur, Abonnes = math.floor(p.Abonnes), Joueur = true })
	table.sort(liste, function(a, b)
		return a.Abonnes > b.Abonnes
	end)
	return liste
end

local function rangJoueur(p: Partie, nom: string): number
	for i, e in Communaute.Classement(p, nom) do
		if e.Joueur then
			return i
		end
	end
	return 99
end

local PALIERS = {
	{ Rang = 10, Argent = 50, Texte = "Tu entres dans le top 10 des créateurs de la ville !" },
	{ Rang = 5, Argent = 150, Texte = "Top 5 de la ville ! Les gens te reconnaissent dans la rue." },
	{ Rang = 3, Argent = 300, Texte = "Sur le podium de la ville !" },
	{ Rang = 1, Argent = 1000, Texte = "N°1 DE LA VILLE ! Personne n'a plus d'abonnés que toi." },
}

-- ---------------------------------------------------------------- dramas avec Kévin Buzz

type Drama = { Id: string, Titre: string, Texte: string, Condition: (p: Partie) -> boolean }
local DRAMAS: { Drama } = {
	{
		Id = "copie",
		Titre = "Drama : Kévin Buzz t'accuse",
		Texte = "Kévin Buzz sort une vidéo : « Ce petit créateur COPIE mes concepts ». Ses 80 000 abonnés débarquent dans tes commentaires.",
		Condition = function(_p)
			return true
		end,
	},
	{
		Id = "meme",
		Titre = "Drama : Kévin se moque de toi",
		Texte = "Kévin Buzz réagit à ta vidéo ratée devenue mème : « Le niveau zéro du contenu ». Ça tourne partout.",
		Condition = function(p)
			return p.Memes > 0
		end,
	},
	{
		Id = "faux",
		Titre = "Drama : « il achète ses abonnés »",
		Texte = "Kévin Buzz affirme en live que tu achètes tes abonnés. Des gens commencent à y croire.",
		Condition = function(p)
			return p.Abonnes >= 500
		end,
	},
	{
		Id = "putaclic",
		Titre = "Drama : le roi du putaclic",
		Texte = "Kévin Buzz publie « Les pires titres putaclic de la ville »… et tu es en tête du classement.",
		Condition = function(p)
			return p.Confiance < 50
		end,
	},
}

local function lancerDrama(joueur: Player, p: Partie)
	local possibles = {}
	for _, d in DRAMAS do
		if not table.find(p.Drama.Faits, d.Id) and d.Condition(p) then
			table.insert(possibles, d)
		end
	end
	if #possibles == 0 then
		return
	end
	local d = possibles[math.random(1, #possibles)]
	table.insert(p.Drama.Faits, d.Id)
	p.Drama.Id = d.Id
	p.Drama.Etape = "choix"
	p.Drama.Jour = p.Jour
	Communaute.Message(p, "Kévin Buzz", d.Texte)
	local options = {
		"🎥 Répondre par une vidéo calme et argumentée",
		"🔥 Clasher en story (gros buzz, mauvaise image)",
		"🙈 Ignorer et continuer",
		"📞 L'appeler pour régler ça (confiance 50 requise)",
	}
	local bloques = { false, false, false, p.Confiance < 50 }
	local choix = ctx.Choix(joueur, d.Titre, d.Texte, options, bloques)
	if choix == 1 then
		p.Drama.Etape = "reponse"
		ctx.Notifier(joueur, "Publie une vidéo d'ici 2 jours pour répondre calmement.", "quete")
	elseif choix == 2 then
		local gain = math.max(20, math.floor(p.Abonnes * 0.08))
		p.Abonnes += gain
		p.Confiance = math.max(0, p.Confiance - 8)
		p.Drama.Etape = "escalade"
		ctx.Notifier(
			joueur,
			`Ton clash fait le buzz : +{gain} abonnés… mais -8 confiance. Kévin va répondre.`,
			"video"
		)
	elseif choix == 4 and p.Confiance >= 50 then
		ctx.Dialogue(
			joueur,
			"Kévin Buzz (au téléphone)",
			"… Ok. T'as raison, j'ai abusé. Tu sais quoi ? T'as du cran. Passe me voir rue des Lilas, on parlera collab."
		)
		p.Exploits.reconcilie = true
		p.Confiance = math.min(100, p.Confiance + 4)
		p.Drama.Etape = "fini"
		Communaute.Message(p, "Kévin Buzz", "Sans rancune. Passe me voir rue des Lilas 🤝")
	else
		p.Drama.Etape = "ignore"
		ctx.Notifier(joueur, "Tu ignores le drama. Ça va se tasser… lentement.", "info")
	end
	ctx.EnvoyerEtat(joueur)
end

-- Après une vidéo : la réponse calme au drama
function Communaute.ApresVideo(joueur: Player, p: Partie)
	if p.Drama.Etape == "reponse" then
		p.Drama.Etape = "fini"
		p.Confiance = math.min(100, p.Confiance + 6)
		local gain = math.max(10, math.floor(p.Abonnes * 0.04))
		p.Abonnes += gain
		ctx.Notifier(
			joueur,
			`Ta réponse calme a convaincu tout le monde : +6 confiance, +{gain} abonnés. Kévin se fait discret.`,
			"quete"
		)
		Communaute.Message(p, "Kévin Buzz", "Bon… joli coup. On en reste là.")
	end
end

-- ---------------------------------------------------------------- haters, rumeurs et réputation (idée 36)
-- La réputation (0 à 100) est l'image de ta chaîne en ville et dans la presse. Elle monte quand tu gères
-- bien les haters et les rumeurs, et baisse quand tu les nourris. Elle change les vues et les sponsors.

local RUMEURS = {
	{ Id = "achat", Texte = "Il paraît que tu ACHÈTES tes abonnés.", Vraie = false },
	{ Id = "copie", Texte = "On dit que ta dernière idée est copiée sur une autre chaîne.", Vraie = false },
	{ Id = "depart", Texte = "Une rumeur dit que tu vas arrêter ta chaîne.", Vraie = false },
	{ Id = "setup", Texte = "Des gens disent que ton setup est prêté par une marque.", Vraie = false },
	{ Id = "faux", Texte = "Une vidéo « tout est fake » sur toi circule en ville.", Vraie = false },
}

function Communaute.Reputation(p: Partie, delta: number)
	p.Reputation = math.clamp(p.Reputation + delta, 0, 100)
end

-- multiplicateur de vues selon la réputation (0,9 à 1,1)
function Communaute.MultReputation(p: Partie): number
	return 0.9 + p.Reputation / 100 * 0.2
end

local function vagueHaters(joueur: Player, p: Partie)
	p.Haters.Vague += 1
	p.Haters.Jusqua = p.Jour + 1
	local choix = ctx.Choix(
		joueur,
		"😤 Vague de haters",
		"Ta vidéo a buzzé… et les haters débarquent dans les commentaires. Tu fais quoi ?",
		{
			"🙈 Ignorer (ça passera)",
			"😂 Leur répondre avec humour",
			"🎬 Vidéo « Je lis vos commentaires méchants »",
			"🔥 Les clasher en public",
		},
		nil
	)
	if choix == 2 then
		if math.random() < 0.45 + p.Reputation / 250 then
			Communaute.Reputation(p, 6)
			ctx.Notifier(
				joueur,
				"Tes réponses font rire tout le monde : les haters se taisent (+6 réputation).",
				"quete"
			)
		else
			Communaute.Reputation(p, -4)
			ctx.Notifier(joueur, "Ta blague tombe à plat… ça repart de plus belle (-4 réputation).", "erreur")
		end
	elseif choix == 3 then
		p.Stats.bonus_haters = 1
		Communaute.Reputation(p, 3)
		ctx.Notifier(
			joueur,
			"Bonne idée ! Ta prochaine vidéo sera « je lis vos commentaires » : vues ×1,4 (+3 réputation).",
			"quete"
		)
	elseif choix == 4 then
		local gain = math.floor(p.Abonnes * 0.03)
		p.Abonnes += gain
		Communaute.Reputation(p, -10)
		ctx.Notifier(joueur, `Le clash fait parler : +{gain} abonnés… mais -10 réputation.`, "video")
	else
		Communaute.Reputation(p, -1)
		ctx.Notifier(joueur, "Tu laisses couler. Ça va se calmer d'ici demain.", "info")
	end
end

local function rumeur(joueur: Player, p: Partie)
	local r = RUMEURS[math.random(1, #RUMEURS)]
	p.Haters.Rumeur = r.Id
	p.Haters.RumeurJour = p.Jour
	local choix = ctx.Choix(joueur, "🗞 Une rumeur court sur toi", r.Texte .. " Ta réputation est en jeu.", {
		"📹 Démentir en vidéo (calme, avec des preuves)",
		"🤐 Ne rien dire",
		"😂 En faire un Short qui se moque de la rumeur",
		"⚖ Prendre un avocat (2 000 €)",
	}, { false, false, false, p.Argent < 2000 })
	if choix == 1 then
		local ok = math.random() < 0.6 + p.Confiance / 250
		if ok then
			Communaute.Reputation(p, 8)
			ctx.Notifier(joueur, "Ton démenti est clair et posé : tout le monde te croit (+8 réputation).", "quete")
		else
			Communaute.Reputation(p, -3)
			ctx.Notifier(
				joueur,
				"Ton démenti fait l'effet inverse : « s'il se justifie, c'est louche » (-3).",
				"erreur"
			)
		end
	elseif choix == 3 then
		if math.random() < 0.55 then
			Communaute.Reputation(p, 5)
			p.Stats.bonus_haters = 1
			ctx.Notifier(
				joueur,
				"Le Short sur la rumeur fait rire : +5 réputation, prochaine vidéo vues ×1,4 !",
				"quete"
			)
		else
			Communaute.Reputation(p, -5)
			ctx.Notifier(joueur, "Les gens trouvent ça déplacé… (-5 réputation)", "erreur")
		end
	elseif choix == 4 and p.Argent >= 2000 then
		p.Argent -= 2000
		Communaute.Reputation(p, 10)
		ctx.Notifier(
			joueur,
			"L'avocat fait retirer la rumeur. Affaire classée (+10 réputation, -2 000 €).",
			"quete"
		)
	else
		Communaute.Reputation(p, -6)
		ctx.Notifier(joueur, "Sans réponse, la rumeur grossit… (-6 réputation)", "erreur")
	end
	ctx.EnvoyerEtat(joueur)
end

-- réveil : vague de haters après un buzz, rumeur de temps en temps, la réputation revient doucement vers 60
local function hatersAuReveil(joueur: Player, p: Partie, buzzHier: boolean)
	if p.Reputation < 60 then
		Communaute.Reputation(p, 1)
	end
	if niveau(p) < 3 then
		return
	end
	if buzzHier and math.random() < 0.6 then
		vagueHaters(joueur, p)
	elseif niveau(p) >= 4 and p.Jour - p.Haters.RumeurJour >= 6 and math.random() < 0.3 then
		rumeur(joueur, p)
	end
end
Communaute.HatersAuReveil = hatersAuReveil

-- ---------------------------------------------------------------- matin et réveil

function Communaute.Matin(joueur: Player, p: Partie, vuesNuit: number)
	-- semaine
	local semaine = math.floor((p.Jour - 1) / 7) + 1
	p.VuesSemaine += vuesNuit
	if semaine ~= p.Semaine then
		p.Semaine = semaine
		Communaute.Message(
			p,
			"Classement de la ville",
			`Ta semaine : {math.floor(p.VuesSemaine)} vues. Nouvelle semaine, nouveaux records à battre !`
		)
		p.VuesSemaine = 0
	end
	-- classement
	local rang = rangJoueur(p, joueur.DisplayName)
	if p.Rang ~= 0 and rang < p.Rang then
		ctx.Notifier(joueur, `🏆 Tu passes {rang}e au classement des créateurs de la ville !`, "defi")
	end
	for _, palier in PALIERS do
		if rang <= palier.Rang and p.MeilleurRang > palier.Rang then
			p.Argent += palier.Argent
			p.Confiance = math.min(100, p.Confiance + 3)
			Communaute.Message(p, "Mairie de la ville", `{palier.Texte} Prime : {palier.Argent} €.`)
			ctx.Notifier(joueur, `🏆 {palier.Texte} +{palier.Argent} €`, "defi")
		end
	end
	p.Rang = rang
	p.MeilleurRang = math.min(p.MeilleurRang, rang)

	-- meet-up manqué
	if p.MeetUp.Jour > 0 and p.MeetUp.Jour < p.Jour and not p.MeetUp.Fait then
		p.Confiance = math.max(0, p.Confiance - 8)
		p.MeetUp = { Jour = 0, Fait = false }
		Communaute.Message(p, "Tes fans", "On t'a attendu au parc toute la journée… 😢")
		ctx.Notifier(joueur, "Tu as raté ton meet-up : les fans sont déçus (-8 confiance).", "erreur")
	end
	ctx.Foule(if p.MeetUp.Jour == p.Jour and not p.MeetUp.Fait then 12 else 0)

	-- suites des dramas
	if p.Drama.Etape == "reponse" and p.Jour - p.Drama.Jour > 2 then
		p.Drama.Etape = "ignore"
	end
	if p.Drama.Etape == "ignore" then
		local perte = math.floor(p.Abonnes * 0.02)
		p.Abonnes -= perte
		p.Confiance = math.min(100, p.Confiance + 2)
		p.Drama.Etape = "fini"
		ctx.Notifier(
			joueur,
			`Le drama s'éteint. Tu as perdu {perte} abonnés, mais gardé ton calme (+2 confiance).`,
			"info"
		)
	end
end

-- Appelé une fois le joueur réveillé (le rapport du matin est affiché)
function Communaute.ApresReveil(joueur: Player, p: Partie)
	if p.Drama.Etape == "escalade" then
		p.Drama.Etape = "fini"
		local choix = ctx.Choix(
			joueur,
			"Kévin Buzz contre-attaque",
			"Kévin a répondu à ton clash avec une vidéo de 25 minutes. Tout le monde attend ta réponse.",
			{ "🔥 Surenchérir (encore plus de buzz… et de risques)", "🕊 Calmer le jeu publiquement" },
			nil
		)
		if choix == 1 then
			if math.random() < 0.3 then
				local perte = math.floor(p.Abonnes * 0.05)
				p.Abonnes -= perte
				p.Confiance = math.max(0, p.Confiance - 10)
				ctx.Notifier(
					joueur,
					`Bad buzz ! Le public se retourne contre toi : -{perte} abonnés, -10 confiance.`,
					"erreur"
				)
			else
				local gain = math.floor(p.Abonnes * 0.06)
				p.Abonnes += gain
				p.Confiance = math.max(0, p.Confiance - 10)
				ctx.Notifier(joueur, `Le clash continue de buzzer : +{gain} abonnés, -10 confiance.`, "video")
			end
		else
			p.Confiance = math.min(100, p.Confiance + 3)
			ctx.Notifier(joueur, "Tu calmes le jeu. Les gens respectent ça (+3 confiance).", "quete")
		end
		ctx.EnvoyerEtat(joueur)
		return
	end
	if (p.Drama.Etape == "" or p.Drama.Etape == "fini") and niveau(p) >= 3 and p.Jour >= p.Drama.Prochain then
		if math.random() < 0.35 then
			p.Drama.Prochain = p.Jour + 7
			lancerDrama(joueur, p)
			return
		end
	end
	local buzzHier = false
	for _, v in p.Videos do
		if v.Buzz and v.Age == 1 then
			buzzHier = true
		end
	end
	hatersAuReveil(joueur, p, buzzHier)
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- meet-up au parc

local function annoncerMeetUp(joueur: Player, p: Partie)
	if niveau(p) < 3 then
		ctx.Notifier(joueur, `Les meet-ups se débloquent au titre {Niveaux.Nom(3)}.`, "erreur")
		return
	end
	if p.MeetUp.Jour >= p.Jour then
		ctx.Notifier(joueur, "Un meet-up est déjà prévu.", "erreur")
		return
	end
	p.MeetUp = { Jour = p.Jour + 1, Fait = false }
	Communaute.Message(p, "Toi", "📢 Meet-up demain à la fontaine du parc, de 14 h à 20 h ! Venez nombreux !")
	ctx.Notifier(
		joueur,
		"Meet-up annoncé pour demain, 14 h à 20 h, à la fontaine du parc. N'oublie pas d'y aller !",
		"quete"
	)
	ctx.EnvoyerEtat(joueur)
end

function Communaute.MeetUp(joueur: Player)
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) then
		return
	end
	if p.MeetUp.Jour ~= p.Jour or p.MeetUp.Fait then
		ctx.Notifier(
			joueur,
			"Aucun meet-up prévu aujourd'hui. Annonce-en un avec l'appli Communauté du téléphone.",
			"info"
		)
		return
	end
	if p.Heure < 14 then
		ctx.Notifier(joueur, "Les fans arrivent à 14 h. Reviens un peu plus tard !", "info")
		return
	end
	if not ctx.Depenser(joueur, p, 2, 20) then
		return
	end
	ctx.SetOccupe(joueur, true)
	local foule = math.clamp(math.floor(p.Abonnes / 150), 8, 40)
	local discours = ctx.Choix(
		joueur,
		"🎤 Ton meet-up commence",
		`{foule} fans sont venus te voir ! Comment tu ouvres le meet-up ?`,
		{
			"« Merci d'être venus, vous êtes incroyables ! »",
			"« Bon, on fait vite, j'ai une vidéo à tourner. »",
			if p.Memes > 0 then "« Qui a vu le mème de ma vidéo ratée ?! 😂 »" else "« Qui veut une photo ? »",
		},
		nil
	)
	local bonusDiscours = if discours == 2 then -0.5 else if discours == 3 and p.Memes > 0 then 0.4 else 0.2
	local dedicaces = ctx.MiniJeu(joueur, "Séance de dédicaces", "bulles", 0.4)
	ctx.Scene(joueur, "PhotoGroupe", {})
	task.wait(4.5)
	ctx.Avancer(joueur, p, 2, 20)
	ctx.SetOccupe(joueur, false)
	local gain = math.max(5, math.floor(foule * (3 + dedicaces * 6) * (1 + bonusDiscours)))
	local confiance = if discours == 2 then -2 else 5
	p.Abonnes += gain
	p.Confiance = math.clamp(p.Confiance + confiance, 0, 100)
	p.Inspiration = math.min(6, p.Inspiration + 2)
	p.MeetUp.Fait = true
	p.MeetUps += 1
	ctx.Foule(0)
	Communaute.Message(p, "Tes fans", "Merci pour le meet-up !! On s'en souviendra ❤")
	ctx.Notifier(
		joueur,
		`Meet-up réussi : +{gain} abonnés, {if confiance >= 0 then "+" else ""}{confiance} confiance, +2 inspiration !`,
		"quete"
	)
	ctx.Compter(joueur, p, "meetup")
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- état et actions du téléphone

function Communaute.EtatClient(p: Partie, nomJoueur: string): any
	local classement = Communaute.Classement(p, nomJoueur)
	local commentaires = {}
	for _, v in p.Videos do
		if v.Commentaires and #v.Commentaires > 0 then
			table.insert(commentaires, { Titre = v.Titre, Engagement = v.Engagement or 0, Liste = v.Commentaires })
		end
	end
	return {
		Classement = classement,
		Rang = rangJoueur(p, nomJoueur),
		MeilleurRang = p.MeilleurRang,
		VuesSemaine = math.floor(p.VuesSemaine),
		Commentaires = commentaires,
		Messages = p.Messages,
		MeetUp = p.MeetUp,
		MeetUps = p.MeetUps,
		Selfies = p.Selfies,
		Lives = p.Lives,
		Drama = p.Drama.Etape,
		Niveau = niveau(p),
		Reputation = p.Reputation,
		Confiance = p.Confiance,
		Haters = p.Haters.Jusqua >= p.Jour,
		Rumeur = if p.Haters.RumeurJour > 0 and p.Jour - p.Haters.RumeurJour <= 1 then p.Haters.Rumeur else nil,
	}
end

function Communaute.Action(joueur: Player, action: unknown, a: unknown, b: unknown)
	local p = ctx.Partie(joueur)
	if not p or type(action) ~= "string" then
		return
	end
	if action == "meetup" then
		annoncerMeetUp(joueur, p)
	elseif type(a) == "number" then
		actionCommentaire(joueur, p, action, a, if type(b) == "number" then b else nil)
	end
end

function Communaute.Initialiser(contexte: Contexte)
	ctx = contexte
end

return Communaute
