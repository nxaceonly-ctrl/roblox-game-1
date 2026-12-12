--!strict
-- Toutes les cinématiques : intro, tournage et montage, achat, petit boulot,
-- nuit et lever du jour, livraison des cartons, déballage, montée de niveau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Anims = require(ReplicatedStorage.Shared.Anims)
local Voiture = require(ReplicatedStorage.Shared.Voiture)
local Objets = require(ReplicatedStorage.Shared.Objets)
local Outils = require(ReplicatedStorage.Shared.Outils)
local Interface = require(script.Parent.Interface)
local Cinematique = require(script.Parent.Cinematique)
local Tournage = require(script.Parent.Tournage)
local Publication = require(script.Parent.Publication)
local Ui = require(script.Parent.Ui)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Createurs = require(ReplicatedStorage.Shared.Createurs)

local joueur = Players.LocalPlayer
local V = Vector3.new
local CAM = Lieux.Cameras

local Scenes = {}

-- ---------------------------------------------------------------- outils

local function sousTitre(texte: string, duree: number)
	task.spawn(Interface.SousTitre, texte, duree)
end

local function perso(): (Model?, Humanoid?, BasePart?)
	local p = joueur.Character
	if not p then
		return nil, nil, nil
	end
	return p, p:FindFirstChildOfClass("Humanoid"), p:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function copierPnj(nom: string): Model?
	local dossier = ReplicatedStorage:WaitForChild("Modeles", 10)
	local modele = dossier and dossier:WaitForChild(nom, 10)
	if not modele then
		return nil
	end
	local m = (modele :: Model):Clone()
	m.Parent = workspace
	return m
end

-- Fait marcher un PNJ local d'un point à un autre (animation de marche + déplacement)
local function marcher(m: Model, de: Vector3, a: Vector3, vitesse: number)
	local h = m:FindFirstChildOfClass("Humanoid")
	local piste = h and Anims.Jouer(h, "walk", true, vitesse / 14)
	local hauteur = 2.95
	local direction = (a - de) * V(1, 0, 1)
	local duree = direction.Magnitude / vitesse
	local t0 = os.clock()
	while os.clock() - t0 < duree do
		local k = (os.clock() - t0) / duree
		local pos = de:Lerp(a, k)
		m:PivotTo(CFrame.lookAt(pos + V(0, hauteur, 0), pos + V(0, hauteur, 0) + direction))
		RunService.RenderStepped:Wait()
	end
	m:PivotTo(CFrame.lookAt(a + V(0, hauteur, 0), a + V(0, hauteur, 0) + direction))
	if piste then
		piste:Stop(0.2)
	end
end

local function poserPnj(m: Model, pos: Vector3, regard: Vector3)
	m:PivotTo(CFrame.lookAt(pos + V(0, 2.95, 0), V(regard.X, pos.Y + 2.95, regard.Z)))
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		Anims.Jouer(h, "idle", true)
	end
end

local function geste(m: Model?, nom: string)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if h then
		local piste = Anims.Jouer(h, nom, false)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
end

-- ---------------------------------------------------------------- intro

