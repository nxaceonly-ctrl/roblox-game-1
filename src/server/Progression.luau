--!strict
-- Lot 4 : la maison et la progression.
-- Déco libre, thèmes de setup, pièces à débloquer, toit-terrasse et villa, matériel qui s'use,
-- arbre de compétences, garde-robe, trophées, employés, note de la maison et room tour.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maison = require(ReplicatedStorage.Shared.Maison)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Donnees = require(script.Parent.Donnees)
local Monde = require(script.Parent.Monde)
local Maisons = require(script.Parent.Monde.Maisons)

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
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	Banque: (p: Partie, libelle: string, montant: number) -> (),
	Habiller: (joueur: Player, p: Partie) -> (),
	Manger: (p: Partie, faim: number) -> (),
	Teleporter: (joueur: Player, cf: CFrame) -> (),
}

local Progression = {}
local ctx: Contexte

local function niveau(p: Partie): number
	return Niveaux.Pour(p.Abonnes).Numero
end

local function premiereFois(p: Partie, cle: string): boolean
	if p.Journee[cle] then
		return false
	end
	p.Journee[cle] = true
	return true
end

local function payer(joueur: Player, p: Partie, prix: number, libelle: string): boolean
	if p.Argent < prix then
		ctx.Notifier(joueur, `Pas assez d'argent : il manque {prix - p.Argent} €.`, "erreur")
		return false
	end
	p.Argent -= prix
	ctx.Banque(p, libelle, -prix)
	return true
end

local function a(p: Partie, competence: string): boolean
	return p.Competences[competence] == true
end
Progression.A = a

local function employe(p: Partie, id: string): boolean
	return table.find(p.Employes, id) ~= nil
end
Progression.Employe = employe

-- ---------------------------------------------------------------- maison : affichage

function Progression.Afficher(p: Partie)
	Monde.ReglerMaison({
		Logement = p.Logement,
		Logements = p.Logements,
		Pieces = p.Pieces,
		Deco = p.Deco,
		Theme = p.Theme,
		Trophees = p.Trophees,
	})
end

local function nouveaute(p: Partie)
	p.Nouveautes += 1
end

-- ---------------------------------------------------------------- note de la maison

