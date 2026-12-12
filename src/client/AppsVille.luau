--!strict
-- Les applis du téléphone pour la vie en ville (lot 3) : météo et agenda, carte, banque,
-- garage, animal et sac.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meteo = require(ReplicatedStorage.Shared.Meteo)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Vehicules = require(ReplicatedStorage.Shared.Vehicules)
local Telephone = require(script.Parent.Telephone)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local function action(nom: string, a: any?): () -> ()
	return function()
		ActionTel:FireServer(nom, a)
	end
end

-- ---------------------------------------------------------------- météo et agenda

Telephone.App({
	Id = "meteo",
	Nom = "Météo",
	Emoji = "⛅",
	Couleur = Color3.fromRGB(70, 150, 230),
	Construire = function(page, e)
		local jour = e.Jour :: number
		local t = Meteo.DuJour(jour)
		Telephone.Carte(page, 0, `{Meteo.Emojis[t]} Aujourd'hui : {Meteo.Noms[t]}`, {
			`{Meteo.Saison(jour)}, jour {Meteo.JourSaison(jour)} sur 7`,
			if Meteo.Dehors(t)
				then "Beau temps pour tourner dehors."
				elseif
					t == "pluie" or t == "orage"
				then "Parfait pour une vidéo ASMR au calme… mais pas pour un vlog."
				elseif t == "neige" then "Vlog sous la neige = images magiques !"
				else "Brouillard : ambiance mystérieuse, mais on voit mal.",
		}, Color3.fromRGB(30, 60, 110))
		local previsions = {}
		for k = 1, 3 do
			local tk = Meteo.DuJour(jour + k)
			table.insert(previsions, `Jour {jour + k} : {Meteo.Emojis[tk]} {Meteo.Noms[tk]}`)
		end
		Telephone.Carte(page, 1, "Prévisions", previsions)
		local agenda = {}
		for k = 0, 6 do
			for _, id in Meteo.EvenementsDuJour(jour + k) do
				local ev = Meteo.Evenements[id]
				if ev then
					local quand = if k == 0 then "Aujourd'hui" elseif k == 1 then "Demain" else `Jour {jour + k}`
					table.insert(agenda, `{ev.Emoji} {quand} : {ev.Nom}, {ev.Lieu} ({ev.Heures})`)
				end
			end
		end
		Telephone.Carte(
			page,
			2,
			"📅 Agenda de la ville",
			if #agenda > 0 then agenda else { "Rien de prévu cette semaine." }
		)
	end,
})

-- ---------------------------------------------------------------- carte

local LIEUX: { { Nom: string, Niveau: number, Lignes: { string } } } = {
	{
		Nom = "🏠 Les Tilleuls (ton quartier)",
		Niveau = 1,
		Lignes = {
			"Ton appart, Électro Comptoir, le Café des Créateurs",
			"Parc des Tilleuls (fontaine, basket, glacier) à l'ouest",
			"Rue des Lilas et commissariat à l'est",
			"🚌 Arrêt Les Tilleuls, sur le trottoir d'en face",
		},
	},
	{
		Nom = "🏙 Centre-ville",
		Niveau = 2,
		Lignes = {
			"Tout à l'ouest de la grande rue",
			"Supérette, coiffeur, vêtements, refuge, salle de sport, garage, banque",
			"Grande Place : marché du samedi et concerts",
		},
	},
	{
		Nom = "🏖 La Plage",
		Niveau = 3,
		Lignes = {
			"Tout à l'est de la grande rue",
			"Baignade, bronzette, beach-volley, surf",
			"La fête foraine s'y installe l'été",
		},
	},
	{
		Nom = "🏰 Les Villas",
		Niveau = 5,
		Lignes = { "Au bout de la rue des Lilas", "Les maisons des stars… la tienne un jour ?" },
	},
}

Telephone.App({
	Id = "carte",
	Nom = "Carte",
	Emoji = "🗺",
	Couleur = Color3.fromRGB(60, 170, 110),
	Construire = function(page, e)
		Telephone.Carte(page, 0, "Se déplacer", {
			"🚌 Le bus (2 €) relie tous les quartiers ouverts.",
			"🚲 Achète un véhicule au garage du centre-ville, puis touche V.",
		})
		for i, l in LIEUX do
			local ouvert = e.Niveau >= l.Niveau
			Telephone.Carte(
				page,
				i,
				if ouvert then l.Nom else `🔒 {l.Nom} ({Niveaux.Nom(l.Niveau)})`,
				if ouvert then l.Lignes else { "Encore fermé : continue de grandir !" },
				if ouvert then nil else Color3.fromRGB(40, 36, 60)
			)
		end
	end,
})

-- ---------------------------------------------------------------- banque

