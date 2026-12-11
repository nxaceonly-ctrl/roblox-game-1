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

-- ---------------------------------------------------------------- caméra jamais dans un mur

-- Si un mur (ou un meuble) du décor se trouve entre la cible et la caméra, la caméra avance
-- juste devant. On ignore les vitres, les petits objets, les persos et tout ce qui n'est pas
-- dans le décor (voitures et persos des cinématiques, joueur).
local function compte(p: BasePart): boolean
	local monde = workspace:FindFirstChild("Monde")
	if not monde or not p:IsDescendantOf(monde) then
		return false
	end
	if p.Transparency > 0.3 or not p.CanCollide then
		return false
	end
	local t = p.Size
	if math.max(t.X, t.Y, t.Z) < 2.5 then
		return false
	end
	local modele = p:FindFirstAncestorOfClass("Model")
	if modele and modele:FindFirstChildOfClass("Humanoid") then
		return false
	end
	return true
end

function Cinematique.Libre(pos: Vector3, cible: Vector3): Vector3
	local direction = pos - cible
	local distance = direction.Magnitude
	if distance < 0.5 then
		return pos
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclus: { Instance } = {}
	if joueur.Character then
		table.insert(exclus, joueur.Character)
	end
	local depart = cible
	for _ = 1, 10 do
		params.FilterDescendantsInstances = exclus
		local reste = pos - depart
		local r = workspace:Raycast(depart, reste, params)
		if not r then
			return pos
		end
		local p = r.Instance
		if p:IsA("BasePart") and compte(p) then
			-- on se met juste devant l'obstacle (côté cible)
			local unite = direction.Unit
			local avant = r.Position - unite * 0.8
			if (avant - cible).Magnitude < 1.5 then
				return cible + unite * 1.5
			end
			return avant
		end
		table.insert(exclus, p)
	end
	return pos
end

-- Cherche autour d'une cible la direction la plus dégagée pour la filmer (12 directions).
-- prefere : direction conseillée (milieu de la pièce), gagne à distance égale.
function Cinematique.MeilleurPlan(cible: Vector3, distance: number, hauteur: number, prefere: Vector3?): Vector3
	local meilleur, score = cible + Vector3.new(0, hauteur, distance), -math.huge
	for i = 0, 11 do
		local a = math.rad(i * 30)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local voulu = cible + dir * distance + Vector3.new(0, hauteur, 0)
		local libre = Cinematique.Libre(voulu, cible)
		local s = (libre - cible).Magnitude
		if prefere and prefere.Magnitude > 0 then
			s += dir:Dot(prefere.Unit) * 1.5
		end
		if s > score then
			meilleur, score = libre, s
		end
	end
	return meilleur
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
	local pos = Cinematique.Libre(plan[1], plan[2])
	camera.CFrame = CFrame.lookAt(pos, plan[2])
	camera.FieldOfView = fov or 60
	Cinematique.Mise((plan[2] - pos).Magnitude)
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
		local cible = de[2]:Lerp(a[2], k)
		local pos = Cinematique.Libre(de[1]:Lerp(a[1], k), cible)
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
		local brut, cible = fonction(os.clock() - t0)
		local pos = Cinematique.Libre(brut, cible)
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
