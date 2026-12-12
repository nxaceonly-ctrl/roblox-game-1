--!strict
-- Lot 5 : business et fun.
--  41. sponsors : offres, négociation, contrats, placement de produit dans les vidéos, marques fâchées ;
--  42. merch : ta marque, tes produits, ton stock, tes prix, les ventes de la nuit, la hype ;
--  43. événements surprises au réveil (repartage, panne, journaliste, copie, fuite, télé, colis) ;
--  44. l'histoire en 7 chapitres (messages des parents, objectifs, récompenses) ;
--  45. 33 succès (avec badges Roblox optionnels) ;
--  46. la récompense du jour (vraie journée, série de 7 jours) ;
--  47. le mode photo et la carte de profil (côté client) ;
--  48. la cérémonie des Pépites d'Or tous les 28 jours ;
--  49. les défis de la semaine et les objets exclusifs ;
--  50. la fin cachée à 10 millions d'abonnés : retrouver tes parents.

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Carriere = require(ReplicatedStorage.Shared.Carriere)
local Createurs = require(ReplicatedStorage.Shared.Createurs)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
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
	Dialogue: (joueur: Player, nom: string, texte: string) -> (),
	Choix: (joueur: Player, titre: string, texte: string, options: { string }, bloques: { boolean }?) -> number,
	Scene: (joueur: Player, nom: string, donnees: any) -> (),
	Banque: (p: Partie, libelle: string, montant: number) -> (),
	Message: (p: Partie, de: string, texte: string) -> (),
	Teleporter: (joueur: Player, cf: CFrame) -> (),
	Habiller: (joueur: Player, p: Partie) -> (),
	AfficherExclusifs: (p: Partie, pseudo: string) -> (),
	A: (p: Partie, competence: string) -> boolean,
	NiveauVip: (p: Partie) -> number,
}

local Gloire = {}
local ctx: Contexte

local T = Lieux.HauteurTrottoir

local function niveau(p: Partie): number
	return Niveaux.Pour(p.Abonnes).Numero
end

local function nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function stat(p: Partie, cle: string): number
	return p.Stats[cle] or 0
end

local function gagner(p: Partie, montant: number, libelle: string)
	montant = math.floor(montant)
	if montant == 0 then
		return
	end
	p.Argent += montant
	ctx.Banque(p, libelle, montant)
end

-- "Papa : « … »" → ("Papa", "« … »")
local function messageHistoire(p: Partie, texte: string)
	local de, reste = texte:match("^(.-) : (.+)$")
	if de and reste then
		ctx.Message(p, de, reste)
	else
		ctx.Message(p, "…", texte)
	end
end

-- ---------------------------------------------------------------- valeurs des objectifs et des succès

local function valeur(p: Partie, cle: string): number
	if cle == "videos" then
		return p.NombreVideos
	elseif cle == "abonnes" then
		return p.Abonnes
	elseif cle == "argent" then
		return p.Argent
	elseif cle == "collabs" then
		local n = 0
		for _, l in p.Createurs do
			n += l.Collabs
		end
		return n
	elseif cle == "lives" then
		return p.Lives.Nombre
	elseif cle == "sponsors" then
		return p.Sponsor.Remplis
	elseif cle == "merch" then
		return if p.Merch.Cree then 1 else 0
	elseif cle == "ventes" then
		return p.Merch.Ventes
	elseif cle == "villa" then
		return if p.Logement == "villa" then 1 else 0
	elseif cle == "or" then
		return if table.find(p.Trophees, "or") then 1 else 0
	elseif cle == "succes" then
		return #p.Succes
	elseif cle == "memes" then
		return p.Memes
	elseif cle == "selfies" then
		return p.Selfies
	elseif cle == "meetups" then
		return p.MeetUps
	elseif cle == "rang1" then
		return if p.MeilleurRang <= 1 then 1 else 0
	elseif cle == "paix" then
		return if p.Exploits.reconcilie then 1 else 0
	elseif cle == "animal" then
		return if p.Animal.Espece ~= "" then 1 else 0
	elseif cle == "vehicules" then
		return #p.Vehicules
	elseif cle == "livret" then
		return p.Livret
	elseif cle == "toit" then
		return if table.find(p.Logements, "toit") then 1 else 0
	elseif cle == "themes" then
		return #p.Themes
	elseif cle == "competences" then
		local n = 0
		for _, v in p.Competences do
			if v then
				n += 1
			end
		end
		return n
	elseif cle == "employes" then
		return #p.Employes
	elseif cle == "connexion" then
		return stat(p, "serieMax")
	elseif cle == "reputation" then
		return p.Reputation
	elseif cle == "fin" then
		return if p.Fin.Vue then 1 else 0
	end
	return stat(p, cle)
end
Gloire.Valeur = valeur

-- ---------------------------------------------------------------- exclusifs

local ORDRE_EXCLUSIFS = { "theme_hebdo", "casquette_or", "neon_nom", "tapis_rouge", "statue" }

local function exclusifObj(id: string): Carriere.Exclusif?
	for _, e in Carriere.Exclusifs do
		if e.Id == id then
			return e
		end
	end
	return nil
end

local function donnerExclusif(joueur: Player, p: Partie, id: string)
	if table.find(p.Exclusifs, id) then
		return
	end
	table.insert(p.Exclusifs, id)
	if id == "theme_hebdo" and not table.find(p.Themes, "aurore") then
		table.insert(p.Themes, "aurore")
	elseif id == "casquette_or" and not table.find(p.Accessoires, "casquette_or") then
		table.insert(p.Accessoires, "casquette_or")
	end
	ctx.AfficherExclusifs(p, joueur.DisplayName)
	local e = exclusifObj(id)
	if e then
		ctx.Scene(joueur, "Exclusif", { Nom = e.Nom, Emoji = e.Emoji, Texte = e.Texte })
	end
end

