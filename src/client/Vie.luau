--!strict
-- La vie de la ville, côté joueur : voitures qui roulent et s'arrêtent au feu,
-- feux tricolores, porte d'entrée et portes du magasin qui s'ouvrent,
-- télés du magasin, poissons de l'aquarium, ventilateurs RGB du PC.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Voiture = require(ReplicatedStorage.Shared.Voiture)

local joueur = Players.LocalPlayer

local Vie = {}

-- ---------------------------------------------------------------- feux

-- Cycle des feux pour les voitures : vert 14 s, orange 3 s, rouge 9 s
local CYCLE: { { any } } = { { "Vert", 14 }, { "Orange", 3 }, { "Rouge", 9 } }
local etatFeu = "Vert"

local function allumerFeux(couleur: string)
	etatFeu = couleur
	for _, feu in CollectionService:GetTagged("FeuTricolore") do
		for _, nom in { "Rouge", "Orange", "Vert" } do
			local lampe = feu:FindFirstChild(nom) :: BasePart?
			if lampe then
				local base = lampe:GetAttribute("Couleur") :: Color3?
				local on = nom == couleur
				if base then
					lampe.Color = if on then base else base:Lerp(Color3.new(0, 0, 0), 0.75)
				end
				lampe.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				local l = lampe:FindFirstChildOfClass("PointLight")
				if l then
					l.Enabled = on
				end
			end
		end
	end
end

local function boucleFeux()
	while true do
		for _, etape in CYCLE do
			allumerFeux(etape[1] :: string)
			task.wait(etape[2] :: number)
		end
	end
end

-- ---------------------------------------------------------------- trafic

type Auto = {
	Modele: Model,
	X: number,
	Sens: number,
	Vitesse: number,
	Max: number,
	Roues: { { Part: BasePart, Decalage: CFrame } },
	Angle: number,
}

local autos: { Auto } = {}
local dossierTrafic: Folder

local GENRES = { "Citadine", "Berline", "Citadine", "Berline", "Camionnette" }
local LIMITE = 260

