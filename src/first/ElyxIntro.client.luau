--!strict
-- Intro « ELYX Studio » au lancement du jeu (remplace l'écran de chargement de Roblox).
-- Noir, rouge et blanc : halo rouge, trait de lumière, emblème en losange qui se pose,
-- lettres E L Y X qui arrivent avec un glitch, reflet qui balaie le logo, « STUDIO » espacé,
-- braises qui montent, puis sortie en glitch et fondu sur le jeu.
-- Clic, toucher ou espace pour passer (après 1,5 s). Quand c'est fini, le joueur reçoit
-- l'attribut « IntroElyxFinie » : l'intro du jeu attend ce signal.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")

-- ---------------------------------------------------------------- charte

local NOIR = Color3.fromRGB(6, 6, 8)
local ROUGE = Color3.fromRGB(225, 20, 45)
local ROUGE_SOMBRE = Color3.fromRGB(110, 8, 22)
local BLANC = Color3.fromRGB(255, 255, 255)
local GRIS = Color3.fromRGB(150, 150, 158)
local POLICE_LOGO = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local POLICE_TEXTE = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)

-- la scène fait 1200 × 600 (repère 1920 × 1080), mise à l'échelle de l'écran
local L, H = 1200, 600
local CX = L / 2
local Y_EMBLEME = 150
local Y_LOGO = 330
local Y_STUDIO = 445
local LETTRES = { "E", "L", "Y", "X" }
local ECART_LETTRES = 150
local LETTRES_STUDIO = { "S", "T", "U", "D", "I", "O" }
local ECART_STUDIO = 46

-- ---------------------------------------------------------------- outils

local function tween(
	objet: Instance,
	duree: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	sens: Enum.EasingDirection?
): Tween
	local t = TweenService:Create(
		objet,
		TweenInfo.new(duree, style or Enum.EasingStyle.Quint, sens or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function cadre(parent: Instance, taille: UDim2, pos: UDim2, couleur: Color3, transparence: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = taille
	f.Position = pos
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function rond(f: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
end

local function lettre(
	parent: Instance,
	texte: string,
	x: number,
	y: number,
	taille: number,
	couleur: Color3,
	police: Font
): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromOffset(taille * 1.1, taille * 1.2)
	t.Position = UDim2.fromOffset(x, y)
	t.BackgroundTransparency = 1
	t.Text = texte
	t.TextSize = taille
	t.FontFace = police
	t.TextColor3 = couleur
	t.TextTransparency = 1
	t.Parent = parent
	return t
end

-- ---------------------------------------------------------------- construction

pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local gui = Instance.new("ScreenGui")
gui.Name = "IntroElyx"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local fond = Instance.new("Frame")
fond.Size = UDim2.fromScale(1, 1)
fond.BackgroundColor3 = NOIR
fond.BorderSizePixel = 0
fond.Parent = gui

-- scène centrée, à l'échelle de l'écran
local scene = Instance.new("Frame")
scene.AnchorPoint = Vector2.new(0.5, 0.5)
scene.Position = UDim2.fromScale(0.5, 0.5)
scene.Size = UDim2.fromOffset(L, H)
scene.BackgroundTransparency = 1
scene.Parent = fond
local echelle = Instance.new("UIScale")
echelle.Parent = scene
local function ajuster()
	local vue = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
	echelle.Scale = math.min(vue.X / 1920, vue.Y / 1080) * 1.45
end
ajuster()

-- halo rouge (cercles concentriques très transparents)
local halo = Instance.new("Frame")
halo.AnchorPoint = Vector2.new(0.5, 0.5)
halo.Position = UDim2.fromOffset(CX, Y_LOGO - 20)
halo.Size = UDim2.fromOffset(1, 1)
halo.BackgroundTransparency = 1
halo.Parent = scene
local cerclesHalo: { Frame } = {}
local ANNEAUX = 16
for i = 1, ANNEAUX do
	local d = 140 + i * 62
	local c = cadre(halo, UDim2.fromOffset(d, d * 0.62), UDim2.fromOffset(0, 0), ROUGE, 1)
	rond(c)
	c.ZIndex = 1
	table.insert(cerclesHalo, c)
end

-- trait de lumière horizontal
local trait = cadre(scene, UDim2.fromOffset(0, 2), UDim2.fromOffset(CX, Y_LOGO + 92), ROUGE)
trait.ZIndex = 3
local coeur = cadre(trait, UDim2.new(1, 0, 0, 1), UDim2.fromScale(0.5, 0.5), BLANC)
coeur.ZIndex = 4
local degrade = Instance.new("UIGradient")
degrade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.2, 0.2),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.8, 0.2),
	NumberSequenceKeypoint.new(1, 1),
})
degrade.Parent = trait

