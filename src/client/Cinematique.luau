--!strict
-- Outils de cinématique : bandes noires, caméra pilotée, mouvements de caméra fluides,
-- profondeur de champ, et blocage des contrôles pendant la scène.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Interface = require(script.Parent.Interface)

local joueur = Players.LocalPlayer

local Cinematique = {}

export type Plan = { Vector3 } -- { position, cible }

local enCours = 0
local bandes: { Frame } = {}
local flou: DepthOfFieldEffect? = nil

local function controles(actives: boolean)
	local ok, module = pcall(function()
		return require(joueur:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	if ok and module then
		local c = module:GetControls()
		if actives then
			c:Enable()
		else
			c:Disable()
		end
	end
end

local function creerBandes()
	if #bandes > 0 then
		return
	end
	local ecran = Interface.Ecran()
	for i, ancre in { 0, 1 } do
		local f = Instance.new("Frame")
		f.Name = "Bande" .. i
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0, ancre)
		f.Position = UDim2.fromScale(0, ancre)
		f.Size = UDim2.fromScale(1, 0)
		f.ZIndex = 45
		f.Parent = ecran
		table.insert(bandes, f)
	end
end

local function profondeur(): DepthOfFieldEffect
	if not flou then
		local d = Instance.new("DepthOfFieldEffect")
		d.Name = "FlouCinematique"
		d.Enabled = false
		d.FarIntensity = 0.35
		d.NearIntensity = 0.2
		d.InFocusRadius = 12
		d.FocusDistance = 12
		d.Parent = Lighting
		flou = d
	end
	return flou :: DepthOfFieldEffect
end

function Cinematique.Active(): boolean
	return enCours > 0
end

-- Début d'une scène. bandes = false pour garder l'image plein écran (vue webcam).
function Cinematique.Debut(avecBandes: boolean?)
	enCours += 1
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	controles(false)
	Interface.Visible(false)
	creerBandes()
	local h = if avecBandes == false then 0 else 0.11
	for _, b in bandes do
		TweenService:Create(b, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, h) }):Play()
	end
	profondeur().Enabled = true
end

function Cinematique.Bandes(visibles: boolean)
	creerBandes()
	for _, b in bandes do
		TweenService:Create(
			b,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad),
			{ Size = UDim2.fromScale(1, if visibles then 0.11 else 0) }
		):Play()
	end
end

function Cinematique.Fin()
	enCours = math.max(0, enCours - 1)
	if enCours > 0 then
		return
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if humanoide then
		camera.CameraSubject = humanoide
	end
	for _, b in bandes do
		TweenService:Create(b, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 0) }):Play()
	end
	profondeur().Enabled = false
	Interface.Visible(true)
	controles(true)
end

function Cinematique.Mise(distance: number, rayon: number?)
	local d = profondeur()
	d.FocusDistance = distance
	d.InFocusRadius = rayon or math.max(4, distance * 0.6)
end

function Cinematique.Placer(plan: Plan, fov: number?)
	local camera = workspace.CurrentCamera
	camera.CFrame = CFrame.lookAt(plan[1], plan[2])
	camera.FieldOfView = fov or 60
	Cinematique.Mise((plan[2] - plan[1]).Magnitude)
end

-- Mouvement de caméra fluide d'un plan à l'autre (attend la fin)
function Cinematique.Mouvement(
	de: Plan,
	a: Plan,
	duree: number,
	fovDe: number?,
	fovA: number?,
	style: Enum.EasingStyle?
)
	local camera = workspace.CurrentCamera
	local t0 = os.clock()
	local fini = false
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - t0) / duree, 0, 1)
		local k = TweenService:GetValue(t, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local pos = de[1]:Lerp(a[1], k)
		local cible = de[2]:Lerp(a[2], k)
		camera.CFrame = CFrame.lookAt(pos, cible)
		camera.FieldOfView = (fovDe or 60) + ((fovA or fovDe or 60) - (fovDe or 60)) * k
		Cinematique.Mise((cible - pos).Magnitude)
		if t >= 1 then
			fini = true
			connexion:Disconnect()
		end
	end)
	while not fini do
		task.wait()
	end
end

-- Caméra qui suit une fonction (pos, cible) pendant une durée
function Cinematique.Suivre(duree: number, fonction: (t: number) -> (Vector3, Vector3))
	local camera = workspace.CurrentCamera
	local t0 = os.clock()
	while os.clock() - t0 < duree do
		local pos, cible = fonction(os.clock() - t0)
		camera.CFrame = CFrame.lookAt(pos, cible)
		Cinematique.Mise((cible - pos).Magnitude)
		RunService.RenderStepped:Wait()
	end
end

-- Petite secousse (impact, carton posé…)
function Cinematique.Secousse(force: number, duree: number)
	local camera = workspace.CurrentCamera
	local base = camera.CFrame
	local t0 = os.clock()
	while os.clock() - t0 < duree do
		local k = 1 - (os.clock() - t0) / duree
		camera.CFrame = base * CFrame.new((math.random() - 0.5) * force * k, (math.random() - 0.5) * force * k, 0)
		RunService.RenderStepped:Wait()
	end
	camera.CFrame = base
end

return Cinematique