function Scenes.Intro()
	local _, humanoide, racine = perso()
	while not racine do
		task.wait(0.2)
		_, humanoide, racine = perso()
	end
	Cinematique.Debut()
	Interface.Fondu(true, 0.01)

	-- le joueur sur le pas de la porte, les parents sur le trottoir
	local seuil = V(0, Lieux.HauteurTrottoir, -20.6);
	(racine :: BasePart).Anchored = true;
	(racine :: BasePart).CFrame = CFrame.lookAt(seuil + V(0, 3, 0), V(0, 3.6, -14))
	local voiture = Voiture.Construire("Berline", Color3.fromRGB(70, 120, 170))
	voiture:PivotTo(CFrame.new(7, 0, -10.2) * CFrame.Angles(0, math.rad(90), 0))
	voiture.Parent = workspace
	Outils.P({
		Nom = "Valises",
		Taille = V(3.6, 1.2, 4),
		CF = voiture:GetPivot() * CFrame.new(0, 4.9, -0.5),
		Couleur = Color3.fromRGB(140, 80, 50),
		Mat = Enum.Material.Fabric,
		Parent = voiture,
	})
	local mere = copierPnj("Mere")
	local pere = copierPnj("Pere")
	if mere then
		poserPnj(mere, V(-1.8, Lieux.HauteurTrottoir, -16.8), seuil)
	end
	if pere then
		poserPnj(pere, V(1.8, Lieux.HauteurTrottoir, -16.6), seuil)
	end

	Interface.TexteNoir("Ce matin-là, tes parents partent vivre au soleil.", 2.6)

	-- plan large de la rue
	Cinematique.Placer(CAM.IntroRue, 55)
	Interface.Fondu(false, 1.2)
	Cinematique.Mouvement(CAM.IntroRue, { V(-22, 7, 0), V(0, 4.5, -19) }, 3.5, 55, 50)

	-- plan rapproché
	Cinematique.Placer(CAM.IntroRueProche, 45)
	geste(mere, "wave")
	sousTitre("Maman : « Prends soin de l'appart, mon grand ! On t'a laissé une lettre sur la table. »", 3.2)
	Cinematique.Mouvement(CAM.IntroRueProche, { V(-8, 5.2, -9.5), V(1, 4.6, -19) }, 3.4, 45, 42)
	geste(pere, "point")
	sousTitre("Papa : « Et lance enfin cette chaîne dont tu nous parles depuis des années ! »", 3.2)
	Cinematique.Mouvement({ V(-8, 5.2, -9.5), V(1, 4.6, -19) }, { V(-6.5, 5, -10.5), V(1.5, 4.5, -18.5) }, 3.4, 42, 40)

	-- ils rejoignent la voiture
	local camSuivi = { V(-6, 6, -19.8), V(4, 3.5, -12) }
	Cinematique.Placer(camSuivi, 55)
	local fils = {}
	if mere then
		table.insert(
			fils,
			task.spawn(marcher, mere, V(-1.8, Lieux.HauteurTrottoir, -16.8), V(3, Lieux.HauteurTrottoir, -13.6), 7)
		)
	end
	if pere then
		table.insert(
			fils,
			task.spawn(marcher, pere, V(1.8, Lieux.HauteurTrottoir, -16.6), V(9.5, Lieux.HauteurTrottoir, -13.6), 7)
		)
	end
	if humanoide then
		Anims.Jouer(humanoide, "wave", false)
	end
	Cinematique.Mouvement(camSuivi, { V(-4.5, 5.6, -19.2), V(6, 3.5, -11) }, 2.4, 55, 50)
	for _, m in { mere, pere } do
		if m then
			m:Destroy()
		end
	end

	-- la voiture s'en va
	local depart = voiture:GetPivot()
	local roues = {}
	for _, p in voiture:GetChildren() do
		if p.Name == "Roue" and p:IsA("BasePart") then
			table.insert(roues, { Part = p, Decalage = depart:ToObjectSpace(p.CFrame) })
		end
	end
	sousTitre("Et la voiture disparaît au bout de la rue.", 3.8)
	Cinematique.Suivre(4.2, function(t)
		local x = 7 + t * t * 5
		local z = -10.2 + math.clamp(t / 1.6, 0, 1) * 5
		local pivot = CFrame.new(x, 0, z)
			* CFrame.Angles(0, math.rad(90 - math.clamp(1 - math.abs(t - 0.8) / 0.8, 0, 1) * 15), 0)
		voiture:PivotTo(pivot)
		for _, r in roues do
			r.Part.CFrame = pivot * r.Decalage * CFrame.Angles(t * t * 6, 0, 0)
		end
		return V(-6, 5, -17), V(x, 3, z)
	end)
	voiture:Destroy()

	-- l'appart vide
	Interface.Fondu(true, 0.8);
	(racine :: BasePart).CFrame = CFrame.lookAt(Lieux.A(3.5, 3, 11.5), Lieux.A(6.5, 3, 9))
	Cinematique.Placer(CAM.IntroAppart, 60)
	Interface.Fondu(false, 1)
	sousTitre("L'appart est presque vide. Un matelas, une vieille télé, une lampe qui clignote…", 3.6)
	Cinematique.Mouvement(CAM.IntroAppart, { Lieux.A(-2, 8, 6), Lieux.A(-17, 3.5, -11) }, 3.8, 60, 55)
	sousTitre("…et une lettre sur la table.", 2.4)
	Cinematique.Mouvement(
		{ Lieux.A(-2, 8, 6), Lieux.A(-17, 3.5, -11) },
		{ Lieux.A(9.5, 6.5, 12.5), Lieux.A(6.3, 3, 9) },
		2.6,
		55,
		40
	)

	Interface.Lettre():Wait();
	(racine :: BasePart).Anchored = false
	Cinematique.Fin()