function Progression.Note(p: Partie): (number, { string })
	local details = {}
	local style = math.min(30, Catalogue.Style(p.Possedes) * 3)
	table.insert(details, `🛋 Meubles : {style}/30`)
	local theme = if p.Theme == "luxe" then 15 elseif p.Theme ~= "neon" then 10 else 0
	table.insert(details, `🎨 Thème du setup : {theme}/15`)
	local pieces = 0
	for _, id in p.Pieces do
		if id == "studio" or id == "montage" then
			pieces += 7
		end
	end
	table.insert(details, `🚪 Pièces : {pieces}/14`)
	local logement = (if table.find(p.Logements, "toit") then 8 else 0)
		+ (if table.find(p.Logements, "villa") then 15 else 0)
	table.insert(details, `🏠 Logements : {logement}/23`)
	local trophees = math.min(12, #p.Trophees * 3)
	table.insert(details, `🏆 Trophées : {trophees}/12`)
	local nDeco = 0
	for _ in p.Deco do
		nDeco += 1
	end
	local deco = math.min(6, nDeco * 2)
	table.insert(details, `✨ Déco perso : {deco}/6`)
	local total = math.clamp(style + theme + pieces + logement + trophees + deco, 0, 100)
	return total, details
end

-- ---------------------------------------------------------------- matériel : usure

function Progression.GammeEffective(p: Partie, categorie: string, gamme: number): number
	if (p.Usure[categorie] or 0) >= Maison.Usure.Panne then
		return math.max(0, gamme - 1)
	end
	return gamme
end

local function user(joueur: Player, p: Partie, formatId: string, lieu: string)
	local mult = if employe(p, "hugo") then 0.6 else 1
	local maison = lieu == "bureau" or lieu == "studio"
	for _, cat in Maison.Usure.Categories do
		if Catalogue.MeilleureGamme(p.Possedes, cat) > 0 then
			local utilise = cat == "Camera" or cat == "Micro" or (cat == "Ordinateur") or maison
			if utilise then
				local avant = p.Usure[cat] or 0
				local apres = math.min(100, avant + (Maison.Usure.ParVideo[cat] or 4) * mult)
				p.Usure[cat] = apres
				if avant < Maison.Usure.Panne and apres >= Maison.Usure.Panne then
					ctx.Notifier(
						joueur,
						`🔧 {Catalogue.NomsCategories[cat] or cat} en panne ! Il compte une gamme en dessous. Répare-le (appli 🔧).`,
						"erreur"
					)
				elseif avant < Maison.Usure.Fatigue and apres >= Maison.Usure.Fatigue then
					ctx.Notifier(
						joueur,
						`⚠ {Catalogue.NomsCategories[cat] or cat} fatigué : risque de panne en plein tournage. Fais l'entretien.`,
						"info"
					)
				end
			end
		end
	end
	if formatId == "" then
		return
	end
end

local function prixReparation(p: Partie, cat: string): number
	local objet = Catalogue.Installe(p.Possedes, cat)
	local prix = if objet then objet.Prix else 50
	return math.max(15, math.floor(prix * 0.12 * (p.Usure[cat] or 0) / 100))
end
Progression.PrixReparation = prixReparation

-- ---------------------------------------------------------------- compétences

function Progression.Points(p: Partie): number
	return (niveau(p) - 1) + math.floor(p.NombreVideos / 10) + #p.Trophees - p.PointsDepenses
end

-- ---------------------------------------------------------------- tournage : effets de la maison

-- Au lancement : facilité des mini-jeux, énergie, heures de montage, monteuse
function Progression.Lancement(p: Partie): {
	Facilite: number,
	MultEnergie: number,
	MoinsMontage: number,
	Ordinateur: number,
	Monteuse: boolean,
}
	local facilite = 0
	if a(p, "aisance") then
		facilite += 0.15
	end
	if employe(p, "hugo") then
		facilite += 0.1
	end
	local moins = 0
	local ordinateur = 0
	if a(p, "raccourcis") then
		moins += 1
	end
	if table.find(p.Pieces, "montage") then
		moins += 1
		ordinateur += 1
	end
	return {
		Facilite = facilite,
		MultEnergie = if a(p, "endurance") then 0.8 else 1,
		MoinsMontage = moins,
		Ordinateur = ordinateur,
		Monteuse = employe(p, "lea"),
	}
end

-- Pendant la publication : étoiles en plus (ou en moins) venant de la maison et du perso
function Progression.Effet(
	joueur: Player,
	p: Partie,
	formatId: string,
	lieu: string,
	tournage: number
): (number, { string })
	local bonus = 0
	local lignes = {}
	local maison = lieu == "bureau" or lieu == "studio"
	-- thème du setup
	if maison and Maison.ThemeAide(p.Theme, formatId) then
		local t = Maison.Theme(p.Theme)
		bonus += 0.25
		table.insert(lignes, `{t.Emoji} Thème « {t.Nom} » parfait pour ce format : +0,25 étoile`)
	end
	-- studio fond vert
	if lieu == "studio" then
		if table.find({ "tuto", "reaction", "unboxing", "asmr", "short" }, formatId) then
			bonus += 0.5
			table.insert(lignes, "🟩 Studio fond vert : image de pro, +0,5 étoile")
		else
			bonus += 0.25
			table.insert(lignes, "🟩 Studio fond vert : +0,25 étoile")
		end
	end
	-- trophées en arrière-plan
	if lieu == "bureau" then
		local n = 0
		for _, id in p.Trophees do
			if id ~= "diplome" then
				n += 1
			end
		end
		if n > 0 then
			bonus += 0.1 * n
			table.insert(lignes, `🏆 Tes trophées en arrière-plan : +{n * 0.1} étoile`)
		end
	end
	-- compétences
	if a(p, "impro") and tournage >= 0.8 then
		bonus += 0.5
		table.insert(lignes, "🎥 Roi de l'impro : +0,5 étoile")
	end
	if a(p, "rythme") then
		bonus += 0.25
		table.insert(lignes, "🎞 Sens du rythme : +0,25 étoile")
	end
	-- tenue et accessoires
	local look = {}
	local formatsTenue = Maison.TenuesFormats[p.Tenue]
	if formatsTenue and table.find(formatsTenue, formatId) then
		bonus += 0.15
		table.insert(look, "la tenue")
	end
	for _, id in p.Portes do
		local acc = Maison.Accessoire(id)
		if acc and (table.find(acc.Formats, formatId) or table.find(acc.Formats, "*")) then
			bonus += 0.1
			table.insert(look, acc.Nom:lower())
		end
	end
	if #look > 0 then
		table.insert(lignes, `👕 Le look colle au format ({table.concat(look, ", ")})`)
	end
	if table.find(p.Pieces, "dressing") then
		bonus += 0.1
	end
	-- toujours la même tenue ?
	local cle = p.Tenue .. "|" .. table.concat(p.Portes, ",")
	if p.Look.Cle == cle and p.Look.Jour ~= p.Jour then
		p.Look.Jours += 1
		p.Look.Jour = p.Jour
	elseif p.Look.Cle ~= cle then
		p.Look = { Cle = cle, Jours = 1, Jour = p.Jour }
	end
	if p.Look.Jours >= 4 then
		bonus -= 0.15
		table.insert(lignes, "🙄 « Il porte toujours la même chose ? » Change de look : -0,15 étoile")
	end
	-- matériel fatigué : panne possible en plein tournage
	for _, cat in Maison.Usure.Categories do
		local u = p.Usure[cat] or 0
		if u >= Maison.Usure.Fatigue and u < Maison.Usure.Panne and math.random() < 0.25 then
			bonus -= 0.5
			table.insert(
				lignes,
				`💥 {Catalogue.NomsCategories[cat] or cat} a planté en plein tournage : -0,5 étoile`
			)
			break
		end
	end
	-- room tour : la note de la maison fait tout
	if formatId == "roomtour" then
		local note = Progression.Note(p)
		local b = note / 100 * 1.5
		local neuf = p.Nouveautes > 0 or p.RoomTour.Jour == 0
		if not neuf then
			b *= 0.4
		end
		bonus += b
		table.insert(
			lignes,
			`🏠 Note de la maison {note}/100 : +{math.floor(b * 100) / 100} étoile{if neuf
				then " (du nouveau à montrer !)"
				else " (rien de nouveau depuis le dernier)"}`
		)
		p.RoomTour = { Jour = p.Jour, Note = note }
		p.Nouveautes = 0
	end
	user(joueur, p, formatId, lieu)
	return bonus, lignes
end

function Progression.MultAbonnes(p: Partie): number
	return (if a(p, "presence") then 1.1 else 1) * (if a(p, "showman") then 1.1 else 1)
end

function Progression.BonusCTR(p: Partie): number
	return if a(p, "oeil") then 1 else 0
end

function Progression.RemiseMagasin(p: Partie): number
	return if a(p, "negociation") then 0.9 else 1
end

-- Plans de caméra pour le tournage au bureau (selon le logement) et au studio
function Progression.Plans(p: Partie, lieu: string): ({ Vector3 }?, { Vector3 }?)
	if lieu == "studio" then
		return Maisons.PlanStudio(), nil
	end
	if lieu ~= "bureau" then
		return nil, nil
	end
	local R = Maisons.Repere(p.Logement).Bureau
	local function B(x: number, y: number, z: number): Vector3
		return R * Vector3.new(x, y, z)
	end
	return { B(1.2, 5.3, 0.4), B(0, 5.6, 3.7) }, { B(1.6, 7.4, 6.8), B(0, 5, -1.2) }
end

-- Repère du lit (cinématique de la nuit, se coucher, se lever)
function Progression.Lit(p: Partie): CFrame
	return Maisons.Repere(p.Logement).Lit
end

function Progression.Placer(joueur: Player, lieu: string)
	if lieu == "studio" then
		ctx.Teleporter(joueur, Maisons.MarqueStudio())
	end
end

-- ---------------------------------------------------------------- nuit et matin

-- La nuit : salaires, trophées en route. Renvoie le total des salaires payés.
function Progression.Nuit(joueur: Player, p: Partie): number
	local total = 0
	local partis = {}
	for _, id in table.clone(p.Employes) do
		local e = Maison.Employe(id)
		if e then
			if p.Argent >= e.Salaire then
				p.Argent -= e.Salaire
				total += e.Salaire
				ctx.Banque(p, `Salaire de {e.Nom}`, -e.Salaire)
			else
				table.remove(p.Employes, table.find(p.Employes, id) :: number)
				table.insert(partis, e.Nom)
			end
		end
	end
	if #partis > 0 then
		task.delay(
			6,
			ctx.Notifier,
			joueur,
			`😞 Pas de quoi payer : {table.concat(partis, ", ")} a démissionné.`,
			"erreur"
		)
	end
	for _, t in Maison.Trophees do
		if p.Abonnes >= t.Seuil and not table.find(p.Trophees, t.Id) and not table.find(p.TropheesEnRoute, t.Id) then
			table.insert(p.TropheesEnRoute, t.Id)
		end
	end
	return total
end

-- Après le réveil : livraison des trophées (cinématique) et point du manager
function Progression.ApresReveil(joueur: Player, p: Partie)
	for _, id in table.clone(p.TropheesEnRoute) do
		local t: Maison.Trophee? = nil
		for _, x in Maison.Trophees do
			if x.Id == id then
				t = x
			end
		end
		if t then
			ctx.SetOccupe(joueur, true)
			ctx.Scene(
				joueur,
				"Trophee",
				{ Id = t.Id, Nom = t.Nom, Couleur = t.Couleur, Recompense = t.Recompense, Seuil = t.Seuil }
			)
			task.wait(7)
			ctx.SetOccupe(joueur, false)
			table.insert(p.Trophees, t.Id)
			if t.Id == "argent" then
				p.Confiance = math.min(100, p.Confiance + 5)
			elseif t.Id == "or" then
				p.Confiance = math.min(100, p.Confiance + 10)
				if not table.find(p.Accessoires, "couronne") then
					table.insert(p.Accessoires, "couronne")
				end
			end
			nouveaute(p)
		end
	end
	if #p.TropheesEnRoute > 0 then
		p.TropheesEnRoute = {}
		Progression.Afficher(p)
		ctx.Notifier(joueur, "🏆 Ton trophée est accroché au mur, derrière ton bureau !", "quete")
		ctx.EnvoyerEtat(joueur)
	end
	if employe(p, "sam") then
		local pire, valeur = "", 0
		for cat, u in p.Usure do
			if u > valeur then
				pire, valeur = cat, u
			end
		end
		local conseil = if valeur >= Maison.Usure.Fatigue
			then `Ton matériel fatigue ({Catalogue.NomsCategories[pire] or pire} à {math.floor(valeur)} %), fais l'entretien.`
			elseif Progression.Points(p) > 0 then `Tu as {Progression.Points(p)} point(s) de compétence à dépenser !`
			else "Tout roule. Une vidéo dans un format en tendance aujourd'hui ?"
		ctx.Dialogue(joueur, "Sam, ton manager", `Point du matin : {conseil}`)
	end
end

-- ---------------------------------------------------------------- lieux et points d'activité

local function acheterLogement(joueur: Player, p: Partie, id: string)
	local l = Maison.Logement(id)
	if not l or table.find(p.Logements, id) then
		return
	end
	if niveau(p) < l.Niveau then
		ctx.Notifier(joueur, `{l.Nom} : il faut être {Niveaux.Nom(l.Niveau)}.`, "erreur")
		return
	end
	local i = ctx.Choix(
		joueur,
		`{l.Emoji} {l.Nom}`,
		`{l.Description}\n\nPrix : {l.Prix} €. Tu as {p.Argent} €.`,
		{ `Acheter ({l.Prix} €)`, "Pas maintenant" },
		{ p.Argent < l.Prix, false }
	)
	if i ~= 1 or not payer(joueur, p, l.Prix, `Achat : {l.Nom}`) then
		return
	end
	table.insert(p.Logements, id)
	if id == "villa" then
		p.Logement = "villa"
		for _, piece in { "sport", "dressing" } do
			if not table.find(p.Pieces, piece) then
				table.insert(p.Pieces, piece)
			end
		end
	end
	nouveaute(p)
	Progression.Afficher(p)
	ctx.Compter(joueur, p, "maison")
	ctx.Scene(joueur, "NouvelleMaison", { Id = id, Nom = l.Nom })
	ctx.Notifier(
		joueur,
		if id == "villa"
			then "🏰 Bienvenue chez toi ! Ton setup et ton lit ont déménagé à la villa. (Le loft reste à toi.)"
			else "🌇 Le toit est à toi ! Prends l'ascenseur près de la porte du loft.",
		"quete"
	)
	ctx.EnvoyerEtat(joueur)
end
Progression.AcheterLogement = acheterLogement

local function construirePiece(joueur: Player, p: Partie, id: string)
	local piece = Maison.Piece(id)
	if not piece or piece.Prix <= 0 or table.find(p.Pieces, id) then
		return
	end
	if not table.find(p.Logements, piece.Logement) then
		local l = Maison.Logement(piece.Logement)
		ctx.Notifier(joueur, `Il faut d'abord : {if l then l.Nom else piece.Logement}.`, "erreur")
		return
	end
	if niveau(p) < piece.Niveau then
		ctx.Notifier(joueur, `Il faut être {Niveaux.Nom(piece.Niveau)}.`, "erreur")
		return
	end
	if not payer(joueur, p, piece.Prix, `Travaux : {piece.Nom}`) then
		return
	end
	table.insert(p.Pieces, id)
	nouveaute(p)
	Progression.Afficher(p)
	ctx.Scene(joueur, "Travaux", { Nom = piece.Nom })
	ctx.Notifier(joueur, `🔨 Travaux finis : {piece.Nom} !`, "quete")
	ctx.EnvoyerEtat(joueur)
end

function Progression.Declencher(joueur: Player, id: string): boolean
	local p = ctx.Partie(joueur)
	if not p then
		return true
	end
	if ctx.Occupe(joueur) then
		return true
	end
	if id == "ascenseur_haut" then
		if not table.find(p.Logements, "toit") then
			local l = Maison.Logement("toit") :: Maison.Logement
			if niveau(p) < l.Niveau then
				ctx.Notifier(
					joueur,
					`🔒 Le toit de l'immeuble est privé. (Achetable dès {Niveaux.Nom(l.Niveau)}.)`,
					"info"
				)
			else
				acheterLogement(joueur, p, "toit")
			end
			return true
		end
		ctx.Scene(joueur, "Ascenseur", {})
		task.wait(0.9)
		ctx.Teleporter(joueur, CFrame.new(0, 48.5, -46) * CFrame.Angles(0, math.rad(180), 0))
	elseif id == "ascenseur_bas" then
		ctx.Scene(joueur, "Ascenseur", {})
		task.wait(0.9)
		ctx.Teleporter(joueur, CFrame.new(Lieux.A(-3.5, 3, 10)))
	elseif id == "jacuzzi" then
		if not premiereFois(p, "jacuzzi") then
			ctx.Notifier(joueur, "Tu as déjà fait trempette aujourd'hui.", "info")
			return true
		end
		if not ctx.Depenser(joueur, p, 1, 0) then
			return true
		end
		ctx.Avancer(joueur, p, 1, 0)
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 20)
		p.Hygiene = math.min(100, p.Hygiene + 15)
		p.Inspiration = math.min(6, p.Inspiration + 1)
		ctx.Notifier(joueur, "🛁 Jacuzzi avec vue sur la ville : +20 énergie, +1 inspiration.", "argent")
	elseif id == "barbecue" then
		if not ctx.Depenser(joueur, p, 1, 0) or not payer(joueur, p, 6, "Courses barbecue") then
			return true
		end
		ctx.Avancer(joueur, p, 1, 0)
		ctx.Manger(p, 45)
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 10)
		if premiereFois(p, "barbecue") then
			p.Inspiration = math.min(6, p.Inspiration + 1)
		end
		ctx.Notifier(joueur, "🍖 Barbecue sur le toit : faim +45, énergie +10.", "argent")
	elseif id == "salle_montage" then
		local meilleure = nil
		for _, v in p.Videos do
			if v.Age >= 1 and not v.Remaster and (meilleure == nil or v.VuesJour1 > meilleure.VuesJour1) then
				meilleure = v
			end
		end
		if not meilleure then
			ctx.Notifier(joueur, "Aucune vidéo à remasteriser (il faut une vidéo d'au moins un jour).", "info")
			return true
		end
		if not ctx.Depenser(joueur, p, 1, 10) then
			return true
		end
		ctx.Avancer(joueur, p, 1, 10)
		meilleure.Remaster = true
		ctx.Notifier(
			joueur,
			`🎞 « {meilleure.Titre} » remasterisée : +30 % de vues les prochaines nuits.`,
			"quete"
		)
	elseif id == "garde_robe" then
		ctx.Scene(joueur, "GardeRobe", Progression.EtatGardeRobe(p))
	elseif id == "villa_sport" then
		if p.Logement ~= "villa" and not table.find(p.Logements, "villa") then
			return true
		end
		if not ctx.Depenser(joueur, p, 1, 15) then
			return true
		end
		ctx.Avancer(joueur, p, 1, 15)
		if premiereFois(p, "sport_villa") and p.Forme < 15 then
			p.Forme += 1
			ctx.Notifier(joueur, `🏋 Séance à la maison : forme {p.Forme} (énergie max +2).`, "argent")
		else
			ctx.Notifier(joueur, "🏋 Bonne séance ! (la forme ne monte qu'une fois par jour)", "info")
		end
		ctx.Compter(joueur, p, "sport")
	elseif id == "villa_piscine" then
		if not table.find(p.Logements, "villa") then
			ctx.Notifier(joueur, "C'est la piscine de la villa à vendre…", "info")
			return true
		end
		if premiereFois(p, "piscine") then
			p.Hygiene = math.min(100, p.Hygiene + 20)
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 10)
			ctx.Notifier(joueur, "🏊 Plouf ! Hygiène +20, énergie +10.", "argent")
		else
			ctx.Notifier(joueur, "🏊 Encore quelques longueurs…", "info")
		end
	elseif id == "villa_vente" then
		if table.find(p.Logements, "villa") then
			if p.Logement ~= "villa" then
				p.Logement = "villa"
				Progression.Afficher(p)
				ctx.Notifier(joueur, "🏰 Tu t'installes à la villa (ton setup et ton lit te suivent).", "info")
			end
		else
			acheterLogement(joueur, p, "villa")
		end
	elseif id == "vlog_piscine" or id == "vlog_toit" then
		local proprio = if id == "vlog_toit" then "toit" else "villa"
		if not table.find(p.Logements, proprio) then
			ctx.Notifier(joueur, "Ce n'est pas chez toi (pas encore !).", "info")
			return true
		end
		return false
	else
		return false
	end
	ctx.EnvoyerEtat(joueur)
	return true