-- donne le prochain exclusif pas encore gagné (sinon de l'argent). Renvoie le texte du cadeau.
local function prochainExclusif(joueur: Player, p: Partie): string
	for _, id in ORDRE_EXCLUSIFS do
		if not table.find(p.Exclusifs, id) then
			donnerExclusif(joueur, p, id)
			local e = exclusifObj(id)
			return if e then `{e.Emoji} {e.Nom}` else id
		end
	end
	gagner(p, 1500, "Cadeau exclusif (tout est déjà débloqué)")
	return "1 500 € (tu as déjà tous les exclusifs)"
end

-- ---------------------------------------------------------------- défis de la semaine

local function semaineDe(p: Partie): number
	return math.floor((p.Jour - 1) / 7) + 1
end

local function preparerSemaine(p: Partie)
	local num = semaineDe(p)
	if p.Hebdo.Num == num then
		return
	end
	local rng = Random.new(num * 7919 + 13)
	local pioche = {}
	for _, d in Carriere.DefisSemaine do
		if p.Abonnes >= (d.AbonnesMin or 0) and (d.Cle ~= "sponso" or p.Sponsor.Id ~= "") then
			table.insert(pioche, d.Id)
		end
	end
	local ids = {}
	for _ = 1, 3 do
		if #pioche == 0 then
			break
		end
		local i = rng:NextInteger(1, #pioche)
		table.insert(ids, pioche[i])
		table.remove(pioche, i)
	end
	p.Hebdo = { Num = num, Ids = ids, Compte = {}, Faits = {}, Bonus = false }
end

local function defiSemaine(id: string): Carriere.DefiSemaine?
	for _, d in Carriere.DefisSemaine do
		if d.Id == id then
			return d
		end
	end
	return nil
end

local RECOMPENSE_HEBDO = 300

-- appelé à chaque Compter (en plus des défis du jour)
function Gloire.Compter(joueur: Player, p: Partie, cle: string, n: number?)
	local k = n or 1
	p.Stats[cle] = (p.Stats[cle] or 0) + k
	if cle == "meetup" then
		p.Merch.Hype = math.min(4, p.Merch.Hype + 0.5)
	end
	preparerSemaine(p)
	local h = p.Hebdo
	h.Compte[cle] = (h.Compte[cle] or 0) + k
	for _, id in h.Ids do
		local d = defiSemaine(id)
		if d and d.Cle == cle and not table.find(h.Faits, id) and h.Compte[cle] >= d.Objectif then
			table.insert(h.Faits, id)
			gagner(p, RECOMPENSE_HEBDO, `Défi de la semaine : {d.Texte}`)
			ctx.Notifier(joueur, `🗓 Défi de la semaine réussi : {d.Texte} ! +{RECOMPENSE_HEBDO} €`, "defi")
		end
	end
	if not h.Bonus and #h.Ids > 0 and #h.Faits >= #h.Ids then
		h.Bonus = true
		p.Stats.semaines = stat(p, "semaines") + 1
		local cadeau = prochainExclusif(joueur, p)
		ctx.Notifier(joueur, `🏆 Semaine parfaite ! Objet exclusif gagné : {cadeau}`, "defi")
	end
end

-- ---------------------------------------------------------------- succès et chapitres

local function debloquer(joueur: Player, p: Partie, s: Carriere.Succes, afficher: boolean)
	table.insert(p.Succes, s.Id)
	gagner(p, 100, `Succès : {s.Nom}`)
	if afficher then
		ctx.Scene(joueur, "Succes", { Nom = s.Nom, Emoji = s.Emoji, Texte = s.Texte, Total = #p.Succes })
	end
	local badge = (Config :: any).Badges and (Config :: any).Badges[s.Id]
	if type(badge) == "number" and badge > 0 then
		task.spawn(function()
			pcall(function()
				BadgeService:AwardBadge(joueur.UserId, badge)
			end)
		end)
	end
end

-- vérifie succès et chapitre (appelé à chaque envoi d'état : ne doit pas bloquer)
function Gloire.Verifier(joueur: Player, p: Partie)
	if not p.IntroVue then
		return
	end
	-- (une vieille sauvegarde peut débloquer plein de succès d'un coup : on n'en montre que 2)
	local nouveaux = 0
	for _, s in Carriere.Succes do
		if not table.find(p.Succes, s.Id) and valeur(p, s.Cle) >= s.Valeur then
			nouveaux += 1
			debloquer(joueur, p, s, nouveaux <= 2)
		end
	end
	if nouveaux > 2 then
		ctx.Scene(joueur, "Succes", {
			Nom = `+{nouveaux - 2} autres succès`,
			Emoji = "🏆",
			Texte = "Ouvre l'appli Succès pour les voir",
			Total = #p.Succes,
		})
	end
	local c = Carriere.Chapitres[p.Chapitre]
	if not c then
		return
	end
	for _, o in c.Objectifs do
		if valeur(p, o.Cle) < o.Valeur then
			return
		end
	end
	-- chapitre terminé
	p.Chapitre += 1
	if p.Chapitre == 8 then
		p.Stats.saison2 = 1
	end
	if c.Recompense > 0 then
		gagner(p, c.Recompense, `Histoire : chapitre {c.Numero} terminé`)
	end
	if c.Fin ~= "" then
		messageHistoire(p, c.Fin)
	end
	local suivant = Carriere.Chapitres[p.Chapitre]
	if suivant then
		messageHistoire(p, suivant.Intro)
	end
	ctx.Scene(joueur, "Chapitre", {
		Numero = c.Numero,
		Titre = c.Titre,
		Fin = c.Fin,
		Recompense = c.Recompense,
		Suivant = if suivant then { Numero = suivant.Numero, Titre = suivant.Titre, Intro = suivant.Intro } else nil,
	})
end

-- ---------------------------------------------------------------- sponsors

local function sponsorEnCours(p: Partie): Carriere.Sponsor?
	if p.Sponsor.Id == "" then
		return nil
	end
	return Carriere.Sponsor(p.Sponsor.Id)
end

local function proposerSponsor(joueur: Player, p: Partie)
	local sp = p.Sponsor
	if sp.Offre ~= "" and p.Jour > sp.OffreJusqua then
		local s = Carriere.Sponsor(sp.Offre)
		sp.Offre = ""
		if s then
			ctx.Notifier(joueur, `{s.Emoji} L'offre de {s.Nom} a expiré.`, "info")
		end
	end
	if sp.Id ~= "" or sp.Offre ~= "" or p.Jour < 3 or niveau(p) < 2 then
		return
	end
	-- les marques regardent aussi ton image en ville (réputation, idée 36)
	if math.random() > (0.3 + sp.Reputation * 0.06) * (0.6 + p.Reputation / 100 * 0.8) then
		return
	end
	local pioche = {}
	for _, s in Carriere.Sponsors do
		if niveau(p) >= s.Niveau and p.Jour >= (sp.Faches[s.Id] or 0) then
			local poids = if s.Douteux then 1 else 4
			for _ = 1, poids do
				table.insert(pioche, s)
			end
		end
	end
	if #pioche == 0 then
		return
	end
	local s = pioche[math.random(1, #pioche)]
	sp.Offre = s.Id
	sp.OffreJusqua = p.Jour + 2
	sp.OffreMult = 1
	sp.Negocie = false
	ctx.Message(
		p,
		s.Nom,
		`Bonjour ! On adore ta chaîne. On aimerait que tu présentes {s.Produit} dans {s.Videos} vidéos, en {s.Jours} jours. On paie {s.ParVideo} € la vidéo + {s.Prime} € de prime. Ça te dit ?`
	)
	ctx.Notifier(joueur, `{s.Emoji} {s.Nom} te propose un contrat de sponsor ! Ouvre l'appli Sponsors.`, "quete")
end

local function finirContrat(joueur: Player, p: Partie, reussi: boolean)
	local sp = p.Sponsor
	local s = Carriere.Sponsor(sp.Id)
	if reussi then
		sp.Remplis += 1
		gagner(p, sp.Prime, `Prime de contrat : {if s then s.Nom else "sponsor"}`)
		sp.Gains += sp.Prime
		if s and s.Douteux then
			-- le produit était une arnaque : ça finit par se savoir
			p.Confiance = math.max(0, p.Confiance - 8)
			ctx.Message(
				p,
				"Tes abonnés",
				"Euh… l'appli CryptoMax a fermé et plein de gens ont perdu leur argent. Tu savais ?? 😡"
			)
			ctx.Notifier(joueur, "😬 Scandale CryptoMax : ta confiance chute (-8).", "erreur")
		else
			sp.Reputation = math.min(5, sp.Reputation + 1)
			ctx.Notifier(
				joueur,
				`🤝 Contrat {if s then s.Nom else ""} rempli ! Prime : +{sp.Prime} €. Les marques te font plus confiance.`,
				"argent"
			)
			if s then
				ctx.Message(p, s.Nom, "Merci pour ce super partenariat ! On repensera à toi. 🙌")
			end
		end
	else
		sp.Reputation = math.max(0, sp.Reputation - 1)
		if s then
			sp.Faches[s.Id] = p.Jour + 14
			ctx.Message(p, s.Nom, "Le contrat n'a pas été respecté. On ne retravaillera pas ensemble de sitôt.")
		end
		ctx.Notifier(joueur, "📉 Contrat de sponsor raté : les marques te font moins confiance.", "erreur")
	end
	sp.Id = ""
	sp.Faites = 0
end

local function actionSponsor(joueur: Player, p: Partie, action: string)
	local sp = p.Sponsor
	local s = Carriere.Sponsor(sp.Offre)
	if action == "sponsor_rompre" then
		if sp.Id ~= "" then
			finirContrat(joueur, p, false)
		end
		return
	end
	if not s then
		return
	end
	if action == "sponsor_refuser" then
		sp.Offre = ""
		ctx.Notifier(joueur, `Tu as refusé l'offre de {s.Nom}.`, "info")
		if s.Douteux then
			p.Confiance = math.min(100, p.Confiance + 1)
		end
	elseif action == "sponsor_negocier" then
		if sp.Negocie then
			return
		end
		sp.Negocie = true
		local chance = 0.35 + sp.Reputation * 0.07 + (if ctx.A(p, "negociation") then 0.25 else 0)
		if math.random() < chance then
			sp.OffreMult = 1.3
			ctx.Message(p, s.Nom, "D'accord, on monte de 30 %. Mais on compte sur toi !")
			ctx.Notifier(joueur, `💬 Négociation réussie : {s.Nom} paie 30 % de plus !`, "argent")
		else
			sp.Offre = ""
			ctx.Message(p, s.Nom, "Désolé, c'était notre meilleure offre. On va voir ailleurs.")
			ctx.Notifier(joueur, `💬 {s.Nom} n'a pas aimé ta négociation : l'offre est retirée.`, "erreur")
		end
	elseif action == "sponsor_accepter" then
		if sp.Id ~= "" then
			ctx.Notifier(joueur, "Tu as déjà un contrat en cours.", "erreur")
			return
		end
		sp.Id = s.Id
		sp.Faites = 0
		sp.Fin = p.Jour + s.Jours
		sp.ParVideo = math.floor(s.ParVideo * sp.OffreMult)
		sp.Prime = math.floor(s.Prime * sp.OffreMult)
		sp.Offre = ""
		p.Stats.contrats = stat(p, "contrats") + 1
		ctx.Notifier(
			joueur,
			`✍ Contrat signé avec {s.Nom} ! Coche « Placement {s.Nom} » dans le menu de tournage ({s.Videos} vidéos en {s.Jours} jours).`,
			"quete"
		)
	end
end

-- ---------------------------------------------------------------- merch

local function prixDe(p: Partie, produit: Carriere.Produit): number
	return p.Merch.Prix[produit.Id] or produit.PrixConseille
end

local PALIERS_PRIX = { 0.7, 0.85, 1, 1.2, 1.5, 2 }

local function actionMerch(joueur: Player, p: Partie, action: string, x: unknown, y: unknown)
	local m = p.Merch
	if action == "merch_creer" then
		if m.Cree then
			return
		end
		if niveau(p) < 3 then
			ctx.Notifier(joueur, `Le merch se débloque au titre {Niveaux.Nom(3)}.`, "erreur")
			return
		end
		local i = if type(x) == "number" then math.clamp(math.floor(x), 1, #Carriere.NomsMarque) else 1
		local couleur = if type(y) == "string" then y else "noir"
		local trouve = false
		for _, c in Carriere.CouleursMerch do
			if c.Id == couleur then
				trouve = true
			end
		end
		if not trouve then
			couleur = "noir"
		end
		if p.Argent < 300 then
			ctx.Notifier(joueur, "Créer ta marque coûte 300 € (logo, étiquettes, site).", "erreur")
			return
		end
		p.Argent -= 300
		ctx.Banque(p, "Création de la marque de merch", -300)
		m.Cree = true
		m.Nom = Carriere.NomsMarque[i]
		m.Couleur = couleur
		m.Hype = 2
		ctx.Scene(joueur, "Marque", { Nom = m.Nom, Couleur = couleur })
		ctx.Notifier(
			joueur,
			`👕 Ta marque « {m.Nom} » est née ! Commande du stock dans l'appli Merch, puis fais-en la promo en vidéo.`,
			"quete"
		)
		ctx.AfficherExclusifs(p, joueur.DisplayName)
	elseif action == "merch_commander" and m.Cree and type(x) == "string" and type(y) == "number" then
		local produit = Carriere.Produit(x)
		if not produit then
			return
		end
		if niveau(p) < produit.Niveau then
			ctx.Notifier(joueur, `{produit.Nom} : il faut être {Niveaux.Nom(produit.Niveau)}.`, "erreur")
			return
		end
		local q = if y >= 500 then 500 elseif y >= 100 then 100 else 25
		local remise = if q >= 500 then 0.75 elseif q >= 100 then 0.9 else 1
		local cout = math.floor(produit.CoutUnite * q * remise)
		if p.Argent < cout then
			ctx.Notifier(joueur, `Il faut {cout} € pour {q} {produit.Nom:lower()}s.`, "erreur")
			return
		end
		p.Argent -= cout
		ctx.Banque(p, `Merch : {q} × {produit.Nom}`, -cout)
		m.Stock[produit.Id] = (m.Stock[produit.Id] or 0) + q
		ctx.Notifier(joueur, `📦 {q} {produit.Emoji} {produit.Nom} rangés dans ta réserve (-{cout} €).`, "achat")
	elseif action == "merch_prix" and m.Cree and type(x) == "string" and type(y) == "number" then
		local produit = Carriere.Produit(x)
		if not produit then
			return
		end
		local actuel = prixDe(p, produit) / produit.PrixConseille
		local k = 3
		for i, v in PALIERS_PRIX do
			if math.abs(v - actuel) < 0.01 then
				k = i
			end
		end
		k = math.clamp(k + (if y > 0 then 1 else -1), 1, #PALIERS_PRIX)
		m.Prix[produit.Id] = math.floor(produit.PrixConseille * PALIERS_PRIX[k] + 0.5)
	end
end

-- les ventes de la nuit. Renvoie l'argent gagné.
local function ventesNuit(joueur: Player, p: Partie): number
	local m = p.Merch
	if not m.Cree then
		return 0
	end
	local base = (math.max(0, p.Abonnes) ^ 0.55) * 0.05 + 0.3
	local total, recette = 0, 0
	local ruptures = {}
	local tropCher = false
	for _, produit in Carriere.Produits do
		local stock = m.Stock[produit.Id] or 0
		if stock <= 0 then
			continue
		end
		local prix = prixDe(p, produit)
		local facteurPrix = math.clamp((produit.PrixConseille / prix) ^ 2.2, 0, 3)
		local demande = base * (p.Confiance / 60) * m.Hype * facteurPrix * (0.7 + math.random() * 0.6)
		if produit.Id == "hoodie" or produit.Id == "tshirt" then
			demande *= 1.3
		end
		local vendus = math.min(stock, math.floor(demande + math.random()))
		m.Stock[produit.Id] = stock - vendus
		total += vendus
		recette += vendus * prix
		if m.Stock[produit.Id] == 0 and demande > vendus then
			table.insert(ruptures, produit.Nom)
		end
		if prix > produit.PrixConseille * 1.45 then
			tropCher = true
		end
	end
	m.Ventes += total
	m.Gains += recette
	m.Hier = total
	m.HierArgent = recette
	m.Ruptures = ruptures
	if #ruptures > 0 then
		m.Hype = math.max(0.6, m.Hype - 0.15)
	end
	if tropCher and total > 0 then
		p.Confiance = math.max(0, p.Confiance - 1)
		ctx.Message(p, "Tes abonnés", `Ton merch est trop cher… 😕 #{m.Nom:gsub(" ", "")}`)
	end
	-- la hype retombe doucement
	m.Hype = 1 + (m.Hype - 1) * 0.75
	if recette > 0 then
		p.Argent += recette
		ctx.Banque(p, `Boutique {m.Nom} : {total} ventes`, recette)
	end
	return recette
end

-- ---------------------------------------------------------------- tournage

-- infos pour le menu de tournage
function Gloire.MenuInfo(p: Partie): any
	local s = sponsorEnCours(p)
	return {
		Sponsor = if s
			then {
				Nom = s.Nom,
				Emoji = s.Emoji,
				Formats = s.Formats,
				Reste = s.Videos - p.Sponsor.Faites,
			}
			else nil,
		Merch = if p.Merch.Cree then p.Merch.Nom else nil,
	}
end

-- pourquoi on ne peut pas tourner ici aujourd'hui (panne d'Internet)
function Gloire.Raison(p: Partie, lieu: string): string?
	if p.Surprise.Panne == p.Jour and (lieu == "bureau" or lieu == "studio") then
		return "Panne d'Internet"
	end
	return nil
end

-- bonus d'étoiles avant le calcul (néon à ton nom, vidéo sur la copie)
function Gloire.Bonus(p: Partie, formatId: string, lieu: string): (number, { string })
	local bonus, lignes = 0, {}
	if lieu == "bureau" and table.find(p.Exclusifs, "neon_nom") then
		bonus += 0.1
		table.insert(lignes, "💡 Ton nom en néon derrière toi : +0,1 étoile")
	end
	if lieu == "bureau" and table.find(p.Exclusifs, "tapis_rouge") and formatId == "roomtour" then
		bonus += 0.1
		table.insert(lignes, "🟥 Le tapis rouge fait son effet : +0,1 étoile")
	end
	if p.Surprise.Copie and (formatId == "vlog" or formatId == "reaction" or formatId == "short") then
		bonus += 0.5
		table.insert(lignes, "😠 Tu parles de la copie de ta vidéo : le public est de ton côté (+0,5 étoile)")
	end
	return bonus, lignes
end

-- après le calcul des étoiles : sponsor et promo du merch. Renvoie un multiplicateur de vues.
function Gloire.Video(
	joueur: Player,
	p: Partie,
	formatId: string,
	etoiles: number,
	avecSponsor: boolean,
	avecMerch: boolean,
	lignes: { string }
): number
	local mult = 1
	if p.Surprise.Copie and (formatId == "vlog" or formatId == "reaction" or formatId == "short") then
		p.Surprise.Copie = false
		mult *= 1.3
	end
	if etoiles >= 5 then
		Gloire.Compter(joueur, p, "etoiles5")
	end
	local s = sponsorEnCours(p)
	if avecSponsor and s then
		local sp = p.Sponsor
		local paye = sp.ParVideo
		if table.find(s.Formats, formatId) then
			table.insert(lignes, `{s.Emoji} Placement {s.Nom} bien intégré`)
		else
			paye *= 0.8
			p.Confiance = math.max(0, p.Confiance - 2)
			table.insert(lignes, `{s.Emoji} Placement {s.Nom} forcé dans ce format : -2 confiance, paie -20 %`)
		end
		if etoiles >= 4 then
			paye *= 1.25
			table.insert(lignes, "⭐ La marque adore la qualité : paie +25 %")
		elseif etoiles < 2.5 then
			paye *= 0.6
			table.insert(lignes, "😕 La marque est déçue de la qualité : paie -40 %")
		end
		if s.Douteux then
			p.Confiance = math.max(0, p.Confiance - 5)
			table.insert(lignes, "😬 Les commentaires parlent d'arnaque : -5 confiance")
		end
		mult *= 0.95
		paye = math.floor(paye)
		gagner(p, paye, `Sponsor {s.Nom} : vidéo`)
		sp.Gains += paye
		sp.Faites += 1
		table.insert(lignes, `💶 {s.Nom} te paie {paye} €`)
		Gloire.Compter(joueur, p, "sponso")
		if sp.Faites >= s.Videos then
			finirContrat(joueur, p, true)
		end
	end
	if avecMerch and p.Merch.Cree then
		local gain = 0.4 + etoiles * 0.12
		p.Merch.Hype = math.min(4, p.Merch.Hype + gain)
		table.insert(
			lignes,
			`👕 Promo de « {p.Merch.Nom} » : la hype monte (×{string.format("%.1f", p.Merch.Hype)})`
		)
		local enStock = 0
		for _, n in p.Merch.Stock do
			enStock += n
		end
		if enStock == 0 then
			table.insert(lignes, "⚠ Mais ta boutique est vide : commande du stock !")
		end
	end
	return mult
end

-- ---------------------------------------------------------------- surprises du matin

local function surprise(joueur: Player, p: Partie)
	if p.Jour < 4 or p.Jour - p.Surprise.Dernier < 3 or math.random() > 0.4 then
		return
	end
	local pioche = {}
	for _, s in Carriere.Surprises do
		if niveau(p) >= s.Niveau then
			table.insert(pioche, s)
		end
	end
	if #pioche == 0 then
		return
	end
	local s = pioche[math.random(1, #pioche)]
	p.Surprise.Dernier = p.Jour
	ctx.SetOccupe(joueur, true)
	local bloques = {}
	if s.Id == "panne" then
		bloques[1] = p.Argent < 60
	elseif s.Id == "fuite" then
		bloques[1] = p.Argent < 80
	elseif s.Id == "tele" then
		bloques[1] = p.Energie < 15
	end
	local r = ctx.Choix(joueur, s.Titre, s.Texte, s.Options, bloques)
	ctx.SetOccupe(joueur, false)
	if r == 0 then
		r = #s.Options
	end
	if s.Id == "repartage" then
		local gain = math.max(40, math.floor(p.Abonnes * 0.08))
		p.Abonnes += gain
		if r == 1 then
			p.Confiance = math.min(100, p.Confiance + 3)
			ctx.Notifier(
				joueur,
				`📲 +{nombre(gain)} abonnés ! Ton merci touche tout le monde (+3 confiance).`,
				"argent"
			)
		else
			ctx.Notifier(joueur, `📲 +{nombre(gain)} abonnés, l'air de rien.`, "argent")
		end
	elseif s.Id == "panne" then
		if r == 1 then
			p.Argent -= 60
			ctx.Banque(p, "Dépanneur Internet express", -60)
			ctx.Notifier(joueur, "📡 Internet est réparé. Au boulot !", "info")
		else
			p.Surprise.Panne = p.Jour
			ctx.Notifier(
				joueur,
				"📡 Pas d'Internet aujourd'hui : tourne en ville ! (bureau et live bloqués)",
				"info"
			)
		end
	elseif s.Id == "journaliste" then
		if r == 1 then
			p.Confiance = math.min(100, p.Confiance + 2)
			p.Inspiration += 1
			ctx.Message(p, "Le Journal de la Ville", "« Un créateur qui bosse dur » : ton portrait est en page 3 !")
		elseif r == 2 then
			p.Confiance = math.min(100, p.Confiance + 5)
			ctx.Message(
				p,
				"Le Journal de la Ville",
				"« Il ne pense qu'à ses abonnés » : ton public adore l'article."
			)
		else
			p.Confiance = math.max(0, p.Confiance - 2)
			p.Abonnes += math.max(20, math.floor(p.Abonnes * 0.02))
			ctx.Message(
				p,
				"Le Journal de la Ville",
				"« La chance, vraiment ? » : l'article fait parler, en bien et en mal."
			)
		end
		ctx.Notifier(joueur, "🗞 Ton portrait est dans le journal ! (messages)", "info")
	elseif s.Id == "copie" then
		if r == 1 then
			if math.random() < 0.6 then
				local gain = math.max(20, math.floor(p.Abonnes * 0.02))
				p.Abonnes += gain
				ctx.Notifier(
					joueur,
					`✅ La copie est supprimée et les gens viennent chez toi : +{nombre(gain)} abonnés.`,
					"argent"
				)
			else
				ctx.Notifier(joueur, "🤷 Le signalement n'a rien donné…", "info")
			end
		elseif r == 2 then
			p.Surprise.Copie = true
			ctx.Notifier(
				joueur,
				"🎬 Bonne idée : ta prochaine vidéo vlog, réaction ou short sur l'affaire aura +0,5 étoile et +30 % de vues.",
				"quete"
			)
		else
			p.Confiance = math.max(0, p.Confiance - 1)
		end
	elseif s.Id == "fuite" then
		if r == 1 then
			p.Argent -= 80
			ctx.Banque(p, "Plombier", -80)
			ctx.Notifier(joueur, "🔧 Fuite réparée. Ton setup est au sec.", "info")
		elseif math.random() < 0.5 then
			p.Usure.Ordinateur = math.min(100, (p.Usure.Ordinateur or 0) + 35)
			ctx.Notifier(
				joueur,
				"💧 La bassine a débordé… ton ordinateur a pris l'eau (+35 % d'usure).",
				"erreur"
			)
		else
			ctx.Notifier(joueur, "🍀 La bassine a tenu ! Ouf.", "info")
		end
	elseif s.Id == "tele" then
		if r == 1 and ctx.Depenser(joueur, p, 3, 15) then
			ctx.Avancer(joueur, p, 3, 15)
			local gain = math.max(300, math.floor(p.Abonnes * 0.05))
			p.Abonnes += gain
			p.Confiance = math.min(100, p.Confiance + 2)
			gagner(p, 250, "Cachet de l'émission de télé")
			p.Surprise.Tele = p.Jour
			ctx.Scene(joueur, "Tele", { Gain = gain })
			ctx.Notifier(
				joueur,
				`📺 Tu passes à la télé ! +{nombre(gain)} abonnés et 250 € de cachet.`,
				"argent"
			)
		end
	elseif s.Id == "colis" then
		if r == 1 then
			p.Inspiration += 2
			ctx.Notifier(joueur, "📦 Des dessins, une lettre et des bonbons : +2 inspiration !", "idee")
		else
			gagner(p, 50, "Bon d'achat offert par un abonné")
			ctx.Notifier(joueur, "📦 Un bon d'achat de 50 € ! Les abonnés sont adorables.", "argent")
		end
	end
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- cérémonie des Pépites d'Or

local function ceremonie(joueur: Player, p: Partie)
	local saison = math.floor(p.Jour / Carriere.DureeSaison)
	if saison <= p.Ceremonie.Saison or p.Jour % Carriere.DureeSaison ~= 0 then
		return
	end
	p.Ceremonie.Saison = saison
	local debut = stat(p, "aboSaison")
	p.Stats.aboSaison = p.Abonnes
	if niveau(p) < 2 then
		return
	end
	ctx.SetOccupe(joueur, true)
	local r = ctx.Choix(
		joueur,
		"🏅 Cérémonie des Pépites d'Or",
		`C'est la fin de la saison {saison} ! La mairie remet les Pépites d'Or aux créateurs de la ville, sur la Grande Place. Tu es nommé(e) !`,
		{ "Mettre ta plus belle tenue et y aller", "Rester chez toi" }
	)
	if r ~= 1 then
		ctx.SetOccupe(joueur, false)
		return
	end
	p.Ceremonie.Nommes += 1
	-- les rivaux : trois créateurs de la ville
	local rivaux = {}
	local liste = table.clone(Createurs.Liste)
	for _ = 1, 3 do
		local i = math.random(1, #liste)
		table.insert(rivaux, liste[i].Nom)
		table.remove(liste, i)
	end
	local moyenne, n = 0, 0
	for _, v in p.Videos do
		moyenne += v.Etoiles
		n += 1
	end
	moyenne = if n > 0 then moyenne / n else 2
	local progres = (p.Abonnes - debut) / math.max(debut, 50)
	local chances = {
		revelation = math.clamp(progres * 0.6, 0.1, 0.9),
		qualite = math.clamp((moyenne - 2.5) / 2, 0.08, 0.92),
		communaute = math.clamp((p.Confiance - 40) / 50, 0.08, 0.92),
	}
	local categories = {}
	local gagnees = 0
	for _, c in Carriere.Categories do
		local nommes = { joueur.DisplayName }
		for _, x in rivaux do
			table.insert(nommes, x)
		end
		local gagnant = if math.random() < (chances[c.Id] or 0.3) then 1 else math.random(2, #nommes)
		if gagnant == 1 then
			gagnees += 1
			table.insert(p.Ceremonie.Pepites, `S{saison} · {c.Nom}`)
		end
		table.insert(categories, { Nom = c.Nom, Nommes = nommes, Gagnant = gagnant })
	end
	-- consolation : prix d'honneur si rien gagné au bout de 2 cérémonies
	if gagnees == 0 and p.Ceremonie.Nommes >= 2 and stat(p, "pepites") == 0 then
		categories[#categories].Gagnant = 1
		gagnees = 1
		table.insert(p.Ceremonie.Pepites, `S{saison} · {categories[#categories].Nom}`)
	end
	ctx.Habiller(joueur, p)
	ctx.Teleporter(joueur, CFrame.new(-570, T + 3, 6) * CFrame.Angles(0, math.rad(90), 0))
	ctx.Scene(joueur, "Ceremonie", { Saison = saison, Categories = categories, Pseudo = joueur.DisplayName })
	task.wait(10 + #categories * 9)
	if gagnees > 0 then
		p.Stats.pepites = stat(p, "pepites") + gagnees
		local prime = gagnees * (300 + niveau(p) * 250)
		local abo = math.max(100, math.floor(p.Abonnes * 0.03 * gagnees))
		gagner(p, prime, `Pépites d'Or : saison {saison}`)
		p.Abonnes += abo
		p.Confiance = math.min(100, p.Confiance + 3 * gagnees)
		ctx.Notifier(
			joueur,
			`🏅 {gagnees} Pépite(s) d'Or ! +{nombre(prime)} € et +{nombre(abo)} abonnés.`,
			"argent"
		)
	else
		p.Confiance = math.min(100, p.Confiance + 1)
		ctx.Notifier(joueur, "🏅 Pas de Pépite cette fois… mais être nommé(e), c'est déjà énorme !", "info")
	end
	ctx.Avancer(joueur, p, 2, 5)
	ctx.SetOccupe(joueur, false)
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- la fin cachée

-- choix fait sur l'écran END (1 = retour à l'appart, 2 = rester sur la plage)
local choixFin: { [Player]: number } = {}

local function retrouvailles(joueur: Player, p: Partie)
	if p.Fin.Vue or p.Fin.Etape < 1 then
		return
	end
	ctx.SetOccupe(joueur, true)
	choixFin[joueur] = nil
	ctx.Teleporter(joueur, CFrame.lookAt(Vector3.new(520, 3.7, 30), Vector3.new(580, 3.7, 30)))
	ctx.Scene(joueur, "Retrouvailles", {
		Pseudo = joueur.DisplayName,
		Jours = p.Jour,
		Videos = p.NombreVideos,
		Vues = p.VuesTotales,
		Abonnes = math.floor(p.Abonnes),
		Succes = #p.Succes,
		Pepites = stat(p, "pepites"),
		Marque = if p.Merch.Cree then p.Merch.Nom else nil,
		Villa = p.Logement == "villa" or table.find(p.Logements, "villa") ~= nil,
		Sponsors = p.Sponsor.Remplis,
	})
	-- la scène + le générique + l'écran END durent environ 2 min 30 ; on attend le choix du joueur
	local t0 = os.clock()
	while choixFin[joueur] == nil and joueur.Parent and os.clock() - t0 < 420 do
		task.wait(0.5)
	end
	local choix = choixFin[joueur] or 1
	choixFin[joueur] = nil
	if not joueur.Parent then
		return
	end
	p.Fin.Vue = true
	p.Fin.Etape = 2
	ctx.Message(p, "Maman", "On est si fiers de toi. On rentre pour de bon. Le dimanche, c'est repas chez nous ! ❤")
	ctx.Message(p, "Papa", "Et j'ai enfin compris comment s'abonner. 10 000 001. 😎")
	if not table.find(p.Exclusifs, "statue") then
		donnerExclusif(joueur, p, "statue")
	end
	if choix == 2 then
		ctx.Teleporter(joueur, CFrame.lookAt(Vector3.new(586, 4.2, 30), Vector3.new(600, 4.2, 30)))
	else
		ctx.Teleporter(joueur, CFrame.new(Lieux.A(-3.5, 3, 10)))
		ctx.Notifier(joueur, "🏠 De retour à l'appart. Ta chaîne continue : vise les 100 millions !", "info")
	end
	ctx.SetOccupe(joueur, false)
	ctx.EnvoyerEtat(joueur)
end

local function fin(joueur: Player, p: Partie)
	if p.Fin.Vue or p.Abonnes < 10000000 then
		return
	end
	if p.Fin.Etape == 0 then
		p.Fin.Etape = 1
		ctx.Message(
			p,
			"Maman",
			"10 millions… On a pleuré devant l'écran. On est rentrés. Rejoins-nous sur la plage, au coucher du soleil."
		)
	end
	ctx.SetOccupe(joueur, true)
	local r = ctx.Choix(
		joueur,
		"❤ Un message de Maman",
		"« 10 millions… On a pleuré devant l'écran. On est rentrés. Rejoins-nous sur la plage, au coucher du soleil. »",
		{ "Y aller maintenant", "Plus tard (appli Histoire)" }
	)
	ctx.SetOccupe(joueur, false)
	if r == 1 then
		retrouvailles(joueur, p)
	end
end

-- ---------------------------------------------------------------- moments de la journée

-- la nuit : ventes du merch. Renvoie l'argent gagné (pour le rapport du matin).
function Gloire.Nuit(joueur: Player, p: Partie): number
	return ventesNuit(joueur, p)
end

-- le matin (pendant la cinématique du réveil : ne bloque pas)
function Gloire.Matin(joueur: Player, p: Partie)
	local sp = p.Sponsor
	local s = sponsorEnCours(p)
	if s and p.Jour > sp.Fin and sp.Faites < s.Videos then
		finirContrat(joueur, p, false)
	elseif s and sp.Fin - p.Jour <= 1 then
		ctx.Notifier(
			joueur,
			`{s.Emoji} {s.Nom} : encore {s.Videos - sp.Faites} vidéo(s) à faire avant demain soir !`,
			"info"
		)
	end
	proposerSponsor(joueur, p)
	preparerSemaine(p)
	local m = p.Merch
	if m.Cree and m.Hier > 0 then
		ctx.Notifier(
			joueur,
			`👕 {m.Nom} : {m.Hier} article(s) vendu(s) cette nuit (+{nombre(m.HierArgent)} €).`,
			"argent"
		)
	end
	if m.Cree and #m.Ruptures > 0 then
		ctx.Notifier(joueur, `📦 Rupture de stock : {table.concat(m.Ruptures, ", ")}. Les fans attendent !`, "erreur")
	end
	if p.Jour % Carriere.DureeSaison == Carriere.DureeSaison - 3 and niveau(p) >= 2 then
		ctx.Message(
			p,
			"Mairie de la ville",
			"La cérémonie des Pépites d'Or a lieu dans 3 jours. Soigne tes vidéos !"
		)
	end
end

-- après le réveil (peut bloquer : décisions et cinématiques)
function Gloire.ApresReveil(joueur: Player, p: Partie)
	local t0 = os.clock()
	while ctx.Occupe(joueur) and os.clock() - t0 < 30 do
		task.wait(1)
	end
	if not joueur.Parent or ctx.Occupe(joueur) then
		return
	end
	if p.Abonnes >= 10000000 and not p.Fin.Vue and p.Fin.Etape == 0 then
		fin(joueur, p)
		return
	end
	ceremonie(joueur, p)
	surprise(joueur, p)
end

-- à l'arrivée : récompense du jour (vraie journée)
function Gloire.Arrivee(joueur: Player, p: Partie)
	preparerSemaine(p)
	ctx.AfficherExclusifs(p, joueur.DisplayName)
	-- attendre la fin de l'intro pour un nouveau joueur
	local t0 = os.clock()
	while not p.IntroVue and os.clock() - t0 < 600 do
		task.wait(2)
		if not joueur.Parent then
			return
		end
	end
	if stat(p, "intro1") == 0 then
		p.Stats.intro1 = 1
		messageHistoire(p, Carriere.Chapitres[1].Intro)
	end
	-- parties qui avaient fini l'histoire avant la saison 2 : on leur ouvre le chapitre 8
	if p.Chapitre == 8 and stat(p, "saison2") == 0 then
		p.Stats.saison2 = 1
		messageHistoire(p, Carriere.Chapitres[8].Intro)
		ctx.Notifier(joueur, "📖 Nouveau : la saison 2 de l'histoire commence ! (appli Moi › Histoire)", "defi")
	end
	local aujourdHui = math.floor(os.time() / 86400)
	local c = p.Connexion
	if c.Dernier == aujourdHui then
		return
	end
	c.Serie = if c.Dernier == aujourdHui - 1 then c.Serie + 1 else 1
	c.Dernier = aujourdHui
	c.Total += 1
	p.Stats.serieMax = math.max(stat(p, "serieMax"), c.Serie)
	local index = (c.Serie - 1) % #Carriere.RecompensesJour + 1
	local r = Carriere.RecompensesJour[index]
	local cadeau = r.Texte
	if r.Argent then
		gagner(p, r.Argent, `Récompense du jour (jour {index})`)
	end
	if r.Inspiration then
		p.Inspiration += r.Inspiration
	end
	if r.Energie then
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie + r.Energie)
	end
	task.wait(2.5)
	while ctx.Occupe(joueur) and joueur.Parent do
		task.wait(1)
	end
	if r.Exclusif then
		cadeau = `{prochainExclusif(joueur, p)} + 500 €`
	end
	-- la case VIP : une 2e récompense chaque jour pour les VIP (idée 43)
	local vip = ctx.NiveauVip(p)
	local caseVip: string? = nil
	if vip > 0 then
		local montant = (100 + 60 * index) * vip
		gagner(p, montant, `Case VIP du jour (jour {index})`)
		local texte = `+{nombre(montant)} €`
		if index == 7 then
			p.Achats.Viral += 1
			texte ..= " et 1 vidéo boostée 🚀"
		elseif index % 2 == 0 then
			p.Inspiration = math.min(6, p.Inspiration + 1)
			texte ..= " et +1 inspiration"
		end
		caseVip = texte
	end
	local textes = {}
	for _, x in Carriere.RecompensesJour do
		table.insert(textes, x.Texte)
	end
	ctx.Scene(
		joueur,
		"Recompense",
		{ Serie = c.Serie, Index = index, Textes = textes, Cadeau = cadeau, Vip = vip, CaseVip = caseVip }
	)
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- téléphone

Gloire.Actions = {
	sponsor_accepter = true,
	sponsor_refuser = true,
	sponsor_negocier = true,
	sponsor_rompre = true,
	merch_creer = true,
	merch_commander = true,
	merch_prix = true,
	fin_plage = true,
	fin_retour = true,
}

function Gloire.Action(joueur: Player, action: string, x: unknown, y: unknown)
	if action == "fin_retour" then
		choixFin[joueur] = if x == 2 then 2 else 1
		return
	end
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) then
		return
	end
	if action:sub(1, 8) == "sponsor_" then
		actionSponsor(joueur, p, action)
	elseif action:sub(1, 6) == "merch_" then
		actionMerch(joueur, p, action, x, y)
	elseif action == "fin_plage" then
		retrouvailles(joueur, p)
		return
	end
	ctx.EnvoyerEtat(joueur)
end

function Gloire.EtatClient(p: Partie): any
	local sp = p.Sponsor
	local offre = Carriere.Sponsor(sp.Offre)
	local contrat = sponsorEnCours(p)
	local chapitre = Carriere.Chapitres[p.Chapitre]
	local objectifs = {}
	if chapitre then
		for _, o in chapitre.Objectifs do
			table.insert(objectifs, { Texte = o.Texte, Valeur = math.min(valeur(p, o.Cle), o.Valeur), But = o.Valeur })
		end
	end
	local succes = {}
	for _, s in Carriere.Succes do
		table.insert(succes, {
			Id = s.Id,
			Nom = s.Nom,
			Emoji = s.Emoji,
			Texte = s.Texte,
			Fait = table.find(p.Succes, s.Id) ~= nil,
			Valeur = math.min(valeur(p, s.Cle), s.Valeur),
			But = s.Valeur,
		})
	end
	local hebdo = {}
	for _, id in p.Hebdo.Ids do
		local d = defiSemaine(id)
		if d then
			table.insert(hebdo, {
				Texte = d.Texte,
				Valeur = math.min(p.Hebdo.Compte[d.Cle] or 0, d.Objectif),
				But = d.Objectif,
				Fait = table.find(p.Hebdo.Faits, id) ~= nil,
			})
		end
	end
	local m = p.Merch
	local produits = {}
	for _, x in Carriere.Produits do
		table.insert(produits, {
			Id = x.Id,
			Nom = x.Nom,
			Emoji = x.Emoji,
			Stock = m.Stock[x.Id] or 0,
			Prix = prixDe(p, x),
			Conseille = x.PrixConseille,
			Cout = x.CoutUnite,
			Niveau = x.Niveau,
		})
	end
	local jourSemaine = (p.Jour - 1) % 7 + 1
	return {
		Sponsor = {
			Offre = if offre
				then {
					Id = offre.Id,
					Nom = offre.Nom,
					Emoji = offre.Emoji,
					Produit = offre.Produit,
					ParVideo = math.floor(offre.ParVideo * sp.OffreMult),
					Prime = math.floor(offre.Prime * sp.OffreMult),
					Videos = offre.Videos,
					Jours = offre.Jours,
					Formats = offre.Formats,
					Expire = sp.OffreJusqua - p.Jour,
					Negocie = sp.Negocie,
				}
				else nil,
			Contrat = if contrat
				then {
					Nom = contrat.Nom,
					Emoji = contrat.Emoji,
					Produit = contrat.Produit,
					Faites = sp.Faites,
					Videos = contrat.Videos,
					Reste = sp.Fin - p.Jour,
					ParVideo = sp.ParVideo,
					Prime = sp.Prime,
					Formats = contrat.Formats,
				}
				else nil,
			Reputation = sp.Reputation,
			Remplis = sp.Remplis,
			Gains = sp.Gains,
		},
		Merch = {
			Cree = m.Cree,
			Nom = m.Nom,
			Couleur = m.Couleur,
			Ventes = m.Ventes,
			Gains = m.Gains,
			Hype = m.Hype,
			Hier = m.Hier,
			HierArgent = m.HierArgent,
			Produits = produits,
			Noms = Carriere.NomsMarque,
		},
		Chapitre = if chapitre
			then { Numero = chapitre.Numero, Titre = chapitre.Titre, Intro = chapitre.Intro, Objectifs = objectifs }
			else nil,
		ChapitresFinis = p.Chapitre - 1,
		Succes = succes,
		NbSucces = #p.Succes,
		Hebdo = { Defis = hebdo, Bonus = p.Hebdo.Bonus, JoursRestants = 7 - jourSemaine },
		Exclusifs = p.Exclusifs,
		Connexion = p.Connexion,
		Pepites = p.Ceremonie.Pepites,
		ProchaineCeremonie = Carriere.DureeSaison - p.Jour % Carriere.DureeSaison,
		Fin = { Etape = p.Fin.Etape, Vue = p.Fin.Vue },
		Panne = p.Surprise.Panne == p.Jour,
		Profil = {
			Jours = p.Jour,
			Videos = p.NombreVideos,
			Vues = p.VuesTotales,
			Meilleure = p.MeilleureVideo,
			Confiance = p.Confiance,
			Rang = p.MeilleurRang,
			Logement = p.Logement,
			Format = (function(): string
				local compte: { [string]: number } = {}
				local meilleur, n = "", 0
				for _, v in p.Videos do
					compte[v.Format] = (compte[v.Format] or 0) + 1
					if compte[v.Format] > n then
						meilleur, n = v.Format, compte[v.Format]
					end
				end
				local f = Formats.Obtenir(meilleur)
				return if f then `{f.Emoji} {f.Nom}` else "—"
			end)(),
		},
	}
end

function Gloire.Initialiser(contexte: Contexte)
	ctx = contexte
end

return Gloire