Telephone.App({
	Id = "banque",
	Nom = "Banque",
	Emoji = "🏦",
	Couleur = Color3.fromRGB(40, 110, 90),
	Construire = function(page, e)
		local v = e.Vie
		if not v then
			return
		end
		Telephone.Carte(page, 0, `💶 Compte courant : {e.Argent} €`, {
			`🐷 Livret : {v.Livret} € (1 % par nuit, jusqu'à 5 000 €)`,
			"Dépose ou retire au guichet de la banque du centre-ville.",
		}, Color3.fromRGB(20, 70, 60))
		local lignes = {}
		for _, op in v.Banque do
			local signe = if op.Montant > 0 then "+" else ""
			local couleur = if op.Montant > 0 then "#2ED3B7" else "#FF3B5C"
			table.insert(
				lignes,
				`Jour {op.Jour} · {op.Libelle} : <font color="{couleur}">{signe}{op.Montant} €</font>`
			)
		end
		Telephone.Carte(page, 1, "Relevé", if #lignes > 0 then lignes else { "Aucune opération." })
		local boulots = {}
		local noms = { caissier = "Caissier", serveur = "Serveur", livreur = "Livreur" }
		for id, b in v.Boulots do
			table.insert(
				boulots,
				`{noms[id] or id} : échelon {b.Niveau} ({b.Xp} missions) · +{(b.Niveau - 1) * 10} % de paye`
			)
		end
		Telephone.Carte(
			page,
			2,
			"💼 Petits boulots",
			if #boulots > 0
				then boulots
				else { "Caisse chez Marco, service au café, livraisons : plus tu bosses, mieux tu es payé." }
		)
	end,
})

-- ---------------------------------------------------------------- garage

Telephone.App({
	Id = "garage",
	Nom = "Garage",
	Emoji = "🛵",
	Couleur = Color3.fromRGB(230, 120, 40),
	Construire = function(page, e)
		local v = e.Vie
		if not v then
			return
		end
		if #v.Vehicules == 0 then
			Telephone.Carte(page, 0, "Pas encore de véhicule", {
				"Le garage du centre-ville vend vélo, trottinette, scooter et voiture.",
				"En attendant : le bus !",
			})
			return
		end
		local carte = Telephone.Carte(page, 0, "Tes véhicules", { "Touche V pour monter / descendre." })
		Telephone.Rangee(carte, 10, { { Texte = "Descendre", Action = action("vehicule", "") } })
		for i, id in v.Vehicules do
			local info = Vehicules.Obtenir(id)
			if info then
				local c = Telephone.Carte(page, i, `{info.Emoji} {info.Nom}`, { info.Description })
				Telephone.Rangee(c, 10, { { Texte = "Monter", Couleur = C.Violet, Action = action("vehicule", id) } })
			end
		end
	end,
})

-- ---------------------------------------------------------------- animal

Telephone.App({
	Id = "animal",
	Nom = "Animal",
	Emoji = "🐾",
	Couleur = Color3.fromRGB(200, 120, 170),
	Construire = function(page, e)
		local v = e.Vie
		local a = v and v.Animal
		if not a then
			Telephone.Carte(page, 0, "Pas encore d'animal", {
				"Adopte un chat, un chien ou un lapin au refuge du centre-ville.",
				"Heureux, il fait des apparitions dans tes vidéos (+0,25 étoile).",
			})
			return
		end
		local carte = Telephone.Carte(page, 0, `{a.Emoji} {a.Nom}`, {
			`Faim : {a.Faim} %`,
			`Bonheur : {a.Bonheur} %`,
			if a.Bonheur >= 50
				then "Il est content : il apparaît dans tes vidéos !"
				else "Il boude un peu… joue avec lui.",
			`Croquettes dans le sac : {v.Sac.croquettes or 0}`,
		}, Color3.fromRGB(80, 40, 70))
		Telephone.Rangee(carte, 10, {
			{ Texte = "🦴 Nourrir", Action = action("nourrir") },
			{ Texte = "🎾 Jouer (15 min)", Action = action("jouer") },
		})
	end,
})

-- ---------------------------------------------------------------- sac

local SAC: { { Id: string, Nom: string, Emoji: string, Mangeable: boolean } } = {
	{ Id = "sandwich", Nom = "Sandwich", Emoji = "🥪", Mangeable = true },
	{ Id = "pomme", Nom = "Pomme", Emoji = "🍎", Mangeable = true },
	{ Id = "boisson", Nom = "Boisson énergisante", Emoji = "🥤", Mangeable = true },
	{ Id = "croquettes", Nom = "Croquettes", Emoji = "🦴", Mangeable = false },
	{ Id = "savon", Nom = "Gel douche parfumé", Emoji = "🧴", Mangeable = false },
}

Telephone.App({
	Id = "sac",
	Nom = "Sac",
	Emoji = "🎒",
	Couleur = Color3.fromRGB(150, 110, 70),
	Construire = function(page, e)
		local v = e.Vie
		if not v then
			return
		end
		Telephone.Carte(page, 0, `🍔 Faim {v.Faim} %   ·   🚿 Hygiène {v.Hygiene} %`, {
			`🧊 Plats dans le frigo : {v.Frigo}`,
			"Le ventre vide fatigue, et un fan ne fera pas de selfie si tu sens fort !",
		}, Color3.fromRGB(60, 45, 30))
		local ordre = 1
		for _, objet in SAC do
			local n = v.Sac[objet.Id] or 0
			if n > 0 then
				ordre += 1
				local c = Telephone.Carte(page, ordre, `{objet.Emoji} {objet.Nom} ×{n}`, {})
				if objet.Mangeable then
					Telephone.Rangee(c, 10, { { Texte = "Utiliser", Action = action("manger", objet.Id) } })
				end
			end
		end
		if ordre == 1 then
			Telephone.Carte(page, 2, "Sac vide", { "La supérette du centre-ville vend de quoi grignoter." })
		end
	end,
})

return {}
