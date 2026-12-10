--!strict
-- La boucle de jeu : QG -> départ -> casse -> résultats -> retour au QG.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Difficulte = require(ReplicatedStorage.Shared.Difficulte)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Alarme = require(script.Parent.Alarme)
local Aterre = require(script.Parent.Aterre)
local Butin = require(script.Parent.Butin)
local Cameras = require(script.Parent.Cameras)
local Capacites = require(script.Parent.Capacites)
local Carte = require(script.Parent.Carte)
local Civils = require(script.Parent.Civils)
local Deplacement = require(script.Parent.Deplacement)
local Gardes = require(script.Parent.Gardes)
local Poses = require(script.Parent.Poses)
local Reseau = require(script.Parent.Reseau)
local Tenues = require(script.Parent.Tenues)
local Vision = require(script.Parent.Vision)

local Partie = {}

local qg: Carte.QG
local plan: Carte.Plan? = nil
local participants: { Player } = {}
local infiltres: { [Player]: boolean } = {}
local niveau: Difficulte.Niveau = Difficulte.pour(3)
local boucle: RBXScriptConnection? = nil
local enCasse = false
local tempsCasse = 0
local tempsPolice = -1
local alerteAtteinte = false

local function minimumJoueurs(): number
	if RunService:IsStudio() and Config.TestSoloDansStudio then
		return 1
	end
	return Config.MinJoueurs
end

local function racineDe(joueur: Player): BasePart?
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if h and h.Health > 0 and racine and racine:IsA("BasePart") then
		return racine
	end
	return nil
end

local function joueursSurLaZone(): { Player }
	local centre = qg.ZoneDepart.Position
	local rayon = qg.ZoneDepart.Size.Y / 2
	local liste = {}
	for _, j in Players:GetPlayers() do
		local r = racineDe(j)
		if r then
			local d = r.Position - centre
			if Vector3.new(d.X, 0, d.Z).Magnitude <= rayon and math.abs(d.Y) < 8 then
				table.insert(liste, j)
			end
		end
	end
	return liste
end

local function teleporter(joueur: Player, cf: CFrame)
	local perso = joueur.Character
	if perso then
		perso:PivotTo(cf)
	end
end

local function nomsDesRoles(roles: { string }, nb: number): string
	local noms = {}
	for _, r in roles do
		table.insert(noms, Roles.nomAffiche(r, nb))
	end
	return table.concat(noms, " + ")
end

-------------------------------------------------------------------------------
-- Fin du casse
-------------------------------------------------------------------------------

