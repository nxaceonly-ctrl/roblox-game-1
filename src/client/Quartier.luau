--!strict
-- La ville du lot 3, côté joueur : météo (pluie, neige, brouillard, nuages), couleurs des saisons,
-- grande roue et carrousel qui tournent, vagues de la mer, lumières du concert, boutiques,
-- balise de livraison, bus, sorties (concert, grande roue) et l'animal qui te suit.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Animaux = require(ReplicatedStorage.Shared.Animaux)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Interface = require(script.Parent.Interface)
local Cinematique = require(script.Parent.Cinematique)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local joueur = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ActionTel = Remotes:WaitForChild("ActionTel") :: RemoteEvent
local BoutiqueRemote = Remotes:WaitForChild("Boutique") :: RemoteEvent

local Quartier = {}

-- ---------------------------------------------------------------- météo

local emetteurPluie: ParticleEmitter
local emetteurNeige: ParticleEmitter
local nuagePluie: Part

local function creerMeteo()
	nuagePluie = Instance.new("Part")
	nuagePluie.Name = "NuageMeteo"
	nuagePluie.Anchored = true
	nuagePluie.CanCollide = false
	nuagePluie.CanQuery = false
	nuagePluie.CanTouch = false
	nuagePluie.Transparency = 1
	nuagePluie.Size = Vector3.new(120, 1, 120)
	nuagePluie.Parent = workspace

	emetteurPluie = Instance.new("ParticleEmitter")
	emetteurPluie.Name = "Pluie"
	emetteurPluie.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emetteurPluie.Color = ColorSequence.new(Color3.fromRGB(190, 205, 230))
	emetteurPluie.LightEmission = 0
	emetteurPluie.Transparency = NumberSequence.new(0.35)
	emetteurPluie.Size = NumberSequence.new(0.12)
	emetteurPluie.Squash = NumberSequence.new(3.5)
	emetteurPluie.Orientation = Enum.ParticleOrientation.VelocityParallel
	emetteurPluie.EmissionDirection = Enum.NormalId.Bottom
	emetteurPluie.Speed = NumberRange.new(90, 110)
	emetteurPluie.Lifetime = NumberRange.new(0.6, 0.8)
	emetteurPluie.Acceleration = Vector3.new(4, 0, 0)
	emetteurPluie.Rate = 0
	emetteurPluie.Parent = nuagePluie

	emetteurNeige = Instance.new("ParticleEmitter")
	emetteurNeige.Name = "Neige"
	emetteurNeige.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emetteurNeige.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	emetteurNeige.LightEmission = 0.2
	emetteurNeige.Size = NumberSequence.new(0.35)
	emetteurNeige.EmissionDirection = Enum.NormalId.Bottom
	emetteurNeige.Speed = NumberRange.new(6, 10)
	emetteurNeige.SpreadAngle = Vector2.new(25, 25)
	emetteurNeige.Lifetime = NumberRange.new(5, 7)
	emetteurNeige.RotSpeed = NumberRange.new(-60, 60)
	emetteurNeige.Rate = 0
	emetteurNeige.Parent = nuagePluie
end

-- réglages visuels par temps : particules, densité de l'atmosphère, nuages, exposition
local REGLAGES: { [string]: { Pluie: number, Neige: number, Densite: number, Couverture: number, Expo: number } } = {
	soleil = { Pluie = 0, Neige = 0, Densite = 0.3, Couverture = 0.45, Expo = 0.1 },
	nuages = { Pluie = 0, Neige = 0, Densite = 0.36, Couverture = 0.8, Expo = -0.1 },
	pluie = { Pluie = 900, Neige = 0, Densite = 0.45, Couverture = 0.92, Expo = -0.35 },
	orage = { Pluie = 1600, Neige = 0, Densite = 0.5, Couverture = 1, Expo = -0.5 },
	neige = { Pluie = 0, Neige = 500, Densite = 0.48, Couverture = 0.85, Expo = -0.05 },
	brouillard = { Pluie = 0, Neige = 0, Densite = 0.72, Couverture = 0.7, Expo = -0.2 },
}

