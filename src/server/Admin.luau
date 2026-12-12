--!strict
-- Panneau de test (touche F8), réservé au créateur du jeu, aux testeurs de Config.Admins,
-- et à tout le monde dans Roblox Studio.
-- Il sert à tester vite : argent, abonnés, titre suivant, nuit, buzz forcé, achats Robux simulés,
-- copies de secours, journal des achats, alertes anti-triche, retrait du classement.
-- Tout passe par une RemoteFunction « Admin » vérifiée côté serveur : un joueur normal n'a rien.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Grades = require(ReplicatedStorage.Shared.Grades)
local Produits = require(ReplicatedStorage.Shared.Produits)
local Donnees = require(script.Parent.Donnees)
local Securite = require(script.Parent.Securite)
local Classement = require(script.Parent.Classement)
local Robux = require(script.Parent.Robux)
local Studio = require(script.Parent.Studio)

type Contexte = {
	Partie: (Player) -> any,
	Remplacer: (Player, any) -> (), -- met une autre partie à la place (copie de secours, nouvelle partie)
	Dormir: (Player) -> (),
	EnvoyerEtat: (Player) -> (),
	Notifier: (Player, string, string?) -> (),
	EnergieMax: (any) -> number,
	Sauver: (Player) -> boolean,
}

local Admin = {}

local ctx: Contexte