end

-- ---------------------------------------------------------------- garde-robe

function Progression.EtatGardeRobe(p: Partie): any
	return { Tenue = p.Tenue, Tenues = p.Tenues, Accessoires = p.Accessoires, Portes = p.Portes }
end

-- ---------------------------------------------------------------- actions du téléphone

local ACTIONS = {
	logement = true,
	demenager = true,
	piece = true,
	theme = true,
	deco = true,
	deco_reset = true,
	entretien = true,
	reparer = true,
	competence = true,
	tenue = true,
	porter = true,
	embaucher = true,
	renvoyer = true,
	vitrine = true,
	visite = true,
}
Progression.Actions = ACTIONS

local function plansVisite(p: Partie): { any }
	local l = p.Logement
	local plans: { any } = {}
	if l == "villa" then
		local R = Maisons.Repere("villa").Lit
		table.insert(plans, { De = R * Vector3.new(-6, 9, 18), Vers = R * Vector3.new(-12, 3, 4), Nom = "Le salon" })
		local B = Maisons.Repere("villa").Bureau
		table.insert(plans, { De = B * Vector3.new(-2, 7, 9), Vers = B * Vector3.new(0, 4, 0), Nom = "Le coin setup" })
		table.insert(plans, { De = R * Vector3.new(-3, 7, 7), Vers = R * Vector3.new(0, 1.5, -1), Nom = "La chambre" })
	else
		table.insert(plans, { De = Lieux.A(0, 8, 12), Vers = Lieux.A(-8, 3, 0), Nom = "Le salon" })
		table.insert(plans, { De = Lieux.A(-8, 7, -2), Vers = Lieux.A(-20, 4, -11), Nom = "Le coin setup" })
		table.insert(plans, { De = Lieux.A(12, 7, -4), Vers = Lieux.A(15, 1.5, -12), Nom = "La chambre" })
		if table.find(p.Pieces, "studio") then
			table.insert(plans, { De = Lieux.A(0, 6, -6), Vers = Lieux.A(0, 4, -14), Nom = "Le studio fond vert" })
		end
	end
	if table.find(p.Logements, "toit") then
		table.insert(
			plans,
			{ De = Vector3.new(-18, 56, -20), Vers = Vector3.new(10, 46, -40), Nom = "Le toit-terrasse" }
		)
	end
	return plans
