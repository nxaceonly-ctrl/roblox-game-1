--!strict
-- Idée 31 · Carrière de producteur. À 1 million d'abonnés, tu ouvres ta boîte de production :
-- tu signes de jeunes créateurs, tu les coaches, tu les mets en avant dans tes vidéos,
-- et tu touches 25 % de ce qu'ils gagnent chaque nuit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formats = require(ReplicatedStorage.Shared.Formats)
local Pseudos = require(ReplicatedStorage.Shared.Pseudos)
local Donnees = require(script.Parent.Donnees)

type Partie = Donnees.Partie
type Talent = Donnees.Talent

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Message: (p: Partie, de: string, texte: string) -> (),
	Banque: (p: Partie, libelle: string, montant: number) -> (),
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
}

local Production = {}
local ctx: Contexte

Production.Seuil = 1000000 -- abonnés pour ouvrir la boîte
Production.Part = 0.25 -- ta part des revenus des talents
Production.MaxTalents = 3
Production.MaxTalentsVilla = 4
Production.PrixSignature = 25000
Production.Paliers = { 10000, 100000, 1000000 } -- primes quand un talent passe ces caps

local PRENOMS = { "Lou", "Sacha", "Nour", "Eliott", "Maé", "Yanis", "Inaya", "Timéo", "Romy", "Ilan", "Jade", "Noa" }

local function nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function ouverte(p: Partie): boolean
	return p.Abonnes >= Production.Seuil or p.Stats.prod_ouverte == 1
end

local function maxTalents(p: Partie): number
	return if p.Logement == "villa" then Production.MaxTalentsVilla else Production.MaxTalents
end

-- l'offre du moment est gardée sous la forme « nom|format|abonnés »
local function lireOffre(p: Partie): (string?, string?, number?)
	local nom, niche, abo = p.Prod.Offre:match("^(.-)|(.-)|(%d+)$")
	if not nom then
		return nil, nil, nil
	end
	return nom, niche, tonumber(abo)
end

