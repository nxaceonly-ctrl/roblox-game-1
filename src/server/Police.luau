--!strict
-- La police : voitures avec gyrophares, barrages sur la route de fuite,
-- et course-poursuite si l'alarme a été donnée pendant le casse.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

type Voiture = {
	Modele: Model,
	CF: CFrame,
	Vitesse: number,
	Gyros: { { Partie: BasePart, Lumiere: PointLight, Rouge: boolean } },
	Mobile: boolean,
}

local Police = {}

local voitures: { Voiture } = {}
local temps = 0

local BLANC = Color3.fromRGB(240, 240, 245)
local BLEU = Color3.fromRGB(25, 50, 150)
local NOIR = Color3.fromRGB(20, 20, 22)
local ROUGE = Color3.fromRGB(255, 30, 30)
local BLEU_GYRO = Color3.fromRGB(40, 90, 255)

local function bloc(modele: Model, nom: string, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = modele
	return p
end

-- Voiture de police (avant vers -Z), posée au sol en « cf ».
function Police.creerVoiture(cf: CFrame, parent: Instance, mobile: boolean): Voiture
	local m = Instance.new("Model")
	m.Name = "VoiturePolice"
	local racine = bloc(m, "Racine", Vector3.new(1, 0.2, 1), cf * CFrame.new(0, 0.1, 0), NOIR)
	racine.Transparency = 1
	racine.CanCollide = false
	racine.CanQuery = false
	m.PrimaryPart = racine

	local function p(
		nom: string,
		taille: Vector3,
		x: number,
		y: number,
		z: number,
		couleur: Color3,
		mat: Enum.Material?
	)
		return bloc(m, nom, taille, cf * CFrame.new(x, y, z), couleur, mat)
	end
	local caisse = p("Caisse", Vector3.new(6.4, 2.2, 14), 0, 2.4, 0, BLANC, Enum.Material.Metal)
	p("Portieres", Vector3.new(6.5, 1.6, 5.5), 0, 2.4, 0.5, NOIR, Enum.Material.Metal)
	p("Habitacle", Vector3.new(5.6, 2, 6.5), 0, 4.4, 0.8, BLANC, Enum.Material.Metal)
	local vitres = p("Vitres", Vector3.new(5.7, 1.4, 6.6), 0, 4.5, 0.8, Color3.fromRGB(30, 40, 55), Enum.Material.Glass)
	vitres.Transparency = 0.3
	p("BandeBleue", Vector3.new(6.55, 0.5, 14.05), 0, 2.9, 0, BLEU)
	p("Parechoc", Vector3.new(6.6, 0.8, 0.6), 0, 1.6, -7.2, NOIR)
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.Parent = caisse
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = BLEU
		t.Text = "POLICE"
		t.Parent = gui
	end
	for _, x in { -3.3, 3.3 } do
		for _, z in { -4.5, 4.5 } do
			local roue = p("Roue", Vector3.new(1.2, 2.6, 2.6), x, 1.3, z, NOIR)
			roue.Shape = Enum.PartType.Cylinder
		end
		p("Phare", Vector3.new(1.4, 0.6, 0.2), x * 0.75, 2.6, -7.05, Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
	end

	-- Rampe de gyrophares
	p("Rampe", Vector3.new(4.4, 0.3, 1), 0, 5.55, 0.8, NOIR)
	local gyros: { { Partie: BasePart, Lumiere: PointLight, Rouge: boolean } } = {}
	for i, x in { -1.3, 1.3 } do
		local rouge = i == 1
		local g = p(
			"Gyrophare",
			Vector3.new(1.8, 0.6, 0.9),
			x,
			5.95,
			0.8,
			if rouge then ROUGE else BLEU_GYRO,
			Enum.Material.Neon
		)
		local l = Instance.new("PointLight")
		l.Range = 22
		l.Brightness = 3
		l.Color = if rouge then ROUGE else BLEU_GYRO
		l.Parent = g
		table.insert(gyros, { Partie = g :: BasePart, Lumiere = l, Rouge = rouge })
	end

	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d ~= racine then
			d.CanCollide = not mobile
		end
	end
	m.Parent = parent
	if mobile then
		CollectionService:AddTag(m, "VoiturePolice") -- pour la minimap
	else
		CollectionService:AddTag(m, "Obstacle")
	end

	local v: Voiture = { Modele = m, CF = cf, Vitesse = 0, Gyros = gyros, Mobile = mobile }
	table.insert(voitures, v)
	return v
end

-- Barrage en travers de la route : voitures, barrières et un passage étroit.
function Police.barrage(centre: CFrame, largeur: number, trou: number, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Barrage"
	m.Parent = parent
	local largeurTrou = 13
	local gauche = -largeur / 2
	local droite = largeur / 2
	local debutTrou = math.clamp(trou - largeurTrou / 2, gauche + 2, droite - largeurTrou - 2)
	local finTrou = debutTrou + largeurTrou
	-- Une voiture de chaque côté du trou, en travers
	Police.creerVoiture(centre * CFrame.new(debutTrou - 7.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0), m, false)
	Police.creerVoiture(centre * CFrame.new(finTrou + 7.5, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), m, false)
	-- Barrières pour boucher le reste
	local function barriere(a: number, b: number)
		if b - a < 1 then
			return
		end
		bloc(
			m,
			"Barriere",
			Vector3.new(b - a, 3, 1),
			centre * CFrame.new((a + b) / 2, 1.5, 0),
			Color3.fromRGB(240, 240, 240),
			Enum.Material.SmoothPlastic
		)
		local bande = bloc(
			m,
			"BandeBarriere",
			Vector3.new(b - a, 0.8, 1.05),
			centre * CFrame.new((a + b) / 2, 2.2, 0),
			Color3.fromRGB(230, 40, 40)
		)
		bande.CanCollide = false
	end
	barriere(gauche, debutTrou - 14)
	barriere(finTrou + 14, droite)
	CollectionService:AddTag(m, "Obstacle")
end

local parametres = OverlapParams.new()
parametres.FilterType = Enum.RaycastFilterType.Include

local function libre(cf: CFrame): boolean
	parametres.FilterDescendantsInstances = CollectionService:GetTagged("Obstacle")
	return #Workspace:GetPartBoundsInBox(cf * CFrame.new(0, 3, 0), Vector3.new(6, 3, 13), parametres) == 0
end

local function angleVers(cf: CFrame, cible: Vector3): number
	local local_ = cf:PointToObjectSpace(cible)
	-- Devant = -Z ; angle positif = à gauche
	return math.atan2(-local_.X, -local_.Z)
end

-- Fait avancer les voitures en poursuite et fait clignoter les gyrophares.
-- Renvoie les dégâts infligés au van pendant cette frame et un facteur de ralentissement.
function Police.mettreAJour(dt: number, van: CFrame?, vitesseVan: number): (number, number)
	temps += dt
	local phase = math.floor(temps * 4) % 2 == 0
	local degats = 0
	local frein = 1

	for _, v in voitures do
		-- Gyrophares : rouge et bleu en alternance
		for _, g in v.Gyros do
			local allume = (g.Rouge and phase) or (not g.Rouge and not phase)
			g.Partie.Transparency = if allume then 0 else 0.7
			g.Lumiere.Enabled = allume
		end

		if not v.Mobile or not van then
			continue
		end
		local cible = van.Position + van.LookVector * math.max(vitesseVan, 0) * 0.4
		local distance = (Vector3.new(van.Position.X, 0, van.Position.Z) - Vector3.new(
			v.CF.Position.X,
			0,
			v.CF.Position.Z
		)).Magnitude
		local angle = angleVers(v.CF, cible)
		local tour = math.clamp(angle, -Config.Police.Braquage * dt, Config.Police.Braquage * dt)
		local voulu = if distance > 25 then Config.Police.Vitesse else math.max(vitesseVan + 4, 10)
		if distance < 8 then
			voulu = 0
		end
		v.Vitesse += math.clamp(voulu - v.Vitesse, -60 * dt, 35 * dt)
		local suivant = v.CF * CFrame.Angles(0, tour, 0)
		suivant += suivant.LookVector * v.Vitesse * dt
		if libre(suivant) then
			v.CF = suivant
		else
			v.Vitesse *= 0.5
			v.CF = v.CF * CFrame.Angles(0, tour * 2, 0)
		end
		v.Modele:PivotTo(v.CF)

		if distance < 10 then
			degats += Config.Police.DegatsContact * dt
			frein *= 0.985
		end
	end
	return degats, frein
end

function Police.toutEnlever()
	for _, v in voitures do
		v.Modele:Destroy()
	end
	table.clear(voitures)
	temps = 0
end

return Police
