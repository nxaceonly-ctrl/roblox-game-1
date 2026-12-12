--!strict
-- Lot 4 · gameplay : ce qui arrive en ville et pousse à sortir filmer.
--   · Scoops (idée 30) : chaque jour, un événement imprévu en ville. Le filmer rend la prochaine vidéo « EXCLU ».
--   · Saisons (idée 34) : Halloween, Noël, été, printemps, selon le VRAI calendrier. Décor, formats à thème,
--     objets à ramasser et une quête en 3 étapes.
--   · Défis de créateurs (idée 29) : les créateurs de la ville te lancent des défis par message.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formats = require(ReplicatedStorage.Shared.Formats)
local Createurs = require(ReplicatedStorage.Shared.Createurs)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Outils = require(ReplicatedStorage.Shared.Outils)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Donnees = require(script.Parent.Donnees)
local Pnj = require(script.Parent.Monde.Pnj)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Message: (p: Partie, de: string, texte: string) -> (),
	Banque: (p: Partie, libelle: string, montant: number) -> (),
	MiniJeu: (joueur: Player, titre: string, jeu: string, facilite: number) -> number,
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	Scene: (joueur: Player, nom: string, donnees: any) -> (),
}

local Evenements = {}
local ctx: Contexte
local V = Vector3.new
local RGB = Color3.fromRGB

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

local function nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

-- points de tournage de la ville (posés par Monde) : on y place les scoops et les objets de saison
local function pointsVille(): { Vector3 }
	local res = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Name:sub(1, 11) == "Point_vlog_" then
			table.insert(res, d.CFrame.Position)
		end
	end
	table.sort(res, function(a, b)
		return a.X + a.Z * 0.001 < b.X + b.Z * 0.001
	end)
	if #res == 0 then
		table.insert(res, V(10, Lieux.HauteurTrottoir + 2.5, 17))
	end
	return res
end

local function sol(pos: Vector3): Vector3
	local ok, r = pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local dossier = workspace:FindFirstChild("Evenements")
		params.FilterDescendantsInstances = if dossier then { dossier } else {}
		return workspace:Raycast(pos + V(0, 20, 0), V(0, -60, 0), params)
	end)
	return if ok and r then r.Position else pos - V(0, 2.5, 0)
end

-- ======================================================================== SCOOPS (idée 30)

export type Scoop = {
	Id: string,
	Nom: string,
	Emoji: string,
	Alerte: string, -- texte de l'alerte du quartier
	Jeu: string, -- mini-jeu pour le filmer
	Formats: { string }, -- formats où l'exclu marche encore mieux
	Geste: string, -- animation des figurants
}

local SCOOPS: { Scoop } = {
	{
		Id = "flashmob",
		Nom = "Flash mob",
		Emoji = "💃",
		Alerte = "une flash mob géante a commencé",
		Jeu = "rythme",
		Formats = { "short", "vlog" },
		Geste = "dance",
	},
	{
		Id = "artiste",
		Nom = "Artiste de rue",
		Emoji = "🎨",
		Alerte = "un artiste peint une fresque incroyable en direct",
		Jeu = "cadrage",
		Formats = { "vlog", "tuto" },
		Geste = "cheer",
	},
	{
		Id = "supercar",
		Nom = "Voiture de sport",
		Emoji = "🏎",
		Alerte = "une voiture de sport ultra rare est garée",
		Jeu = "cadrage",
		Formats = { "short", "unboxing" },
		Geste = "point",
	},
	{
		Id = "demande",
		Nom = "Demande en mariage",
		Emoji = "💍",
		Alerte = "quelqu'un prépare une demande en mariage surprise",
		Jeu = "cadrage",
		Formats = { "vlog", "reaction" },
		Geste = "cheer",
	},
	{
		Id = "film",
		Nom = "Tournage de film",
		Emoji = "🎬",
		Alerte = "une équipe de cinéma tourne une scène",
		Jeu = "memoire",
		Formats = { "vlog", "reaction" },
		Geste = "point",
	},
	{
		Id = "jongleur",
		Nom = "Record de jonglage",
		Emoji = "🤹",
		Alerte = "un jongleur tente un record du monde",
		Jeu = "bulles",
		Formats = { "defi24h", "short" },
		Geste = "cheer",
	},
	{
		Id = "star",
		Nom = "Star incognito",
		Emoji = "🕶",
		Alerte = "une star de la chanson se balade incognito",
		Jeu = "cadrage",
		Formats = { "vlog", "reaction", "short" },
		Geste = "wave",
	},
	{
		Id = "food",
		Nom = "Food truck géant",
		Emoji = "🌮",
		Alerte = "un food truck qui fait des tacos de 1 mètre vient d'arriver",
		Jeu = "bulles",
		Formats = { "cuisine", "vlog" },
		Geste = "cheer",
	},
}
Evenements.Scoops = SCOOPS

export type ScoopDuJour = { Scoop: Scoop, Debut: number, Fin: number, Pos: Vector3, Lieu: string }

