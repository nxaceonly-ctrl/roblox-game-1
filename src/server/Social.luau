--!strict
-- Lot 5 · social. Creator Life est un jeu solo, mais on joue avec ses amis à distance :
--   · visiter l'appart d'un ami (idée 37), liker sa chaîne (38), lui envoyer un cadeau (45) ;
--   · phrase de profil affichée au Hall of Fame et sur la carte (39) ;
--   · défi mondial de la semaine, tous les joueurs ensemble (40) ;
--   · code de parrainage (41).
-- Les messages entre serveurs passent par une « boîte aux lettres » (DataStore CL_Social_v1),
-- relevée à l'arrivée puis toutes les 4 minutes.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Donnees = require(script.Parent.Donnees)
local Classement = require(script.Parent.Classement)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Message: (p: Partie, de: string, texte: string) -> (),
	Banque: (p: Partie, libelle: string, montant: number) -> (),
	Choix: (joueur: Player, titre: string, texte: string, options: { string }, bloques: { boolean }?) -> number,
	VisiteAmi: (joueur: Player, p: Partie, appart: any, nom: string) -> (),
}

local Social = {}
local ctx: Contexte
local store: DataStore? = nil

local function nombre(x: number): string
	return Grades.Nombre(x)
end

local function jourUtc(): number
	return os.time() // 86400
end

local function niveau(p: Partie): number
	return Niveaux.Pour(p.Abonnes).Numero
end

local function gagner(p: Partie, montant: number, libelle: string)
	montant = math.floor(montant)
	if montant > 0 then
		p.Argent += montant
		ctx.Banque(p, libelle, montant)
	end
end

-- ======================================================================== boîte aux lettres

type Lettre = { T: string, De: string, N: number, D: number }

local function poster(userId: number, lettre: Lettre): boolean
	if not store then
		return false
	end
	local ok = pcall(function()
		(store :: DataStore):UpdateAsync(`b_{userId}`, function(ancienne: any)
			local liste = if type(ancienne) == "table" then ancienne else {}
			table.insert(liste, lettre)
			while #liste > 50 do
				table.remove(liste, 1)
			end
			return liste
		end)
	end)
	return ok
end

local function relever(joueur: Player, p: Partie)
	if not store or joueur.UserId <= 0 then
		return
	end
	local recues: { Lettre } = {}
	local ok = pcall(function()
		(store :: DataStore):UpdateAsync(`b_{joueur.UserId}`, function(ancienne: any)
			if type(ancienne) ~= "table" or #ancienne == 0 then
				return nil -- rien à relever : on n'écrit pas
			end
			recues = ancienne
			return {}
		end)
	end)
	if not ok or #recues == 0 then
		return
	end
	local likes, cadeaux, argent = 0, 0, 0
	for _, l in recues do
		if l.T == "like" then
			likes += 1
			p.Social.LikesRecus += 1
		elseif l.T == "cadeau" then
			local n = math.clamp(math.floor(tonumber(l.N) or 0), 0, 5000)
			cadeaux += 1
			argent += n
			gagner(p, n, `Cadeau de {l.De}`)
			ctx.Message(p, tostring(l.De), `« Petit cadeau pour toi : {nombre(n)} € 🎁 »`)
		elseif l.T == "filleul" then
			p.Social.Filleuls += 1
			gagner(p, 2500, `Parrainage : {l.De} a rejoint Creator Life`)
			ctx.Message(p, tostring(l.De), "« J'ai utilisé ton code de parrainage, merci ! »")
			ctx.Notifier(
				joueur,
				`🤝 {l.De} a utilisé ton code ! +2 500 € (filleuls : {p.Social.Filleuls})`,
				"defi"
			)
		end
	end
	if likes > 0 then
		local bonus = likes * 10 * niveau(p)
		p.Abonnes += bonus
		ctx.Notifier(
			joueur,
			`👍 {likes} ami(s) ont liké ta chaîne ! +{nombre(bonus)} abonnés (total : {p.Social.LikesRecus} likes)`,
			"video"
		)
	end
	if cadeaux > 0 then
		ctx.Notifier(joueur, `🎁 {cadeaux} cadeau(x) d'amis reçu(s) : +{nombre(argent)} €`, "defi")
	end
	ctx.EnvoyerEtat(joueur)
