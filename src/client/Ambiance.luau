--!strict
-- Ambiance côté joueur :
--   - pluie (coupée quand on est sous un toit)
--   - musique dynamique : calme, tension (Suspicion), alerte (Alerte et course-poursuite)
--   - alarme et sirène en Alerte, teinte rouge qui pulse
--   - feux orange clignotants
-- Les musiques et sons ne jouent que si leurs identifiants sont remplis dans Config.Sons.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local etat = ReplicatedStorage:WaitForChild("EtatPartie")

local Ambiance = {}

local sons = Config.Sons :: { [string]: string }

local function creerSon(nom: string, boucle: boolean): Sound?
	local id = sons[nom]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = nom
	s.SoundId = if string.find(id, "://") then id else `rbxassetid://{id}`
	s.Looped = boucle
	s.Volume = 0
	s.Parent = SoundService
	s:Play()
	return s
end

local function creerPluie(): (BasePart, ParticleEmitter)
	local nuage = Instance.new("Part")
	nuage.Name = "Pluie"
	nuage.Anchored = true
	nuage.CanCollide = false
	nuage.CanQuery = false
	nuage.CanTouch = false
	nuage.Transparency = 1
	nuage.Size = Vector3.new(140, 1, 140)
	nuage.Parent = Workspace
	local gouttes = Instance.new("ParticleEmitter")
	gouttes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	gouttes.Color = ColorSequence.new(Color3.fromRGB(170, 190, 220))
	gouttes.LightEmission = 0.2
	gouttes.Transparency = NumberSequence.new(0.45)
	gouttes.Size = NumberSequence.new(0.12)
	gouttes.Squash = NumberSequence.new(-2.5) -- étire les gouttes à la verticale
	gouttes.Orientation = Enum.ParticleOrientation.VelocityParallel
	gouttes.EmissionDirection = Enum.NormalId.Bottom
	gouttes.Speed = NumberRange.new(85, 100)
	gouttes.Lifetime = NumberRange.new(0.8, 1)
	gouttes.Rate = 900
	gouttes.SpreadAngle = Vector2.new(4, 4)
	gouttes.Parent = nuage
	return nuage, gouttes
end

function Ambiance.demarrer()
	local musiques: { [string]: Sound? } = {
		Calme = creerSon("MusiqueCalme", true),
		Tension = creerSon("MusiqueTension", true),
		Alerte = creerSon("MusiqueAlerte", true),
	}
	local alarme = creerSon("Alarme", true)
	local sirene = creerSon("Sirene", true)
	local pluieSon = creerSon("Pluie", true)
	local nuage, gouttes = creerPluie()

	local parametres = RaycastParams.new()
	parametres.FilterType = Enum.RaycastFilterType.Exclude

	local temps = 0
	RunService.RenderStepped:Connect(function(dt)
		temps += dt
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		-- Pluie au-dessus de la caméra, coupée sous un toit
		local pos = camera.CFrame.Position
		nuage.CFrame = CFrame.new(pos + Vector3.new(0, 45, 0))
		parametres.FilterDescendantsInstances = { nuage }
		local abri = Workspace:Raycast(pos, Vector3.new(0, 60, 0), parametres)
		gouttes.Enabled = abri == nil
		if pluieSon then
			pluieSon.Volume += ((if abri then 0.15 else 0.5) - pluieSon.Volume) * math.min(1, dt * 2)
		end

		-- Choix de la musique
		local phase = etat:GetAttribute("Phase")
		local niveau = etat:GetAttribute("NiveauAlarme")
		local alerte = (phase == "Casse" or phase == "Fuite") and niveau == "Alerte"
		local voulue = if alerte
			then "Alerte"
			elseif phase == "Casse" and niveau == "Suspicion" then "Tension"
			else "Calme"
		local volumeMax = if phase == "Lobby" or phase == "Resultats" then 0.25 else 0.45
		for nom, s in musiques do
			if s then
				local cible = if nom == voulue then volumeMax else 0
				s.Volume += (cible - s.Volume) * math.min(1, dt * 1.5) -- fondu enchaîné
			end
		end
		if alarme then
			alarme.Volume = if alerte and phase == "Casse" then 0.35 else 0
		end
		if sirene then
			sirene.Volume = if alerte and phase == "Fuite" then 0.6 else 0
		end

		-- Teinte rouge qui pulse en Alerte
		local teinte = Lighting:FindFirstChild("TeinteNuit")
		if teinte and teinte:IsA("ColorCorrectionEffect") then
			if alerte then
				local f = (math.sin(temps * 6) + 1) / 2
				teinte.TintColor = Color3.fromRGB(255, 210, 215):Lerp(Color3.fromRGB(255, 150, 150), f)
			else
				teinte.TintColor = Color3.fromRGB(215, 222, 255)
			end
		end

		-- Feux orange clignotants
		local allume = math.floor(temps * 1.5) % 2 == 0
		for _, feu in CollectionService:GetTagged("Clignotant") do
			if feu:IsA("BasePart") then
				feu.Transparency = if allume then 0 else 0.85
			end
		end
	end)
end

return Ambiance