local function nouvelleOffre(p: Partie)
	local r = Random.new(p.Jour * 6151 + #p.Prod.Talents)
	local f = Formats.Liste[r:NextInteger(1, #Formats.Liste)]
	local nom = `{PRENOMS[r:NextInteger(1, #PRENOMS)]} « {Pseudos.Au(r)} »`
	p.Prod.Offre = `{nom}|{f.Id}|{r:NextInteger(400, 4000)}`
	p.Prod.Prochain = p.Jour + 2
end

local function gagner(p: Partie, montant: number, libelle: string)
	montant = math.floor(montant)
	if montant > 0 then
		p.Argent += montant
		ctx.Banque(p, libelle, montant)
	end
end

-- La nuit : les talents grandissent et rapportent
function Production.Nuit(joueur: Player, p: Partie): number
	if not ouverte(p) then
		return 0
	end
	if p.Stats.prod_ouverte ~= 1 then
		ctx.Message(
			p,
			"Sam (manager)",
			"« 1 million… Il est temps de lancer ta propre boîte de prod. Ouvre l'appli Prod : des talents t'attendent. »"
		)
		ctx.Notifier(joueur, "🎬 Nouvelle carrière : producteur ! Ouvre l'appli Prod du téléphone.", "defi")
	end
	p.Stats.prod_ouverte = 1
	local total = 0
	local r = Random.new()
	for _, t in p.Prod.Talents do
		local avant = t.Abonnes
		local niveau = math.floor(t.Niveau)
		t.Abonnes = math.floor(t.Abonnes * (1 + 0.03 + 0.025 * niveau + r:NextNumber(-0.01, 0.03)) + 5 * niveau)
		local revenus = t.Abonnes * 0.04 * (1 + niveau * 0.15)
		local part = math.floor(revenus * Production.Part)
		t.Gains += part
		total += part
		for _, cap in Production.Paliers do
			if avant < cap and t.Abonnes >= cap then
				local prime = cap // 10
				gagner(p, prime, `Prime : {t.Nom} passe {nombre(cap)} abonnés`)
				ctx.Message(p, t.Nom, `« {nombre(cap)} abonnés !! Sans toi j'y serais jamais arrivé(e). Merci ! »`)
				ctx.Notifier(joueur, `🎬 {t.Nom} passe {nombre(cap)} abonnés ! Prime de {nombre(prime)} €`, "defi")
				ctx.Compter(joueur, p, "talent_" .. tostring(cap))
			end
		end
	end
	p.Prod.Hier = total
	p.Prod.Gains += total
	if total > 0 then
		gagner(p, total, "Boîte de prod : ta part (25 %)")
	end
	if p.Prod.Offre == "" and p.Jour >= p.Prod.Prochain and #p.Prod.Talents < maxTalents(p) then
		nouvelleOffre(p)
		local nom = lireOffre(p)
		ctx.Message(
			p,
			nom or "Un talent",
			"« Salut ! J'adore ta chaîne. Tu cherches des talents pour ta boîte de prod ? »"
		)
	end
	return total
end

-- ---------------------------------------------------------------- actions (appli Prod)

Production.Actions =
	{ prod_signer = true, prod_refuser = true, prod_coacher = true, prod_promo = true, prod_liberer = true }

function Production.Action(joueur: Player, action: string, a: unknown)
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) then
		return
	end
	if not ouverte(p) then
		ctx.Notifier(joueur, `La boîte de prod ouvre à {nombre(Production.Seuil)} abonnés.`, "erreur")
		return
	end
	local i = if type(a) == "number" then math.floor(a) else 0
	local t: Talent? = p.Prod.Talents[i]
	if action == "prod_signer" then
		local nom, niche, abo = lireOffre(p)
		if not nom or not niche or not abo then
			return
		end
		if #p.Prod.Talents >= maxTalents(p) then
			ctx.Notifier(
				joueur,
				"Ta boîte est pleine. Libère un talent ou installe-toi à la villa (+1 place).",
				"erreur"
			)
			return
		end
		if p.Argent < Production.PrixSignature then
			ctx.Notifier(
				joueur,
				`Il faut {nombre(Production.PrixSignature)} € pour signer (matériel, contrat…).`,
				"erreur"
			)
			return
		end
		p.Argent -= Production.PrixSignature
		ctx.Banque(p, `Signature de {nom}`, -Production.PrixSignature)
		table.insert(p.Prod.Talents, {
			Id = `t{p.Jour}_{#p.Prod.Talents + 1}`,
			Nom = nom,
			Niche = niche,
			Abonnes = abo,
			Niveau = 1,
			Depuis = p.Jour,
			Coach = 0,
			Gains = 0,
		})
		p.Prod.Offre = ""
		p.Prod.Prochain = p.Jour + 2
		ctx.Compter(joueur, p, "talents")
		ctx.Notifier(joueur, `✍ {nom} rejoint ta boîte de prod !`, "defi")
	elseif action == "prod_refuser" then
		p.Prod.Offre = ""
		p.Prod.Prochain = p.Jour + 1
	elseif action == "prod_coacher" and t then
		if t.Coach == p.Jour then
			ctx.Notifier(joueur, `Tu as déjà coaché {t.Nom} aujourd'hui.`, "info")
			return
		end
		if not ctx.Depenser(joueur, p, 1, 10) then
			return
		end
		ctx.Avancer(joueur, p, 1, 10)
		t.Coach = p.Jour
		local avant = math.floor(t.Niveau)
		t.Niveau = math.min(5, t.Niveau + 0.34)
		if math.floor(t.Niveau) > avant then
			ctx.Notifier(
				joueur,
				`📈 {t.Nom} passe niveau {math.floor(t.Niveau)} ! Il/elle grandit plus vite.`,
				"defi"
			)
		else
			ctx.Notifier(joueur, `🎓 Séance de coaching avec {t.Nom} : ça progresse.`, "info")
		end
	elseif action == "prod_promo" and t then
		local cle = "promo_" .. t.Id
		if (p.Stats[cle] or 0) > p.Jour then
			ctx.Notifier(joueur, `Tu as déjà mis {t.Nom} en avant. Attends un peu.`, "info")
			return
		end
		p.Stats[cle] = p.Jour + 3
		local gain = math.floor(p.Abonnes * 0.01)
		t.Abonnes += gain
		ctx.Notifier(
			joueur,
			`📣 Tu parles de {t.Nom} à ton public : +{nombre(gain)} abonnés pour lui/elle !`,
			"defi"
		)
	elseif action == "prod_liberer" and t then
		table.remove(p.Prod.Talents, i)
		ctx.Message(p, t.Nom, "« Merci pour tout. Je vole de mes propres ailes maintenant ! »")
	end
	ctx.EnvoyerEtat(joueur)
end

function Production.EtatClient(p: Partie): any
	local talents = {}
	for i, t in p.Prod.Talents do
		local f = Formats.Obtenir(t.Niche)
		table.insert(talents, {
			Index = i,
			Nom = t.Nom,
			Format = if f then `{f.Emoji} {f.Nom}` else t.Niche,
			Abonnes = t.Abonnes,
			Niveau = math.floor(t.Niveau),
			Gains = t.Gains,
			Coache = t.Coach == p.Jour,
			Promo = (p.Stats["promo_" .. t.Id] or 0) > p.Jour,
		})
	end
	local nom, niche, abo = lireOffre(p)
	local f = niche and Formats.Obtenir(niche)
	return {
		Ouverte = ouverte(p),
		Seuil = Production.Seuil,
		Talents = talents,
		Max = maxTalents(p),
		Gains = p.Prod.Gains,
		Hier = p.Prod.Hier,
		Prix = Production.PrixSignature,
		Offre = if nom and abo
			then { Nom = nom, Format = if f then `{f.Emoji} {f.Nom}` else niche, Abonnes = abo }
			else nil,
	}
end

function Production.Initialiser(contexte: Contexte)
	ctx = contexte
end

return Production
