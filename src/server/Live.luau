--!strict
-- Les lives : le serveur prépare le déroulé (questions du chat, dons, sondage, vagues de trolls, raid),
-- le client le joue en direct, puis le serveur rejoue les choix du joueur pour calculer le résultat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Securite = require(script.Parent.Securite)
local Createurs = require(ReplicatedStorage.Shared.Createurs)
local Pseudos = require(ReplicatedStorage.Shared.Pseudos)
local Donnees = require(script.Parent.Donnees)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Gammes: (p: Partie) -> { [string]: number },
	Asseoir: (joueur: Player) -> (),
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	Remote: RemoteEvent,
	Plan: (joueur: Player) -> any,
}

type Option = { Texte: string, Hype: number, Confiance: number?, Argent: number? }
type Evenement = {
	Type: string,
	Auteur: string,
	Texte: string,
	Options: { Option },
	Trolls: { string }?,
	Votes: { number }?,
	Propositions: { string }?,
	Viewers: number?,
}

local Live = {}
local ctx: Contexte
local attentes: { [Player]: { Jeton: number, Fin: BindableEvent, Reponse: any } } = {}

local HEURE_ENERGIE = 15

local QUESTIONS: { any } = {
	{
		Q = "Tu as quel âge ?",
		R = {
			{ T = "Assez vieux pour payer mon loyer 😂", H = 8 },
			{ T = "Je ne réponds pas à ça.", H = -3 },
			{ T = "Pourquoi tu demandes ?", H = -1 },
		},
	},
	{
		Q = "C'est quoi ton plat préféré ?",
		R = {
			{ T = "Les pâtes de ma mère, sans hésiter ❤", H = 7 },
			{ T = "Je sais pas.", H = -2 },
			{ T = "Next question.", H = -4 },
		},
	},
	{
		Q = "Tu peux dire bonjour à ma petite sœur ?",
		R = {
			{ T = "Coucou la petite sœur ! 👋 Tu es la meilleure !", H = 9 },
			{ T = "Non, désolé.", H = -5 },
			{ T = "Elle a quel âge ?", H = 0 },
		},
	},
	{
		Q = "Pourquoi tu as commencé les vidéos ?",
		R = {
			{ T = "Mes parents sont partis et je me suis lancé. Et vous êtes là ❤", H = 9 },
			{ T = "Pour l'argent.", H = -4 },
			{ T = "Je m'ennuyais.", H = 1 },
		},
	},
	{
		Q = "Tu connais Kévin Buzz ?",
		R = {
			{ T = "Oui ! Chacun son style 😄", H = 6 },
			{ T = "C'est un nul.", H = -6 },
			{ T = "Jamais entendu parler.", H = 1 },
		},
	},
	{
		Q = "Tu fais quoi après le live ?",
		R = {
			{ T = "Je vais monter une vidéo pour vous 🎬", H = 7 },
			{ T = "Dormir.", H = 2 },
			{ T = "Ça te regarde pas.", H = -6 },
		},
	},
	{
		Q = "Conseil pour débuter une chaîne ?",
		R = {
			{ T = "Commence avec ton téléphone, sois régulier, et amuse-toi !", H = 9 },
			{ T = "Achète du bon matériel d'abord.", H = 0 },
			{ T = "Abandonne, c'est trop dur.", H = -7 },
		},
	},
	{
		Q = "Tu peux chanter ?",
		R = {
			{ T = "🎤 Laaaa la laaaa (désolé pour vos oreilles)", H = 10 },
			{ T = "Non.", H = -3 },
			{ T = "Peut-être au prochain live", H = 2 },
		},
	},
	{
		Q = "On peut te voir où en ville ?",
		R = {
			{ T = "Au Café des Créateurs, venez dire bonjour !", H = 7 },
			{ T = "Nulle part.", H = -3 },
			{ T = "Devine 😏", H = 3 },
		},
	},
}

local DONS = {
	"Pour ton prochain micro ! 🎤",
	"Merci pour les vidéos, tu me fais rire tous les jours",
	"Un café pour le streamer ☕",
	"Continue comme ça !!",
	"Pour la collab avec Nina 😍",
}
local DONS_TROLLS = {
	"Lis ça à voix haute : « je suis le plus nul des streamers »",
	"Dis « Kévin Buzz est mon maître » 😈",
	"Lis vite : abonnez-vous à SPAM-TV !!",
}

local SONDAGES: { any } = {
	{ Q = "Qu'est-ce qu'on fait ensuite ?", R = { "Une partie de jeu", "Questions/réponses", "Un défi en direct" } },
	{ Q = "Prochaine vidéo ?", R = { "Cuisine", "Vlog au parc", "Unboxing" } },
	{ Q = "Je change de déco ?", R = { "Plus de LED !", "Des plantes", "Ne touche à rien" } },
}