local tempsActuel = ""
local function appliquerMeteo()
	local temps = workspace:GetAttribute("Meteo")
	if type(temps) ~= "string" or temps == tempsActuel then
		return
	end
	tempsActuel = temps
	local r = REGLAGES[temps] or REGLAGES.soleil
	emetteurPluie.Rate = r.Pluie
	emetteurNeige.Rate = r.Neige
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		TweenService:Create(atmo, TweenInfo.new(4), { Density = r.Densite }):Play()
	end
	local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if nuages then
		TweenService:Create(nuages, TweenInfo.new(4), { Cover = r.Couverture }):Play()
	end
	TweenService:Create(Lighting, TweenInfo.new(4), { ExposureCompensation = r.Expo }):Play()
end

-- éclairs pendant l'orage
local function eclairs()
	while true do
		task.wait(math.random(6, 14))
		if tempsActuel == "orage" then
			local avant = Lighting.ExposureCompensation
			Lighting.ExposureCompensation = 1.6
			task.wait(0.08)
			Lighting.ExposureCompensation = avant
			task.wait(0.12)
			Lighting.ExposureCompensation = 1.1
			task.wait(0.06)
			Lighting.ExposureCompensation = avant
		end
	end
end

-- ---------------------------------------------------------------- saisons : couleur des arbres

local TEINTES: { [string]: Color3? } = {
	Printemps = Color3.fromRGB(150, 200, 120),
	["Été"] = nil, -- couleurs d'origine
	Automne = Color3.fromRGB(215, 120, 45),
	Hiver = Color3.fromRGB(225, 232, 236),
}
local saisonActuelle = ""
local couleursOrigine: { [BasePart]: Color3 } = {}

local function appliquerSaison()
	local saison = workspace:GetAttribute("Saison")
	if type(saison) ~= "string" or saison == saisonActuelle then
		return
	end
	saisonActuelle = saison
	local teinte = TEINTES[saison]
	local monde = workspace:FindFirstChild("Monde")
	if not monde then
		return
	end
	for _, d in monde:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Feuillage" then
			local origine = couleursOrigine[d]
			if not origine then
				origine = d.Color
				couleursOrigine[d] = origine
			end
			d.Color = if teinte then origine:Lerp(teinte, 0.65) else origine
		end
	end
end

-- ---------------------------------------------------------------- manèges, mer, concert

type Manege = { Modele: Model, Pivot: CFrame, Parts: { [BasePart]: CFrame }, Vitesse: number, Axe: string }
local maneges: { [Instance]: Manege } = {}

local function ajouterManege(m: Instance, vitesse: number, axe: string)
	if not m:IsA("Model") then
		return
	end
	local pivot = m.WorldPivot
	local parts: { [BasePart]: CFrame } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			parts[d] = pivot:ToObjectSpace(d.CFrame)
		end
	end
	maneges[m] = { Modele = m, Pivot = pivot, Parts = parts, Vitesse = vitesse, Axe = axe }
end

local function surveillerTag(tag: string, ajout: (Instance) -> (), retrait: ((Instance) -> ())?)
	for _, x in CollectionService:GetTagged(tag) do
		task.spawn(ajout, x)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(x)
		task.wait(0.5) -- on laisse les pièces arriver
		ajout(x)
	end)
	if retrait then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(retrait)
	end
end

