--!strict
-- Rendu réaliste : ciel, atmosphère, nuages, effets de caméra, et le passage du jour à la nuit.
-- L'éclairage « Future » (ombres et reflets réalistes) est réglé dans default.project.json.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Ambiance = {}

local RGB = Color3.fromRGB

local correction: ColorCorrectionEffect
local horloge: NumberValue
local nuitActuelle: boolean? = nil

local function creer<T>(classe: string, parent: Instance, proprietes: { [string]: any }): T
	local i = Instance.new(classe :: any)
	for cle, valeur in proprietes do
		(i :: any)[cle] = valeur
	end
	i.Parent = parent
	return i :: any
end

function Ambiance.Installer()
	Lighting.Brightness = 2.6
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.15
	Lighting.GlobalShadows = true
	Lighting.Ambient = RGB(60, 60, 72)
	Lighting.OutdoorAmbient = RGB(120, 120, 135)
	Lighting.GeographicLatitude = 45
	Lighting.ExposureCompensation = 0.1

	for _, enfant in Lighting:GetChildren() do
		enfant:Destroy()
	end

	creer("Sky", Lighting, {
		SunAngularSize = 12,
		MoonAngularSize = 9,
		StarCount = 4000,
		CelestialBodiesShown = true,
	})
	creer("Atmosphere", Lighting, {
		Density = 0.3,
		Offset = 0.2,
		Color = RGB(199, 205, 220),
		Decay = RGB(110, 115, 135),
		Glare = 0.35,
		Haze = 1.4,
	})
	creer("BloomEffect", Lighting, { Intensity = 0.55, Size = 28, Threshold = 1.4 })
	creer("SunRaysEffect", Lighting, { Intensity = 0.05, Spread = 0.7 })
	correction = creer("ColorCorrectionEffect", Lighting, {
		Brightness = 0.02,
		Contrast = 0.1,
		Saturation = 0.08,
		TintColor = RGB(255, 250, 244),
	})
	local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	nuages.Cover = 0.55
	nuages.Density = 0.55
	nuages.Color = RGB(245, 245, 250)
	nuages.Parent = workspace.Terrain

	horloge = Instance.new("NumberValue")
	horloge.Value = 8
	horloge.Changed:Connect(function(v)
		Lighting.ClockTime = v % 24
		Ambiance.MettreAJourNuit(v % 24)
	end)
end

local function estNuit(h: number): boolean
	return h >= 19.5 or h < 7
end

function Ambiance.MettreAJourNuit(h: number)
	local nuit = estNuit(h)
	if nuit == nuitActuelle then
		return
	end
	nuitActuelle = nuit
	for _, l in CollectionService:GetTagged("LumiereNocturne") do
		if l:IsA("Light") then
			l.Enabled = nuit
		end
	end
	for _, p in CollectionService:GetTagged("FenetreNuit") do
		if p:IsA("BasePart") then
			local allumee = nuit and p:GetAttribute("Allumee") == true
			p.Material = if allumee then Enum.Material.Neon else Enum.Material.Glass
			p.Color = if allumee then RGB(255, 205, 140) else RGB(90, 110, 130)
			p.Transparency = 0
		end
	end
	for _, p in CollectionService:GetTagged("NeonNocturne") do
		if p:IsA("BasePart") then
			p.Material = if nuit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	TweenService:Create(correction, TweenInfo.new(2), {
		TintColor = if nuit then RGB(225, 232, 255) else RGB(255, 250, 244),
		Saturation = if nuit then -0.05 else 0.08,
	}):Play()
	Lighting.Ambient = if nuit then RGB(35, 38, 55) else RGB(60, 60, 72)
	Lighting.OutdoorAmbient = if nuit then RGB(55, 60, 85) else RGB(120, 120, 135)
end

-- Fait avancer l'horloge en douceur jusqu'à l'heure demandée (toujours vers l'avant)
function Ambiance.AllerA(heure: number, duree: number?)
	local actuel = horloge.Value
	local cible = heure
	while cible < actuel - 0.01 do
		cible += 24
	end
	if duree == 0 then
		horloge.Value = cible
		return
	end
	TweenService
		:Create(
			horloge,
			TweenInfo.new(duree or 2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ Value = cible }
		)
		:Play()
end

return Ambiance