local function terminer(reussi: boolean, raison: string)
	if not enCasse then
		return
	end
	enCasse = false
	if boucle then
		boucle:Disconnect()
		boucle = nil
	end

	local nb = #participants
	local texte: string
	if reussi then
		local brut = Butin.securise()
		local total = brut * niveau.Multiplicateur
		local lignes = {
			"CASSE RÉUSSI !",
			`Butin dans le camion : {Butin.format(brut)}`,
			`Bonus d'équipe ({nb} joueur{if nb > 1 then "s" else ""}) : x{niveau.Multiplicateur}`,
		}
		if not alerteAtteinte then
			total *= 1 + Config.BonusSilencieux
			table.insert(lignes, `Casse silencieux : +{math.floor(Config.BonusSilencieux * 100)} %`)
		end
		total = math.floor(total)
		local libres: { Player } = {}
		local arretes: { Player } = {}
		for _, j in participants do
			table.insert(if j:GetAttribute("Arrete") then arretes else libres, j)
		end
		local part = math.floor(total / math.max(#libres, 1))
		table.insert(lignes, `Total : {Butin.format(total)}  -  Part de chacun : {Butin.format(part)}`)
		if #arretes > 0 then
			local noms = {}
			for _, j in arretes do
				table.insert(noms, j.DisplayName)
			end
			table.insert(lignes, `Restés au fourgon de police, sans leur part : {table.concat(noms, ", ")}`)
		end
		texte = table.concat(lignes, "\n")
		for _, j in libres do
			local stats = j:FindFirstChild("leaderstats")
			local argent = stats and stats:FindFirstChild("Argent")
			if argent and argent:IsA("IntValue") then
				argent.Value += part
			end
		end
	else
		texte = `CASSE RATÉ\n{raison}`
	end

	Reseau.definir("Reussi", reussi)
	Reseau.definir("Resultat", texte)
	Reseau.definir("Phase", "Resultats")

	task.wait(Config.DureeResultats)

	-- Nettoyage et retour au QG
	Gardes.detruire()
	Civils.detruire()
	Cameras.detruire()
	Aterre.arreter()
	Butin.arreter()
	Capacites.arreter()
	if plan then
		plan.Modele:Destroy()
		plan = nil
	end
	for i, j in participants do
		Tenues.deshabiller(j)
		j:SetAttribute("Roles", nil)
		j:SetAttribute("NomRole", nil)
		if j.Parent then
			teleporter(j, qg.Apparition.CFrame + Vector3.new((i - 4) * 3, 3, 0))
		end
	end
	table.clear(participants)
	table.clear(infiltres)
	Reseau.definir("TempsPolice", -1)
	Reseau.definir("CamerasCoupees", false)
	Reseau.definir("Resultat", "")
	Reseau.definir("Phase", "Lobby")
	Alarme.reinitialiser()
end

-------------------------------------------------------------------------------
-- Pendant le casse
-------------------------------------------------------------------------------

local function ciblesSuspectes(p: Carte.Plan): { Vision.Cible }
	local cibles: { Vision.Cible } = {}
	for _, j in participants do
		local perso = j.Character
		local racine = racineDe(j)
		local tete = perso and perso:FindFirstChild("Head")
		if perso and racine and tete and tete:IsA("BasePart") then
			local sac = Butin.porteUnSac(j)
			-- Dehors on est de simples passants ; dans la bijouterie fermée, ou avec un sac, on est suspect.
			if (sac or p.estDansLeBatiment(racine.Position)) and not Aterre.horsCombat(j) then
				table.insert(cibles, {
					Joueur = j,
					Personnage = perso,
					Racine = racine,
					Tete = tete,
					PorteUnSac = sac :: boolean,
					Infiltre = infiltres[j] == true,
				})
			end
		end
	end
	return cibles
end

local function chaqueFrame(dt: number)
	local p = plan
	if not enCasse or not p then
		return
	end

	-- Joueurs partis en cours de route
	for i = #participants, 1, -1 do
		if participants[i].Parent == nil then
			table.remove(participants, i)
		end
	end
	if #participants == 0 then
		task.spawn(terminer, false, "Toute l'équipe a quitté la partie.")
		return
	end

	-- Toute l'équipe à terre ou arrêtée : c'est perdu
	local debout = 0
	for _, j in participants do
		if not Aterre.horsCombat(j) then
			debout += 1
		end
	end
	if debout == 0 then
		task.spawn(terminer, false, "Toute l'équipe est à terre ou arrêtée.")
		return
	end

	Deplacement.avancerHorloge(dt)
	local cibles = ciblesSuspectes(p)
	Gardes.mettreAJour(dt, cibles)
	Civils.mettreAJour(dt, cibles)
	Cameras.mettreAJour(dt, cibles, Gardes.corps())
	Alarme.mettreAJour(dt)

	tempsCasse += dt
	if tempsPolice >= 0 then
		local avant = math.ceil(tempsPolice)
		tempsPolice = math.max(0, tempsPolice - dt)
		if math.ceil(tempsPolice) ~= avant then
			Reseau.definir("TempsPolice", math.ceil(tempsPolice))
		end
		-- Lumières rouges clignotantes
		local rouge = math.floor(tempsCasse * 2) % 2 == 0
		for _, l in p.Lumieres do
			l.Color = if rouge then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(255, 240, 210)
		end
		if tempsPolice <= 0 then
			task.spawn(terminer, false, "La police est arrivée : l'équipe est arrêtée.")
		end
	elseif tempsCasse >= Config.DureeMaxCasse then
		task.spawn(terminer, false, "Trop lent : la relève des gardes a donné l'alerte.")
	end
end

Alarme.quandAlerte(function()
	if enCasse and tempsPolice < 0 then
		alerteAtteinte = true
		tempsPolice = niveau.DelaiPolice
		Reseau.definir("TempsPolice", math.ceil(tempsPolice))
		Reseau.notifierTous(
			`La police arrive dans {math.floor(tempsPolice / 60)} min {tempsPolice % 60} s : sortez le butin et filez !`,
			Color3.fromRGB(255, 70, 70)
		)
	end
end)

-------------------------------------------------------------------------------
-- Lancement du casse
-------------------------------------------------------------------------------

local function lancerCasse(equipe: { Player })
	-- Ordre aléatoire pour que les rôles changent d'une partie à l'autre
	local melange = table.clone(equipe)
	for i = #melange, 2, -1 do
		local k = math.random(1, i)
		melange[i], melange[k] = melange[k], melange[i]
	end
	participants = melange
	local nb = #participants
	niveau = Difficulte.pour(nb)

	local repartition = Roles.repartir(nb)
	local aUnChauffeur = false
	table.clear(infiltres)
	for i, j in participants do
		local roles = repartition[i]
		j:SetAttribute("Roles", table.concat(roles, ","))
		j:SetAttribute("NomRole", nomsDesRoles(roles, nb))
		if table.find(roles, "Chauffeur") then
			aUnChauffeur = true
		end
		if table.find(roles, "Infiltre") then
			infiltres[j] = true
		end
	end

	local code = string.format("%04d", math.random(0, 9999))
	local p = Carte.construireBijouterie()
	plan = p

	Alarme.reinitialiser()
	tempsCasse = 0
	tempsPolice = -1
	alerteAtteinte = false
	Aterre.demarrer({
		Cellule = p.Cellule,
		PorteCellule = p.PorteCellule,
		SortieCellule = p.SortieCellule,
		Participants = function()
			return participants
		end,
	})
	Gardes.creer(p.Routes, niveau.Gardes, p.Modele)
	Civils.creer(p.RoutesCivils, if nb >= 5 then 2 else 1, p.Telephones, p.Modele)
	Cameras.creer(p.Cameras, niveau.Cameras, p.Modele)
	Capacites.demarrer(p.Terminal, code)
	Butin.demarrer({
		Modele = p.Modele,
		Vitrines = p.Vitrines,
		PorteCoffre = p.PorteCoffre,
		Clavier = p.Clavier,
		PilesOr = p.PilesOr,
		Camion = p.Camion,
		ZoneFuite = p.ZoneFuite,
		Code = code,
		Participants = function()
			return participants
		end,
		AUnChauffeur = aUnChauffeur,
		QuandFuite = function()
			task.spawn(terminer, true, "")
		end,
	})

	local objectif = {
		"1. Le hacker pirate le terminal (salle de sécurité, à gauche en entrant)",
		"2. Le voleur casse les vitrines et ouvre le coffre (au fond à droite)",
		"3. Déposez les sacs dans le camion (zone bleue)",
		if aUnChauffeur
			then "4. Tout le monde au camion : le chauffeur démarre (R)"
			else "4. Tout le monde au camion, puis « Partir » (R)",
	}
	Reseau.definir("Objectif", table.concat(objectif, "\n"))
	Reseau.definir("NbJoueursCasse", nb)
	Reseau.definir("TempsPolice", -1)
	Reseau.definir("CamerasCoupees", false)
	Reseau.definir("Resultat", "")
	Reseau.definir("Phase", "Casse")

	for i, j in participants do
		teleporter(j, p.Departs[((i - 1) % #p.Departs) + 1])
		Tenues.habiller(j)
		Reseau.notifier(j, `Ton rôle : {j:GetAttribute("NomRole")}`, Color3.fromRGB(255, 230, 120))
	end

	enCasse = true
	boucle = RunService.Heartbeat:Connect(chaqueFrame)
end

-------------------------------------------------------------------------------
-- QG : attente des joueurs sur la zone de départ
-------------------------------------------------------------------------------

local function boucleQG()
	while true do
		task.wait(0.25)
		if Reseau.lire("Phase") ~= "Lobby" then
			continue
		end
		local requis = minimumJoueurs()
		local sur = joueursSurLaZone()
		Reseau.definir("SurZone", #sur)
		Reseau.definir("Requis", requis)
		qg.Panneau.Text =
			`OPÉRATION MINUIT\nMontez sur la zone verte pour partir en mission\n{#sur} / {requis} joueur{if requis
					> 1
				then "s"
				else ""} minimum`

		if #sur >= requis then
			Reseau.definir("Phase", "Decompte")
			local annule = false
			for t = Config.DecompteDepart, 1, -1 do
				Reseau.definir("Decompte", t)
				qg.Panneau.Text = `DÉPART DANS {t} s\n{#joueursSurLaZone()} joueur(s) sur la zone`
				task.wait(1)
				if #joueursSurLaZone() < requis then
					annule = true
					break
				end
			end
			if annule then
				Reseau.definir("Phase", "Lobby")
			else
				local equipe = joueursSurLaZone()
				while #equipe > Config.MaxJoueurs do
					table.remove(equipe)
				end
				if #equipe >= requis then
					qg.Panneau.Text = "MISSION EN COURS..."
					lancerCasse(equipe)
				else
					Reseau.definir("Phase", "Lobby")
				end
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Démarrage
-------------------------------------------------------------------------------

local function nouveauJoueur(joueur: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local argent = Instance.new("IntValue")
	argent.Name = "Argent"
	argent.Value = 0
	argent.Parent = stats
	stats.Parent = joueur

	joueur.CharacterAdded:Connect(function(perso)
		Poses.reinitialiser(joueur)
		Tenues.oublier(joueur)
		-- Un membre de l'équipe qui réapparaît revient dans la rue, devant la bijouterie
		local p = plan
		if enCasse and p and table.find(participants, joueur) then
			task.wait()
			Tenues.habiller(joueur)
			if not Aterre.reapparition(joueur) then
				perso:PivotTo(p.Departs[1])
			end
		end
	end)
end

function Partie.demarrer()
	Carte.ambiance()
	Poses.demarrer()
	qg = Carte.construireQG()
	Players.PlayerAdded:Connect(nouveauJoueur)
	for _, j in Players:GetPlayers() do
		nouveauJoueur(j)
	end
	task.spawn(boucleQG)
end

return Partie
