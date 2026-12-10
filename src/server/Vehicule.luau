--!strict
-- Le van de l'équipe : modèle détaillé (portes arrière qui s'ouvrent, phares, sièges),
-- les sacs déposés s'empilent à l'arrière, et il se conduit pendant la fuite.
-- Le van est « cinématique » : le serveur le déplace lui-même (pas de moteur physique),
-- ce qui le rend fiable. Le conducteur s'assoit dans un VehicleSeat : ses touches
-- (Z/Q/S/D, W/A/S/D, flèches, manette ou tactile) arrivent toutes seules au serveur.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

export type Van = {
	Modele: Model,
	Racine: BasePart,
	Depot: BasePart,
	SiegeConducteur: VehicleSeat,
	Sieges: { Seat },
	PortesArriere: { Weld },
	Phares: { SpotLight },
	SacsVisibles: number,
	Vitesse: number,
	Resistance: number,
	VitesseMax: number,
	Braquage: number,
}

local Vehicule = {}

local COULEUR = Color3.fromRGB(235, 235, 228)
local NOIR = Color3.fromRGB(20, 20, 22)

local function piece(
	van: Model,
	racine: BasePart,
	nom: string,
	taille: Vector3,
	decalage: CFrame,
	couleur: Color3,
	materiau: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.Massless = true
	p.CFrame = racine.CFrame * decalage
	local w = Instance.new("WeldConstraint")
	w.Part0 = racine
	w.Part1 = p
	w.Parent = p
	p.Parent = van
	return p
end

local function texte(partie: BasePart, face: Enum.NormalId, contenu: string, couleur: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = partie
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = contenu
	t.Parent = gui
end

-- Construit le van, avant tourné vers -Z de « cframe » (au niveau du sol).
function Vehicule.construire(cframe: CFrame, parent: Instance): Van
	local modele = Instance.new("Model")
	modele.Name = "VanEquipe"

	local racine = Instance.new("Part")
	racine.Name = "Chassis"
	racine.Size = Vector3.new(8, 1, 19)
	racine.CFrame = cframe * CFrame.new(0, 1.6, 0)
	racine.Anchored = true
	racine.CanCollide = false
	racine.CanQuery = false
	racine.Transparency = 1
	racine.Parent = modele
	modele.PrimaryPart = racine

	local function p(
		nom: string,
		taille: Vector3,
		x: number,
		y: number,
		z: number,
		couleur: Color3,
		mat: Enum.Material?
	)
		return piece(modele, racine, nom, taille, CFrame.new(x, y - 1.6, z), couleur, mat)
	end

	-- Carrosserie
	local caisse = p("Caisse", Vector3.new(8, 6.6, 12), 0, 5.2, 2.5, COULEUR, Enum.Material.Metal)
	p("Toit", Vector3.new(7.6, 0.4, 12), 0, 8.7, 2.5, COULEUR, Enum.Material.Metal)
	p("Cabine", Vector3.new(8, 4.4, 5), 0, 4.9, -6, COULEUR, Enum.Material.Metal)
	p("ToitCabine", Vector3.new(7.6, 0.4, 4), 0, 7.3, -6.3, COULEUR, Enum.Material.Metal)
	p("Capot", Vector3.new(8, 2.4, 2.6), 0, 3.9, -9.6, COULEUR, Enum.Material.Metal)
	p("BasDeCaisse", Vector3.new(8.2, 1.2, 19), 0, 2.2, 0, NOIR)
	p("ParechocAvant", Vector3.new(8.4, 1.2, 0.8), 0, 2.4, -11.1, NOIR)
	p("ParechocArriere", Vector3.new(8.4, 1.2, 0.8), 0, 2.4, 9.1, NOIR)
	p("Calandre", Vector3.new(4, 1.2, 0.2), 0, 3.6, -10.95, Color3.fromRGB(50, 50, 55), Enum.Material.DiamondPlate)

	-- Vitres
	local parebrise = piece(
		modele,
		racine,
		"PareBrise",
		Vector3.new(7.4, 2.6, 0.25),
		CFrame.new(0, 6 - 1.6, -8.45) * CFrame.Angles(math.rad(-18), 0, 0),
		Color3.fromRGB(120, 160, 190),
		Enum.Material.Glass
	)
	parebrise.Transparency = 0.45
	for _, x in { -4.02, 4.02 } do
		local vitre =
			p("VitreCabine", Vector3.new(0.1, 2, 3), x, 5.9, -6.3, Color3.fromRGB(120, 160, 190), Enum.Material.Glass)
		vitre.Transparency = 0.45
	end

	-- Logo de la fausse entreprise de nettoyage (couverture de l'équipe)
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		texte(caisse, face, "NETTOYAGE ÉCLAIR\nservice de nuit", Color3.fromRGB(40, 110, 170))
	end
	p("Bande", Vector3.new(8.05, 0.5, 17), 0, 3.4, 0, Color3.fromRGB(40, 110, 170))

	-- Roues
	for _, x in { -4.1, 4.1 } do
		for _, z in { -7.3, 5.8 } do
			local roue = p("Roue", Vector3.new(1.4, 3.4, 3.4), x, 1.7, z, NOIR)
			roue.Shape = Enum.PartType.Cylinder
			local jante =
				p("Jante", Vector3.new(1.5, 1.8, 1.8), x, 1.7, z, Color3.fromRGB(180, 180, 190), Enum.Material.Metal)
			jante.Shape = Enum.PartType.Cylinder
		end
	end

	-- Phares et feux arrière
	local phares = {}
	for _, x in { -2.9, 2.9 } do
		local phare =
			p("Phare", Vector3.new(1.6, 0.9, 0.2), x, 4.1, -10.95, Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front
		l.Range = 45
		l.Angle = 50
		l.Brightness = 3
		l.Color = Color3.fromRGB(255, 245, 210)
		l.Parent = phare
		table.insert(phares, l)
		p("FeuArriere", Vector3.new(0.9, 1.6, 0.2), x * 1.2, 4.2, 8.62, Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	end

	-- Intérieur : plancher, sièges
	p("Plancher", Vector3.new(7.6, 0.3, 11.6), 0, 2.85, 2.5, Color3.fromRGB(70, 70, 75), Enum.Material.DiamondPlate)
	local conducteur = Instance.new("VehicleSeat")
	conducteur.Name = "SiegeConducteur"
	conducteur.Size = Vector3.new(2.4, 1, 2.4)
	conducteur.Color = NOIR
	conducteur.Anchored = false
	conducteur.Massless = true
	conducteur.CFrame = racine.CFrame * CFrame.new(-1.8, 2.9 - 1.6, -6)
	conducteur.HeadsUpDisplay = false
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = racine
	wc.Part1 = conducteur
	wc.Parent = conducteur
	conducteur.Parent = modele

	local sieges: { Seat } = {}
	local function siege(x: number, z: number, angle: number)
		local s = Instance.new("Seat")
		s.Name = "Siege"
		s.Size = Vector3.new(2.2, 0.8, 2.2)
		s.Color = NOIR
		s.Anchored = false
		s.Massless = true
		s.CFrame = racine.CFrame * CFrame.new(x, 3.4 - 1.6, z) * CFrame.Angles(0, math.rad(angle), 0)
		local w = Instance.new("WeldConstraint")
		w.Part0 = racine
		w.Part1 = s
		w.Parent = s
		s.Parent = modele
		table.insert(sieges, s)
	end
	siege(1.8, -6, 0) -- passager avant
	for _, z in { 0, 3.5, 7 } do
		siege(-2.6, z, -90)
		siege(2.6, z, 90)
	end

	-- Portes arrière à charnières (Weld dont on fait tourner C0)
	local portes: { Weld } = {}
	for _, cote in { -1, 1 } do
		local porte = Instance.new("Part")
		porte.Name = "PorteArriere"
		porte.Size = Vector3.new(3.9, 6.2, 0.25)
		porte.Color = COULEUR
		porte.Material = Enum.Material.Metal
		porte.Massless = true
		porte.Anchored = false
		local w = Instance.new("Weld")
		w.Part0 = racine
		w.Part1 = porte
		w.C0 = CFrame.new(cote * 4, 5.2 - 1.6, 8.6)
		w.C1 = CFrame.new(cote * 1.95, 0, 0)
		w.Parent = porte
		porte.Parent = modele
		local vitre = Instance.new("Part")
		vitre.Size = Vector3.new(2.4, 1.6, 0.1)
		vitre.Color = Color3.fromRGB(40, 50, 60)
		vitre.Material = Enum.Material.Glass
		vitre.Massless = true
		vitre.CanCollide = false
		vitre.CFrame = porte.CFrame * CFrame.new(0, 1.5, 0.15)
		local wv = Instance.new("WeldConstraint")
		wv.Part0 = porte
		wv.Part1 = vitre
		wv.Parent = vitre
		vitre.Parent = modele
		table.insert(portes, w)
	end

	-- Zone de dépôt du butin, derrière le van
	local depot = p("Depot", Vector3.new(7, 4, 1), 0, 4.5, 9.8, Color3.new(), nil)
	depot.Transparency = 1
	depot.CanCollide = false

	modele.Parent = parent
	CollectionService:AddTag(modele, "VanEquipe")

	return {
		Modele = modele,
		Racine = racine,
		Depot = depot,
		SiegeConducteur = conducteur,
		Sieges = sieges,
		PortesArriere = portes,
		Phares = phares,
		SacsVisibles = 0,
		Vitesse = 0,
		Resistance = Config.Van.Resistance,
		VitesseMax = Config.Van.VitesseMax,
		Braquage = Config.Van.Braquage,
	}
end

function Vehicule.ouvrirPortes(van: Van, ouvertes: boolean)
	for i, w in van.PortesArriere do
		local cote = if i == 1 then -1 else 1
		local angle = if ouvertes then math.rad(100) * cote else 0
		local base = CFrame.new(cote * 4, 5.2 - 1.6, 8.6)
		local valeur = Instance.new("CFrameValue")
		valeur.Value = w.C0
		valeur.Changed:Connect(function(v)
			w.C0 = v
		end)
		local tween = TweenService:Create(valeur, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
			Value = base * CFrame.Angles(0, -angle, 0),
		})
		tween.Completed:Connect(function()
			valeur:Destroy()
		end)
		tween:Play()
	end
end

-- Un sac déposé apparaît à l'arrière du van (jusqu'à 12 visibles).
function Vehicule.ajouterSac(van: Van)
	if van.SacsVisibles >= 12 then
		return
	end
	local i = van.SacsVisibles
	van.SacsVisibles += 1
	local x = (i % 3 - 1) * 2
	local y = 3.7 + math.floor(i / 6) * 1.5
	local z = 3 + (math.floor(i / 3) % 2) * 2.2
	local sac = piece(
		van.Modele,
		van.Racine,
		"SacDansLeVan",
		Vector3.new(1.8, 1.4, 1.8),
		CFrame.new(x, y - 1.6, z),
		Color3.fromRGB(70, 60, 50),
		Enum.Material.Fabric
	)
	sac.CanCollide = false
end

-- Place le van (déplacement instantané de tout l'ensemble, passagers compris).
function Vehicule.placer(van: Van, cframe: CFrame)
	van.Racine.CFrame = cframe * CFrame.new(0, 1.6, 0)
end

function Vehicule.position(van: Van): CFrame
	return van.Racine.CFrame * CFrame.new(0, -1.6, 0)
end

-- Fait asseoir un joueur sur un siège libre (le conducteur à part).
function Vehicule.asseoir(van: Van, joueur: Player, conducteur: boolean): boolean
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not h or h.Health <= 0 then
		return false
	end
	local siege: Seat | VehicleSeat | nil = nil
	if conducteur then
		siege = van.SiegeConducteur
	else
		for _, s in van.Sieges do
			if not s.Occupant or s.Occupant == h then
				siege = s
				break
			end
		end
	end
	if not siege then
		return false
	end
	if siege.Occupant == h then
		return true
	end
	perso:PivotTo(siege.CFrame * CFrame.new(0, 2.5, 0))
	if siege:IsA("VehicleSeat") then
		siege:Sit(h)
	elseif siege:IsA("Seat") then
		siege:Sit(h)
	end
	return true
end

function Vehicule.faireDescendre(van: Van)
	local tous: { Seat | VehicleSeat } = { van.SiegeConducteur }
	for _, s in van.Sieges do
		table.insert(tous, s)
	end
	for _, s in tous do
		local h = s.Occupant
		if h then
			h.Sit = false
			local soudure = s:FindFirstChild("SeatWeld")
			if soudure then
				soudure:Destroy()
			end
		end
	end
end

-- Conduite, une frame. « estLibre » dit si une position est sur la route.
-- Renvoie la force du choc (0 si aucun) pour abîmer le van.
function Vehicule.conduire(van: Van, dt: number, estLibre: (CFrame) -> boolean, vitesseMax: number): number
	local siege = van.SiegeConducteur
	local gaz = siege.ThrottleFloat
	local volant = siege.SteerFloat
	local reglages = Config.Van

	if gaz ~= 0 then
		van.Vitesse += gaz * reglages.Acceleration * dt
	else
		local frein = reglages.RalentissementLibre * dt
		van.Vitesse = if math.abs(van.Vitesse) <= frein then 0 else van.Vitesse - math.sign(van.Vitesse) * frein
	end
	van.Vitesse = math.clamp(van.Vitesse, -reglages.VitesseMarcheArriere, vitesseMax)

	local actuel = Vehicule.position(van)
	local braquage = math.clamp(van.Vitesse / 20, -1, 1)
	local rotation = CFrame.Angles(0, -volant * van.Braquage * braquage * dt, 0)
	local suivant = actuel * rotation
	suivant = suivant + suivant.LookVector * van.Vitesse * dt

	if estLibre(suivant) then
		Vehicule.placer(van, suivant)
		return 0
	end
	-- Choc : le van rebondit et ralentit
	local choc = math.abs(van.Vitesse)
	van.Vitesse = -van.Vitesse * 0.3
	if estLibre(actuel * rotation) then
		Vehicule.placer(van, actuel * rotation)
	end
	return choc
end

-- Liste des obstacles (murs, bâtiments, voitures) pour tester les chocs.
local parametres = OverlapParams.new()
parametres.FilterType = Enum.RaycastFilterType.Include

function Vehicule.libre(cframe: CFrame): boolean
	parametres.FilterDescendantsInstances = CollectionService:GetTagged("Obstacle")
	local touches = Workspace:GetPartBoundsInBox(cframe * CFrame.new(0, 4, 0), Vector3.new(7.6, 5, 20), parametres)
	return #touches == 0
end

return Vehicule