-- emblème : losange rouge + trois barres (un E stylisé)
local embleme = Instance.new("Frame")
embleme.AnchorPoint = Vector2.new(0.5, 0.5)
embleme.Position = UDim2.fromOffset(CX, Y_EMBLEME)
embleme.Size = UDim2.fromOffset(120, 120)
embleme.BackgroundTransparency = 1
embleme.ZIndex = 5
embleme.Parent = scene
local echelleEmbleme = Instance.new("UIScale")
echelleEmbleme.Scale = 0
echelleEmbleme.Parent = embleme
local losange = cadre(embleme, UDim2.fromOffset(92, 92), UDim2.fromScale(0.5, 0.5), NOIR, 0)
losange.Rotation = 225
losange.ZIndex = 5
local contour = Instance.new("UIStroke")
contour.Color = ROUGE
contour.Thickness = 6
contour.Parent = losange
local losangeInterieur = cadre(embleme, UDim2.fromOffset(70, 70), UDim2.fromScale(0.5, 0.5), NOIR, 1)
losangeInterieur.Rotation = 45
losangeInterieur.ZIndex = 5
local contourInt = Instance.new("UIStroke")
contourInt.Color = ROUGE_SOMBRE
contourInt.Thickness = 2
contourInt.Transparency = 1
contourInt.Parent = losangeInterieur
local barres: { Frame } = {}
for i, largeur in { 46, 32, 46 } do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Size = UDim2.fromOffset(0, 8)
	b.Position = UDim2.fromOffset(38, 60 + (i - 2) * 16)
	b.BackgroundColor3 = BLANC
	b.BorderSizePixel = 0
	b.ZIndex = 6
	b:SetAttribute("Largeur", largeur)
	b.Parent = embleme
	table.insert(barres, b)
end

-- les lettres ELYX (avec deux copies rouges pour le glitch)
local lettres: { TextLabel } = {}
local glitchs: { { TextLabel } } = {}
local premiereX = CX - ECART_LETTRES * (#LETTRES - 1) / 2
for i, l in LETTRES do
	local x = premiereX + (i - 1) * ECART_LETTRES
	local g1 = lettre(scene, l, x, Y_LOGO, 160, ROUGE, POLICE_LOGO)
	local g2 = lettre(scene, l, x, Y_LOGO, 160, ROUGE_SOMBRE, POLICE_LOGO)
	g1.ZIndex = 7
	g2.ZIndex = 7
	local t = lettre(scene, l, x, Y_LOGO + 40, 160, BLANC, POLICE_LOGO)
	t.ZIndex = 8
	local reflet = Instance.new("UIGradient")
	reflet.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(238, 238, 242)),
		ColorSequenceKeypoint.new(0.42, Color3.fromRGB(238, 238, 242)),
		ColorSequenceKeypoint.new(0.5, BLANC),
		ColorSequenceKeypoint.new(0.58, Color3.fromRGB(238, 238, 242)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(238, 238, 242)),
	})
	reflet.Rotation = 20
	reflet.Offset = Vector2.new(-1.2, 0)
	reflet.Parent = t
	table.insert(lettres, t)
	table.insert(glitchs, { g1, g2 })
end

