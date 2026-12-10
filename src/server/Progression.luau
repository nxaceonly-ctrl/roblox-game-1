--!strict
-- Progression des joueurs : argent, masques, équipement, améliorations du van, casses réussis.
-- Sauvegardé avec DataStoreService. Dans Studio, il faut activer
-- « Game Settings > Security > Enable Studio Access to API Services » (place publiée) ;
-- sinon tout marche quand même, mais rien n'est gardé entre deux parties.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Reseau = require(script.Parent.Reseau)

export type Donnees = {
	Argent: number,
	Masques: { [string]: boolean },
	Masque: string,
	Equipements: { [string]: boolean },
	Van: { [string]: number },
	CassesReussis: number,
	CasseFantome: boolean,
	MeilleureNote: string,
}

local Progression = {}

local donnees: { [Player]: Donnees } = {}
local stockage: DataStore? = nil
local avertissementAffiche = false

do
	local ok, resultat = pcall(function()
		return DataStoreService:GetDataStore("OperationMinuit_Joueurs_v1")
	end)
	if ok then
		stockage = resultat
	end
end

local function nouvellesDonnees(): Donnees
	return {
		Argent = 0,
		Masques = { Role = true },
		Masque = "Role",
		Equipements = {},
		Van = {},
		CassesReussis = 0,
		CasseFantome = false,
		MeilleureNote = "",
	}
end

local function avertir(erreur: any)
	if not avertissementAffiche then
		avertissementAffiche = true
		warn(
			`[Progression] Sauvegarde indisponible ({erreur}). Dans Studio : publier la place puis activer `
				.. "Game Settings > Security > Enable Studio Access to API Services. La partie continue sans sauvegarde."
		)
	end
end