end

-- Visite de l'appart d'un ami, en lecture seule (idée 37) : on affiche SES meubles, SA déco et SES trophées
-- le temps d'une visite guidée, puis on remet les tiens.
function Progression.VisiteAmi(joueur: Player, p: Partie, appart: any, nom: string)
	if type(appart) ~= "table" then
		return
	end
	local function liste(x: any): { string }
		local res = {}
		if type(x) == "table" then
			for _, v in x do
				if type(v) == "string" and #res < 200 then
					table.insert(res, v)
				end
			end
		end
		return res
	end
	local logement = if appart.Logement == "villa" then "villa" else "loft"
	local faux = Donnees.Completer({
		Possedes = liste(appart.Possedes),
		Pieces = liste(appart.Pieces),
		Deco = if type(appart.Deco) == "table" then appart.Deco else {},
		Theme = if type(appart.Theme) == "string" then appart.Theme else "",
		Logement = logement,
		Logements = { "loft", logement },
		Trophees = liste(appart.Trophees),
	})
	ctx.SetOccupe(joueur, true)
	Monde.AfficherAppart(faux.Possedes)
	Progression.Afficher(faux)
	local plans = plansVisite(faux)
	ctx.Scene(joueur, "Visite", { Plans = plans, Note = (Progression.Note(faux)), Chez = nom })
	task.wait(#plans * 3.2 + 1)
	Monde.AfficherAppart(p.Possedes)
	Progression.Afficher(p)
	ctx.SetOccupe(joueur, false)
end

function Progression.Action(joueur: Player, action: string, x: unknown, y: unknown)
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) then
		return
	end
	if action == "logement" and type(x) == "string" then
		acheterLogement(joueur, p, x)
		return
	elseif action == "demenager" and type(x) == "string" then
		if table.find(p.Logements, x) and (x == "loft" or x == "villa") and p.Logement ~= x then
			p.Logement = x
			Progression.Afficher(p)
			ctx.Notifier(
				joueur,
				if x == "villa" then "🏰 Retour à la villa !" else "🧱 Retour au loft, comme au bon vieux temps.",
				"info"
			)
		end
	elseif action == "piece" and type(x) == "string" then
		construirePiece(joueur, p, x)
		return
	elseif action == "theme" and type(x) == "string" then
		local t = Maison.Theme(x)
		if t.Id ~= x then
			return
		end
		if not table.find(p.Themes, x) then
			if t.Exclusif then
				ctx.Notifier(
					joueur,
					if t.Boutique
						then "🛒 Ce thème est dans la boutique (onglet Style)."
						else "🎁 Ce thème se gagne avec les défis de la semaine.",
					"erreur"
				)
				return
			end
			if niveau(p) < t.Niveau then
				ctx.Notifier(joueur, `Thème « {t.Nom} » : il faut être {Niveaux.Nom(t.Niveau)}.`, "erreur")
				return
			end
			if not payer(joueur, p, t.Prix, `Thème de setup : {t.Nom}`) then
				return
			end
			table.insert(p.Themes, x)
		end
		p.Theme = x
		nouveaute(p)
		Progression.Afficher(p)
		ctx.Notifier(joueur, `{t.Emoji} Nouveau thème : {t.Nom} !`, "achat")
	elseif action == "deco" and type(x) == "string" and type(y) == "table" then
		local objet = Catalogue.Obtenir(x)
		if not objet or objet.Categorie ~= "Meuble" or not table.find(p.Possedes, x) then
			return
		end
		local d = y :: any
		local px, pz, r = tonumber(d.X), tonumber(d.Z), tonumber(d.R)
		if not px or not pz or not r then
			return
		end
		-- dans le loft, loin des murs
		px = math.clamp(math.floor(px * 2 + 0.5) / 2, -21.5, 21.5)
		pz = math.clamp(math.floor(pz * 2 + 0.5) / 2, -14.5, 14.5)
		r = (math.floor(r / 45 + 0.5) * 45) % 360
		local premier = p.Deco[x] == nil
		p.Deco[x] = { X = px, Z = pz, R = r }
		if premier then
			nouveaute(p)
		end
		Progression.Afficher(p)
	elseif action == "deco_reset" and type(x) == "string" then
		p.Deco[x] = nil
		Progression.Afficher(p)
	elseif action == "entretien" then
		if not ctx.Depenser(joueur, p, 1, 5) or not payer(joueur, p, 20, "Pièces et produits d'entretien") then
			return
		end
		ctx.Avancer(joueur, p, 1, 5)
		for cat, u in p.Usure do
			p.Usure[cat] = math.max(0, u - 40)
		end
		ctx.Notifier(joueur, "🧽 Entretien fait : -40 % d'usure sur tout le matériel.", "argent")
	elseif action == "reparer" and type(x) == "string" then
		local u = p.Usure[x] or 0
		if u <= 0 then
			return
		end
		local prix = prixReparation(p, x)
		if not payer(joueur, p, prix, `Réparation : {Catalogue.NomsCategories[x] or x}`) then
			return
		end
		p.Usure[x] = 0
		ctx.Notifier(
			joueur,
			`🔧 Le réparateur est passé : {Catalogue.NomsCategories[x] or x} comme neuf (-{prix} €).`,
			"argent"
		)
	elseif action == "competence" and type(x) == "string" then
		local c = Maison.Competence(x)
		if not c or a(p, x) then
			return
		end
		local pre = Maison.Prerequis(c)
		if pre and not a(p, pre.Id) then
			ctx.Notifier(joueur, `Il faut d'abord « {pre.Nom} ».`, "erreur")
			return
		end
		if Progression.Points(p) < c.Cout then
			ctx.Notifier(joueur, "Pas assez de points de compétence.", "erreur")
			return
		end
		p.Competences[x] = true
		p.PointsDepenses += c.Cout
		ctx.Notifier(joueur, `✨ Compétence débloquée : {c.Nom} !`, "quete")
	elseif action == "tenue" and type(x) == "string" then
		if x == "" or table.find(p.Tenues, x) then
			p.Tenue = x
			ctx.Habiller(joueur, p)
		end
	elseif action == "porter" and type(x) == "string" then
		local acc = Maison.Accessoire(x)
		if not acc or not table.find(p.Accessoires, x) then
			return
		end
		local k = table.find(p.Portes, x)
		if k then
			table.remove(p.Portes, k)
		else
			-- un seul accessoire par place
			for i = #p.Portes, 1, -1 do
				local autre = Maison.Accessoire(p.Portes[i])
				if autre and autre.Place == acc.Place then
					table.remove(p.Portes, i)
				end
			end
			table.insert(p.Portes, x)
		end
		ctx.Habiller(joueur, p)
	elseif action == "embaucher" and type(x) == "string" then
		local e = Maison.Employe(x)
		if not e or employe(p, x) then
			return
		end
		if niveau(p) < e.Niveau then
			ctx.Notifier(
				joueur,
				`{e.Nom} ne travaille qu'avec les créateurs {Niveaux.Nom(e.Niveau)} et plus.`,
				"erreur"
			)
			return
		end
		table.insert(p.Employes, x)
		ctx.Dialogue(joueur, `{e.Nom}, {e.Role:lower()}`, `Ravi(e) de bosser avec toi ! {e.Description}`)
		ctx.Compter(joueur, p, "equipe")
	elseif action == "renvoyer" and type(x) == "string" then
		local k = table.find(p.Employes, x)
		if k then
			table.remove(p.Employes, k)
			ctx.Notifier(joueur, "Contrat terminé.", "info")
		end
	elseif action == "vitrine" then
		local note, details = Progression.Note(p)
		local trophees = {}
		for _, id in p.Trophees do
			for _, t in Maison.Trophees do
				if t.Id == id then
					table.insert(trophees, t.Nom)
				end
			end
		end
		local logement = Maison.Logement(p.Logement)
		ctx.Scene(joueur, "Vitrine", {
			Nom = joueur.DisplayName,
			Note = note,
			Details = details,
			Logement = if logement then `{logement.Emoji} {logement.Nom}` else "",
			Theme = Maison.Theme(p.Theme).Nom,
			Abonnes = math.floor(p.Abonnes),
			Videos = p.NombreVideos,
			Niveau = Niveaux.Pour(p.Abonnes).Titre,
			Trophees = trophees,
			Tenue = p.Tenue,
		})
		return
	elseif action == "visite" then
		ctx.SetOccupe(joueur, true)
		local plans = plansVisite(p)
		ctx.Scene(joueur, "Visite", { Plans = plans, Note = (Progression.Note(p)) })
		task.wait(#plans * 3.2 + 1)
		ctx.SetOccupe(joueur, false)
		return
	end
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- état pour le téléphone

function Progression.EtatClient(p: Partie): any
	local note, details = Progression.Note(p)
	local usure = {}
	for _, cat in Maison.Usure.Categories do
		if Catalogue.MeilleureGamme(p.Possedes, cat) > 0 then
			usure[cat] = { Usure = math.floor(p.Usure[cat] or 0), Prix = prixReparation(p, cat) }
		end
	end
	local meubles = {}
	for _, id in p.Possedes do
		local o = Catalogue.Obtenir(id)
		if o and o.Categorie == "Meuble" then
			table.insert(meubles, { Id = id, Nom = o.Nom, Deplace = p.Deco[id] ~= nil })
		end
	end
	return {
		Logement = p.Logement,
		Logements = p.Logements,
		Pieces = p.Pieces,
		Theme = p.Theme,
		Themes = p.Themes,
		Note = note,
		Details = details,
		Usure = usure,
		Competences = p.Competences,
		Points = Progression.Points(p),
		Employes = p.Employes,
		Trophees = p.Trophees,
		Meubles = meubles,
		Nouveautes = p.Nouveautes,
	}
end

function Progression.Initialiser(contexte: Contexte)
	ctx = contexte
	Players.PlayerRemoving:Connect(function() end)
end

return Progression