local function animerMonde()
	surveillerTag("GrandeRoue", function(m)
		ajouterManege(m, 0.12, "Z")
	end, function(m)
		maneges[m] = nil
	end)
	surveillerTag("Carrousel", function(m)
		ajouterManege(m, 0.5, "Y")
	end, function(m)
		maneges[m] = nil
	end)
	local t0 = os.clock()
	RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		-- manèges
		for m, g in maneges do
			if not m.Parent then
				continue
			end
			local angle = t * g.Vitesse
			local rot = if g.Axe == "Z" then CFrame.Angles(0, 0, angle) else CFrame.Angles(0, angle, 0)
			local base = g.Pivot * rot
			for part, off in g.Parts do
				local cf = base * off
				if part.Name == "Nacelle" then
					-- les nacelles restent à l'horizontale
					cf = cf * CFrame.Angles(0, 0, -angle)
				end
				part.CFrame = cf
			end
		end
		-- vagues
		for _, mer in CollectionService:GetTagged("Mer") do
			if mer:IsA("BasePart") then
				local y = mer:GetAttribute("Y0") :: number?
				if not y then
					y = mer.Position.Y
					mer:SetAttribute("Y0", y)
				end
				mer.CFrame = CFrame.new(mer.Position.X, (y :: number) + math.sin(t * 0.8) * 0.25, mer.Position.Z)
			end
		end
		for _, ecume in CollectionService:GetTagged("Ecume") do
			if ecume:IsA("BasePart") then
				local x = ecume:GetAttribute("X0") :: number?
				if not x then
					x = ecume.Position.X
					ecume:SetAttribute("X0", x)
				end
				ecume.CFrame = CFrame.new((x :: number) + math.sin(t * 0.8) * 3, ecume.Position.Y, ecume.Position.Z)
				ecume.Transparency = 0.25 + (math.sin(t * 0.8) + 1) * 0.2
			end
		end
		-- lumières du concert
		local concert = workspace:GetAttribute("ConcertEnCours") == true
		for _, spot in CollectionService:GetTagged("SpotConcert") do
			if spot:IsA("BasePart") then
				local i = (spot:GetAttribute("Couleur") :: number?) or 0
				local l = spot:FindFirstChildOfClass("SpotLight")
				if concert then
					local c = Color3.fromHSV((t * 0.15 + i * 0.13) % 1, 0.8, 1)
					spot.Color = c
					if l then
						l.Enabled = true
						l.Color = c
					end
					spot.CFrame = CFrame.new(spot.Position)
						* CFrame.Angles(
							math.rad(-30 + math.sin(t * 1.7 + i) * 25),
							math.rad(90 + math.cos(t + i) * 30),
							0
						)
				else
					spot.Color = Color3.fromRGB(90, 90, 90)
					if l then
						l.Enabled = false
					end
				end
			end
		end
		-- la pluie suit la caméra
		local cam = workspace.CurrentCamera
		if cam and nuagePluie then
			nuagePluie.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 45, 0))
		end
	end)
end

-- ---------------------------------------------------------------- boutiques

local boutiqueOuverte: Frame? = nil