-- Recopie les données en attributs (pour l'interface) et en leaderstats.
local function publier(joueur: Player)
	local d = donnees[joueur]
	if not d then
		return
	end
	joueur:SetAttribute("Argent", d.Argent)
	joueur:SetAttribute("MasqueChoisi", d.Masque)
	local masques, equipements = {}, {}
	for id in d.Masques do
		table.insert(masques, id)
	end
	for id in d.Equipements do
		table.insert(equipements, id)
	end
	joueur:SetAttribute("Masques", table.concat(masques, ","))
	joueur:SetAttribute("Equipements", table.concat(equipements, ","))
	for _, e in Catalogue.Equipements do
		joueur:SetAttribute(`Equip_{e.Id}`, d.Equipements[e.Id] == true)
	end
	for _, a in Catalogue.Van do
		joueur:SetAttribute(`Van_{a.Id}`, d.Van[a.Id] or 0)
	end
	joueur:SetAttribute("CassesReussis", d.CassesReussis)
	joueur:SetAttribute("CasseFantome", d.CasseFantome)
	joueur:SetAttribute("MeilleureNote", d.MeilleureNote)

	local stats = joueur:FindFirstChild("leaderstats")
	local argent = stats and stats:FindFirstChild("Argent")
	if argent and argent:IsA("IntValue") then
		argent.Value = d.Argent
	end
	local casses = stats and stats:FindFirstChild("Casses")
	if casses and casses:IsA("IntValue") then
		casses.Value = d.CassesReussis
	end
end

local function charger(joueur: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local argent = Instance.new("IntValue")
	argent.Name = "Argent"
	argent.Parent = stats
	local casses = Instance.new("IntValue")
	casses.Name = "Casses"
	casses.Parent = stats
	stats.Parent = joueur

	local d = nouvellesDonnees()
	local magasin = stockage
	if magasin then
		local ok, sauvegarde = pcall(function()
			return magasin:GetAsync(`joueur_{joueur.UserId}`)
		end)
		if ok and typeof(sauvegarde) == "table" then
			d.Argent = tonumber(sauvegarde.Argent) or 0
			d.Masque = if typeof(sauvegarde.Masque) == "string" then sauvegarde.Masque else "Role"
			d.CassesReussis = tonumber(sauvegarde.CassesReussis) or 0
			d.CasseFantome = sauvegarde.CasseFantome == true
			d.MeilleureNote = if typeof(sauvegarde.MeilleureNote) == "string" then sauvegarde.MeilleureNote else ""
			for _, id in (if typeof(sauvegarde.Masques) == "table" then sauvegarde.Masques else {}) :: { any } do
				d.Masques[tostring(id)] = true
			end
			for _, id in (if typeof(sauvegarde.Equipements) == "table" then sauvegarde.Equipements else {}) :: { any } do
				d.Equipements[tostring(id)] = true
			end
			if typeof(sauvegarde.Van) == "table" then
				for id, niveau in sauvegarde.Van :: { [any]: any } do
					d.Van[tostring(id)] = tonumber(niveau) or 0
				end
			end
		elseif not ok then
			avertir(sauvegarde)
		end
	end
	donnees[joueur] = d
	publier(joueur)
end

function Progression.sauvegarder(joueur: Player)
	local d = donnees[joueur]
	local magasin = stockage
	if not d or not magasin then
		return
	end
	local masques, equipements = {}, {}
	for id in d.Masques do
		table.insert(masques, id)
	end
	for id in d.Equipements do
		table.insert(equipements, id)
	end
	local a_sauver = {
		Argent = d.Argent,
		Masque = d.Masque,
		Masques = masques,
		Equipements = equipements,
		Van = d.Van,
		CassesReussis = d.CassesReussis,
		CasseFantome = d.CasseFantome,
		MeilleureNote = d.MeilleureNote,
	}
	local ok, erreur = pcall(function()
		magasin:SetAsync(`joueur_{joueur.UserId}`, a_sauver)
	end)
	if not ok then
		avertir(erreur)
	end
end

function Progression.donnees(joueur: Player): Donnees?
	return donnees[joueur]
end

function Progression.ajouterArgent(joueur: Player, montant: number)
	local d = donnees[joueur]
	if d then
		d.Argent = math.max(0, d.Argent + math.floor(montant))
		publier(joueur)
	end
end

-- Fin d'un casse réussi : compteur, casse fantôme, meilleure note.
local ORDRE_NOTES = { S = 5, A = 4, B = 3, C = 2, D = 1 }
function Progression.casseReussi(joueur: Player, silencieux: boolean, note: string)
	local d = donnees[joueur]
	if not d then
		return
	end
	d.CassesReussis += 1
	if silencieux then
		d.CasseFantome = true
	end
	if (ORDRE_NOTES[note] or 0) > (ORDRE_NOTES[d.MeilleureNote] or 0) then
		d.MeilleureNote = note
	end
	publier(joueur)
	task.spawn(Progression.sauvegarder, joueur)
end

-- Niveau d'amélioration du van pour une équipe : le meilleur de ses membres.
function Progression.niveauVan(equipe: { Player }, id: string): number
	local meilleur = 0
	for _, j in equipe do
		local d = donnees[j]
		if d then
			meilleur = math.max(meilleur, d.Van[id] or 0)
		end
	end
	return meilleur
end

local function masqueDisponible(d: Donnees, m: Catalogue.Masque): (boolean, string?)
	if m.CassesRequis and d.CassesReussis < m.CassesRequis then
		return false, `Il faut {m.CassesRequis} casses réussis pour ce masque.`
	end
	if m.Id == "Fantome" and not d.CasseFantome then
		return false, "Réussis d'abord un casse sans aucune alerte."
	end
	return true, nil
end

local function acheter(joueur: Player, categorie: string, id: string): (boolean, string)
	local d = donnees[joueur]
	if not d then
		return false, "Données pas encore chargées."
	end
	if Reseau.lire("Phase") ~= "Lobby" and Reseau.lire("Phase") ~= "Decompte" and joueur:GetAttribute("Roles") then
		return false, "La boutique est fermée pendant une mission."
	end

	if categorie == "Masque" then
		local m = Catalogue.masque(id)
		if not m then
			return false, "Masque inconnu."
		end
		if not d.Masques[id] then
			local ok, raison = masqueDisponible(d, m)
			if not ok then
				return false, raison or ""
			end
			if d.Argent < m.Prix then
				return false, "Pas assez d'argent."
			end
			d.Argent -= m.Prix
			d.Masques[id] = true
		end
		d.Masque = id
		publier(joueur)
		task.spawn(Progression.sauvegarder, joueur)
		return true, `Tu portes maintenant : {m.Nom}`
	elseif categorie == "Equipement" then
		local e = Catalogue.equipement(id)
		if not e then
			return false, "Objet inconnu."
		end
		if d.Equipements[id] then
			return false, "Tu l'as déjà."
		end
		if d.Argent < e.Prix then
			return false, "Pas assez d'argent."
		end
		d.Argent -= e.Prix
		d.Equipements[id] = true
		publier(joueur)
		task.spawn(Progression.sauvegarder, joueur)
		return true, `Acheté : {e.Nom}`
	elseif categorie == "Van" then
		local a = Catalogue.amelioration(id)
		if not a then
			return false, "Amélioration inconnue."
		end
		local niveau = d.Van[id] or 0
		local prix = a.Prix[niveau + 1]
		if not prix then
			return false, "Déjà au niveau maximum."
		end
		if d.Argent < prix then
			return false, "Pas assez d'argent."
		end
		d.Argent -= prix
		d.Van[id] = niveau + 1
		publier(joueur)
		task.spawn(Progression.sauvegarder, joueur)
		return true, `{a.Nom} : niveau {niveau + 1}`
	end
	return false, "Catégorie inconnue."
end

function Progression.demarrer(comptoir: BasePart)
	-- Comptoir de la boutique au QG
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Ouvrir la boutique"
	invite.ObjectText = "Planque du QG"
	invite.HoldDuration = 0
	invite.MaxActivationDistance = 10
	invite.RequiresLineOfSight = false
	invite.Parent = comptoir
	invite.Triggered:Connect(function(joueur)
		Reseau.OuvrirBoutique:FireClient(joueur)
	end)

	Reseau.Boutique.OnServerInvoke = function(joueur: Player, categorie: any, id: any)
		if typeof(categorie) ~= "string" or typeof(id) ~= "string" then
			return false, "Demande invalide."
		end
		return acheter(joueur, categorie, id)
	end

	Players.PlayerAdded:Connect(charger)
	for _, j in Players:GetPlayers() do
		task.spawn(charger, j)
	end
	Players.PlayerRemoving:Connect(function(joueur)
		Progression.sauvegarder(joueur)
		donnees[joueur] = nil
	end)
	game:BindToClose(function()
		for _, j in Players:GetPlayers() do
			Progression.sauvegarder(j)
		end
	end)
end

return Progression