end

-- ======================================================================== défi mondial de la semaine (idée 40)
-- Les objectifs sont à régler une fois le jeu publié, selon le nombre de joueurs.

export type DefiMonde = { Cle: string, Texte: string, Emoji: string, But: number, Seuil: number }

local DEFIS_MONDE: { DefiMonde } = {
	{ Cle = "videos", Texte = "Publier 50 000 vidéos tous ensemble", Emoji = "🎬", But = 50000, Seuil = 5 },
	{ Cle = "vues", Texte = "Faire 2 milliards de vues tous ensemble", Emoji = "👁", But = 2e9, Seuil = 20000 },
	{ Cle = "scoops", Texte = "Filmer 5 000 scoops en ville", Emoji = "🎥", But = 5000, Seuil = 2 },
	{ Cle = "live", Texte = "Faire 10 000 lives tous ensemble", Emoji = "🔴", But = 10000, Seuil = 2 },
	{ Cle = "buzz", Texte = "Faire buzzer 8 000 vidéos", Emoji = "🔥", But = 8000, Seuil = 1 },
}
Social.DefisMonde = DEFIS_MONDE
local PALIERS = { 0.25, 0.5, 1 }
local SHARDS = 8

local function defiDeLaSemaine(): (DefiMonde, number)
	local sem = Classement.Semaine()
	return DEFIS_MONDE[sem % #DEFIS_MONDE + 1], sem
end

local tampon = 0 -- contributions pas encore écrites
local totalMonde = 0 -- dernier total lu (sans le tampon)
local totalSemaine = -1

local function preparerMonde(p: Partie)
	local _, sem = defiDeLaSemaine()
	if p.Social.Monde.Num ~= sem then
		p.Social.Monde = { Num = sem, Contrib = 0, Reclames = {} }
	end
end

function Social.Compter(_joueur: Player, p: Partie, cle: string, n: number?)
	local d = defiDeLaSemaine()
	if d.Cle ~= cle then
		return
	end
	preparerMonde(p)
	local k = n or 1
	p.Social.Monde.Contrib += k
	tampon += k
end

local function ecrireTampon()
	if tampon <= 0 then
		return
	end
	local _, sem = defiDeLaSemaine()
	local n = tampon
	if not store then
		totalMonde += n
		tampon = 0
		return
	end
	local ok = pcall(function()
		(store :: DataStore):UpdateAsync(`m_{sem}_{math.random(1, SHARDS)}`, function(ancien: any)
			return (tonumber(ancien) or 0) + n
		end)
	end)
	if ok then
		tampon -= n
		totalMonde += n
	end
end

local function lireTotal()
	local _, sem = defiDeLaSemaine()
	if totalSemaine ~= sem then
		totalSemaine = sem
		totalMonde = 0
	end
	if not store then
		return
	end
	local somme = 0
	for i = 1, SHARDS do
		local ok, v = pcall(function()
			return (store :: DataStore):GetAsync(`m_{sem}_{i}`)
		end)
		if ok then
			somme += tonumber(v) or 0
		end
		task.wait(0.2)
	end
	totalMonde = math.max(totalMonde, somme)
end

local function recompenseMonde(p: Partie, i: number): number
	return (500 + niveau(p) * 150) * (if i == 3 then 4 elseif i == 2 then 2 else 1)
end

-- ======================================================================== parrainage (idée 41)

local ALPHABET = "0123456789ABCDEFGHJKLMNPQRSTUVWXYZ" -- sans I ni O (on les confond avec 1 et 0)

function Social.Code(userId: number): string
	local n = math.max(0, math.floor(userId))
	local s = ""
	repeat
		local r = n % #ALPHABET
		s = ALPHABET:sub(r + 1, r + 1) .. s
		n = n // #ALPHABET
	until n == 0
	return "CL-" .. s
end

function Social.LireCode(code: string): number?
	local s = code:upper():gsub("%s", ""):gsub("^CL%-?", "")
	if #s == 0 or #s > 12 then
		return nil
	end
	local n = 0
	for i = 1, #s do
		local k = ALPHABET:find(s:sub(i, i), 1, true)
		if not k then
			return nil
		end
		n = n * #ALPHABET + (k - 1)
	end
	return n
end

local JOURS_PARRAINAGE = 10 -- on peut entrer un code pendant les 10 premiers jours de jeu

-- ======================================================================== actions

local function filtrer(joueur: Player, texte: string): string?
	local ok, resultat = pcall(function()
		local filtre = TextService:FilterStringAsync(texte, joueur.UserId)
		return filtre:GetNonChatStringForBroadcastAsync()
	end)
	return if ok then resultat else nil
end

local occupes: { [Player]: boolean } = {}

Social.Actions = {
	social_visiter = true,
	social_like = true,
	social_cadeau = true,
	social_code = true,
	social_phrase = true,
	social_monde = true,
}

local function nomAmi(id: number): string
	local profil = Classement.LireProfil(id)
	return if type(profil) == "table" then tostring(profil.Nom or "Ton ami") else "Ton ami"
end

local function liker(joueur: Player, p: Partie, id: number)
	local cle = tostring(id)
	if p.Social.Aimes[cle] == jourUtc() then
		ctx.Notifier(joueur, "Tu as déjà liké sa chaîne aujourd'hui. Reviens demain !", "info")
		return
	end
	if poster(id, { T = "like", De = joueur.DisplayName, N = 1, D = os.time() }) or not store then
		p.Social.Aimes[cle] = jourUtc()
		p.Inspiration = math.min(6, p.Inspiration + (if p.Social.LikesDonnesJour == jourUtc() then 0 else 1))
		p.Social.LikesDonnesJour = jourUtc()
		ctx.Notifier(
			joueur,
			`👍 Tu as liké la chaîne de {nomAmi(id)} ! (+1 inspiration, une fois par jour)`,
			"info"
		)
	else
		ctx.Notifier(joueur, "Impossible d'envoyer le like pour l'instant, réessaie plus tard.", "erreur")
	end
end

local function offrir(joueur: Player, p: Partie, id: number, montant: number)
	local cle = tostring(id)
	if p.Social.Cadeaux[cle] == jourUtc() then
		ctx.Notifier(joueur, "Un cadeau par ami et par jour, c'est déjà fait !", "info")
		return
	end
	montant = math.clamp(math.floor(montant), 100, 5000)
	if p.Argent < montant then
		ctx.Notifier(joueur, `Il te faut {nombre(montant)} € pour ce cadeau.`, "erreur")
		return
	end
	if not poster(id, { T = "cadeau", De = joueur.DisplayName, N = montant, D = os.time() }) then
		ctx.Notifier(joueur, "Le cadeau n'a pas pu partir. Réessaie plus tard.", "erreur")
		return
	end
	p.Argent -= montant
	ctx.Banque(p, `Cadeau pour {nomAmi(id)}`, -montant)
	p.Social.Cadeaux[cle] = jourUtc()
	p.Stats.cadeaux = (p.Stats.cadeaux or 0) + 1
	ctx.Notifier(joueur, `🎁 Cadeau de {nombre(montant)} € envoyé à {nomAmi(id)} !`, "defi")
end

local function visiter(joueur: Player, p: Partie, id: number)
	local profil = Classement.LireProfil(id)
	if type(profil) ~= "table" or type(profil.Appart) ~= "table" then
		ctx.Notifier(joueur, "Son appart n'est pas encore visible. Il/elle doit rejouer une fois.", "erreur")
		return
	end
	local nom = tostring(profil.Nom or "ton ami")
	ctx.VisiteAmi(joueur, p, profil.Appart, nom)
	p.Social.Visites += 1
	-- à la fin de la visite : un petit mot ?
	local choix = ctx.Choix(
		joueur,
		`🏠 Chez {nom}`,
		if type(profil.Phrase) == "string" and profil.Phrase ~= ""
			then `« {profil.Phrase} »`
			else "Tu viens de visiter son appart. Tu lui laisses quelque chose ?",
		{ "👍 Liker sa chaîne", "🎁 Lui laisser 500 €", "🏡 Rentrer chez moi" },
		{
			p.Social.Aimes[tostring(id)] == jourUtc(),
			p.Social.Cadeaux[tostring(id)] == jourUtc() or p.Argent < 500,
			false,
		}
	)
	if choix == 1 then
		liker(joueur, p, id)
	elseif choix == 2 then
		offrir(joueur, p, id, 500)
	end
end

function Social.Action(joueur: Player, action: string, a: unknown, b: unknown)
	local p = ctx.Partie(joueur)
	if not p or occupes[joueur] then
		return
	end
	occupes[joueur] = true
	local traiter = function(): ()
		local id = if type(a) == "number" then math.floor(a) else 0
		if action == "social_visiter" or action == "social_like" or action == "social_cadeau" then
			if id <= 0 or id == joueur.UserId or not Classement.EstAmi(joueur, id) then
				ctx.Notifier(joueur, "Ça ne marche qu'avec tes amis Roblox qui jouent à Creator Life.", "erreur")
				return
			end
			if action == "social_visiter" then
				if ctx.Occupe(joueur) then
					return
				end
				visiter(joueur, p, id)
			elseif action == "social_like" then
				liker(joueur, p, id)
			else
				offrir(joueur, p, id, if type(b) == "number" then b else 500)
			end
		elseif action == "social_code" and type(a) == "string" then
			if p.Social.Parrain ~= 0 then
				ctx.Notifier(joueur, "Tu as déjà un parrain.", "info")
				return
			end
			if p.Jour > JOURS_PARRAINAGE then
				ctx.Notifier(
					joueur,
					`Le code se rentre pendant tes {JOURS_PARRAINAGE} premiers jours de jeu.`,
					"erreur"
				)
				return
			end
			local parrain = Social.LireCode(a)
			if not parrain or parrain == joueur.UserId or type(Classement.LireProfil(parrain)) ~= "table" then
				ctx.Notifier(joueur, "Code inconnu. Vérifie avec ton ami (format CL-XXXX).", "erreur")
				return
			end
			if not poster(parrain, { T = "filleul", De = joueur.DisplayName, N = 1, D = os.time() }) and store then
				ctx.Notifier(joueur, "Impossible de joindre ton parrain pour l'instant, réessaie.", "erreur")
				return
			end
			p.Social.Parrain = parrain
			gagner(p, 1500, "Bienvenue : code de parrainage")
			p.Inspiration = math.min(6, p.Inspiration + 3)
			ctx.Notifier(
				joueur,
				`🤝 Code accepté ! +1 500 € et +3 inspiration. {nomAmi(parrain)} reçoit aussi un cadeau.`,
				"defi"
			)
		elseif action == "social_phrase" and type(a) == "string" then
			local texte = a:gsub("[\n\r\t]", " "):sub(1, 60)
			if #texte:gsub("%s", "") == 0 then
				p.Phrase = ""
				ctx.Notifier(joueur, "Phrase de profil effacée.", "info")
			else
				local propre = filtrer(joueur, texte)
				if not propre then
					ctx.Notifier(joueur, "Impossible de vérifier ta phrase pour l'instant, réessaie.", "erreur")
					return
				end
				p.Phrase = propre
				ctx.Notifier(joueur, "✏ Phrase de profil enregistrée (Hall of Fame, carte, visites).", "info")
			end
			Classement.EcrireProfil(joueur, p)
		elseif action == "social_monde" and type(a) == "number" then
			preparerMonde(p)
			local i = math.floor(a)
			local d = defiDeLaSemaine()
			local palier = PALIERS[i]
			if not palier or table.find(p.Social.Monde.Reclames, i) then
				return
			end
			if totalMonde + tampon < d.But * palier then
				ctx.Notifier(joueur, "Ce palier n'est pas encore atteint par la communauté.", "info")
				return
			end
			if p.Social.Monde.Contrib < d.Seuil then
				ctx.Notifier(joueur, `Participe d'abord : au moins {nombre(d.Seuil)} cette semaine.`, "erreur")
				return
			end
			table.insert(p.Social.Monde.Reclames, i)
			local montant = recompenseMonde(p, i)
			gagner(p, montant, `Défi mondial : palier {math.floor(palier * 100)} %`)
			if i == 3 then
				p.Achats.Viral += 1
			end
			ctx.Notifier(
				joueur,
				`🌍 Palier {math.floor(palier * 100)} % du défi mondial : +{nombre(montant)} €{if i == 3
					then " et 1 vidéo boostée 🚀"
					else ""}`,
				"defi"
			)
		end
	end
	local ok, err = pcall(traiter :: any)
	occupes[joueur] = nil
	if not ok then
		warn("[Social]", err)
	end
	ctx.EnvoyerEtat(joueur)
end

-- ======================================================================== état pour le téléphone

function Social.EtatClient(joueur: Player, p: Partie): any
	preparerMonde(p)
	local amis = {}
	for _, a in Classement.Amis(joueur) do
		local pr = a.Profil
		local abonnes = if type(pr.Valeurs) == "table" then tonumber(pr.Valeurs.abonnes) or 0 else 0
		local g = Grades.Pour(abonnes)
		table.insert(amis, {
			Id = a.Id,
			Nom = tostring(pr.Nom or "Ami"),
			Abonnes = abonnes,
			Titre = `{Grades.Palier(g).Icone} {g.Nom}`,
			Likes = tonumber(pr.Likes) or 0,
			Phrase = if type(pr.Phrase) == "string" then pr.Phrase else "",
			Aime = p.Social.Aimes[tostring(a.Id)] == jourUtc(),
			Cadeau = p.Social.Cadeaux[tostring(a.Id)] == jourUtc(),
		})
	end
	table.sort(amis, function(x, y)
		return x.Abonnes > y.Abonnes
	end)
	local d = defiDeLaSemaine()
	local total = totalMonde + tampon
	local paliers = {}
	for i, pal in PALIERS do
		table.insert(paliers, {
			Pct = math.floor(pal * 100),
			Atteint = total >= d.But * pal,
			Reclame = table.find(p.Social.Monde.Reclames, i) ~= nil,
			Recompense = recompenseMonde(p, i),
		})
	end
	local finSemaine = 7 * 86400 - (os.time() - 4 * 86400) % (7 * 86400) -- semaines UTC qui commencent le lundi
	return {
		Code = Social.Code(joueur.UserId),
		Parrain = p.Social.Parrain ~= 0,
		CodeOuvert = p.Social.Parrain == 0 and p.Jour <= JOURS_PARRAINAGE,
		Filleuls = p.Social.Filleuls,
		Likes = p.Social.LikesRecus,
		Visites = p.Social.Visites,
		Phrase = p.Phrase,
		Amis = amis,
		Monde = {
			Texte = d.Texte,
			Emoji = d.Emoji,
			But = d.But,
			Total = total,
			Contrib = p.Social.Monde.Contrib,
			Seuil = d.Seuil,
			Paliers = paliers,
			Fin = finSemaine,
		},
	}
end

-- ======================================================================== branchements

function Social.Arrivee(joueur: Player, p: Partie)
	preparerMonde(p)
	task.delay(8, relever, joueur, p)
end

function Social.Initialiser(contexte: Contexte)
	ctx = contexte
	pcall(function()
		store = DataStoreService:GetDataStore("CL_Social_v1")
	end)
	-- relève du courrier, écriture des contributions, lecture du total mondial
	task.spawn(function()
		while true do
			task.wait(150)
			ecrireTampon()
		end
	end)
	task.spawn(function()
		lireTotal()
		while true do
			task.wait(300)
			lireTotal()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(240)
			for _, joueur in Players:GetPlayers() do
				local p = ctx.Partie(joueur)
				if p then
					relever(joueur, p)
				end
			end
		end
	end)
	game:BindToClose(function()
		ecrireTampon()
	end)
	Players.PlayerRemoving:Connect(function(joueur)
		occupes[joueur] = nil
	end)
end

return Social
