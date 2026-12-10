--!strict
-- Mini-jeu de tournage : des bulles apparaissent pendant 15 secondes.
-- Clique les bonnes idées, évite les bafouillages. Le score (0 à 1) part au serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Formats = require(ReplicatedStorage.Shared.Formats)
local Interface = require(script.Parent.Interface)

local C = Interface.Couleurs

local BONNES = { "Bonne idée !", "Blague", "Moment fort", "Réaction", "Anecdote", "Défi" }
local MAUVAISES = { "Euh…", "Bafouillage", "Silence gênant", "Hors sujet" }

local Tournage = {}

function Tournage.Jouer(formatId: string, facilite: number): number
	local format = Formats.Obtenir(formatId)
	local ecran = Interface.Ecran()

	local fond = Interface.Cadre("Tournage", UDim2.fromOffset(680, 460), UDim2.new(0.5, -340, 0.5, -230), ecran, C.Fond)
	fond.ZIndex = 30
	local trait = Instance.new("UIStroke")
	trait.Color = C.Rouge
	trait.Thickness = 2
	trait.Parent = fond

	local titre = Interface.Texte(
		"Titre",
		`● REC   {if format then format.Nom else "Vidéo"}`,
		UDim2.new(1, -40, 0, 30),
		UDim2.fromOffset(20, 12),
		fond,
		20,
		C.Rouge
	)
	titre.Font = Enum.Font.GothamBlack
	titre.ZIndex = 31
	local aide = Interface.Texte(
		"Aide",
		"Clique les bonnes idées, évite les bafouillages !",
		UDim2.new(1, -40, 0, 20),
		UDim2.fromOffset(20, 42),
		fond,
		14,
		C.Doux
	)
	aide.ZIndex = 31
	local chrono = Interface.Texte("Chrono", "", UDim2.fromOffset(120, 30), UDim2.new(1, -140, 0, 12), fond, 20, C.Or)
	chrono.TextXAlignment = Enum.TextXAlignment.Right
	chrono.Font = Enum.Font.GothamBold
	chrono.ZIndex = 31
	local compteur =
		Interface.Texte("Compteur", "", UDim2.fromOffset(200, 20), UDim2.new(1, -220, 0, 42), fond, 14, C.Turquoise)
	compteur.TextXAlignment = Enum.TextXAlignment.Right
	compteur.ZIndex = 31

	local zone = Instance.new("Frame")
	zone.Name = "Zone"
	zone.BackgroundTransparency = 1
	zone.Size = UDim2.new(1, -40, 1, -90)
	zone.Position = UDim2.fromOffset(20, 72)
	zone.ZIndex = 31
	zone.Parent = fond

	local reussies, ratees, bonnesApparues = 0, 0, 0
	local duree = Config.Tournage.DureeSecondes
	local vieBulle = 1.1 + facilite * 0.9
	local debut = os.clock()

	local function majCompteur()
		compteur.Text = `Bonnes idées : {reussies}   Erreurs : {ratees}`
	end
	majCompteur()

	local function bulle()
		local bonne = math.random() < 0.72
		if bonne then
			bonnesApparues += 1
		end
		local liste = if bonne then BONNES else MAUVAISES
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(130, 46)
		b.Position = UDim2.new(math.random() * 0.8, 0, math.random() * 0.82, 0)
		b.BackgroundColor3 = if bonne then C.Turquoise else C.Rouge
		b.Text = liste[math.random(1, #liste)]
		b.TextColor3 = if bonne then C.Fond else C.Texte
		b.Font = Enum.Font.GothamBold
		b.TextSize = 16
		b.ZIndex = 32
		b.AutoButtonColor = false
		b.Parent = zone
		Interface.Coins(b, 23)
		local echelle = Instance.new("UIScale")
		echelle.Scale = 0.3
		echelle.Parent = b
		TweenService:Create(echelle, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()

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
			b:Destroy()
		end)
		task.delay(vieBulle, function()
			if b.Parent then
				b:Destroy()
			end
		end)
	end

	while os.clock() - debut < duree do
		chrono.Text = string.format("%.0f s", math.ceil(duree - (os.clock() - debut)))
		bulle()
		task.wait(0.55 + math.random() * 0.25)
	end
	zone:ClearAllChildren()
	chrono.Text = "Coupez !"

	local score = math.clamp((reussies - ratees * 0.5) / math.max(1, bonnesApparues * 0.8), 0, 1)
	local resultat = Interface.Texte(
		"Resultat",
		`Tournage terminé : {math.floor(score * 100)} %\nMontage et mise en ligne…`,
		UDim2.new(1, -40, 0, 80),
		UDim2.new(0, 20, 0.5, -40),
		fond,
		24
	)
	resultat.TextXAlignment = Enum.TextXAlignment.Center
	resultat.ZIndex = 32
	task.wait(1.6)
	fond:Destroy()
	return score
end

return Tournage