local function genererEvenements(p: Partie, heures: number): { Evenement }
	local liste: { Evenement } = {}
	local n = 4 + heures * 3
	local sondageFait = false
	local raidPossible = Niveaux.Pour(p.Abonnes).Numero >= 3
	local questions = table.clone(QUESTIONS)
	for i = 1, n do
		local r = math.random()
		local e: Evenement
		if not sondageFait and (i == math.floor(n / 2) or r < 0.12) then
			sondageFait = true
			local s = SONDAGES[math.random(1, #SONDAGES)]
			local votes = { math.random(10, 60), math.random(10, 60), math.random(10, 60) }
			local gagnant = 1
			for k = 2, 3 do
				if votes[k] > votes[gagnant] then
					gagnant = k
				end
			end
			e = {
				Type = "sondage",
				Auteur = "Sondage",
				Texte = s.Q,
				Options = {
					{ Texte = `Suivre le vote : {s.R[gagnant]}`, Hype = 10 },
					{ Texte = "Faire autre chose", Hype = -8 },
				},
				Votes = votes,
				Propositions = s.R,
			}
		elseif r < 0.42 and #questions > 0 then
			local q = table.remove(questions, math.random(1, #questions)) :: any
			local options = {}
			for _, o in q.R do
				table.insert(options, { Texte = o.T, Hype = o.H })
			end
			-- on mélange les réponses
			for k = #options, 2, -1 do
				local j = math.random(1, k)
				options[k], options[j] = options[j], options[k]
			end
			e = { Type = "question", Auteur = Pseudos.Au(), Texte = q.Q, Options = options }
		elseif r < 0.68 then
			local montant = math.random(1, 4) * (if math.random() < 0.2 then 10 else 2)
			if math.random() < 0.3 then
				e = {
					Type = "don",
					Auteur = Pseudos.Au(),
					Texte = `💸 {montant} € : « {DONS_TROLLS[math.random(1, #DONS_TROLLS)]} »`,
					Options = {
						{ Texte = "Lire le message à voix haute", Hype = -8, Confiance = -3, Argent = montant },
						{ Texte = "Remercier sans lire", Hype = 3, Argent = montant },
						{ Texte = "Refuser le don", Hype = 5, Confiance = 2, Argent = 0 },
					},
				}
			else
				e = {
					Type = "don",
					Auteur = Pseudos.Au(),
					Texte = `💸 {montant} € : « {DONS[math.random(1, #DONS)]} »`,
					Options = {
						{ Texte = "Lire le message et remercier", Hype = 6, Argent = montant },
						{ Texte = "Remercier vite fait", Hype = 2, Argent = montant },
					},
				}
			end
		else
			local trolls = {}
			for _ = 1, math.random(2, 4) do
				table.insert(trolls, Pseudos.Trolls[math.random(1, #Pseudos.Trolls)])
			end
			e = { Type = "troll", Auteur = "", Texte = "Une vague de trolls arrive !", Options = {}, Trolls = trolls }
		end
		table.insert(liste, e)
	end
	-- un raid d'un créateur de la ville, parfois
	if raidPossible then
		local meilleur: Createurs.Createur? = nil
		local affinite = 0
		for id, l in p.Createurs do
			local c = Createurs.Obtenir(id)
			if c and not c.Rival and l.Affinite >= affinite then
				meilleur = c
				affinite = l.Affinite
			end
		end
		if math.random() < 0.2 + affinite * 0.05 then
			local c = meilleur or Createurs.Liste[math.random(1, 6)]
			local viewers = math.floor(Createurs.Abonnes(c, p.Jour) * 0.04)
			table.insert(liste, math.random(3, #liste), {
				Type = "raid",
				Auteur = c.Chaine,
				Texte = `⚡ {c.Chaine} lance un RAID avec {viewers} viewers !`,
				Options = {
					{ Texte = "Accueillir les raiders 🎉", Hype = 15 },
					{ Texte = "Continuer comme si de rien", Hype = -5 },
				},
				Viewers = viewers,
			})
		end
	end
	return liste
end

local function baseViewers(p: Partie): number
	return 3 + p.Abonnes * 0.025 * (0.5 + p.Confiance / 100)
end

function Live.Raison(p: Partie): string?
	if Niveaux.Pour(p.Abonnes).Numero < 2 then
		return Niveaux.Nom(2)
	end
	if (ctx.Gammes(p).Ordinateur or 0) < 1 then
		return "Il faut un ordinateur"
	end
	if p.Lives.Dernier == p.Jour then
		return "Déjà un live aujourd'hui"
	end
	return nil
end

function Live.Lancer(joueur: Player, heuresBrut: unknown)
	local p = ctx.Partie(joueur)
	if not p then
		return
	end
	local heures = if type(heuresBrut) == "number" then math.clamp(math.floor(heuresBrut), 1, 3) else 1
	local raison = Live.Raison(p)
	if raison then
		ctx.Notifier(joueur, `Pas de live : {raison}.`, "erreur")
		return
	end
	if not ctx.Depenser(joueur, p, heures, heures * HEURE_ENERGIE) then
		return
	end
	ctx.SetOccupe(joueur, true)
	ctx.Asseoir(joueur)
	local evenements = genererEvenements(p, heures)
	local base = baseViewers(p)
	local jeton = math.random(1, 1e9)
	local fin = Instance.new("BindableEvent")
	local attente = { Jeton = jeton, Fin = fin, Reponse = nil :: any }
	attentes[joueur] = attente
	local debut = os.clock()
	ctx.Remote:FireClient(
		joueur,
		{ Jeton = jeton, Evenements = evenements, Base = base, Heures = heures, Plan = ctx.Plan(joueur) }
	)
	task.delay(#evenements * 14 + 30, function()
		fin:Fire()
	end)
	fin.Event:Wait()
	attentes[joueur] = nil
	fin:Destroy()

	-- on rejoue les choix
	local r: any = if type(attente.Reponse) == "table" then attente.Reponse else {}
	local choix = if type(r.Choix) == "table" then r.Choix else {}
	local moderes = if type(r.Moderes) == "table" then r.Moderes else {}
	local tropVite = os.clock() - debut < #evenements * 4
	local hype = 50
	local somme = 0
	local pic = 0
	local dons = 0
	local confiance = 0
	local raid = 0
	local raidAccueilli = false
	for i, e in evenements do
		if e.Type == "troll" then
			local total = #(e.Trolls or {})
			local m = if type(moderes[i]) == "number" then math.clamp(math.floor(moderes[i]), 0, total) else 0
			hype += m * 2 - (total - m) * 6
		else
			local k = if type(choix[i]) == "number" then math.floor(choix[i]) else 0
			-- sans réponse : la pire option
			local o = e.Options[k]
			if not o then
				local pire = e.Options[1]
				for _, x in e.Options do
					if x.Hype < pire.Hype then
						pire = x
					end
				end
				o = pire
			end
			hype += o.Hype
			confiance += o.Confiance or 0
			dons += o.Argent or 0
			if e.Type == "raid" then
				raid = e.Viewers or 0
				raidAccueilli = k == 1
			end
		end
		hype = math.clamp(hype, 0, 100)
		somme += hype
		pic = math.max(pic, base * (0.7 + hype / 100 * 0.8) + raid)
	end
	if tropVite then
		hype = 0
		somme = 0
	end
	local moyenne = somme / math.max(1, #evenements)
	local viewers = base * (0.6 + moyenne / 100 * 0.8) + raid * (if raidAccueilli then 0.5 else 0.15)
	local abonnes = viewers * heures * 0.06 * (0.5 + moyenne / 100) + raid * (if raidAccueilli then 0.04 else 0.01)
	local argent = dons * (if p.Competences.showman then 1.3 else 1) + viewers * heures * 0.12
	abonnes = math.floor(abonnes)
	argent = math.floor(argent)

	ctx.Avancer(joueur, p, heures, heures * HEURE_ENERGIE)
	p.Abonnes += abonnes
	p.Argent += argent
	p.Confiance = math.clamp(p.Confiance + confiance + (if moyenne >= 70 then 2 else 0), 0, 100)
	p.Lives.Nombre += 1
	p.Lives.Dernier = p.Jour
	p.Lives.Record = math.max(p.Lives.Record, math.floor(pic))
	ctx.SetOccupe(joueur, false)
	ctx.Compter(joueur, p, "live")
	if raidAccueilli then
		p.Exploits.raid = true
	end
	ctx.Notifier(
		joueur,
		`🔴 Fin du live : {math.floor(pic)} viewers au max, ambiance {math.floor(moyenne)} %. +{abonnes} abonnés, +{argent} € (dons et pub).`,
		"video"
	)
	ctx.EnvoyerEtat(joueur)
end

function Live.Initialiser(contexte: Contexte)
	ctx = contexte
	ctx.Remote.OnServerEvent:Connect(Securite.Garde("Live", 6, function(joueur, jeton, reponse)
		local a = attentes[joueur]
		if a and jeton == a.Jeton then
			a.Reponse = reponse
			a.Fin:Fire()
		end
	end))
end

return Live