end

-- ---------------------------------------------------------------- tournage

-- Un créateur de la ville vient tourner avec toi : on copie son personnage à côté du joueur
local function partenaire(id: string?, racine: BasePart?): Model?
	local c = id and Createurs.Obtenir(id)
	if not c or not racine then
		return nil
	end
	local monde = workspace:FindFirstChild("Monde")
	local dossier = monde and monde:FindFirstChild("Voisins", true)
	local original = dossier and dossier:FindFirstChild(c.Nom)
	if not original or not original:IsA("Model") then
		return nil
	end
	local m = original:Clone()
	for _, e in m:GetDescendants() do
		if e:IsA("ProximityPrompt") or e:IsA("BillboardGui") then
			e:Destroy()
		end
	end
	m:PivotTo(racine.CFrame * CFrame.new(3.2, 0, 0.6) * CFrame.Angles(0, math.rad(-15), 0))
	m.Parent = workspace
	geste(m, "wave")
	return m
end

-- Plan au drone : il décolle de la main du joueur et tourne autour en montant
local function planDrone(racine: BasePart, gamme: number)
	local id = if gamme >= 2 then "drone_pro" else "drone_mini"
	local drone = Objets.Construire(id)
	for _, p in drone:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			if p.Name == "Socle" or p.Name == "H" or p.Name == "H2" then
				p.Transparency = 1
			end
		end
	end
	drone.Parent = workspace
	local centre = racine.Position
	local depart = os.clock()
	local connexion = RunService.RenderStepped:Connect(function()
		local t = os.clock() - depart
		local h = math.min(14, 2 + t * 5)
		local a = t * 0.8
		drone:PivotTo(CFrame.new(centre + V(math.cos(a) * 6, h, math.sin(a) * 6)) * CFrame.Angles(0, -a, 0))
		for _, p in drone:GetDescendants() do
			if p.Name == "Helice" and p:IsA("BasePart") then
				p.CFrame *= CFrame.Angles(0, 0.9, 0)
			end
		end
	end)
	local etiquette = Ui.Texte(
		Interface.Ecran(),
		"🚁 DRONE · 4K · ● REC",
		UDim2.fromOffset(400, 30),
		UDim2.fromOffset(40, 40),
		20,
		Color3.new(1, 1, 1),
		true
	)
	etiquette.ZIndex = 45
	Cinematique.Bandes(true)
	Cinematique.Suivre(5.5, function(t)
		local a = t * 0.45
		local r = 14 + t * 10
		local pos = centre + V(math.cos(a) * r, 10 + t * 9, math.sin(a) * r)
		return pos, centre + V(0, 1.5, 0)
	end)
	connexion:Disconnect()
	drone:Destroy()
	etiquette:Destroy()
end

export type DonneesTournage = {
	Format: string,
	Lieu: string,
	Genre: string,
	Facilite: number,
	Jeux: { string },
	Titres: { [string]: string },
	Drone: number,
	Collab: string?,
	Ordinateur: number,
	Plan: { Vector3 }?,
	PlanMontage: { Vector3 }?,
	Monteuse: boolean?,
	HeureFin: number?,
	Jour: number?,
}

