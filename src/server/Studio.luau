--!strict
-- La création de vidéos, de A à Z :
--  1. le menu de tournage (format, série, sujet du jour, collab, drone) selon le lieu ;
--  2. le tournage (mini-jeux, côté client) ;
--  3. le montage, la miniature et le titre (côté client, vérifiés ici) ;
--  4. le calcul des étoiles, du taux de clic, des vues et des abonnés ;
--  5. les séries, les collabs avec les créateurs de la ville et les vidéos ratées qui deviennent des mèmes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Securite = require(script.Parent.Securite)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Miniature = require(ReplicatedStorage.Shared.Miniature)
local Tendances = require(ReplicatedStorage.Shared.Tendances)
local Spots = require(ReplicatedStorage.Shared.Spots)
local Createurs = require(ReplicatedStorage.Shared.Createurs)
local Donnees = require(script.Parent.Donnees)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Gammes: (p: Partie) -> { [string]: number },
	EnergieMax: (p: Partie) -> number,
	Asseoir: (joueur: Player) -> (),
	ConsommerInspiration: (p: Partie) -> number,
	ApresVideo: (joueur: Player, p: Partie, formatId: string, lieu: string, etoiles: number) -> (),
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	Live: (joueur: Player, heures: unknown) -> (),
	LiveRaison: (p: Partie) -> string?,
	Dialogue: (joueur: Player, nom: string, texte: string) -> (),
	Geste: (id: string, animation: string) -> (),
	EffetVille: (p: Partie, formatId: string, exterieur: boolean, lieu: string) -> (number, { string }),
	Maison: {
		Lancement: (
			p: Partie
		) -> { Facilite: number, MultEnergie: number, MoinsMontage: number, Ordinateur: number, Monteuse: boolean },
		Effet: (joueur: Player, p: Partie, formatId: string, lieu: string, tournage: number) -> (number, { string }),
		MultAbonnes: (p: Partie) -> number,
		BonusCTR: (p: Partie) -> number,
		Plans: (p: Partie, lieu: string) -> ({ Vector3 }?, { Vector3 }?),
		Placer: (joueur: Player, lieu: string) -> (),
	},
	Carriere: {
		MenuInfo: (p: Partie) -> any,
		Raison: (p: Partie, lieu: string) -> string?,
		Bonus: (p: Partie, formatId: string, lieu: string) -> (number, { string }),
		Video: (
			joueur: Player,
			p: Partie,
			formatId: string,
			etoiles: number,
			sponsor: boolean,
			merch: boolean,
			lignes: { string }
		) -> number,
	},
	-- lot 4 : événements filmés, saisons, défis de créateurs, haters (voir Evenements / Communaute)
	Jeu: {
		Video: (
			joueur: Player,
			p: Partie,
			formatId: string,
			etoiles: number,
			lignes: { string }
		) -> { Vues: number, Buzz: number, Prefixe: string, Exclu: boolean },
		ApresPublication: (joueur: Player, p: Partie, video: Donnees.Video) -> (),
	},
	Remotes: {
		MenuTournage: RemoteEvent,
		DebutTournage: RemoteEvent,
		FinTournage: RemoteEvent,
		Scene: RemoteEvent,
	},
}

type EnCours = {
	Format: string,
	Lieu: string,
	Debut: number,
	Manches: number,
	Titres: { [string]: string },
	Serie: number, -- 0 : vidéo unique
	Finale: boolean,
	Sujet: boolean,
	Collab: string?,
	Drone: number, -- gamme du drone utilisé (0 : aucun)
	Facilite: number,
	Maison: { Facilite: number, MultEnergie: number, MoinsMontage: number, Ordinateur: number, Monteuse: boolean },
	Sponsor: boolean,
	Merch: boolean,
	HeureFin: number, -- heure prévue de mise en ligne (fin du tournage et du montage)
}

local Studio = {}
local ctx: Contexte
local menus: { [Player]: string } = {} -- lieu du dernier menu ouvert
local enCours: { [Player]: EnCours } = {}
local derniersJeux: { [Player]: string } = {}

local COURBE_DURABLE = { 1, 0.8, 0.7, 0.6, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25 }
Studio.CourbeDurable = COURBE_DURABLE

-- ---------------------------------------------------------------- outils

local function arrondi(x: number, pas: number): number
	return math.floor(x / pas + 0.5) * pas
end

local function texteNombre(x: number): string
	return (string.format("%.2f", x):gsub("0+$", ""):gsub("%.$", ""):gsub("%.", ","))
end