local function ouvrirBoutique(donnees: any)
	if boutiqueOuverte then
		boutiqueOuverte:Destroy()
	end
	local articles = donnees.Articles :: { any }
	local fenetre, contenu = Ui.Fenetre(donnees.Titre, 560, math.min(560, 150 + #articles * 70), 60)
	boutiqueOuverte = fenetre
	Ui.Texte(
		contenu,
		`{donnees.Description}   ·   💶 {donnees.Argent} €`,
		UDim2.new(1, 0, 0, 24),
		UDim2.new(),
		14,
		C.Doux
	)
	local liste = Ui.Liste(contenu, UDim2.new(1, 0, 1, -84), UDim2.fromOffset(0, 30), 8)
	for i, a in articles do
		local carte = Ui.Boite(liste, UDim2.new(1, -10, 0, 60), UDim2.new(), C.Carte, 10)
		carte.LayoutOrder = i
		Ui.Texte(carte, a.Emoji, UDim2.fromOffset(44, 60), UDim2.fromOffset(8, 0), 28)
		Ui.Texte(carte, a.Nom, UDim2.new(1, -200, 0, 26), UDim2.fromOffset(58, 6), 16, C.Texte, true)
		Ui.Texte(carte, a.Desc, UDim2.new(1, -200, 0, 22), UDim2.fromOffset(58, 32), 13, C.Doux)
		local prix = if a.Prix > 0 then `{a.Prix} €` else "OK"
		local b = Ui.Bouton(
			carte,
			if a.Bloque then "🔒 " .. a.Bloque else prix,
			UDim2.fromOffset(130, 40),
			UDim2.new(1, -140, 0, 10),
			if a.Bloque then C.Fond else C.Violet,
			14
		)
		if a.Bloque then
			b.BackgroundTransparency = 0.5
			b.TextWrapped = true
		else
			b.Activated:Connect(function()
				BoutiqueRemote:FireServer(a.Id)
				fenetre:Destroy()
				boutiqueOuverte = nil
			end)
		end
	end
	local fermer = Ui.Bouton(contenu, "Fermer", UDim2.fromOffset(140, 40), UDim2.new(0.5, -70, 1, -44), C.Fond, 15)
	fermer.Activated:Connect(function()
		fenetre:Destroy()
		boutiqueOuverte = nil
	end)
end

-- ---------------------------------------------------------------- balise de livraison

local balise: { Fin: () -> () }? = nil

local function scenesBalise(donnees: any)
	if balise then
		balise.Fin()
		balise = nil
	end
	if donnees.Fin then
		return
	end
	local cible = donnees.Pos :: Vector3
	local ecran = Interface.Ecran()
	local cadre = Ui.Boite(ecran, UDim2.fromOffset(360, 64), UDim2.new(0.5, -180, 0, 86), C.Fond, 12)
	cadre.BackgroundTransparency = 0.15
	Ui.Contour(cadre, C.Or, 2)
	local titre =
		Ui.Texte(cadre, `📦 {donnees.Nom}`, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 4), 16, C.Texte, true)
	titre.TextXAlignment = Enum.TextXAlignment.Center
	local info = Ui.Texte(cadre, "", UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 32), 14, C.Or)
	info.TextXAlignment = Enum.TextXAlignment.Center
	local fleche = Ui.Texte(ecran, "⬆", UDim2.fromOffset(60, 60), UDim2.new(0.5, -30, 0, 156), 46, C.Or, true)
	fleche.TextXAlignment = Enum.TextXAlignment.Center
	local debut = os.clock()
	local connexion = RunService.RenderStepped:Connect(function()
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		if not racine or not cam then
			return
		end
		local reste = math.max(0, (donnees.Duree :: number) - (os.clock() - debut))
		local d = (cible - racine.Position) * Vector3.new(1, 0, 1)
		info.Text = `{math.floor(d.Magnitude)} m   ·   ⏱ {math.floor(reste)} s`
		info.TextColor3 = if reste > 20 then C.Or else C.Rouge
		-- flèche orientée par rapport à la caméra
		local regard = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
		if regard.Magnitude > 0 and d.Magnitude > 0 then
			local a = math.atan2(regard.Unit:Cross(d.Unit).Y, regard.Unit:Dot(d.Unit))
			fleche.Rotation = -math.deg(a)
		end
	end)
	balise = {
		Fin = function()
			connexion:Disconnect()
			cadre:Destroy()
			fleche:Destroy()
		end,
	}
end

-- ---------------------------------------------------------------- petites scènes

local function sceneBus()
	Interface.Fondu(true, 0.8)
	Interface.TexteNoir("🚌  Le bus traverse la ville…", 1.2)
	task.wait(0.4)
	Interface.Fondu(false, 0.8)
end

local function sceneConcert()
	Cinematique.Debut(true)
	local scene = Vector3.new(-605, Lieux.HauteurTrottoir + 12, 0)
	Cinematique.Suivre(5.8, function(t)
		local a = t * 0.12
		local pos = scene + Vector3.new(38 + math.sin(a) * 4, -3 + math.sin(t * 2) * 0.6, math.sin(a * 3) * 14)
		return pos, scene
	end)
	Cinematique.Fin()
end

local function sceneGrandeRoue()
	Cinematique.Debut(true)
	local axe = Vector3.new(410, 32, -120)
	Cinematique.Suivre(7.8, function(t)
		local theta = math.pi + t / 7.8 * math.pi * 2
		local pos = axe + Vector3.new(4, 26 * math.cos(theta) + 1.5, 26 * math.sin(theta))
		return pos, pos + Vector3.new(40, -10 - 6 * math.cos(theta), 0)
	end)
	Cinematique.Fin()