function Scenes.Tournage(d: DonneesTournage): any
	local format = Formats.Obtenir(d.Format)
	local nomFormat = if format then format.Nom else "Vidéo"
	local _, h, racine = perso()
	if d.Genre == "bureau" then
		task.wait(0.4) -- le temps de s'asseoir
	end
	Cinematique.Debut(false)
	local ami = partenaire(d.Collab, racine)
	if d.Plan then
		Cinematique.Placer(d.Plan, 48)
		Cinematique.Mise(3.4, 2)
	elseif d.Genre == "bureau" then
		Cinematique.Placer(CAM.Webcam, 48)
		Cinematique.Mise(3.4, 2)
	elseif racine and h then
		-- dehors ou en cuisine : le joueur se filme face caméra
		local devant = racine.CFrame * CFrame.new(if ami then 1.8 else 0.6, 1.6, -6.5)
		Cinematique.Placer({ devant.Position, racine.Position + V(if ami then 1.5 else 0, 1.6, 0) }, 55)
		Anims.Jouer(h, "wave", false)
	end

	-- le tournage : une ou plusieurs manches de mini-jeux
	local total = 0
	for i, jeu in d.Jeux do
		local titre = if #d.Jeux > 1 then `{nomFormat} · manche {i}/{#d.Jeux}` else nomFormat
		total += Tournage.Jouer(titre, jeu, d.Facilite, true)
	end
	local score = total / math.max(1, #d.Jeux)

	if d.Drone > 0 and racine then
		planDrone(racine, d.Drone)
	end
	if ami then
		geste(ami, "cheer")
	end

	-- montage : par-dessus l'épaule au bureau, sur le téléphone ailleurs
	Cinematique.Bandes(false)
	if d.PlanMontage then
		Cinematique.Placer(d.PlanMontage, 50)
	elseif d.Genre == "bureau" and not d.Plan then
		Cinematique.Placer(CAM.Montage, 50)
	elseif racine then
		Cinematique.Placer(
			{ (racine.CFrame * CFrame.new(1.5, 2.6, 2.5)).Position, racine.Position + V(0, 1.2, -1) },
			50
		)
	end
	local parLea = d.Monteuse == true and Publication.ConfierMontage()
	local montage, musique, betisier, rythme = 0.85, "", false, ""
	if not parLea then
		montage, musique, betisier, rythme = Publication.Montage(d.Format, score, d.Ordinateur)
	end
	local miniature = Publication.Miniature(d.Format, d.Drone > 0, d.Jour)
	local ton = Publication.Titre(d.Titres)
	local programme = Publication.Programmer(d.Format, d.HeureFin or 12)
	Interface.Progression("Mise en ligne", 1.2)
	if ami then
		ami:Destroy()
	end
	Cinematique.Fin()
	return {
		Score = score,
		Montage = montage,
		Musique = musique,
		Betisier = betisier,
		Rythme = rythme,
		Programme = programme,
		Miniature = miniature,
		Ton = ton,
		Monteuse = parLea,
	}
end

-- ---------------------------------------------------------------- magasin

-- ---------------------------------------------------------------- communauté

local function flash()
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = 80
	f.Parent = Interface.Ecran()
	TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	task.delay(0.7, function()
		f:Destroy()
	end)
end

-- Selfie avec un fan : vue du téléphone tenu à bout de bras, clic, flash
function Scenes.Selfie(donnees: { Fan: Model? })
	local _, h, racine = perso()
	if not racine then
		return
	end
	Cinematique.Debut(false)
	local fan = donnees.Fan
	local fanRacine = fan and fan:FindFirstChild("HumanoidRootPart") :: BasePart?
	local milieu = if fanRacine then (racine.Position + fanRacine.Position) / 2 else racine.Position
	local face = racine.CFrame.LookVector
	local cam = milieu + face * 5 + V(0, 2.2, 0)
	Cinematique.Placer({ cam, milieu + V(0, 1.8, 0) }, 60)
	if h then
		Anims.Jouer(h, "cheer", false)
	end
	geste(fan, "wave")
	local cadre =
		Ui.Boite(Interface.Ecran(), UDim2.fromScale(0.5, 0.7), UDim2.fromScale(0.25, 0.15), Color3.new(0, 0, 0), 24)
	cadre.BackgroundTransparency = 1
	cadre.ZIndex = 70
	Ui.Contour(cadre, Color3.new(1, 1, 1), 4)
	local t = Ui.Texte(
		cadre,
		"📸 3… 2… 1…",
		UDim2.new(1, 0, 0, 40),
		UDim2.new(0, 0, 1, 10),
		24,
		Color3.new(1, 1, 1),
		true
	)
	t.TextXAlignment = Enum.TextXAlignment.Center
	task.wait(1.6)
	flash()
	t.Text = "📸 Clic ! Le fan est aux anges."
	task.wait(1.2)
	cadre:Destroy()
	Cinematique.Fin()
end

-- Photo de groupe à la fin du meet-up
function Scenes.PhotoGroupe(_donnees: any)
	local _, h, racine = perso()
	if not racine then
		return
	end
	Cinematique.Debut(true)
	local devant = racine.CFrame * CFrame.new(0, 4, -16)
	Cinematique.Mouvement(
		{ devant.Position + V(0, 6, 0), racine.Position + V(0, 2, 0) },
		{ devant.Position, racine.Position + V(0, 2.5, 0) },
		2,
		60,
		50
	)
	if h then
		Anims.Jouer(h, "cheer", false)
	end
	local monde = workspace:FindFirstChild("Monde")
	local foule = monde and monde:FindFirstChild("FouleMeetUp")
	if foule then
		for _, m in foule:GetChildren() do
			if m:IsA("Model") then
				geste(m, "cheer")
			end
		end
	end
	sousTitre("Tout le monde dit « CHEESE » !", 2)
	task.wait(1.4)
	flash()
	Interface.Confettis()
	task.wait(1.5)
	Cinematique.Fin()
end

function Scenes.Achat(donnees: { Nom: string, Prix: number })
	Cinematique.Debut()
	Cinematique.Placer(CAM.Comptoir, 45)
	sousTitre(`Marco : « Merci ! Ton {donnees.Nom} sera devant ta porte demain matin. »`, 3)
	Cinematique.Mouvement(CAM.Comptoir, { CAM.Comptoir[1] + V(1.2, -0.4, 1.2), CAM.Comptoir[2] }, 3.0, 45, 38)
	Cinematique.Fin()
end

function Scenes.Travail(donnees: { Heures: number, Paye: number })
	Cinematique.Debut()
	Interface.Fondu(true, 0.6)
	Interface.TexteNoir(`{donnees.Heures} heures plus tard…`, 1.4)
	Cinematique.Placer(CAM.Magasin, 60)
	Interface.Fondu(false, 0.6)
	sousTitre("Marco : « Bon boulot ! Les rayons n'ont jamais été aussi bien rangés. »", 2.6)
	Cinematique.Mouvement(CAM.Magasin, { V(-6, 7.2, 28), V(9, 3.5, 38) }, 2.4, 60, 55)
	Cinematique.Fin()
end

-- ---------------------------------------------------------------- nuit, livraison, réveil

local function cartonsVisibles(visibles: boolean)
	local monde = workspace:FindFirstChild("Monde")
	local cartons = monde and monde:FindFirstChild("Cartons")
	if not cartons then
		return
	end
	for _, p in cartons:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if visibles then 0 else 1
		elseif p:IsA("SurfaceGui") then
			p.Enabled = visibles
		elseif p:IsA("ProximityPrompt") then
			p.Enabled = visibles
		end
	end
end

local function livraison()
	cartonsVisibles(false)
	local camion = Voiture.Construire("Camionnette", Color3.fromRGB(245, 245, 245), "LIVRAISON EXPRESS")
	camion.Parent = workspace
	local livreur = copierPnj("Livreur")
	local arretX = -9
	local function placerCamion(x: number, z: number)
		camion:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(90), 0))
	end
	placerCamion(-80, -6)
	Cinematique.Placer(CAM.Livraison, 50)
	Interface.Fondu(false, 0.8)
	sousTitre("8 h 02 : la camionnette de livraison arrive.", 3)
	Cinematique.Suivre(3.2, function(t)
		local k = TweenService:GetValue(math.clamp(t / 3.2, 0, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local x = -80 + (arretX + 80) * k
		local z = -6 - math.clamp((t - 1.8) / 1.4, 0, 1) * 3.6
		placerCamion(x, z)
		return CAM.Livraison[1], V(x * 0.4, 3, -14)
	end)

	if livreur then
		local carton = Outils.P({
			Nom = "CartonPorte",
			Taille = V(2, 1.6, 1.7),
			Pos = V(0, -50, 0),
			Couleur = Color3.fromRGB(190, 145, 95),
			Mat = Enum.Material.Cardboard,
			Parent = livreur,
			Collision = false,
		})
		local suivi = RunService.RenderStepped:Connect(function()
			carton.CFrame = livreur:GetPivot() * CFrame.new(0, -0.4, -1.4)
		end)
		local h = livreur:FindFirstChildOfClass("Humanoid")
		local depart = V(-4, Lieux.HauteurTrottoir, -12.8)
		local porte = V(0.5, Lieux.HauteurTrottoir, -17.6)
		Cinematique.Placer({ V(6, 5, -8), V(-1.5, 3.5, -15) }, 50)
		marcher(livreur, depart, porte, 9)
		suivi:Disconnect()
		carton:Destroy()
		cartonsVisibles(true)
		Cinematique.Secousse(0.15, 0.25)
		if h then
			Anims.Jouer(h, "wave", false)
		end
		sousTitre("Le livreur : « Électro Comptoir, livraison ! Je vous laisse ça devant la porte. »", 2.6)
		task.wait(2.2)
		marcher(livreur, porte, depart, 10)
		livreur:Destroy()
	else
		cartonsVisibles(true)
	end
	-- la camionnette repart
	Cinematique.Suivre(2.4, function(t)
		local x = arretX + t * t * 9
		placerCamion(x, -9.6 + math.clamp(t / 1.2, 0, 1) * 3.6)
		return CAM.Livraison[1], V(x * 0.5, 3, -14)
	end)
	camion:Destroy()
end

function Scenes.Nuit(avecLivraison: boolean, rapport: any, reveiller: () -> ())
	Cinematique.Debut()
	local planLit = rapport.PlanLit or CAM.LitDessus
	Cinematique.Placer(planLit, 55)
	local recul = (planLit[2] - planLit[1]) * Vector3.new(1, 0, 1)
	local approche = if recul.Magnitude > 0 then recul.Unit * 2 else V(0, 0, -2)
	Cinematique.Mouvement(planLit, { planLit[1] + V(0, -2.5, 0) + approche, planLit[2] }, 2.6, 55, 45)
	Interface.Fondu(true, 1)
	-- le jour se lève sur la rue (le serveur fait avancer le ciel)
	Cinematique.Placer(CAM.Aube, 65)
	Interface.Fondu(false, 0.8)
	sousTitre("Le lendemain matin…", 2.5)
	Cinematique.Mouvement(CAM.Aube, { V(-24, 4, 6), V(4, 12, -30) }, 4.2, 65, 60)
	if avecLivraison then
		Interface.Fondu(true, 0.5)
		livraison()
	end
	Interface.Fondu(true, 0.6)
	reveiller()
	task.wait(0.4)
	Cinematique.Fin()
	Interface.Fondu(false, 0.8)
	Interface.Rapport(rapport)
	if rapport.NiveauApres > rapport.NiveauAvant then
		Scenes.NiveauSuperieur()
	end
end

function Scenes.NiveauSuperieur()
	local _, humanoide = perso()
	if humanoide then
		local piste = Anims.Jouer(humanoide, "cheer", false)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
	Interface.Confettis()
end

-- ---------------------------------------------------------------- déballage

function Scenes.Deballage(donnees: { Id: string, Nom: string, Carton: CFrame, Cible: CFrame })
	Cinematique.Debut()
	local base = donnees.Carton
	local centre = base.Position + V(0, 1, 0)
	Cinematique.Placer({ centre + V(-2.5, 3.2, 5), centre }, 45)
	Cinematique.Mise(6, 2)

	-- trouver le carton et ouvrir ses rabats
	local monde = workspace:FindFirstChild("Monde")
	local cartons = monde and monde:FindFirstChild("Cartons")
	local modele: Model? = nil
	if cartons then
		for _, c in cartons:GetChildren() do
			if c:IsA("Model") and (c:GetPivot().Position - base.Position).Magnitude < 0.5 then
				modele = c
			end
		end
	end
	if modele then
		local scotch = modele:FindFirstChild("Scotch") :: BasePart?
		if scotch then
			TweenService:Create(scotch, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
		for _, nom in { "RabatG", "RabatD" } do
			local rabat = modele:FindFirstChild(nom) :: BasePart?
			if rabat then
				local sens = if nom == "RabatG" then 1 else -1
				local charniere = rabat.CFrame * CFrame.new(-0.5 * sens, 0, 0)
				local ouvert = charniere * CFrame.Angles(0, 0, math.rad(130 * sens)) * CFrame.new(0.5 * sens, 0, 0)
				TweenService:Create(rabat, TweenInfo.new(0.7, Enum.EasingStyle.Back), { CFrame = ouvert }):Play()
			end
		end
	end
	task.wait(0.8)

	-- l'objet sort du carton en tournant
	local mini = Objets.Miniature(donnees.Id, 2.2)
	for _, p in mini:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
		end
	end
	mini.Parent = workspace
	local brillance = Instance.new("Part")
	brillance.Anchored = true
	brillance.CanCollide = false
	brillance.Transparency = 1
	brillance.Size = V(1, 1, 1)
	brillance.Position = centre + V(0, 1, 0)
	brillance.Parent = workspace
	local etincelles = Instance.new("Sparkles")
	etincelles.SparkleColor = Color3.fromRGB(255, 220, 120)
	etincelles.Parent = brillance
	local lumiere = Instance.new("PointLight")
	lumiere.Color = Color3.fromRGB(255, 230, 170)
	lumiere.Range = 10
	lumiere.Brightness = 2
	lumiere.Parent = brillance
	sousTitre(`📦 {donnees.Nom} !`, 2.4)
	local t0 = os.clock()
	while os.clock() - t0 < 2.2 do
		local t = (os.clock() - t0) / 2.2
		local k = TweenService:GetValue(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		mini:PivotTo(CFrame.new(centre + V(0, 0.2 + k * 2.2, 0)) * CFrame.Angles(0, t * math.pi * 2, 0))
		RunService.RenderStepped:Wait()
	end
	Interface.Fondu(true, 0.4)
	mini:Destroy()
	brillance:Destroy()
	task.wait(0.3)

	-- on va voir l'objet installé
	-- (l'objet est souvent contre un mur : on le filme depuis le milieu de la pièce)
	-- on vise le vrai objet installé (sa boîte englobante), sinon sa place prévue
	local cible = donnees.Cible
	local pos = cible.Position
	local rayon = 3
	local t1 = os.clock()
	local installe: Model? = nil
	while not installe and os.clock() - t1 < 2 do
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("IdObjet") == donnees.Id then
				installe = m
				break
			end
		end
		if not installe then
			task.wait(0.15)
		end
	end
	if installe then
		local cf, taille = installe:GetBoundingBox()
		pos = cf.Position - V(0, 1.5, 0)
		rayon = math.max(taille.X, taille.Y, taille.Z)
	end
	local vers = (Lieux.A(0, 0, 0) - pos) * V(1, 0, 1)
	if vers.Magnitude < 1 then
		vers = V(0, 0, 1)
	end
	vers = vers.Unit
	local regard = pos + V(0, 1.5, 0)
	local de = Cinematique.MeilleurPlan(regard, math.clamp(rayon * 1.6 + 3, 6, 12), 2.8, vers)
	local a = regard + (de - regard) * 0.78 + (de - regard):Cross(V(0, 1, 0)).Unit * 1.2
	Cinematique.Placer({ de, regard }, 50)
	Interface.Fondu(false, 0.5)
	Cinematique.Mouvement({ de, regard }, { a, regard }, 2.4, 50, 45)
	Cinematique.Fin()
end

return Scenes