local function lien(p: Partie, id: string): Donnees.LienCreateur
	local l = p.Createurs[id]
	if not l then
		l = { Affinite = 0, Service = false, Parle = 0, Prochaine = 0, Collabs = 0 }
		p.Createurs[id] = l
	end
	return l
end

local function collabValide(p: Partie): string?
	if p.Collab.Id ~= "" and p.Jour - p.Collab.Jour <= 1 then
		return p.Collab.Id
	end
	return nil
end

local function spotsExterieurs(p: Partie): number
	local n = 0
	for id in p.LieuxFilmes do
		if Spots.Obtenir(id) and Spots.Genre(id) == "ville" then
			n += 1
		end
	end
	return n
end

-- Pourquoi on ne peut pas tourner ce format ici et maintenant (nil : c'est possible)
-- les produits frais du marché rendent la vidéo cuisine gratuite
local function cout(p: Partie, format: Formats.Format): number
	if format.Id == "cuisine" and p.Frais then
		return 0
	end
	return format.Cout
end

local function raisonBloque(p: Partie, format: Formats.Format, lieu: string): string?
	local genre = Spots.Genre(lieu)
	if not table.find(format.Lieux, genre) then
		return "Pas ici"
	end
	local panne = ctx.Carriere.Raison(p, lieu)
	if panne then
		return panne
	end
	local niveau = Niveaux.Pour(p.Abonnes).Numero
	if niveau < format.Niveau then
		return Niveaux.Nom(format.Niveau)
	end
	local g = ctx.Gammes(p)
	if format.BesoinOrdinateur and (g.Ordinateur or 0) < 1 then
		return "Il faut un ordinateur"
	end
	if format.MicroMin and (g.Micro or 0) < format.MicroMin then
		return `Micro gamme {format.MicroMin}`
	end
	if format.HeureMax and p.Heure > format.HeureMax then
		return `Avant {format.HeureMax} h`
	end
	if format.Id == "unboxing" and p.DernierDeballage < p.Jour - 1 then
		return "Ouvre d'abord un carton"
	end
	if p.Argent < cout(p, format) then
		return `Il faut {cout(p, format)} €`
	end
	return nil
end

-- ---------------------------------------------------------------- menu de tournage

function Studio.Menu(joueur: Player, lieu: string)
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) or not Spots.Obtenir(lieu) then
		return
	end
	menus[joueur] = lieu
	local tendances = Tendances.DuJour(p.Jour)
	local g = ctx.Gammes(p)
	local formats = {}
	for _, f in Formats.Liste do
		if table.find(f.Lieux, Spots.Genre(lieu)) then
			local heures = f.Heures + Formats.HeuresMontage(f, g.Ordinateur or 0)
			table.insert(formats, {
				Id = f.Id,
				Heures = heures,
				Bloque = raisonBloque(p, f, lieu),
				Tendance = if table.find(tendances.Hausse, f.Id)
					then "hausse"
					elseif tendances.Baisse == f.Id then "baisse"
					else nil,
				Sujet = table.find(tendances.Sujet.Formats, f.Id) ~= nil,
			})
		end
	end
	local series = {}
	for _, s in p.Series do
		if not s.Finie then
			table.insert(
				series,
				{ Id = s.Id, Nom = s.Nom, Format = s.Format, Episodes = s.Episodes, Fideles = s.Fideles }
			)
		end
	end
	local collab = collabValide(p)
	local c = collab and Createurs.Obtenir(collab)
	local spot = Spots.Obtenir(lieu)
	ctx.Remotes.MenuTournage:FireClient(joueur, {
		Lieu = lieu,
		NomLieu = if spot then spot.Nom else lieu,
		Nouveau = (p.LieuxFilmes[lieu] or 0) == 0,
		Formats = formats,
		Series = series,
		Sujet = { Nom = tendances.Sujet.Nom, Mot = tendances.Sujet.Mot },
		Collab = if c then { Id = c.Id, Nom = c.Nom, Niche = c.Niche } else nil,
		Drone = if Spots.Genre(lieu) == "ville" then g.Drone or 0 else 0,
		Inspiration = p.Inspiration,
		Live = if lieu == "bureau" then { Bloque = ctx.LiveRaison(p) } else nil,
		Carriere = ctx.Carriere.MenuInfo(p),
	})
end

-- ---------------------------------------------------------------- tournage