end

-- ---------------------------------------------------------------- l'animal qui te suit

local animal: Model? = nil
local especeAffichee = ""
local promptCaresse: ProximityPrompt? = nil

local function mettreAJourAnimal(info: any)
	local espece = if info then info.Espece :: string else ""
	if espece == especeAffichee then
		return
	end
	especeAffichee = espece
	if animal then
		animal:Destroy()
		animal = nil
	end
	if espece == "" then
		return
	end
	local m = Animaux.Construire(espece)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = d.Name == "Corps"
		end
	end
	local corps = m:FindFirstChild("Corps") :: BasePart?
	if corps then
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Caresser"
		pp.ObjectText = info.Nom
		pp.KeyboardKeyCode = Enum.KeyCode.F
		pp.MaxActivationDistance = 8
		pp.RequiresLineOfSight = false
		pp.Parent = corps
		pp.Triggered:Connect(function()
			ActionTel:FireServer("caresser")
		end)
		promptCaresse = pp
	end
	m.Parent = workspace
	animal = m
end

local function suivreAnimal()
	local pos: Vector3? = nil
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	RunService.Heartbeat:Connect(function(dt: number)
		local m = animal
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not m or not racine or not perso then
			return
		end
		-- derrière toi, un peu à gauche
		local but = (racine.CFrame * CFrame.new(-2.5, 0, 3.5)).Position
		local actuel = pos or but
		local ecart = (but - actuel) * Vector3.new(1, 0, 1)
		if ecart.Magnitude > 60 then
			actuel = but -- téléporté (bus, lit…)
		elseif ecart.Magnitude > 1 then
			actuel += ecart.Unit * math.min(ecart.Magnitude, dt * math.max(10, ecart.Magnitude * 3))
		end
		pos = actuel
		params.FilterDescendantsInstances = { perso, m }
		local sol = workspace:Raycast(actuel + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
		local y = if sol then sol.Position.Y else racine.Position.Y - 3
		local enMarche = ecart.Magnitude > 1
		local saut = if enMarche then math.abs(math.sin(os.clock() * 12)) * 0.25 else 0
		local regard = if enMarche then ecart.Unit else (racine.Position - actuel) * Vector3.new(1, 0, 1)
		local cf = CFrame.new(Vector3.new(actuel.X, y + saut, actuel.Z))
		if regard.Magnitude > 0.01 then
			cf = CFrame.lookAt(cf.Position, cf.Position + regard.Unit)
		end
		m:PivotTo(cf)
	end)
end

-- ---------------------------------------------------------------- API

function Quartier.Scene(nom: string, donnees: any): boolean
	if nom == "Balise" then
		scenesBalise(donnees)
	elseif nom == "Bus" then
		sceneBus()
	elseif nom == "Concert" then
		sceneConcert()
	elseif nom == "GrandeRoue" then
		sceneGrandeRoue()
	else
		return false
	end
	return true
end

function Quartier.MettreAJour(etat: any)
	local vie = etat.Vie
	if vie then
		mettreAJourAnimal(vie.Animal)
		if promptCaresse and vie.Animal then
			promptCaresse.ObjectText = `{vie.Animal.Nom} ({vie.Animal.Bonheur} % de bonheur)`
		end
	end
end

function Quartier.Demarrer()
	creerMeteo()
	appliquerMeteo()
	appliquerSaison()
	workspace:GetAttributeChangedSignal("Meteo"):Connect(appliquerMeteo)
	workspace:GetAttributeChangedSignal("Saison"):Connect(appliquerSaison)
	task.spawn(eclairs)
	task.spawn(animerMonde)
	suivreAnimal()
	BoutiqueRemote.OnClientEvent:Connect(ouvrirBoutique)
	-- touche V : monter / descendre du véhicule
	UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and input.KeyCode == Enum.KeyCode.V then
			ActionTel:FireServer("vehicule")
		end
	end)
end

return Quartier