function Admin.Est(joueur: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if table.find(Config.Admins, joueur.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return joueur.UserId == game.CreatorId
	end
	local ok, rang = pcall(function()
		return (joueur :: any):GetRankInGroup(game.CreatorId)
	end)
	return ok and rang == 255
end

local function nombre(x: any, defaut: number): number
	local n = tonumber(x)
	if not n or n ~= n or math.abs(n) > 1e12 then
		return defaut
	end
	return math.floor(n)
end

-- Ce que le panneau affiche
local function infos(joueur: Player, p: any): any
	local bannis = {}
	for id, raison in Classement.Bannis() do
		table.insert(bannis, { Id = id, Raison = raison })
	end
	local produits = {}
	for _, d in Produits.Developpeur do
		table.insert(produits, { Cle = d.Cle, Nom = d.Nom, Icone = d.Icone })
	end
	for _, pass in Produits.Pass do
		table.insert(produits, {
			Cle = pass.Cle,
			Nom = pass.Nom,
			Icone = pass.Icone,
			Pass = true,
			Actif = p.Achats.Passes[pass.Cle] == true,
		})
	end
	return {
		Version = Config.Version,
		Studio = RunService:IsStudio(),
		Serveur = if game.JobId ~= "" then string.sub(game.JobId, 1, 8) else "studio",
		Joueur = { Id = joueur.UserId, Nom = joueur.Name },
		Partie = {
			Jour = p.Jour,
			Argent = p.Argent,
			Abonnes = p.Abonnes,
			Vues = p.VuesTotales,
			Titre = Grades.Pour(p.Abonnes).Nom,
			Robux = p.Achats.Robux,
		},
		Journal = p.Achats.Journal,
		Alertes = { Total = p.Securite.Alertes, Exclu = p.Securite.Exclu, Notes = p.Securite.Notes },
		AlertesServeur = Securite.Journal(),
		Copies = Donnees.Copies(joueur.UserId),
		Bannis = bannis,
		Produits = produits,
	}
end

local actions: { [string]: (Player, any, any, any) -> (boolean, string) } = {
	argent = function(_joueur, p, n)
		local montant = nombre(n, 1000)
		p.Argent = math.max(0, p.Argent + montant)
		return true, `{if montant >= 0 then "+" else ""}{Grades.Nombre(montant)} €`
	end,
	abonnes = function(_joueur, p, n)
		local montant = nombre(n, 1000)
		p.Abonnes = math.max(0, p.Abonnes + montant)
		return true, `{if montant >= 0 then "+" else ""}{Grades.Nombre(montant)} abonnés`
	end,
	titre = function(_joueur, p)
		local suivant = Grades.Suivant(Grades.Pour(p.Abonnes).Numero)
		if not suivant then
			return false, "déjà au titre maximum"
		end
		p.Abonnes = suivant.Abonnes
		return true, `titre suivant : {suivant.Nom}`
	end,
	energie = function(_joueur, p)
		p.Energie = ctx.EnergieMax(p)
		p.Faim = 100
		p.Hygiene = 100
		return true, "énergie, faim et hygiène au max"
	end,
	nuit = function(joueur)
		task.spawn(ctx.Dormir, joueur)
		return true, "au lit : nuit suivante"
	end,
	buzz = function(joueur)
		Studio.BuzzForce[joueur] = true
		return true, "la prochaine vidéo fera le buzz"
	end,
	produit = function(joueur, _p, cle)
		if type(cle) ~= "string" then
			return false, "clé manquante"
		end
		return Robux.Simuler(joueur, cle)
	end,
	bienvenue = function(_joueur, p)
		p.Achats.Debut = os.time()
		p.Achats.Packs.starter = nil
		p.Achats.Packs.pack_debut = nil
		return true, "offres de bienvenue relancées (Starter 24 h, Premier Pas 72 h)"
	end,
	copie = function(joueur, p)
		local ok = Donnees.Copier(joueur.UserId, p, true)
		return ok, if ok then `copie de secours n°{p.Secours.Slot} faite` else "copie impossible (DataStore ?)"
	end,
	restaurer = function(joueur, _p, slot, userId)
		local s = nombre(slot, 0)
		local id = nombre(userId, joueur.UserId)
		if id ~= joueur.UserId then
			if Players:GetPlayerByUserId(id) then
				return false, "ce joueur est sur ce serveur"
			end
			return Donnees.RestaurerHorsLigne(id, s)
		end
		local copie = Donnees.LireCopie(joueur.UserId, s)
		if not copie then
			return false, "copie introuvable"
		end
		ctx.Remplacer(joueur, copie)
		return true, `copie n°{s} remise : relance le jeu pour tout recharger`
	end,
	nouvelle = function(joueur, p)
		Donnees.Copier(joueur.UserId, p, true) -- on garde toujours une copie avant d'effacer
		local neuve: any = Donnees.Nouvelle()
		neuve.Achats.Passes = p.Achats.Passes
		neuve.Achats.Recus = p.Achats.Recus
		ctx.Remplacer(joueur, neuve)
		return true, "nouvelle partie (l'ancienne est dans les copies) : relance le jeu"
	end,
	pardonner = function(_joueur, p)
		Securite.Pardonner(p)
		return true, "alertes effacées, de retour dans le classement"
	end,
	bannir = function(_joueur, _p, userId, raison)
		local id = nombre(userId, 0)
		if id <= 0 then
			return false, "UserId invalide"
		end
		return Classement.Bannir(id, if type(raison) == "string" then string.sub(raison, 1, 60) else "triche")
	end,
	debannir = function(_joueur, _p, userId)
		local id = nombre(userId, 0)
		if id <= 0 then
			return false, "UserId invalide"
		end
		return Classement.Bannir(id, nil, true)
	end,
	sauver = function(joueur)
		local ok = ctx.Sauver(joueur)
		return ok, if ok then "sauvegardé" else "sauvegarde impossible (DataStore désactivé ?)"
	end,
}

function Admin.Initialiser(contexte: Contexte)
	ctx = contexte
	local remote = Instance.new("RemoteFunction")
	remote.Name = "Admin"
	remote.Parent = ReplicatedStorage:WaitForChild("Remotes")
	remote.OnServerInvoke = function(joueur, action, a, b)
		if not Admin.Est(joueur) or not Securite.Limite(joueur, "Admin", 4) then
			return nil
		end
		local p = ctx.Partie(joueur)
		if not p then
			return nil
		end
		if action == "infos" then
			return { Ok = true, Infos = infos(joueur, p) }
		end
		local fn = if type(action) == "string" then actions[action] else nil
		if not fn then
			return { Ok = false, Texte = "action inconnue" }
		end
		local ok, okAction, texte = pcall(fn, joueur, p, a, b)
		if not ok then
			return { Ok = false, Texte = tostring(okAction) }
		end
		local partie = ctx.Partie(joueur)
		if partie then
			Securite.Recaler(joueur, partie) -- les gains du panneau ne comptent pas comme de la triche
		end
		ctx.EnvoyerEtat(joueur)
		return { Ok = okAction, Texte = texte, Infos = if partie then infos(joueur, partie) else nil }
	end

	local function marquer(joueur: Player)
		task.spawn(function()
			if Admin.Est(joueur) then
				joueur:SetAttribute("Admin", true)
			end
		end)
	end
	Players.PlayerAdded:Connect(marquer)
	for _, joueur in Players:GetPlayers() do
		marquer(joueur)
	end
end

return Admin