-- le scoop du jour : même pour une partie donnée (tiré du jour), entre 10 h et 21 h, pendant 3 h
function Evenements.ScoopDuJour(p: Partie): ScoopDuJour?
	if p.Jour < 3 then
		return nil -- les deux premiers jours, on découvre le jeu tranquillement
	end
	local r = Random.new(p.Jour * 7919 + 13)
	if r:NextNumber() < 0.15 then
		return nil -- certains jours, il ne se passe rien
	end
	local s = SCOOPS[r:NextInteger(1, #SCOOPS)]
	local debut = r:NextInteger(10, 18)
	local points = pointsVille()
	local i = r:NextInteger(1, #points)
	local nomsLieux = { "près du parc", "dans ta rue", "en centre-ville", "vers la plage", "devant les boutiques" }
	return {
		Scoop = s,
		Debut = debut,
		Fin = debut + 3,
		Pos = points[i] + V(r:NextNumber(-4, 4), 0, r:NextNumber(-4, 4)),
		Lieu = nomsLieux[(i % #nomsLieux) + 1],
	}
end

local dossierScoop: Model? = nil
local scoopAffiche = "" -- clé du scoop affiché ("jour-id")
local alertes: { [Player]: number } = {} -- dernier jour alerté

local function filmerScoop(joueur: Player)
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) then
		return
	end
	local sj = Evenements.ScoopDuJour(p)
	if not sj or p.Heure < sj.Debut or p.Heure >= sj.Fin then
		ctx.Notifier(joueur, "Trop tard, c'est fini… Reviens demain pour le prochain scoop !", "info")
		return
	end
	if p.Scoop.Jour == p.Jour then
		ctx.Notifier(joueur, "Tu as déjà ton scoop du jour. Publie vite ta vidéo EXCLU !", "info")
		return
	end
	if not ctx.Depenser(joueur, p, 0.5, 8) then
		return
	end
	ctx.SetOccupe(joueur, true)
	local score = ctx.MiniJeu(joueur, `{sj.Scoop.Emoji} Scoop : {sj.Scoop.Nom}`, sj.Scoop.Jeu, 0.5)
	ctx.SetOccupe(joueur, false)
	ctx.Avancer(joueur, p, 0.5, 8)
	p.Scoop = { Jour = p.Jour, Nom = sj.Scoop.Id, Qualite = score, Utilise = false }
	p.ScoopsVus[sj.Scoop.Id] = p.Jour
	ctx.Compter(joueur, p, "scoops")
	local formats = {}
	for _, id in sj.Scoop.Formats do
		local f = Formats.Obtenir(id)
		if f then
			table.insert(formats, f.Nom)
		end
	end
	ctx.Notifier(
		joueur,
		`🎥 Scoop dans la boîte ({math.floor(score * 100)} %) ! Ta prochaine vidéo aujourd'hui sera une EXCLU. Encore mieux en {table.concat(
			formats,
			" ou "
		)}.`,
		"defi"
	)
	Evenements.Afficher(joueur, p)
	ctx.EnvoyerEtat(joueur)
end

local function construireScoop(sj: ScoopDuJour): Model
	local m = Outils.Modele("Scoop_" .. sj.Scoop.Id)
	local base = CFrame.new(sol(sj.Pos))
	-- anneau lumineux au sol + colonne de lumière visible de loin
	local anneau = Outils.Cylindre(base, m, "Anneau", 0.2, 14, V(0, 0.1, 0), RGB(255, 200, 69), Enum.Material.Neon)
	anneau.Transparency = 0.35
	anneau.CanCollide = false
	local colonne = Outils.Cylindre(base, m, "Colonne", 60, 1.2, V(0, 30, 0), RGB(255, 200, 69), Enum.Material.Neon)
	colonne.Transparency = 0.7
	colonne.CanCollide = false
	colonne.CastShadow = false
	local centre = Outils.P({
		Nom = "Centre",
		Taille = V(2, 2, 2),
		CF = base * CFrame.new(0, 3, 0),
		Transparence = 1,
		Collision = false,
		Parent = m,
	})
	Outils.Lumiere(centre, "Point", RGB(255, 210, 120), 22, 2, nil, nil, false)
	Outils.Etiquette(centre, `{sj.Scoop.Emoji} {sj.Scoop.Nom:upper()} · scoop !`, V(0, 6, 0), 140).Size =
		UDim2.fromOffset(320, 50)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Filmer le scoop"
	pp.ObjectText = `{sj.Scoop.Emoji} {sj.Scoop.Nom}`
	pp.HoldDuration = 0.5
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = centre
	pp.Triggered:Connect(filmerScoop)
	-- le public qui regarde (en cercle)
	task.spawn(function()
		local n = 7
		for i = 1, n do
			local a = (i / n) * math.pi * 2
			local cf =
				CFrame.lookAt(base.Position + V(math.cos(a) * 6.5, 3, math.sin(a) * 6.5), base.Position + V(0, 3, 0))
			local f = Pnj.Figurant(m, "Curieux", nil, cf, false)
			if f then
				task.delay(0.5 + i * 0.2, function()
					while f.Parent do
						Pnj.Geste(f, sj.Scoop.Geste)
						task.wait(3 + i % 3)
					end
				end)
			end
		end
	end)
	m.Parent = dossierScoop
	return m
end

-- ======================================================================== SAISONS (idée 34)

export type Saison = {
	Id: string,
	Nom: string,
	Emoji: string,
	Debut: { number }, -- { mois, jour }
	Fin: { number },
	Formats: { string }, -- formats à thème : vues ×1,3
	Objet: string, -- objet à ramasser en ville
	ObjetEmoji: string,
	Couleur: Color3,
	Couleur2: Color3,
	Etapes: { string }, -- textes des 3 étapes
	Souvenir: string, -- souvenir gardé à la fin
}

local SAISONS: { Saison } = {
	{
		Id = "halloween",
		Nom = "Halloween",
		Emoji = "🎃",
		Debut = { 10, 15 },
		Fin = { 11, 3 },
		Formats = { "asmr", "defi24h", "reaction" },
		Objet = "bonbon",
		ObjetEmoji = "🍬",
		Couleur = RGB(255, 120, 20),
		Couleur2 = RGB(110, 40, 160),
		Etapes = {
			"Publier 3 vidéos à thème (ASMR, Défi 24 h, Réaction)",
			"Ramasser 10 bonbons cachés en ville",
			"Publier une vidéo à thème de 4 étoiles ou plus",
		},
		Souvenir = "Citrouille dorée",
	},
	{
		Id = "noel",
		Nom = "Noël",
		Emoji = "🎄",
		Debut = { 12, 1 },
		Fin = { 1, 6 },
		Formats = { "unboxing", "cuisine", "vlog" },
		Objet = "cadeau",
		ObjetEmoji = "🎁",
		Couleur = RGB(220, 40, 50),
		Couleur2 = RGB(30, 140, 70),
		Etapes = {
			"Publier 3 vidéos à thème (Unboxing, Cuisine, Vlog)",
			"Trouver 10 cadeaux cachés en ville",
			"Publier une vidéo à thème de 4 étoiles ou plus",
		},
		Souvenir = "Boule de Noël en cristal",
	},
	{
		Id = "ete",
		Nom = "Festival d'été",
		Emoji = "🏖",
		Debut = { 6, 21 },
		Fin = { 8, 31 },
		Formats = { "vlog", "defi24h", "short" },
		Objet = "coquillage",
		ObjetEmoji = "🐚",
		Couleur = RGB(255, 200, 60),
		Couleur2 = RGB(40, 180, 220),
		Etapes = {
			"Publier 3 vidéos à thème (Vlog, Défi 24 h, Short)",
			"Ramasser 10 coquillages en ville",
			"Publier une vidéo à thème de 4 étoiles ou plus",
		},
		Souvenir = "Coquillage arc-en-ciel",
	},
	{
		Id = "printemps",
		Nom = "Fête du printemps",
		Emoji = "🌸",
		Debut = { 3, 20 },
		Fin = { 4, 30 },
		Formats = { "cuisine", "tuto", "vlog" },
		Objet = "fleur",
		ObjetEmoji = "🌷",
		Couleur = RGB(255, 140, 190),
		Couleur2 = RGB(120, 200, 90),
		Etapes = {
			"Publier 3 vidéos à thème (Cuisine, Tuto, Vlog)",
			"Cueillir 10 fleurs rares en ville",
			"Publier une vidéo à thème de 4 étoiles ou plus",
		},
		Souvenir = "Fleur éternelle",
	},
}
Evenements.Saisons = SAISONS

local function dansPeriode(mois: number, jour: number, debut: { number }, fin: { number }): boolean
	local x = mois * 100 + jour
	local a = debut[1] * 100 + debut[2]
	local b = fin[1] * 100 + fin[2]
	if a <= b then
		return x >= a and x <= b
	end
	return x >= a or x <= b -- à cheval sur le nouvel an
end

-- la saison en cours (vrai calendrier, heure UTC) et son identifiant unique (« noel2026 »)
function Evenements.SaisonActive(): (Saison?, string)
	local d = os.date("!*t") :: any
	for _, s in SAISONS do
		if dansPeriode(d.month, d.day, s.Debut, s.Fin) then
			local annee = d.year
			if s.Debut[1] > s.Fin[1] and d.month <= s.Fin[1] then
				annee -= 1 -- janvier : c'est encore le Noël de l'an dernier
			end
			return s, `{s.Id}{annee}`
		end
	end
	return nil, ""
end

local function preparerSaison(p: Partie): Saison?
	local s, id = Evenements.SaisonActive()
	if not s then
		return nil
	end
	if p.Saison.Id ~= id then
		p.Saison = { Id = id, Etape = 1, Compte = 0, Finie = false }
	end
	return s
end

local function recompenseSaison(p: Partie): number
	return 400 + niveau(p) * 250
end

local function avancerSaison(joueur: Player, p: Partie, s: Saison)
	local q = p.Saison
	q.Etape += 1
	q.Compte = 0
	if q.Etape > #s.Etapes then
		q.Finie = true
		local montant = recompenseSaison(p)
		gagner(p, montant, `Événement {s.Nom}`)
		if not table.find(p.Saisons, q.Id) then
			table.insert(p.Saisons, q.Id)
		end
		ctx.Compter(joueur, p, "saisons")
		ctx.Scene(joueur, "Succes", {
			Nom = `{s.Nom} terminé !`,
			Emoji = s.Emoji,
			Texte = `Souvenir : {s.Souvenir} · +{nombre(montant)} €`,
			Total = #p.Succes,
		})
	else
		ctx.Notifier(joueur, `{s.Emoji} Étape suivante : {s.Etapes[q.Etape]}`, "defi")
	end
end

-- objets à ramasser : 10 par jour, aux mêmes places pour toute la journée
local dossierObjets: Folder? = nil
local objetsAffiches = ""

local function construireObjet(s: Saison, pos: Vector3, i: number, joueur: Player): Model
	local m = Outils.Modele(`{s.Objet}_{i}`)
	local base = CFrame.new(sol(pos)) * CFrame.new(0, 1.1, 0)
	local corps: BasePart
	if s.Id == "halloween" then
		corps = Outils.Boule(base, m, "Corps", 1.4, V(0, 0, 0), s.Couleur, Enum.Material.SmoothPlastic)
		Outils.L(base, m, "Papillote1", V(0.5, 0.6, 0.15), V(-0.9, 0, 0), s.Couleur2)
		Outils.L(base, m, "Papillote2", V(0.5, 0.6, 0.15), V(0.9, 0, 0), s.Couleur2)
	elseif s.Id == "noel" then
		corps = Outils.L(base, m, "Corps", V(1.4, 1.4, 1.4), V(0, 0, 0), s.Couleur)
		Outils.L(base, m, "Ruban1", V(1.45, 1.45, 0.25), V(0, 0, 0), RGB(255, 210, 80))
		Outils.L(base, m, "Ruban2", V(0.25, 1.45, 1.45), V(0, 0, 0), RGB(255, 210, 80))
		Outils.Boule(base, m, "Noeud", 0.5, V(0, 0.8, 0), RGB(255, 210, 80))
	elseif s.Id == "ete" then
		corps = Outils.Boule(base, m, "Corps", 1.3, V(0, -0.3, 0), RGB(255, 225, 200), Enum.Material.Marble)
		Outils.Boule(base, m, "Reflet", 0.6, V(0.3, -0.1, 0.3), s.Couleur2, Enum.Material.Neon)
	else
		corps = Outils.Cylindre(base, m, "Tige", 1.2, 0.18, V(0, -0.4, 0), s.Couleur2)
		Outils.Boule(base, m, "Corps", 0.9, V(0, 0.4, 0), s.Couleur)
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CastShadow = false
		end
	end
	Outils.Lumiere(corps, "Point", s.Couleur, 8, 1.2, nil, nil, false)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Ramasser"
	pp.ObjectText = `{s.ObjetEmoji} {s.Objet}`
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 9
	pp.Parent = corps
	pp.Triggered:Connect(function(qui)
		if qui ~= joueur or not m.Parent then
			return
		end
		local p = ctx.Partie(joueur)
		if not p then
			return
		end
		local saison = preparerSaison(p)
		local cle = `{p.Jour}:{i}`
		m:Destroy()
		local pris = p.Stats["s_pris"] or 0
		-- on garde les objets ramassés aujourd'hui dans un masque de bits (10 objets)
		if p.Stats["s_jour"] ~= p.Jour then
			p.Stats["s_jour"] = p.Jour
			pris = 0
		end
		p.Stats["s_pris"] = bit32.bor(pris, bit32.lshift(1, i - 1))
		if saison and p.Saison.Etape == 2 and not p.Saison.Finie then
			p.Saison.Compte += 1
			ctx.Notifier(joueur, `{saison.ObjetEmoji} {p.Saison.Compte} / 10`, "info")
			if p.Saison.Compte >= 10 then
				avancerSaison(joueur, p, saison)
			end
		else
			ctx.Notifier(joueur, `{if saison then saison.ObjetEmoji else "✨"} Trouvé ! (+5 €)`, "info")
			gagner(p, 5, "Trouvaille en ville")
		end
		local _ = cle
		ctx.EnvoyerEtat(joueur)
	end)
	m.Parent = dossierObjets
	return m
end

local dossierDeco: Folder? = nil
local decoAffichee = ""

-- cône à 8 pans (sapin, chapeau…) : des biseaux tournés autour d'un axe
local function cone(base: CFrame, parent: Instance, rayon: number, hauteur: number, y: number, couleur: Color3)
	local largeur = 2 * rayon * math.tan(math.pi / 8) + 0.2
	for i = 0, 7 do
		local w = Outils.Coin({
			Nom = "Branches",
			Taille = V(largeur, hauteur, rayon),
			CF = base * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(0, y + hauteur / 2, -rayon / 2),
			Couleur = couleur,
			Mat = Enum.Material.Grass,
			Parent = parent,
		})
		w.CastShadow = true
	end
end

-- le décor de la saison, posé à un endroit (k = échelle)
local function construireDecoEn(s: Saison, base: CFrame, k: number)
	if not dossierDeco then
		return
	end
	local m = Outils.Modele("Deco_" .. s.Id, dossierDeco)
	local function v(x: number, y: number, z: number): Vector3
		return V(x * k, y * k, z * k)
	end
	if s.Id == "noel" then
		Outils.Cylindre(base, m, "Tronc", 3 * k, 1.8 * k, v(0, 1.5, 0), RGB(90, 60, 40), Enum.Material.Wood)
		-- 5 étages de branches de plus en plus petits
		local etages = { { 9, 6, 2 }, { 7.6, 5.5, 5.5 }, { 6.2, 5, 8.8 }, { 4.6, 4.4, 11.8 }, { 3, 4, 14.4 } }
		for i, e in etages do
			cone(base, m, e[1] * k, e[2] * k, e[3] * k, RGB(28, 96 + i * 8, 52))
		end
		local etoile = Outils.Boule(base, m, "Etoile", 1.8 * k, v(0, 18.8, 0), RGB(255, 220, 90), Enum.Material.Neon)
		Outils.Lumiere(etoile, "Point", RGB(255, 220, 120), 30 * k, 2, nil, nil, false)
		-- boules et guirlandes sur la surface des étages
		local r = Random.new(25)
		for i = 1, 40 do
			local e = etages[r:NextInteger(1, #etages)]
			local f = r:NextNumber(0.15, 0.85) -- hauteur relative dans l'étage
			local rayon = e[1] * (1 - f) + 0.25
			local a = r:NextNumber(0, math.pi * 2)
			local couleur = if i % 4 == 0
				then RGB(255, 60, 60)
				elseif i % 4 == 1 then RGB(255, 210, 80)
				elseif i % 4 == 2 then RGB(90, 160, 255)
				else RGB(255, 255, 255)
			Outils.Boule(
				base,
				m,
				"Guirlande",
				(if i % 4 == 3 then 0.45 else 0.8) * k,
				v(math.cos(a) * rayon, e[3] + e[2] * f, math.sin(a) * rayon),
				couleur,
				Enum.Material.Neon
			)
		end
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2 + 0.3
			local c = if i % 2 == 0 then s.Couleur else s.Couleur2
			local taille = if i % 3 == 0 then 2.4 else 1.8
			local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(9.5 + (i % 2)) * k)
			Outils.L(cf, m, "Paquet", v(taille, taille * 0.8, taille), v(0, taille * 0.4, 0), c)
			Outils.L(
				cf,
				m,
				"Ruban",
				v(taille + 0.05, taille * 0.8 + 0.05, 0.3),
				v(0, taille * 0.4, 0),
				RGB(255, 215, 90)
			)
		end
	elseif s.Id == "halloween" then
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2
			local d = (2.4 + (i % 3) * 0.6) * k
			local c = Outils.Boule(
				base,
				m,
				"Citrouille",
				d,
				v(math.cos(a) * 7, 0, math.sin(a) * 7) + V(0, d / 2, 0),
				s.Couleur
			)
			c.Size = V(d * 1.25, d, d * 1.25)
			Outils.Cylindre(
				base,
				m,
				"Queue",
				0.6 * k,
				0.35 * k,
				v(math.cos(a) * 7, 0, math.sin(a) * 7) + V(0, d + 0.2 * k, 0),
				RGB(70, 110, 40)
			)
			Outils.Lumiere(c, "Point", RGB(255, 140, 40), 10 * k, 1.5, nil, nil, false)
		end
		local chaudron = Outils.Boule(base, m, "Chaudron", 5 * k, v(0, 2.2, 0), RGB(30, 30, 35), Enum.Material.Metal)
		local _ = chaudron
		local potion =
			Outils.Cylindre(base, m, "Potion", 0.3, 4 * k, v(0, 4.2, 0), RGB(90, 255, 120), Enum.Material.Neon)
		Outils.Lumiere(potion, "Point", RGB(120, 255, 140), 20 * k, 2, nil, nil, false)
		cone(base * CFrame.new(0, 0, 0), m, 1.6 * k, 3 * k, 6.8 * k, RGB(40, 20, 60)) -- chapeau de sorcière
	elseif s.Id == "ete" then
		for i = 1, 4 do
			local a = i / 4 * math.pi * 2
			local cf = base * CFrame.new(math.cos(a) * 6 * k, 0, math.sin(a) * 6 * k)
			Outils.Cylindre(cf, m, "Mat", 6 * k, 0.3, v(0, 3, 0), RGB(240, 240, 240))
			local c1 = if i % 2 == 0 then s.Couleur else s.Couleur2
			cone(cf, m, 3.2 * k, 1.2 * k, 5.6 * k, c1)
			Outils.L(
				cf,
				m,
				"Serviette",
				v(2.4, 0.1, 4.5),
				v(1.5, 0.05, 0),
				if i % 2 == 0 then s.Couleur2 else s.Couleur
			)
		end
	else
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			Outils.Cylindre(base, m, "Tige", 1.6 * k, 0.25, v(math.cos(a) * 6, 0.8, math.sin(a) * 6), s.Couleur2)
			Outils.Boule(
				base,
				m,
				"Fleur",
				1.1 * k,
				v(math.cos(a) * 6, 1.8, math.sin(a) * 6),
				if i % 2 == 0 then s.Couleur else RGB(255, 240, 120),
				Enum.Material.SmoothPlastic
			)
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = d.Name == "Tronc" or d.Name == "Chaudron"
			if d.Name == "Branches" or d.Name == "Guirlande" or d.Name == "Etoile" then
				d.CanCollide = false
			end
		end
	end
	local panneau = Outils.P({
		Nom = "Panneau",
		Taille = V(1, 1, 1),
		CF = base * CFrame.new(0, 3, 0),
		Transparence = 1,
		Collision = false,
		Parent = m,
	})
	Outils.Etiquette(panneau, `{s.Emoji} {s.Nom:upper()} EN VILLE`, V(0, 18 * k, 0), 220).Size =
		UDim2.fromOffset(360, 50)
end

-- le décor de la saison : grand modèle sur la Grande Place, plus petit près de la fontaine du parc
local function construireDeco(s: Saison)
	if not dossierDeco then
		return
	end
	dossierDeco:ClearAllChildren()
	local T = Lieux.HauteurTrottoir
	construireDecoEn(s, CFrame.new(-525, T, 42), 1.2)
	local parc = workspace:FindFirstChild("Point_vlog_parc", true)
	if parc and parc:IsA("BasePart") then
		construireDecoEn(s, CFrame.new(sol(parc.CFrame.Position + V(-14, 0, -20))), 0.75)
	end
end

-- Pour l'aperçu hors jeu et le panneau de test : construit le décor d'une saison et un scoop
function Evenements.Apercu(saisonId: string, scoopId: string, pos: Vector3, dossier: Instance)
	dossierDeco = Outils.Dossier("DecoSaison", dossier)
	dossierScoop = Outils.Modele("Scoop", dossier)
	for _, s in SAISONS do
		if s.Id == saisonId then
			construireDeco(s)
		end
	end
	for _, x in SCOOPS do
		if x.Id == scoopId then
			construireScoop({ Scoop = x, Debut = 10, Fin = 13, Pos = pos, Lieu = "" })
		end
	end
end

-- ======================================================================== affichage (appelé à chaque état)

function Evenements.Afficher(joueur: Player, p: Partie)
	-- scoop
	local sj = Evenements.ScoopDuJour(p)
	local actif = sj ~= nil and p.Heure >= sj.Debut and p.Heure < sj.Fin and p.Scoop.Jour ~= p.Jour
	local cle = if actif and sj then `{p.Jour}-{sj.Scoop.Id}` else ""
	if cle ~= scoopAffiche then
		scoopAffiche = cle
		if dossierScoop then
			dossierScoop:ClearAllChildren()
		end
		if actif and sj then
			construireScoop(sj)
			if alertes[joueur] ~= p.Jour then
				alertes[joueur] = p.Jour
				ctx.Notifier(
					joueur,
					`📣 Alerte quartier : {sj.Scoop.Alerte} {sj.Lieu} ! Va filmer avant {sj.Fin} h (suis la colonne de lumière).`,
					"defi"
				)
			end
		end
	end
	-- saison
	local s = preparerSaison(p)
	local cleDeco = if s then s.Id else ""
	if cleDeco ~= decoAffichee then
		decoAffichee = cleDeco
		if s then
			construireDeco(s)
		elseif dossierDeco then
			dossierDeco:ClearAllChildren()
		end
	end
	local cleObjets = if s then `{p.Jour}-{s.Id}` else ""
	if cleObjets ~= objetsAffiches and dossierObjets then
		objetsAffiches = cleObjets
		dossierObjets:ClearAllChildren()
		if s then
			local pris = if p.Stats["s_jour"] == p.Jour then p.Stats["s_pris"] or 0 else 0
			local points = pointsVille()
			local r = Random.new(p.Jour * 31 + 7)
			for i = 1, 10 do
				if bit32.band(pris, bit32.lshift(1, i - 1)) == 0 then
					local centre = points[r:NextInteger(1, #points)]
					local a = r:NextNumber(0, math.pi * 2)
					local d = r:NextNumber(8, 22)
					construireObjet(s, centre + V(math.cos(a) * d, 0, math.sin(a) * d), i, joueur)
				else
					r:NextInteger(1, #points)
					r:NextNumber()
					r:NextNumber()
				end
			end
		end
	end
end

-- ======================================================================== DÉFIS DE CRÉATEURS (idée 29)

local function cibleEtoiles(p: Partie): number
	return math.clamp(3 + math.floor(niveau(p) / 3) * 0.5, 3, 4.5)
end

local function proposerDefi(joueur: Player, p: Partie)
	local d = p.DefisCrea
	if p.DefiCrea.Id ~= "" or p.Jour < 4 or p.Jour < d.Prochain then
		return
	end
	local r = Random.new(p.Jour * 104729 + p.NombreVideos)
	local liste = Createurs.Liste
	local c = liste[r:NextInteger(1, #liste)]
	local etoiles = cibleEtoiles(p)
	if c.Rival then
		etoiles = math.min(5, etoiles + 0.5)
	end
	local prime = math.floor((150 + niveau(p) * 120) * (if c.Rival then 1.5 else 1))
	p.DefiCrea = {
		Id = `{c.Id}-{p.Jour}`,
		Createur = c.Id,
		Format = c.Niche,
		Etoiles = etoiles,
		Fin = p.Jour + 2,
		Prime = prime,
	}
	local f = Formats.Obtenir(c.Niche)
	local nomF = if f then `{f.Emoji} {f.Nom}` else c.Niche
	local texte = if c.Rival
		then `« Je te défie : un(e) {nomF} d'au moins {etoiles} ★ d'ici 2 jours. Tu vas te ridiculiser 😏 »`
		else `« Petit défi entre créateurs ? Fais un(e) {nomF} d'au moins {etoiles} ★ d'ici 2 jours, et je la partage à mes abonnés ! »`
	ctx.Message(p, c.Nom, texte)
	ctx.Notifier(
		joueur,
		`💬 {c.Nom} te lance un défi : {nomF} ≥ {etoiles} ★ (prime {nombre(prime)} €)`,
		"defi"
	)
end

local function verifierDefi(joueur: Player, p: Partie, formatId: string, etoiles: number, lignes: { string }): number
	local d = p.DefiCrea
	if d.Id == "" or formatId ~= d.Format then
		return 1
	end
	local c = Createurs.Obtenir(d.Createur)
	if not c then
		return 1
	end
	if etoiles < d.Etoiles then
		table.insert(lignes, `💬 Défi de {c.Nom} : il fallait {d.Etoiles} ★, essaie encore !`)
		return 1
	end
	gagner(p, d.Prime, `Défi relevé pour {c.Nom}`)
	p.DefisCrea.Faits += 1
	p.DefisCrea.Prochain = p.Jour + 2
	local lien = p.Createurs[c.Id]
	if lien then
		lien.Affinite = math.min(10, lien.Affinite + 2)
	end
	p.DefiCrea = { Id = "", Createur = "", Format = "", Etoiles = 0, Fin = 0, Prime = 0 }
	ctx.Compter(joueur, p, "defiscrea")
	ctx.Message(
		p,
		c.Nom,
		if c.Rival
			then "« … Bon. OK. C'était pas mal. Mais la prochaine fois je gagne. »"
			else "« Défi relevé ! Je partage ta vidéo à tout le monde 🙌 »"
	)
	table.insert(
		lignes,
		`🏅 Défi de {c.Nom} relevé : +{nombre(d.Prime)} €, il/elle partage ta vidéo (vues ×1,25)`
	)
	return 1.25
end

-- ======================================================================== branchements Studio et Partie

-- Appelé à la publication : multiplicateurs de vues et de buzz, préfixe du titre
function Evenements.Video(
	joueur: Player,
	p: Partie,
	formatId: string,
	etoiles: number,
	lignes: { string }
): { Vues: number, Buzz: number, Prefixe: string, Exclu: boolean }
	local res = { Vues = 1, Buzz = 1, Prefixe = "", Exclu = false }
	-- scoop
	if p.Scoop.Jour == p.Jour and not p.Scoop.Utilise then
		p.Scoop.Utilise = true
		local s: Scoop? = nil
		for _, x in SCOOPS do
			if x.Id == p.Scoop.Nom then
				s = x
			end
		end
		local m = 1.3 + 0.5 * p.Scoop.Qualite
		if s and table.find(s.Formats, formatId) then
			m += 0.3
		end
		res.Vues *= m
		res.Buzz *= 2
		res.Prefixe = "EXCLU · "
		res.Exclu = true
		table.insert(
			lignes,
			`🎥 EXCLU {if s then s.Emoji .. " " .. s.Nom else ""} : vues ×{string.format("%.1f", m):gsub("%.", ",")}, buzz ×2`
		)
	end
	-- saison
	local s = preparerSaison(p)
	if s and table.find(s.Formats, formatId) then
		res.Vues *= 1.3
		table.insert(lignes, `{s.Emoji} Spécial {s.Nom} : vues ×1,3`)
		local q = p.Saison
		if not q.Finie then
			if q.Etape == 1 then
				q.Compte += 1
				if q.Compte >= 3 then
					avancerSaison(joueur, p, s)
				end
			elseif q.Etape == 3 and etoiles >= 4 then
				avancerSaison(joueur, p, s)
			end
		end
	end
	-- haters : la vidéo « je lis vos commentaires méchants » (idée 36)
	if p.Stats.bonus_haters == 1 then
		p.Stats.bonus_haters = 0
		res.Vues *= 1.4
		table.insert(lignes, "😤 Tu réponds aux haters dans la vidéo : vues ×1,4")
	end
	-- réputation : image de la chaîne en ville (0,9 à 1,1)
	local rep = 0.9 + p.Reputation / 100 * 0.2
	res.Vues *= rep
	if p.Reputation >= 80 then
		table.insert(lignes, `🌟 Excellente réputation ({p.Reputation}) : vues ×{string.format("%.2f", rep)}`)
	elseif p.Reputation < 40 then
		table.insert(lignes, `🗞 Réputation abîmée ({p.Reputation}) : vues ×{string.format("%.2f", rep)}`)
	end
	-- défi de créateur
	res.Vues *= verifierDefi(joueur, p, formatId, etoiles, lignes)
	return res
end

-- Historique pour l'appli Statistiques
function Evenements.ApresPublication(_joueur: Player, p: Partie, v: Donnees.Video)
	table.insert(p.Historique, {
		N = v.Num or p.NombreVideos,
		T = v.Titre,
		F = v.Format,
		E = v.Etoiles,
		V = 0,
		H = v.Heure or 12,
		R = v.Retention or 0.5,
		C = v.CTR or 5,
		J = v.Jour,
		B = v.Buzz,
	})
	while #p.Historique > 40 do
		table.remove(p.Historique, 1)
	end
end

-- La nuit : les vues de chaque vidéo sont reportées dans l'historique
function Evenements.NoterVues(p: Partie, v: Donnees.Video)
	if not v.Num then
		return
	end
	for i = #p.Historique, 1, -1 do
		local h = p.Historique[i]
		if h.N == v.Num then
			h.V = v.VuesTotales
			h.B = v.Buzz
			return
		end
	end
end

function Evenements.Matin(joueur: Player, p: Partie)
	local d = p.DefiCrea
	if d.Id ~= "" and p.Jour > d.Fin then
		local c = Createurs.Obtenir(d.Createur)
		p.DefisCrea.Rates += 1
		p.DefisCrea.Prochain = p.Jour + 1
		p.DefiCrea = { Id = "", Createur = "", Format = "", Etoiles = 0, Fin = 0, Prime = 0 }
		if c then
			ctx.Message(
				p,
				c.Nom,
				if c.Rival
					then "« Temps écoulé. Je le savais 😂 Mes abonnés ont bien rigolé. »"
					else "« Pas de souci pour le défi, ce sera pour la prochaine fois ! »"
			)
			if c.Rival then
				p.Reputation = math.max(0, p.Reputation - 3)
			end
		end
	end
	proposerDefi(joueur, p)
end

function Evenements.EtatClient(p: Partie): any
	local sj = Evenements.ScoopDuJour(p)
	local s = preparerSaison(p)
	local d = p.DefiCrea
	local c = if d.Id ~= "" then Createurs.Obtenir(d.Createur) else nil
	local f = if d.Id ~= "" then Formats.Obtenir(d.Format) else nil
	local scoopsFilmes = 0
	for _ in p.ScoopsVus do
		scoopsFilmes += 1
	end
	return {
		Scoop = if sj
			then {
				Nom = sj.Scoop.Nom,
				Emoji = sj.Scoop.Emoji,
				Debut = sj.Debut,
				Fin = sj.Fin,
				Lieu = sj.Lieu,
				Filme = p.Scoop.Jour == p.Jour,
				Utilise = p.Scoop.Jour == p.Jour and p.Scoop.Utilise,
			}
			else nil,
		ScoopsFilmes = scoopsFilmes,
		ScoopsTotal = #SCOOPS,
		Saison = if s
			then {
				Nom = s.Nom,
				Emoji = s.Emoji,
				Etapes = s.Etapes,
				Etape = p.Saison.Etape,
				Compte = p.Saison.Compte,
				Finie = p.Saison.Finie,
				Formats = s.Formats,
				Objet = s.ObjetEmoji,
				Souvenir = s.Souvenir,
				Recompense = recompenseSaison(p),
				Couleur = s.Couleur,
			}
			else nil,
		Souvenirs = p.Saisons,
		Defi = if c and f
			then {
				Createur = c.Nom,
				Format = `{f.Emoji} {f.Nom}`,
				Etoiles = d.Etoiles,
				Reste = d.Fin - p.Jour,
				Prime = d.Prime,
				Rival = c.Rival == true,
			}
			else nil,
		DefisFaits = p.DefisCrea.Faits,
		DefisRates = p.DefisCrea.Rates,
	}
end

function Evenements.Initialiser(contexte: Contexte)
	ctx = contexte
	local racine = workspace:FindFirstChild("Evenements") or Outils.Dossier("Evenements", workspace)
	dossierScoop = Outils.Modele("Scoop", racine)
	dossierObjets = Outils.Dossier("ObjetsSaison", racine)
	dossierDeco = Outils.Dossier("DecoSaison", racine)
	game:GetService("Players").PlayerRemoving:Connect(function(joueur)
		alertes[joueur] = nil
	end)
end

return Evenements