local function lancer(joueur: Player, choixBrut: unknown)
	local p = ctx.Partie(joueur)
	local lieu = menus[joueur]
	menus[joueur] = nil
	if not p or not lieu or ctx.Occupe(joueur) or type(choixBrut) ~= "table" then
		return
	end
	local choix = choixBrut :: any
	if choix.Live ~= nil then
		if lieu == "bureau" then
			ctx.Live(joueur, choix.Live)
		end
		return
	end
	local format = type(choix.Format) == "string" and Formats.Obtenir(choix.Format) or nil
	if not format then
		return
	end
	local raison = raisonBloque(p, format, lieu)
	if raison then
		ctx.Notifier(joueur, `Impossible : {raison}.`, "erreur")
		return
	end
	local g = ctx.Gammes(p)
	local heures = format.Heures + Formats.HeuresMontage(format, g.Ordinateur or 0)
	if not ctx.Depenser(joueur, p, heures, math.max(0, format.Energie)) then
		return
	end

	-- série : 0 = vidéo unique, -1 = nouvelle série, sinon l'Id d'une série en cours du même format
	local serie = 0
	local nomSerie: string? = nil
	if choix.Serie == -1 then
		local i = if type(choix.NomSerie) == "number"
			then math.clamp(math.floor(choix.NomSerie), 1, #format.NomsSeries)
			else 1
		nomSerie = format.NomsSeries[i]
		serie = -1
	elseif type(choix.Serie) == "number" and choix.Serie > 0 then
		for _, s in p.Series do
			if s.Id == choix.Serie and not s.Finie and s.Format == format.Id then
				serie = s.Id
				nomSerie = s.Nom
			end
		end
	end
	if serie == -1 then
		local s: Donnees.Serie = {
			Id = p.ProchaineSerie,
			Nom = nomSerie or "Ma série",
			Format = format.Id,
			Episodes = 0,
			DernierJour = p.Jour,
			Fideles = 0,
			Finie = false,
		}
		p.ProchaineSerie += 1
		table.insert(p.Series, s)
		serie = s.Id
	end
	local episode = 1
	local finale = false
	for _, s in p.Series do
		if s.Id == serie then
			episode = s.Episodes + 1
			finale = choix.Finale == true and episode >= 4
		end
	end

	local tendances = Tendances.DuJour(p.Jour)
	local sujet = choix.Sujet == true and table.find(tendances.Sujet.Formats, format.Id) ~= nil
	local collab = collabValide(p)
	if choix.Collab ~= true then
		collab = nil
	end
	local drone = if choix.Drone == true and Spots.Genre(lieu) == "ville" then g.Drone or 0 else 0

	-- les titres proposés (un par ton), avec la série et le sujet du jour
	local titres = {}
	local graine = math.random(0, 999)
	for _, ton in { "honnete", "accrocheur", "putaclic" } do
		local t = Formats.Titre(format, ton, graine)
		if nomSerie then
			t = if finale then `{nomSerie} · FINAL : {t}` else `{nomSerie} #{episode} : {t}`
		end
		if sujet then
			t ..= ` #{tendances.Sujet.Mot}`
		end
		titres[ton] = t
	end

	-- les mini-jeux (jamais le même que la dernière fois en premier)
	local manches = format.Manches or 1
	local pioche = table.clone(format.Jeux)
	local k = table.find(pioche, derniersJeux[joueur] or "")
	if k and #pioche > manches then
		table.remove(pioche, k)
	end
	local jeux = {}
	for _ = 1, manches do
		local i = math.random(1, #pioche)
		table.insert(jeux, pioche[i])
		if #pioche > 1 then
			table.remove(pioche, i)
		end
	end
	derniersJeux[joueur] = jeux[1]

	p.Argent -= cout(p, format)
	ctx.SetOccupe(joueur, true)
	if lieu == "bureau" then
		ctx.Asseoir(joueur)
	else
		ctx.Maison.Placer(joueur, lieu)
	end
	local lm = ctx.Maison.Lancement(p)
	local facilite = math.clamp(((g.Micro or 0) + (g.Lumiere or 0) - 2) / 6 + lm.Facilite, 0, 1)
	local plan, planMontage = ctx.Maison.Plans(p, lieu)
	enCours[joueur] = {
		Format = format.Id,
		Lieu = lieu,
		Debut = os.clock(),
		Manches = manches,
		Titres = titres,
		Serie = serie,
		Finale = finale,
		Sujet = sujet,
		Collab = collab,
		Drone = drone,
		Facilite = facilite,
		Maison = lm,
		Sponsor = choix.Sponsor == true,
		Merch = choix.Merch == true,
		HeureFin = p.Heure
			+ format.Heures
			+ math.max(0, Formats.HeuresMontage(format, g.Ordinateur or 0) - lm.MoinsMontage),
	}
	ctx.Remotes.DebutTournage:FireClient(joueur, {
		Format = format.Id,
		Lieu = lieu,
		Genre = Spots.Genre(lieu),
		Facilite = facilite,
		Jeux = jeux,
		Titres = titres,
		Drone = drone,
		Collab = collab,
		Ordinateur = (g.Ordinateur or 0) + lm.Ordinateur,
		Plan = plan,
		PlanMontage = planMontage,
		Monteuse = lm.Monteuse,
		HeureFin = enCours[joueur].HeureFin,
		Jour = p.Jour,
	})
end

-- ---------------------------------------------------------------- publication

-- Panneau de test : la prochaine vidéo de ces joueurs fait forcément le buzz
Studio.BuzzForce = {} :: { [Player]: boolean }

local function finir(joueur: Player, resultatBrut: unknown)
	local t = enCours[joueur]
	local p = ctx.Partie(joueur)
	enCours[joueur] = nil
	ctx.SetOccupe(joueur, false)
	if not t or not p then
		return
	end
	local format = Formats.Obtenir(t.Format) :: Formats.Format
	local r: any = if type(resultatBrut) == "table" then resultatBrut else {}
	local function nombre(x: any): number
		return if type(x) == "number" and x == x then math.clamp(x, 0, 1) else 0
	end
	local tournage = nombre(r.Score)
	local montage = nombre(r.Montage)
	local lm = t.Maison
	local parLea = r.Monteuse == true and lm.Monteuse
	if parLea then
		montage = 0.85
		r.Musique = format.Musique
	end
	-- pas de triche sur la durée : chaque manche dure au moins le temps du mini-jeu
	if os.clock() - t.Debut < Config.Tournage.DureeSecondes * t.Manches - 2 then
		tournage = math.min(tournage, 0.2)
	end
	local bonneMusique = r.Musique == format.Musique
	if not bonneMusique then
		montage *= 0.75
	end
	local betisier = r.Betisier == true
	local ton = if r.Ton == "accrocheur" or r.Ton == "putaclic" then r.Ton else "honnete"
	local effetTon = Formats.Tons[ton]
	local choixMini = Miniature.Nettoyer(r.Miniature, format.Id, t.Drone > 0)
	local ctr = Miniature.Calculer(format.Id, choixMini, p.Jour) + ctx.Maison.BonusCTR(p)
	-- test A/B : deux miniatures montrées à une partie du public, la meilleure gagne (idée 28)
	local brutB = if type(r.Miniature) == "table" then r.Miniature.B else nil
	local resultatAB: string? = nil
	if type(brutB) == "table" then
		local choixB = Miniature.Nettoyer(brutB, format.Id, t.Drone > 0)
		local ctrB = Miniature.Calculer(format.Id, choixB, p.Jour) + ctx.Maison.BonusCTR(p)
		local a = ctr + (math.random() - 0.5) * 1.6
		local b = ctrB + (math.random() - 0.5) * 1.6
		if b > a then
			choixMini = choixB
			ctr = ctrB
		end
		resultatAB = `🧪 Test A/B : la version {if b > a then "B" else "A"} gagne ({texteNombre(
			arrondi(math.max(a, b), 0.1)
		)} % contre {texteNombre(arrondi(math.min(a, b), 0.1))} %)`
		ctr += 0.4
	end
	local g = ctx.Gammes(p)
	local lignes: { string } = {}

	-- temps et énergie
	local heuresMontage = math.max(0, Formats.HeuresMontage(format, g.Ordinateur or 0) - lm.MoinsMontage)
	if parLea then
		heuresMontage = 0
		table.insert(lignes, "🎞 Léa s'est occupée du montage")
	end
	local heures = format.Heures + heuresMontage
	p.Heure += heures
	if format.Energie < 0 then
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie - format.Energie)
		table.insert(lignes, `😌 Ça t'a reposé : +{-format.Energie} énergie`)
	else
		p.Energie = math.max(0, p.Energie - format.Energie * lm.MultEnergie)
	end

	-- ---- étoiles
	local score = 0.6 * tournage + 0.4 * montage
	local setup = ((g.Camera or 0) + (g.Micro or 0) + (g.Lumiere or 0) + (g.Ordinateur or 0)) / 16
	local bonus = ctx.ConsommerInspiration(p)
	if bonus > 0 then
		table.insert(lignes, `💡 Inspiration : +{texteNombre(bonus)} étoile`)
	end
	local spot = Spots.Obtenir(t.Lieu)
	local bonusVille, lignesVille = ctx.EffetVille(p, format.Id, spot ~= nil and spot.Exterieur, t.Lieu)
	bonus += bonusVille
	for _, l in lignesVille do
		table.insert(lignes, l)
	end
	local bonusMaison, lignesMaison = ctx.Maison.Effet(joueur, p, format.Id, t.Lieu, tournage)
	bonus += bonusMaison
	for _, l in lignesMaison do
		table.insert(lignes, l)
	end
	local bonusCarriere, lignesCarriere = ctx.Carriere.Bonus(p, format.Id, t.Lieu)
	bonus += bonusCarriere
	for _, l in lignesCarriere do
		table.insert(lignes, l)
	end
	local fois = p.LieuxFilmes[t.Lieu] or 0
	if spot then
		if fois == 0 then
			bonus += 0.5
			table.insert(lignes, `📍 Nouveau décor ({spot.Nom}) : +0,5 étoile`)
		elseif p.DernierLieu == t.Lieu and spot.Exterieur then
			bonus -= 0.25
			table.insert(lignes, "📍 Encore ce décor ? Le public connaît : -0,25 étoile")
		end
		if table.find(spot.Ideal, format.Id) then
			bonus += 0.25
			table.insert(lignes, `📍 Lieu idéal pour ce format : +0,25 étoile`)
		end
		if spot.Exterieur and p.Heure - heures >= 17 and p.Heure - heures <= 20 then
			bonus += 0.25
			table.insert(lignes, "🌇 Heure dorée : +0,25 étoile")
		end
	end
	if t.Drone > 0 then
		local d = if t.Drone >= 2 then 0.6 else 0.35
		bonus += d
		table.insert(lignes, `🚁 Plans au drone : +{texteNombre(d)} étoile`)
	end
	local createur = t.Collab and Createurs.Obtenir(t.Collab)
	if createur then
		local b = if createur.Niche == format.Id then 0.5 else 0.25
		bonus += b
		table.insert(lignes, `🤝 Collab avec {createur.Nom} : +{texteNombre(b)} étoile`)
	end
	if format.Id == "vlog" then
		bonus += 0.25
	elseif format.Id == "gaming" then
		bonus += math.max(0, (g.Ecran or 1) - 1) * 0.15
	end
	if bonneMusique then
		table.insert(lignes, "🎵 Musique parfaite pour le format")
	else
		table.insert(lignes, "🎵 La musique ne collait pas : montage moins bon")
	end
	local etoiles = 0.5 + 2.5 * score + 2 * setup + math.min(0.5, Catalogue.Style(p.Possedes) * 0.05) + bonus
	etoiles = arrondi(math.clamp(etoiles, 1, 5), 0.5)

	-- ---- vues
	local qualite = (etoiles / 3) ^ 1.6
	local alea = Config.Vues.AleaMin + math.random() * (Config.Vues.AleaMax - Config.Vues.AleaMin)
	local vues = (Config.Vues.Base + p.Abonnes * Config.Vues.ParAbonne) * qualite * format.MultVues * alea
	vues *= ctr / 5
	table.insert(lignes, `🖼 Miniature : {texteNombre(arrondi(ctr, 0.1))} % de clics`)
	if resultatAB then
		table.insert(lignes, resultatAB)
	end
	vues *= effetTon.Vues
	vues *= ctx.Carriere.Video(joueur, p, format.Id, etoiles, t.Sponsor, t.Merch, lignes)
	local tendance = Tendances.Mult(p.Jour, format.Id)
	if tendance > 1 then
		table.insert(lignes, "📈 Format en tendance : vues ×1,5")
	elseif tendance < 1 then
		table.insert(lignes, "📉 Format en baisse aujourd'hui : vues ×0,7")
	end
	vues *= tendance
	if t.Sujet then
		local m = if format.Id == "reaction" then 1.7 else 1.35
		vues *= m
		table.insert(lignes, `#️⃣ Sujet du jour : vues ×{texteNombre(m)}`)
	end
	local serie: Donnees.Serie? = nil
	for _, s in p.Series do
		if s.Id == t.Serie then
			serie = s
		end
	end
	if serie then
		if serie.Fideles > 0 then
			vues += serie.Fideles
			table.insert(lignes, `📺 {math.floor(serie.Fideles)} fans de la série attendaient l'épisode`)
		end
		if t.Finale then
			vues *= 1.5
			table.insert(lignes, "🏁 Épisode final : vues ×1,5")
		end
	end
	if createur then
		local public = Createurs.Abonnes(createur, p.Jour) * 0.06 * qualite
		vues += public
		table.insert(lignes, `🤝 Le public de {createur.Chaine} découvre ta chaîne`)
	end

	-- ---- rétention : le montage décide combien de temps les gens restent (idée 35)
	local rythme = if type(r.Rythme) == "string" then r.Rythme else ""
	if parLea then
		rythme = Formats.RythmeIdeal[format.Id] or "dynamique"
	end
	local retention = Formats.Retention(format.Id, montage, rythme, bonneMusique, tournage)
	vues *= 0.85 + retention * 0.4
	table.insert(lignes, `⏱ Rétention : les gens regardent {math.floor(retention * 100)} % de la vidéo`)

	-- ---- heure de mise en ligne (idée 27) : maintenant, ou programmée plus tard dans la journée
	local heurePub = p.Heure % 24
	local programme = r.Programme
	if
		type(programme) == "number"
		and programme == math.floor(programme)
		and programme > heurePub
		and programme <= 23
		and p.Heure < 24
	then
		heurePub = programme
		table.insert(lignes, `📅 Mise en ligne programmée à {programme} h`)
	end
	local multHeure, nomHeure = Formats.MultHeure(format.Id, heurePub)
	vues *= multHeure
	table.insert(
		lignes,
		`🕒 En ligne {nomHeure} ({math.floor(heurePub)} h) : vues ×{texteNombre(arrondi(multHeure, 0.05))}`
	)

	-- ---- événements filmés, saison, défis de créateurs, haters
	local jeu = ctx.Jeu.Video(joueur, p, format.Id, etoiles, lignes)
	vues *= jeu.Vues

	-- ---- coup de pouce de l'algorithme (boutique)
	local boostViral = p.Achats.Viral > 0
	if boostViral then
		p.Achats.Viral -= 1
		vues *= 1.5
		table.insert(lignes, `🚀 Coup de pouce de l'algorithme : vues ×1,5 (encore {p.Achats.Viral})`)
	end

	-- ---- buzz, ou vidéo ratée qui devient un mème
	local buzz = false
	local fail = false
	if score < 0.35 then
		local chance = 0.12 + (if betisier then 0.15 else 0) + (if ton == "putaclic" then 0.05 else 0)
		fail = math.random() < chance
	end
	if fail then
		vues *= 7
		p.Memes += 1
	elseif etoiles >= Config.Buzz.EtoilesMin then
		local chance = (
			Config.Buzz.ChanceDeBase + (etoiles - Config.Buzz.EtoilesMin) * 2 * Config.Buzz.ChanceParDemiEtoile
		) * format.MultBuzz
		if betisier then
			chance += 0.02
		end
		if boostViral then
			chance *= 3
		end
		chance *= jeu.Buzz
		buzz = math.random() < chance
		if buzz then
			vues *= Config.Buzz.Multiplicateur
		end
	end

	if Studio.BuzzForce[joueur] then
		Studio.BuzzForce[joueur] = nil
		if not buzz then
			buzz = true
			fail = false
			vues *= Config.Buzz.Multiplicateur
		end
	end

	-- ---- confiance du public
	local confiance = effetTon.Confiance
	if ton == "putaclic" and Miniature.Racoleuse(choixMini) then
		confiance -= 3
		table.insert(lignes, "😬 Titre ET miniature racoleurs : le public grince des dents")
	end
	if ton == "putaclic" and etoiles >= 4 then
		confiance += 3
		table.insert(lignes, "✅ La vidéo tient la promesse du titre, ça passe")
	end
	p.Confiance = math.clamp(p.Confiance + confiance, 0, 100)
	local multAbo = effetTon.Abonnes * (0.6 + p.Confiance / 100 * 0.8)
	if fail then
		multAbo *= 0.35
	end
	if createur then
		multAbo *= 1.3
	end
	multAbo *= ctx.Maison.MultAbonnes(p)

	-- ---- publication
	local titre = jeu.Prefixe .. (t.Titres[ton] or t.Titres.honnete)
	p.NombreVideos += 1
	local video: Donnees.Video = {
		Titre = titre,
		Format = format.Id,
		Etoiles = etoiles,
		Buzz = buzz,
		VuesJour1 = math.max(1, math.floor(vues)),
		Age = 0,
		VuesTotales = 0,
		Jour = p.Jour,
		Ton = ton,
		CTR = arrondi(ctr, 0.1),
		Serie = if serie then serie.Nom else nil,
		Collab = t.Collab,
		Fail = fail,
		MultAbo = multAbo,
		Durable = format.Durable,
		Likes = 0,
		Dislikes = 0,
		Num = p.NombreVideos,
		Heure = heurePub,
		Retention = arrondi(retention, 0.01),
		Exclu = jeu.Exclu or nil,
	}
	table.insert(p.Videos, video)
	ctx.Jeu.ApresPublication(joueur, p, video)
	if serie then
		serie.Episodes += 1
		serie.DernierJour = p.Jour
		if t.Finale or serie.Episodes >= 12 then
			serie.Finie = true
		end
	end
	if createur then
		local l = lien(p, createur.Id)
		l.Collabs += 1
		l.Affinite = math.min(10, l.Affinite + 1)
		l.Prochaine = p.Jour + Createurs.Attente
		p.Collab = { Id = "", Jour = 0 }
		p.Exploits.collab = true
	end
	p.LieuxFilmes[t.Lieu] = fois + 1
	p.DernierLieu = t.Lieu
	if format.Id == "tuto" and ton == "honnete" then
		p.Exploits.tuto_honnete = true
	end
	if format.Id == "cuisine" and etoiles >= 4 then
		p.Exploits.cuisine4 = true
	end
	if p.Tuto == 1 then
		p.Tuto = 2
	end
	ctx.ApresVideo(joueur, p, format.Id, t.Lieu, etoiles)
	if tendance > 1 then
		ctx.Compter(joueur, p, "tendance")
	end
	if serie then
		ctx.Compter(joueur, p, "serie")
	end
	if ctr >= 8 then
		ctx.Compter(joueur, p, "miniature8")
	end
	if buzz then
		ctx.Compter(joueur, p, "buzz")
	end

	ctx.Remotes.Scene:FireClient(joueur, "Publication", {
		Titre = titre,
		Format = format.Id,
		Etoiles = etoiles,
		CTR = arrondi(ctr, 0.1),
		Ton = ton,
		Confiance = p.Confiance,
		Lignes = lignes,
		Heure = p.Heure,
	})
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- nuit

-- Appelé pour chaque vidéo pendant la nuit. Renvoie les vues de la nuit et les abonnés gagnés.
function Studio.Nuit(p: Partie, video: Donnees.Video, gammeAmbiance: number): (number, number)
	local courbe = if video.Durable then COURBE_DURABLE else Config.Vues.Courbe
	local part = courbe[video.Age + 1] or 0
	local engagement = math.min(0.4, (video.Engagement or 0) * 0.03)
	local vues = math.floor(video.VuesJour1 * part * (1 + engagement) * (if video.Remaster then 1.3 else 1) + 0.5)
	local abonnes = vues
		* Config.Vues.TauxAbonnement
		* (video.Etoiles / 3)
		* (1 + gammeAmbiance * 0.1)
		* (video.MultAbo or 1)
	-- pouces bleus et rouges
	local ton = Formats.Tons[video.Ton or "honnete"] or Formats.Tons.honnete
	video.Likes = (video.Likes or 0) + math.floor(vues * 0.045 * (video.Etoiles / 3) + 0.5)
	video.Dislikes = (video.Dislikes or 0)
		+ math.floor(vues * 0.003 * ton.Pouces * (if video.Etoiles < 3 then 2 else 1) + 0.5)
	-- les fans d'une série reviennent au prochain épisode
	if video.Serie and video.Age == 0 then
		for _, s in p.Series do
			if s.Nom == video.Serie and s.Format == video.Format then
				s.Fideles = math.floor(vues * (if video.Etoiles >= 3 then 0.3 else 0.12))
			end
		end
	end
	return vues, abonnes
end

-- Le matin : les séries oubliées perdent leurs fans
function Studio.Matin(joueur: Player, p: Partie)
	for _, s in p.Series do
		if not s.Finie and s.Fideles > 0 and p.Jour - s.DernierJour > 3 then
			s.Fideles = math.floor(s.Fideles * 0.5)
			ctx.Notifier(
				joueur,
				`Les fans de « {s.Nom} » s'impatientent : pense à sortir le prochain épisode !`,
				"info"
			)
		end
	end
	local t = Tendances.DuJour(p.Jour)
	local h1 = Formats.Obtenir(t.Hausse[1])
	local h2 = Formats.Obtenir(t.Hausse[2])
	if h1 and h2 then
		ctx.Notifier(
			joueur,
			`📈 Tendances : {h1.Nom} et {h2.Nom} cartonnent. Sujet du jour : {t.Sujet.Nom} (#{t.Sujet.Mot}).`,
			"info"
		)
	end
end

-- ---------------------------------------------------------------- créateurs de la ville

local function serviceRendu(p: Partie, cle: string, g: { [string]: number }): boolean
	if cle == "spots3" then
		return spotsExterieurs(p) >= 3
	elseif cle == "micro2" then
		return (g.Micro or 0) >= 2
	elseif cle == "forme5" then
		return p.Forme >= 5
	elseif cle == "kevin_respect" then
		local k = Createurs.Obtenir("kevin")
		return p.Exploits.reconcilie == true or (k ~= nil and p.Abonnes >= Createurs.Abonnes(k, p.Jour))
	end
	return p.Exploits[cle] == true
end

function Studio.Parler(joueur: Player, p: Partie, id: string)
	local c = Createurs.Obtenir(id)
	if not c then
		return
	end
	local l = lien(p, id)
	local messages = {}
	if l.Parle ~= p.Jour then
		l.Parle = p.Jour
		l.Affinite = math.min(10, l.Affinite + 1)
		ctx.Compter(joueur, p, "createurs")
	end
	if not l.Service and serviceRendu(p, c.Service.Cle, ctx.Gammes(p)) then
		l.Service = true
		l.Affinite = math.min(10, l.Affinite + 2)
		table.insert(messages, "Franchement, respect. Tu as fait ce que je t'avais dit !")
		ctx.Geste(id, "cheer")
	end
	local palier = math.clamp(math.floor(l.Affinite / 2) + 1, 1, #c.Repliques)
	table.insert(messages, c.Repliques[palier])
	if not l.Service then
		table.insert(messages, `Un conseil : {c.Service.Texte:lower()}. Après, on pourra parler collab.`)
	end
	if l.Affinite >= Createurs.AffiniteCollab and l.Service then
		local leurs = Createurs.Abonnes(c, p.Jour)
		local besoin = math.ceil(leurs * Createurs.RatioAbonnes)
		if collabValide(p) == id then
			local f = Formats.Obtenir(c.Niche)
			table.insert(
				messages,
				`Notre collab tient toujours ! Tourne une vidéo {if f then f.Nom else ""} et je viens.`
			)
		elseif p.Jour < l.Prochaine then
			table.insert(messages, `On vient de tourner ensemble, laisse-moi souffler {l.Prochaine - p.Jour} jour(s).`)
		elseif p.Abonnes < besoin then
			table.insert(
				messages,
				`Pour une collab, reviens quand tu auras {besoin} abonnés. Mon public est exigeant !`
			)
		else
			p.Collab = { Id = id, Jour = p.Jour }
			local f = Formats.Obtenir(c.Niche)
			table.insert(
				messages,
				`OK pour une collab ! Tourne une vidéo {if f then f.Nom else ""} aujourd'hui ou demain, je serai là.`
			)
			ctx.Notifier(
				joueur,
				`🤝 Collab acceptée avec {c.Nom} ({c.Chaine}) ! Coche « Avec {c.Nom} » dans le menu de tournage.`,
				"quete"
			)
			ctx.Geste(id, "wave")
		end
	end
	ctx.Dialogue(joueur, `{c.Nom} · {c.Chaine}`, table.concat(messages, " "))
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- état pour le téléphone

function Studio.EtatClient(p: Partie): any
	local createurs = {}
	local g = ctx.Gammes(p)
	for _, c in Createurs.Liste do
		local l = p.Createurs[c.Id]
		table.insert(createurs, {
			Id = c.Id,
			Nom = c.Nom,
			Chaine = c.Chaine,
			Niche = c.Niche,
			Ou = c.Ou,
			Abonnes = Createurs.Abonnes(c, p.Jour),
			Affinite = if l then l.Affinite else 0,
			Service = if l then l.Service else false,
			ServiceTexte = c.Service.Texte,
			ServicePret = serviceRendu(p, c.Service.Cle, g),
			Collabs = if l then l.Collabs else 0,
			Besoin = math.ceil(Createurs.Abonnes(c, p.Jour) * Createurs.RatioAbonnes),
		})
	end
	local series = {}
	for _, s in p.Series do
		table.insert(series, {
			Nom = s.Nom,
			Format = s.Format,
			Episodes = s.Episodes,
			Fideles = s.Fideles,
			Finie = s.Finie,
			Attente = p.Jour - s.DernierJour,
		})
	end
	return {
		Confiance = p.Confiance,
		Createurs = createurs,
		Series = series,
		Collab = collabValide(p),
		Lieux = p.LieuxFilmes,
		Memes = p.Memes,
	}
end

function Studio.Annuler(joueur: Player)
	menus[joueur] = nil
	enCours[joueur] = nil
end

function Studio.Initialiser(contexte: Contexte)
	ctx = contexte
	ctx.Remotes.MenuTournage.OnServerEvent:Connect(Securite.Garde("MenuTournage", 2, lancer))
	ctx.Remotes.FinTournage.OnServerEvent:Connect(Securite.Garde("FinTournage", 2, finir))
end

return Studio