-- STUDIO, très espacé, entre deux filets
local studio: { TextLabel } = {}
local premiereS = CX - ECART_STUDIO * (#LETTRES_STUDIO - 1) / 2
for i, l in LETTRES_STUDIO do
	local t = lettre(scene, l, premiereS + (i - 1) * ECART_STUDIO, Y_STUDIO, 30, BLANC, POLICE_TEXTE)
	t.ZIndex = 8
	table.insert(studio, t)
end
local filetG = cadre(scene, UDim2.fromOffset(0, 2), UDim2.fromOffset(CX - 210, Y_STUDIO), ROUGE)
local filetD = cadre(scene, UDim2.fromOffset(0, 2), UDim2.fromOffset(CX + 210, Y_STUDIO), ROUGE)

-- signature en bas de l'écran
local signature = Instance.new("TextLabel")
signature.AnchorPoint = Vector2.new(0.5, 1)
signature.Position = UDim2.new(0.5, 0, 1, -34)
signature.Size = UDim2.fromOffset(600, 24)
signature.BackgroundTransparency = 1
signature.Text = "UNE MARQUE ELYX CORP."
signature.TextSize = 14
signature.FontFace = POLICE_TEXTE
signature.TextColor3 = GRIS
signature.TextTransparency = 1
signature.Parent = fond
local espacement = Instance.new("UITextSizeConstraint")
espacement.MaxTextSize = 14
espacement.Parent = signature

-- ---------------------------------------------------------------- braises

local braisesActives = false
local function braises()
	braisesActives = true
	task.spawn(function()
		local rng = Random.new()
		while braisesActives and gui.Parent do
			local taille = rng:NextNumber(2, 5)
			local b = cadre(
				scene,
				UDim2.fromOffset(taille, taille),
				UDim2.fromOffset(CX + rng:NextNumber(-520, 520), H + 20),
				if rng:NextNumber() < 0.75 then ROUGE else Color3.fromRGB(255, 120, 60),
				0.2
			)
			b.ZIndex = 2
			rond(b)
			local duree = rng:NextNumber(3.5, 6)
			tween(b, duree, {
				Position = UDim2.fromOffset(b.Position.X.Offset + rng:NextNumber(-80, 80), rng:NextNumber(40, H * 0.6)),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			task.delay(duree, function()
				b:Destroy()
			end)
			task.wait(rng:NextNumber(0.04, 0.12))
		end
	end)
end

-- ---------------------------------------------------------------- glitch

local function glitch(i: number, duree: number)
	local g = glitchs[i]
	local t0 = os.clock()
	local rng = Random.new()
	g[1].TextTransparency = 0.1
	g[2].TextTransparency = 0.2
	while os.clock() - t0 < duree do
		local force = 1 - (os.clock() - t0) / duree
		local base = lettres[i].Position
		g[1].Position = base + UDim2.fromOffset(rng:NextNumber(-14, 14) * force, rng:NextNumber(-4, 4) * force)
		g[2].Position = base + UDim2.fromOffset(rng:NextNumber(-20, 20) * force, rng:NextNumber(-6, 6) * force)
		RunService.RenderStepped:Wait()
	end
	tween(g[1], 0.15, { TextTransparency = 1 })
	tween(g[2], 0.15, { TextTransparency = 1 })
end

-- ---------------------------------------------------------------- passer l'intro

local passee = false
local peutPasser = false
local connexion = UserInputService.InputBegan:Connect(function(input)
	if not peutPasser then
		return
	end
	local t = input.UserInputType
	if
		t == Enum.UserInputType.MouseButton1
		or t == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.Space
		or input.KeyCode == Enum.KeyCode.Return
		or input.KeyCode == Enum.KeyCode.ButtonA
	then
		passee = true
	end
end)

-- attend une durée, ou moins si le joueur passe l'intro
local function attendre(duree: number)
	local t0 = os.clock()
	while os.clock() - t0 < duree and not passee do
		RunService.RenderStepped:Wait()
	end
end

-- ---------------------------------------------------------------- l'animation

local function jouer()
	attendre(0.35)
	-- 1. le halo s'allume
	for i, c in cerclesHalo do
		tween(c, 1.6, { BackgroundTransparency = 0.955 + i * 0.0015 }, Enum.EasingStyle.Sine)
	end
	attendre(0.25)
	-- 2. le trait de lumière s'ouvre depuis le centre
	tween(trait, 0.9, { Size = UDim2.fromOffset(880, 2) }, Enum.EasingStyle.Quint)
	attendre(0.45)
	-- 3. l'emblème se pose en tournant
	tween(echelleEmbleme, 0.75, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(losange, 0.9, { Rotation = 45 }, Enum.EasingStyle.Quint)
	attendre(0.35)
	tween(contourInt, 0.6, { Transparency = 0 })
	for _, b in barres do
		tween(b, 0.35, { Size = UDim2.fromOffset(b:GetAttribute("Largeur") :: number, 8) }, Enum.EasingStyle.Quart)
		attendre(0.07)
	end
	peutPasser = true
	attendre(0.15)
	-- 4. les lettres arrivent, avec un glitch rouge
	for i, t in lettres do
		local x = premiereX + (i - 1) * ECART_LETTRES
		tween(t, 0.55, { Position = UDim2.fromOffset(x, Y_LOGO), TextTransparency = 0 }, Enum.EasingStyle.Quint)
		task.spawn(glitch, i, 0.32)
		attendre(0.09)
	end
	braises()
	attendre(0.45)
	-- 5. le reflet balaie le logo
	for _, t in lettres do
		local reflet = t:FindFirstChildOfClass("UIGradient")
		if reflet then
			tween(reflet, 0.9, { Offset = Vector2.new(1.2, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
	end
	tween(trait, 0.8, { BackgroundColor3 = ROUGE_SOMBRE })
	-- 6. STUDIO et les filets
	attendre(0.2)
	tween(filetG, 0.7, { Size = UDim2.fromOffset(110, 2), Position = UDim2.fromOffset(CX - 225, Y_STUDIO) })
	tween(filetD, 0.7, { Size = UDim2.fromOffset(110, 2), Position = UDim2.fromOffset(CX + 225, Y_STUDIO) })
	for _, t in studio do
		tween(t, 0.5, { TextTransparency = 0 })
		attendre(0.05)
	end
	tween(signature, 1, { TextTransparency = 0 })
	-- 7. on laisse respirer, léger zoom
	local zoom = Instance.new("NumberValue")
	zoom.Value = 1
	zoom.Changed:Connect(function(v: number)
		local vue = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
		echelle.Scale = math.min(vue.X / 1920, vue.Y / 1080) * 1.45 * v
	end)
	tween(zoom, 2.4, { Value = 1.035 }, Enum.EasingStyle.Sine)
	attendre(2.2)
	-- le jeu n'est pas encore chargé : petit battement du trait en attendant
	local t0 = os.clock()
	while not game:IsLoaded() and os.clock() - t0 < 20 do
		tween(trait, 0.6, { BackgroundColor3 = ROUGE }, Enum.EasingStyle.Sine)
		task.wait(0.6)
		tween(trait, 0.6, { BackgroundColor3 = ROUGE_SOMBRE }, Enum.EasingStyle.Sine)
		task.wait(0.6)
	end
	-- 8. sortie : un dernier glitch, puis tout s'éteint
	if not passee then
		for i in lettres do
			task.spawn(glitch, i, 0.22)
		end
		tween(trait, 0.25, { Size = UDim2.fromOffset(1400, 3), BackgroundColor3 = BLANC })
		attendre(0.25)
	end
end

-- Écran de chargement Creator Life : logo, barre, astuce, jusqu'à ce que le jeu soit prêt
local ASTUCES = {
	"Astuce : publie quand tes abonnés sont réveillés, la nuit compte pour les vues.",
	"Astuce : une bonne miniature fait plus de clics qu'un bon titre.",
	"Astuce : réponds aux commentaires, tes fans s'en souviennent.",
	"Astuce : le Hall of Fame du parc affiche les meilleurs créateurs du monde.",
	"Astuce : dors pour passer au jour suivant et recevoir tes colis.",
	"Astuce : touche L pour le classement, B pour la boutique, P pour le téléphone.",
	"Astuce : chaque nouveau titre se fête. Vise le palier Légende !",
}

local function chargement()
	local logo = Instance.new("TextLabel")
	logo.BackgroundTransparency = 1
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.fromScale(0.5, 0.42)
	logo.Size = UDim2.fromOffset(900, 90)
	logo.Font = Enum.Font.GothamBlack
	logo.TextSize = 76
	logo.Text = "CREATOR LIFE"
	logo.TextColor3 = Color3.new(1, 1, 1)
	logo.TextTransparency = 1
	logo.Parent = fond
	local deg = Instance.new("UIGradient")
	deg.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 90))
	deg.Rotation = 90
	deg.Parent = logo
	local cadre = Instance.new("Frame")
	cadre.AnchorPoint = Vector2.new(0.5, 0.5)
	cadre.Position = UDim2.fromScale(0.5, 0.53)
	cadre.Size = UDim2.fromOffset(420, 6)
	cadre.BackgroundColor3 = Color3.fromRGB(50, 20, 28)
	cadre.BorderSizePixel = 0
	cadre.BackgroundTransparency = 1
	cadre.Parent = fond
	local barre = Instance.new("Frame")
	barre.Size = UDim2.fromScale(0, 1)
	barre.BackgroundColor3 = Color3.fromRGB(255, 40, 60)
	barre.BorderSizePixel = 0
	barre.Parent = cadre
	local astuce = Instance.new("TextLabel")
	astuce.BackgroundTransparency = 1
	astuce.AnchorPoint = Vector2.new(0.5, 0.5)
	astuce.Position = UDim2.fromScale(0.5, 0.6)
	astuce.Size = UDim2.fromOffset(800, 30)
	astuce.Font = Enum.Font.GothamMedium
	astuce.TextSize = 18
	astuce.TextColor3 = Color3.fromRGB(200, 190, 210)
	astuce.TextTransparency = 1
	astuce.Text = ASTUCES[math.random(1, #ASTUCES)]
	astuce.Parent = fond
	tween(logo, 0.4, { TextTransparency = 0 })
	tween(astuce, 0.4, { TextTransparency = 0 })
	tween(cadre, 0.4, { BackgroundTransparency = 0 })
	local t0 = os.clock()
	while os.clock() - t0 < 25 do
		local pret = game:IsLoaded() and joueur:GetAttribute("PretClient") == true
		local cible = if pret then 1 elseif game:IsLoaded() then 0.75 else 0.4
		local actuel = barre.Size.X.Scale
		barre.Size = UDim2.fromScale(actuel + (cible - actuel) * 0.12, 1)
		if pret and actuel > 0.97 and os.clock() - t0 > 1.2 then
			break
		end
		if math.floor((os.clock() - t0) / 4) ~= math.floor((os.clock() - t0 - 0.05) / 4) then
			astuce.Text = ASTUCES[math.random(1, #ASTUCES)]
		end
		task.wait(0.05)
	end
	tween(logo, 0.35, { TextTransparency = 1 })
	tween(astuce, 0.35, { TextTransparency = 1 })
	tween(cadre, 0.35, { BackgroundTransparency = 1 })
	tween(barre, 0.35, { BackgroundTransparency = 1 })
	task.wait(0.4)
end

local function finir()
	braisesActives = false
	connexion:Disconnect()
	-- tout disparaît dans le noir, puis le noir s'ouvre sur le jeu
	for _, x in scene:GetDescendants() do
		if x:IsA("TextLabel") then
			tween(x, 0.35, { TextTransparency = 1 })
		elseif x:IsA("Frame") then
			tween(x, 0.35, { BackgroundTransparency = 1 })
		elseif x:IsA("UIStroke") then
			tween(x, 0.35, { Transparency = 1 })
		end
	end
	tween(signature, 0.35, { TextTransparency = 1 })
	task.wait(0.45)
	chargement()
	joueur:SetAttribute("IntroElyxFinie", true)
	tween(fond, 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	task.wait(0.95)
	gui:Destroy()
end

local ok, err = pcall(function()
	jouer()
end)
if not ok then
	warn("[Intro ELYX]", err)
end
finir()