local function nouvelleAuto(sens: number, police: boolean?)
	local genre = GENRES[math.random(1, #GENRES)] :: any
	local couleur = Voiture.Couleurs[math.random(1, #Voiture.Couleurs)]
	local m = if police
		then Voiture.Police()
		else Voiture.Construire(genre, couleur, if genre == "Camionnette" then "TRANSPORTS DUVAL" else nil)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	local roues = {}
	for _, p in m:GetChildren() do
		if p.Name == "Roue" and p:IsA("BasePart") then
			-- le modèle est construit à l'origine : la position de la roue est son décalage
			table.insert(roues, { Part = p, Decalage = p.CFrame })
			local jante = p:FindFirstChild("Jante")
			if jante then
				jante.Parent = m
			end
		end
	end
	m.Parent = dossierTrafic
	local max = if police then 24 else 34 + math.random() * 10
	table.insert(
		autos,
		{ Modele = m, X = -LIMITE * sens, Sens = sens, Vitesse = max, Max = max, Roues = roues, Angle = 0 }
	)
end

local function majTrafic(dt: number)
	for i = #autos, 1, -1 do
		local a = autos[i]
		local z = if a.Sens > 0 then Lieux.VoieEst else Lieux.VoieOuest
		local arret = if a.Sens > 0 then Lieux.FeuVoitures.Est else Lieux.FeuVoitures.Ouest
		local cible = a.Max
		-- feu rouge ou orange : on s'arrête avant la ligne
		local avant = a.X + a.Sens * 7
		local distanceFeu = (arret - avant) * a.Sens
		if etatFeu ~= "Vert" and distanceFeu > -1 and distanceFeu < 45 then
			cible = math.max(0, (distanceFeu - 1) * 1.2)
		end
		-- voiture devant : on garde ses distances
		for _, autre in autos do
			if autre ~= a and autre.Sens == a.Sens then
				local ecart = (autre.X - a.X) * a.Sens
				if ecart > 0 and ecart < 30 then
					cible = math.min(cible, math.max(0, (ecart - 15) * 1.5))
				end
			end
		end
		a.Vitesse += math.clamp(cible - a.Vitesse, -40 * dt, 14 * dt)
		a.X += a.Sens * a.Vitesse * dt
		a.Angle += a.Vitesse * dt / 1.05
		local yaw = if a.Sens > 0 then math.rad(90) else math.rad(-90)
		local pivot = CFrame.new(a.X, 0, z) * CFrame.Angles(0, yaw, 0)
		a.Modele:PivotTo(pivot)
		for _, r in a.Roues do
			r.Part.CFrame = pivot * r.Decalage * CFrame.Angles(a.Angle, 0, 0)
		end
		if math.abs(a.X) > LIMITE + 5 then
			a.Modele:Destroy()
			table.remove(autos, i)
		end
	end
end

local function boucleTrafic()
	local prochainePolice = os.clock() + 20
	while true do
		task.wait(3 + math.random() * 6)
		if #autos < 10 then
			-- la police passe en patrouille de temps en temps
			local police = os.clock() > prochainePolice
			if police then
				prochainePolice = os.clock() + 50 + math.random() * 40
			end
			nouvelleAuto(if math.random() < 0.5 then 1 else -1, police)
		end
	end
end

-- gyrophares qui clignotent et idées qui flottent
local function majClignotants(t: number)
	local phase = math.floor(t * 4) % 2 == 0
	for _, a in autos do
		local bleu = a.Modele:FindFirstChild("Gyro_Bleu") :: BasePart?
		local rouge = a.Modele:FindFirstChild("Gyro_Rouge") :: BasePart?
		if bleu and rouge then
			bleu.Transparency = if phase then 0 else 0.8
			rouge.Transparency = if phase then 0.8 else 0
		end
	end
	for _, ampoule in CollectionService:GetTagged("Idee") do
		if ampoule:IsA("BasePart") then
			local base = ampoule:GetAttribute("Base") :: CFrame?
			if not base then
				base = ampoule.CFrame
				ampoule:SetAttribute("Base", base)
			end
			ampoule.CFrame = (base :: CFrame) * CFrame.new(0, math.sin(t * 2) * 0.4, 0) * CFrame.Angles(0, t, 0)
		end
	end
end

-- ---------------------------------------------------------------- portes

type Porte = { Modele: Model, Ouverte: boolean, Base: CFrame, Genre: string }
local portes: { Porte } = {}

local function trouverPortes()
	for _, m in CollectionService:GetTagged("PorteBattante") do
		if m:IsA("Model") then
			table.insert(portes, { Modele = m, Ouverte = false, Base = m:GetPivot(), Genre = "Battante" })
		end
	end
	for _, m in CollectionService:GetTagged("PorteCoulissante") do
		if m:IsA("Model") then
			table.insert(portes, { Modele = m, Ouverte = false, Base = m:GetPivot(), Genre = "Coulissante" })
		end
	end
end

local function majPortes()
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then
		return
	end
	for _, porte in portes do
		local proche = (porte.Base.Position - racine.Position).Magnitude < 9
		if proche ~= porte.Ouverte then
			porte.Ouverte = proche
			if porte.Genre == "Battante" then
				local angle = (porte.Modele:GetAttribute("Angle") :: number?) or -100
				local cf = Instance.new("CFrameValue")
				cf.Value = porte.Modele:GetPivot()
				cf.Changed:Connect(function(v)
					porte.Modele:PivotTo(v)
				end)
				local cible = if proche then porte.Base * CFrame.Angles(0, math.rad(angle), 0) else porte.Base
				local t = TweenService:Create(cf, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Value = cible })
				t:Play()
				t.Completed:Once(function()
					cf:Destroy()
				end)
			else
				for _, panneau in porte.Modele:GetChildren() do
					local sens = panneau:GetAttribute("Sens") :: number?
					if panneau:IsA("BasePart") and sens then
						local origine = panneau:GetAttribute("Origine") :: Vector3?
						if not origine then
							origine = panneau.Position
							panneau:SetAttribute("Origine", origine)
						end
						local cible = (origine :: Vector3) + Vector3.new(if proche then sens * 3.8 else 0, 0, 0)
						local chant = panneau:FindFirstChild("Chant") :: BasePart?
						TweenService:Create(panneau, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Position = cible })
							:Play()
						if chant then
							local decalage = chant.Position - panneau.Position
							TweenService
								:Create(
									chant,
									TweenInfo.new(0.6, Enum.EasingStyle.Quad),
									{ Position = cible + decalage }
								)
								:Play()
						end
					end
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- petits détails animés

local teintes = 0
local function majDetails(dt: number)
	teintes += dt
	local monde = workspace:FindFirstChild("Monde")
	local objets = monde and monde:FindFirstChild("ObjetsDuJoueur")
	if objets then
		for _, p in objets:GetDescendants() do
			if p:IsA("BasePart") then
				if p.Name == "VentiloRGB" or p.Name == "ClavierRGB" then
					p.Color = Color3.fromHSV((teintes * 0.15 + p.Position.Y * 0.05) % 1, 0.8, 1)
				elseif p.Name == "Poisson" then
					local base = p:GetAttribute("Base") :: Vector3?
					if not base then
						base = p.Position
						p:SetAttribute("Base", base)
						p:SetAttribute("Phase", math.random() * 10)
					end
					local phase = (p:GetAttribute("Phase") :: number?) or 0
					local dx = math.sin(teintes * 0.6 + phase) * 1.2
					local vx = math.cos(teintes * 0.6 + phase)
					p.CFrame = CFrame.new(
						(base :: Vector3) + Vector3.new(dx, math.sin(teintes * 1.3 + phase) * 0.15, 0)
					) * CFrame.Angles(0, if vx > 0 then 0 else math.pi, 0)
				end
			end
		end
	end
end

local function boucleTeles()
	local couleurs = {
		Color3.fromRGB(255, 70, 110),
		Color3.fromRGB(70, 190, 255),
		Color3.fromRGB(140, 100, 255),
		Color3.fromRGB(255, 200, 60),
		Color3.fromRGB(50, 210, 170),
		Color3.fromRGB(255, 140, 60),
	}
	local n = 0
	while true do
		n += 1
		for i, dalle in CollectionService:GetTagged("TeleMagasin") do
			if dalle:IsA("BasePart") then
				TweenService:Create(dalle, TweenInfo.new(1.2), { Color = couleurs[(i + n) % #couleurs + 1] }):Play()
			end
		end
		task.wait(2.5)
	end
end

function Vie.Demarrer()
	dossierTrafic = Instance.new("Folder")
	dossierTrafic.Name = "Trafic"
	dossierTrafic.Parent = workspace

	task.spawn(function()
		workspace:WaitForChild("Monde")
		task.wait(2)
		trouverPortes()
	end)
	task.spawn(boucleFeux)
	task.spawn(boucleTrafic)
	task.spawn(boucleTeles)
	-- quelques voitures déjà sur la route au démarrage
	for i = 1, 4 do
		nouvelleAuto(if i % 2 == 0 then 1 else -1)
		autos[#autos].X = (math.random() - 0.5) * 300
	end

	local cumul = 0
	RunService.Heartbeat:Connect(function(dt)
		majTrafic(dt)
		cumul += dt
		if cumul > 0.1 then
			majPortes()
			cumul = 0
		end
		majDetails(dt)
		majClignotants(os.clock())
	end)
end

return Vie
