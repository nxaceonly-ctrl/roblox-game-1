--!strict
-- La boucle de jeu : QG -> départ -> casse -> résultats -> retour au QG.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Difficulte = require(ReplicatedStorage.Shared.Difficulte)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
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
local Mecaniques = require(script.Parent.Mecaniques)
local Police = require(script.Parent.Police)
local Poses = require(script.Parent.Poses)
local Progression = require(script.Parent.Progression)
local Reseau = require(script.Parent.Reseau)
local Tenues = require(script.Parent.Tenues)
local Vehicule = require(script.Parent.Vehicule)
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
local suspicionAtteinte = false
local tempsAvantFuite = 0
local van: Vehicule.Van? = nil
local enFuite = false
local conducteur: Player? = nil
local prochainReassis = 0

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
	local vanFinal = van
	if vanFinal then
		vanFinal.Vitesse = 0
	end

	local nb = #participants
	local libres: { Player } = {}
	local arretes: { Player } = {}
	for _, j in participants do
		table.insert(if j:GetAttribute("Arrete") then arretes else libres, j)
	end

	-- Bilan noté de S à D sur cinq critères
	local brut = Butin.securise()
	local possible = math.max(1, Butin.totalPossible())
	local resistance = if vanFinal then math.max(0, vanFinal.Resistance) else 0
	local dureeCasse = if tempsAvantFuite > 0 then tempsAvantFuite else tempsCasse
	local incidents = Aterre.misesATerre() + 2 * #arretes
	local function lettre(points: number): string
		return ({ "D", "C", "B", "A", "S" })[math.clamp(math.floor(points + 0.5), 1, 5)]
	end
	local criteres = {
		{
			Nom = "Discrétion",
			Valeur = if alerteAtteinte then "Alerte" elseif suspicionAtteinte then "Suspicion" else "Jamais repérés",
			Points = if alerteAtteinte then 2 elseif suspicionAtteinte then 4 else 5,
		},
		{
			Nom = "Butin",
			Valeur = `{Butin.format(brut)} sur {Butin.format(possible)}`,
			Points = if brut / possible >= 0.9
				then 5
				elseif brut / possible >= 0.7 then 4
				elseif brut / possible >= 0.45 then 3
				elseif brut / possible >= 0.2 then 2
				else 1,
		},
		{
			Nom = "Rapidité",
			Valeur = string.format("%d min %02d s", dureeCasse // 60, math.floor(dureeCasse % 60)),
			Points = if dureeCasse < 240
				then 5
				elseif dureeCasse < 360 then 4
				elseif dureeCasse < 480 then 3
				elseif dureeCasse < 600 then 2
				else 1,
		},
		{
			Nom = "Esprit d'équipe",
			Valeur = `{Aterre.misesATerre()} à terre, {#arretes} arrêté{if #arretes > 1 then "s" else ""}`,
			Points = if incidents == 0
				then 5
				elseif incidents <= 1 then 4
				elseif incidents <= 3 then 3
				elseif incidents <= 5 then 2
				else 1,
		},
		{
			Nom = "Fuite",
			Valeur = if enFuite then `van à {math.ceil(resistance)} %` else "pas de fuite",
			Points = if not enFuite
				then 1
				elseif resistance >= 90 then 5
				elseif resistance >= 70 then 4
				elseif resistance >= 45 then 3
				elseif resistance >= 20 then 2
				else 1,
		},
	}
	local somme = 0
	local lignesBilan = {}
	for _, c in criteres do
		somme += c.Points
		table.insert(lignesBilan, { Nom = c.Nom, Valeur = c.Valeur, Note = lettre(c.Points) })
	end
	local noteFinale = if reussi then lettre(somme / #criteres) else "D"
	local bonusNote = ({ S = 0.3, A = 0.15, B = 0.05 })[noteFinale] or 0

	local total = 0
	local part = 0
	local details = {}
	if reussi then
		local mult = niveau.Multiplicateur
		total = brut * mult
		table.insert(details, `Bonus d'équipe ({nb} joueur{if nb > 1 then "s" else ""}) : x{mult}`)
		if not alerteAtteinte then
			total *= 1 + Config.BonusSilencieux
			table.insert(details, `Casse silencieux : +{math.floor(Config.BonusSilencieux * 100)} %`)
		end
		if bonusNote > 0 then
			total *= 1 + bonusNote
			table.insert(details, `Note {noteFinale} : +{math.floor(bonusNote * 100)} %`)
		end
		total = math.floor(total)
		part = math.floor(total / math.max(#libres, 1))
		for _, j in libres do
			Progression.ajouterArgent(j, part)
			Progression.casseReussi(j, not alerteAtteinte, noteFinale)
		end
		if #arretes > 0 then
			local noms = {}
			for _, j in arretes do
				table.insert(noms, j.DisplayName)
			end
			table.insert(details, `Restés au fourgon de police, sans leur part : {table.concat(noms, ", ")}`)
		end
	end
	local bilan = {
		Reussi = reussi,
		Titre = if reussi then "CASSE RÉUSSI !" else "CASSE RATÉ",
		Raison = if reussi
			then (if alerteAtteinte
				then "Course-poursuite gagnée : la police est semée !"
				else "Fuite tranquille, personne ne vous suit.")
			else raison,
		Criteres = lignesBilan,
		Note = noteFinale,
		Details = details,
		Total = total,
		Part = part,
	}
	local texte = `{bilan.Titre}\n{bilan.Raison}`
	Reseau.definir("Bilan", HttpService:JSONEncode(bilan))

	Reseau.definir("Reussi", reussi)
	Reseau.definir("Resultat", texte)
	Reseau.definir("Phase", "Resultats")

	task.wait(Config.DureeResultats)

	-- Nettoyage et retour au QG
	if vanFinal then
		Vehicule.faireDescendre(vanFinal)
	end
	van = nil
	enFuite = false
	if conducteur then
		conducteur:SetAttribute("Conducteur", nil)
		conducteur = nil
	end
	Police.toutEnlever()
	Gardes.detruire()
	Civils.detruire()
	Cameras.detruire()
	Aterre.arreter()
	Butin.arreter()
	Capacites.arreter()
	Mecaniques.arreter()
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
	Reseau.definir("Bilan", "")
	Reseau.definir("ResistanceVan", -1)
	Reseau.definir("DistanceSortie", -1)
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

-------------------------------------------------------------------------------
-- La fuite en van
-------------------------------------------------------------------------------

local function asseoirTout(v: Vehicule.Van)
	for _, j in participants do
		if not j:GetAttribute("Arrete") then
			Vehicule.asseoir(v, j, j == conducteur)
		end
	end
end

local function majFuite(p: Carte.Plan, v: Vehicule.Van, dt: number)
	local choc = Vehicule.conduire(v, dt, function(cf: CFrame): boolean
		return p.estSurLaRoute(cf.Position) and Vehicule.libre(cf)
	end, v.VitesseMax)
	if choc > Config.Van.ChocMin then
		v.Resistance -= (choc - Config.Van.ChocMin) * Config.Van.DegatsChoc
	end
	local position = Vehicule.position(v)
	local degats, frein = Police.mettreAJour(dt, position, v.Vitesse)
	v.Resistance -= degats
	v.Vitesse *= frein

	Reseau.definir("ResistanceVan", math.max(0, math.ceil(v.Resistance)))
	Reseau.definir("DistanceSortie", math.max(0, math.floor(position.Position.Z - p.ZSortie)))

	-- Un passager qui saute du van y est remis
	if os.clock() > prochainReassis then
		prochainReassis = os.clock() + 1
		asseoirTout(v)
	end

	if position.Position.Z <= p.ZSortie then
		task.spawn(terminer, true, "")
	elseif v.Resistance <= 0 then
		task.spawn(terminer, false, "Le van est hors d'usage : la police vous arrête.")
	end
end

local function demarrerFuite(declencheur: Player)
	local p = plan
	local v = van
	if enFuite or not p or not v then
		return
	end
	enFuite = true
	tempsAvantFuite = tempsCasse

	-- Le chauffeur conduit s'il est là, sinon celui qui a donné le départ
	conducteur = declencheur
	for _, j in participants do
		if Roles.aLeRole(j, "Chauffeur") and not Aterre.horsCombat(j) then
			conducteur = j
		end
	end
	Aterre.toutRelever()
	local c = conducteur :: Player
	c:SetAttribute("Conducteur", true)
	Vehicule.ouvrirPortes(v, false)
	asseoirTout(v)

	if alerteAtteinte then
		-- Course-poursuite : voitures derrière le van et barrages sur l'avenue
		local nbVoitures = Config.Police.VoituresPoursuite + (if #participants >= 5 then 1 else 0)
		local base = p.ZoneFuite.Position
		for i = 1, nbVoitures do
			-- Elles débarquent des deux bouts de la rue
			local cote = if i % 2 == 0 then 1 else -1
			local depart = p.Origine + Vector3.new(cote * 95, 0.5, -15 - i * 8)
			Police.creerVoiture(CFrame.lookAt(depart, base), p.Modele, true)
		end
		for _, centre in p.Barrages do
			local trou = math.random(-12, 12)
			Police.barrage(centre, p.LargeurRoute, trou, p.Modele)
		end
		Reseau.notifierTous(
			"La police vous prend en chasse ! Évitez les barrages et filez vers la sortie de la ville.",
			Color3.fromRGB(255, 70, 70)
		)
	else
		Reseau.notifierTous(
			"Personne ne vous suit. Roulez tranquillement jusqu'à la sortie de la ville.",
			Color3.fromRGB(120, 255, 140)
		)
	end
	Reseau.notifier(
		c,
		"Tu conduis ! Z/S (ou W/S) pour avancer et freiner, Q/D (ou A/D) pour tourner.",
		Color3.fromRGB(140, 230, 120)
	)
	Reseau.definir("Objectif", "Tout droit sur l'avenue jusqu'à la sortie de la ville !")
	Reseau.definir("ResistanceVan", math.ceil(v.Resistance))
	Reseau.definir("Phase", "Fuite")
end

-- Cinématique : le van arrive par l'avenue et se gare devant la bijouterie.
local function arrivee(p: Carte.Plan, v: Vehicule.Van)
	local a = p.DepartVan.Position
	local b = Vector3.new(p.Origine.X, a.Y, p.Origine.Z - 75)
	local parking = p.ParkingVan.Position
	local duree = Config.Van.DureeArrivee
	local t = 0
	while t < duree and plan == p do
		local dt = RunService.Heartbeat:Wait()
		t += dt
		local f = math.min(1, t / duree)
		local doux = 1 - (1 - f) ^ 2 -- ralentit à la fin
		local pos, direction
		if doux < 0.75 then
			local k = doux / 0.75
			pos = a:Lerp(b, k)
			direction = b - a
		else
			local k = (doux - 0.75) / 0.25
			pos = b:Lerp(parking, k)
			direction = (b - a):Lerp(parking - b, k)
		end
		Vehicule.placer(v, CFrame.lookAt(pos, pos + direction))
	end
	if plan ~= p then
		return
	end
	Vehicule.ouvrirPortes(v, true)
	task.wait(0.6)
	Vehicule.faireDescendre(v)
	task.wait()
	-- Tout le monde descend à l'arrière du van
	local arriere = Vehicule.position(v) * CFrame.new(0, 3, 14)
	for i, j in participants do
		local decalage = CFrame.new(((i - 1) % 4 - 1.5) * 3.5, 0, math.floor((i - 1) / 4) * 3.5)
		teleporter(j, arriere * decalage * CFrame.Angles(0, math.rad(180), 0))
		Reseau.notifier(j, `Ton rôle : {j:GetAttribute("NomRole")}`, Color3.fromRGB(255, 230, 120))
	end
	Reseau.definir("Phase", "Casse")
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

	local v = van
	if enFuite and v then
		majFuite(p, v, dt)
		return
	end

	Deplacement.avancerHorloge(dt)
	local cibles = ciblesSuspectes(p)
	Gardes.mettreAJour(dt, cibles)
	Civils.mettreAJour(dt, cibles)
	Cameras.mettreAJour(dt, cibles, Gardes.corps())
	Alarme.mettreAJour(dt)
	Mecaniques.mettreAJour(dt, tempsCasse)
	if Alarme.niveau() ~= "Calme" then
		suspicionAtteinte = true
	end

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
		-- Gyrophares d'alarme qui tournent
		for _, g in p.AlarmesMurales do
			g.Material = Enum.Material.Neon
			g.Color = Color3.fromRGB(255, 30, 30)
			g.CFrame *= CFrame.Angles(0, dt * 6, 0)
			local l = g:FindFirstChildOfClass("SpotLight")
			if l then
				l.Enabled = true
			end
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
	local lieu = Reseau.lire("Lieu")
	local p = Carte.construireCasse(if typeof(lieu) == "string" then lieu else "Bijouterie")
	plan = p

	Alarme.reinitialiser()
	tempsCasse = 0
	tempsPolice = -1
	alerteAtteinte = false
	suspicionAtteinte = false
	tempsAvantFuite = 0
	Aterre.demarrer({
		Cellule = p.Cellule,
		PorteCellule = p.PorteCellule,
		SortieCellule = p.SortieCellule,
		Participants = function()
			return participants
		end,
	})
	Gardes.creer(p.Routes, niveau.Gardes + p.GardesBonus, p.Modele)
	Civils.creer(p.RoutesCivils, p.NbCivils + (if nb >= 5 then 1 else 0), p.Telephones, p.Modele)
	Cameras.creer(p.Cameras, niveau.Cameras, p.Modele)
	Capacites.demarrer(p.Terminal, code)
	-- Accès par le toit : trappe d'aération <-> grille du couloir arrière
	local function passage(partie: BasePart, action: string, arrivee: CFrame)
		local invite = Instance.new("ProximityPrompt")
		invite.ActionText = action
		invite.ObjectText = "Conduit d'aération"
		invite.HoldDuration = 1.5
		invite.MaxActivationDistance = 7
		invite.RequiresLineOfSight = false
		invite:SetAttribute("Pose", "Crocheter")
		invite.Parent = partie
		invite.Triggered:Connect(function(joueur)
			if plan == p and not Aterre.horsCombat(joueur) and not joueur:GetAttribute("PorteCorps") then
				teleporter(joueur, arrivee)
			end
		end)
	end
	passage(p.Trappe, "Descendre par l'aération", p.SortieTrappe)
	passage(p.Grille, "Remonter sur le toit", p.SortieGrille)
	-- Le van part du bout de l'avenue, tourné vers la bijouterie
	local departVan = CFrame.lookAt(p.DepartVan.Position, p.DepartVan.Position + Vector3.new(0, 0, 1))
	local nouveauVan = Vehicule.construire(departVan, p.Modele)
	-- Améliorations achetées à la boutique (le meilleur niveau de l'équipe)
	nouveauVan.Resistance += 25 * Progression.niveauVan(participants, "Blindage")
	nouveauVan.VitesseMax += 6 * Progression.niveauVan(participants, "Moteur")
	nouveauVan.Braquage *= 1 + 0.15 * Progression.niveauVan(participants, "Pneus")
	van = nouveauVan
	enFuite = false
	Butin.demarrer({
		Modele = p.Modele,
		Vitrines = p.Vitrines,
		PorteCoffre = p.PorteCoffre,
		Clavier = p.Clavier,
		PilesOr = p.PilesOr,
		Van = nouveauVan.Depot,
		QuandDepot = function()
			Vehicule.ajouterSac(nouveauVan)
		end,
		ZoneFuite = p.ZoneFuite,
		Code = code,
		Participants = function()
			return participants
		end,
		AUnChauffeur = aUnChauffeur,
		QuandFuite = function(declencheur: Player)
			demarrerFuite(declencheur)
		end,
		Perceuse = p.Perceuse,
	})
	Mecaniques.demarrer(p, function()
		return participants
	end)

	local objectif = table.clone(p.Objectifs)
	table.insert(
		objectif,
		if aUnChauffeur
			then "Fin : tout le monde au van, le chauffeur démarre (R) et conduit"
			else "Fin : tout le monde au van, puis « Partir » (R) : tu conduis"
	)
	Reseau.definir("NomLieu", p.Nom)
	Reseau.definir("Objectif", table.concat(objectif, "\n"))
	Reseau.definir("NbJoueursCasse", nb)
	Reseau.definir("TempsPolice", -1)
	Reseau.definir("CamerasCoupees", false)
	Reseau.definir("Resultat", "")
	Reseau.definir("ResistanceVan", -1)
	Reseau.definir("DistanceSortie", -1)
	Reseau.definir("Phase", "Arrivee")

	-- Tout le monde monte dans le van pour la cinématique d'arrivée
	for _, j in participants do
		Tenues.habiller(j)
		Vehicule.asseoir(nouveauVan, j, false)
	end

	enCasse = true
	boucle = RunService.Heartbeat:Connect(chaqueFrame)
	task.spawn(arrivee, p, nouveauVan)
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
			`OPÉRATION MINUIT · {Lieux.trouver(Reseau.lire("Lieu")).Nom}\nMontez sur la zone verte pour partir en mission\n{#sur} / {requis} joueur{if requis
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
	joueur.CharacterAdded:Connect(function(perso)
		Poses.reinitialiser(joueur)
		Tenues.oublier(joueur)
		-- Un membre de l'équipe qui réapparaît revient dans la rue, devant la bijouterie
		local p = plan
		if enCasse and p and table.find(participants, joueur) then
			task.wait()
			Tenues.habiller(joueur)
			local v = van
			if Aterre.reapparition(joueur) then
				return
			elseif v and (enFuite or Reseau.lire("Phase") == "Arrivee") then
				Vehicule.asseoir(v, joueur, joueur == conducteur)
			else
				perso:PivotTo(p.Departs[1])
			end
		end
	end)
end

function Partie.demarrer()
	Carte.ambiance()
	Poses.demarrer()
	qg = Carte.construireQG()
	Progression.demarrer(qg.Boutique)

	-- Tableau des cibles : n'importe qui choisit le prochain casse, au QG
	local function surlignerCible()
		local choisi = Reseau.lire("Lieu")
		for _, c in qg.Cibles do
			local lieu = Lieux.trouver(c.Id)
			c.Cadre.Color = if c.Id == choisi then lieu.Couleur else Color3.fromRGB(70, 70, 80)
		end
	end
	for _, c in qg.Cibles do
		local lieu = Lieux.trouver(c.Id)
		local invite = Instance.new("ProximityPrompt")
		invite.ActionText = "Choisir ce casse"
		invite.ObjectText = lieu.Nom
		invite.HoldDuration = 0.5
		invite.MaxActivationDistance = 12
		invite.RequiresLineOfSight = false
		invite.Parent = c.Panneau
		invite.Triggered:Connect(function(joueur)
			local phase = Reseau.lire("Phase")
			if phase ~= "Lobby" and phase ~= "Decompte" then
				Reseau.notifier(joueur, "Une mission est déjà en cours.")
				return
			end
			if Reseau.lire("Lieu") == lieu.Id then
				return
			end
			Reseau.definir("Lieu", lieu.Id)
			Reseau.definir("NomLieu", lieu.Nom)
			surlignerCible()
			Reseau.notifierTous(`{joueur.DisplayName} a choisi la cible : {lieu.Nom}`, lieu.Couleur)
		end)
	end
	surlignerCible()
	Players.PlayerAdded:Connect(nouveauJoueur)
	for _, j in Players:GetPlayers() do
		nouveauJoueur(j)
	end
	task.spawn(boucleQG)
end

return Partie
