--!strict
-- Mini-jeu de tournage, vu à travers la caméra posée sur le bureau (viseur « REC »).
-- Des bulles apparaissent pendant 15 secondes : clique les bonnes idées, évite les bafouillages.
-- Le score (0 à 1) part au serveur, qui calcule les étoiles de la vidéo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Interface = require(script.Parent.Interface)

local C = Interface.Couleurs

local BONNES = { "Bonne idée !", "Blague", "Moment fort", "Réaction", "Anecdote", "Défi", "Punchline" }
local MAUVAISES = { "Euh…", "Bafouillage", "Silence gênant", "Hors sujet", "Trou de mémoire" }

local Tournage = {}

local function coinViseur(parent: Instance, ancre: Vector2)
	for i = 0, 1 do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.AnchorPoint = ancre
		f.Position = UDim2.fromScale(ancre.X, ancre.Y)
		f.Size = if i == 0 then UDim2.fromOffset(60, 4) else UDim2.fromOffset(4, 60)
		f.ZIndex = 31
		f.Parent = parent
	end
end

function Tournage.Jouer(formatId: string, facilite: number): number
	local format = Formats.Obtenir(formatId)
	local ecran = Interface.Ecran()

	-- viseur plein écran, transparent : on voit le joueur filmé derrière
	local viseur = Instance.new("Frame")
	viseur.Name = "Viseur"
	viseur.BackgroundTransparency = 1
	viseur.Size = UDim2.new(1, -80, 1, -80)
	viseur.Position = UDim2.fromOffset(40, 40)
	viseur.ZIndex = 30
	viseur.Parent = ecran
	for _, a in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		coinViseur(viseur, a)
	end

	local rec =
		Interface.Texte("Rec", "● REC", UDim2.fromOffset(120, 34), UDim2.fromOffset(24, 18), viseur, 26, C.Rouge)
	rec.Font = Enum.Font.GothamBlack
	rec.ZIndex = 31
	local titre = Interface.Texte(
		"Format",
		if format then format.Nom:upper() else "VIDÉO",
		UDim2.fromOffset(300, 24),
		UDim2.fromOffset(24, 52),
		viseur,
		16,
		C.Texte
	)
	titre.ZIndex = 31
	local chrono =
		Interface.Texte("Chrono", "00:15", UDim2.fromOffset(160, 34), UDim2.new(1, -184, 0, 18), viseur, 26, C.Texte)
	chrono.TextXAlignment = Enum.TextXAlignment.Right
	chrono.Font = Enum.Font.Code
	chrono.ZIndex = 31
	local compteur =
		Interface.Texte("Compteur", "", UDim2.fromOffset(340, 24), UDim2.new(1, -364, 0, 52), viseur, 16, C.Turquoise)
	compteur.TextXAlignment = Enum.TextXAlignment.Right
	compteur.ZIndex = 31
	local aide = Interface.Texte(
		"Aide",
		"Clique les bonnes idées (vert), évite les bafouillages (rouge) !",
		UDim2.new(1, -48, 0, 26),
		UDim2.new(0, 24, 1, -44),
		viseur,
		18,
		C.Texte
	)
	aide.TextXAlignment = Enum.TextXAlignment.Center
	aide.ZIndex = 31

	local zone = Instance.new("Frame")
	zone.Name = "Zone"
	zone.BackgroundTransparency = 1
	zone.Size = UDim2.fromScale(0.8, 0.62)
	zone.Position = UDim2.fromScale(0.1, 0.17)
	zone.ZIndex = 31
	zone.Parent = viseur

	local reussies, ratees, bonnesApparues = 0, 0, 0
	local duree = Config.Tournage.DureeSecondes
	local vieBulle = 1.1 + facilite * 0.9
	local debut = os.clock()

	local function majCompteur()
		compteur.Text = `Bonnes idées : {reussies}   Erreurs : {ratees}`
	end
	majCompteur()

	-- le point REC clignote
	task.spawn(function()
		while viseur.Parent do
			rec.TextTransparency = if rec.TextTransparency == 0 then 0.7 else 0
			task.wait(0.5)
		end
	end)

	local function bulle()
		local bonne = math.random() < 0.72
		if bonne then
			bonnesApparues += 1
		end
		local liste = if bonne then BONNES else MAUVAISES
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(150, 50)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.08 + math.random() * 0.84, 0.08 + math.random() * 0.84)
		b.BackgroundColor3 = if bonne then C.Turquoise else C.Rouge
		b.Text = liste[math.random(1, #liste)]
		b.TextColor3 = if bonne then C.Fond else C.Texte
		b.Font = Enum.Font.GothamBold
		b.TextSize = 17
		b.ZIndex = 32
		b.AutoButtonColor = false
		b.Parent = zone
		Interface.Coins(b, 25)
		local trait = Instance.new("UIStroke")
		trait.Color = Color3.new(1, 1, 1)
		trait.Thickness = 2
		trait.Transparency = 0.3
		trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		trait.Parent = b
		local echelle = Instance.new("UIScale")
		echelle.Scale = 0.3
		echelle.Parent = b
		TweenService:Create(echelle, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()

		local clique = false
		b.Activated:Connect(function()
			if clique then
				return
			end
			clique = true
			if bonne then
				reussies += 1
			else
				ratees += 1
			end
			majCompteur()
			TweenService:Create(echelle, TweenInfo.new(0.12), { Scale = 1.3 }):Play()
			TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.delay(0.13, function()
				b:Destroy()
			end)
		end)
		task.delay(vieBulle, function()
			if b.Parent and not clique then
				TweenService:Create(echelle, TweenInfo.new(0.15), { Scale = 0 }):Play()
				task.wait(0.16)
				b:Destroy()
			end
		end)
	end

	while os.clock() - debut < duree do
		local reste = math.max(0, math.ceil(duree - (os.clock() - debut)))
		chrono.Text = string.format("00:%02d", reste)
		bulle()
		task.wait(0.55 + math.random() * 0.25)
	end
	zone:ClearAllChildren()
	chrono.Text = "COUPEZ !"

	local score = math.clamp((reussies - ratees * 0.5) / math.max(1, bonnesApparues * 0.8), 0, 1)
	local resultat = Interface.Texte(
		"Resultat",
		`Prise terminée : {math.floor(score * 100)} %`,
		UDim2.new(1, 0, 0, 60),
		UDim2.new(0, 0, 0.5, -30),
		viseur,
		34,
		C.Texte
	)
	resultat.TextXAlignment = Enum.TextXAlignment.Center
	resultat.Font = Enum.Font.GothamBlack
	resultat.TextStrokeTransparency = 0.4
	resultat.ZIndex = 32
	task.wait(1.4)
	viseur:Destroy()
	return score
end

return Tournage
