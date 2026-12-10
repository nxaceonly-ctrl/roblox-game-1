--!strict
-- Touches et fenêtres d'action :
--   F : marquer le garde visé (guetteur, tireur d'élite)
--   G : lâcher son sac
--   Clavier du coffre : fenêtre pour taper le code (voleur)
-- ContextActionService crée aussi des boutons tactiles sur mobile.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Roles = require(ReplicatedStorage.Shared.Roles)
local Interface = require(script.Parent.Interface)

local joueur = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local etat = ReplicatedStorage:WaitForChild("EtatPartie")

local Commandes = {}

local ANGLE_VISEE = math.rad(8)

-- Trouve le garde le plus proche du centre de la visée (même derrière un mur :
-- c'est l'atout du guetteur, qui voit les gardes à travers les murs).
local function gardeVise(): Model?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local souris = UserInputService:GetMouseLocation()
	local rayon = camera:ViewportPointToRay(souris.X, souris.Y)
	local meilleur: Model? = nil
	local meilleurAngle = ANGLE_VISEE
	for _, g in CollectionService:GetTagged("Garde") do
		if g:IsA("Model") then
			local vers = (g:GetPivot().Position + Vector3.new(0, 3, 0)) - rayon.Origin
			local angle = math.acos(math.clamp(rayon.Direction.Unit:Dot(vers.Unit), -1, 1))
			if angle < meilleurAngle then
				meilleurAngle = angle
				meilleur = g
			end
		end
	end
	return meilleur
end

local function marquer(_nom: string, etatEntree: Enum.UserInputState): Enum.ContextActionResult
	if etatEntree ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local g = gardeVise()
	if g then
		(remotes:WaitForChild("MarquerGarde") :: RemoteEvent):FireServer(g)
	else
		Interface.notifier("Aucun garde visé : place ta souris (ou le centre de l'écran) sur un garde.")
	end
	return Enum.ContextActionResult.Sink
end

local function lacher(_nom: string, etatEntree: Enum.UserInputState): Enum.ContextActionResult
	if etatEntree ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	(remotes:WaitForChild("LacherSac") :: RemoteEvent):FireServer()
	return Enum.ContextActionResult.Sink
end

-- Emotes d'équipe : touches 1 à 4
local EMOTES = {
	{ Nom = "ParIci", Titre = "Ici", Touche = Enum.KeyCode.One },
	{ Nom = "Stop", Titre = "Stop", Touche = Enum.KeyCode.Two },
	{ Nom = "Danger", Titre = "Garde", Touche = Enum.KeyCode.Three },
	{ Nom = "Bravo", Titre = "Bravo", Touche = Enum.KeyCode.Four },
}

local function emote(nom: string, etatEntree: Enum.UserInputState): Enum.ContextActionResult
	if etatEntree ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	(remotes:WaitForChild("Emote") :: RemoteEvent):FireServer(string.sub(nom, 6))
	return Enum.ContextActionResult.Sink
end

local function majActions()
	local enCasse = etat:GetAttribute("Phase") == "Casse"
	ContextActionService:UnbindAction("MarquerGarde")
	ContextActionService:UnbindAction("LacherSac")
	for _, e in EMOTES do
		ContextActionService:UnbindAction("Emote" .. e.Nom)
	end
	if not enCasse then
		return
	end
	for _, e in EMOTES do
		ContextActionService:BindAction("Emote" .. e.Nom, emote, true, e.Touche)
		ContextActionService:SetTitle("Emote" .. e.Nom, e.Titre)
	end
	if Roles.aLeRole(joueur, "Guetteur") or Roles.aLeRole(joueur, "TireurElite") then
		ContextActionService:BindAction("MarquerGarde", marquer, true, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
		ContextActionService:SetTitle("MarquerGarde", "Marquer")
	end
	ContextActionService:BindAction("LacherSac", lacher, true, Enum.KeyCode.G, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle("LacherSac", "Lâcher")
end

local function creerClavier(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "ClavierCoffre"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = joueur:WaitForChild("PlayerGui")

	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(320, 180)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
	f.BorderSizePixel = 0
	f.Parent = gui
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 10)
	coin.Parent = f

	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.new(1, 0, 0, 40)
	titre.BackgroundTransparency = 1
	titre.Font = Enum.Font.GothamBold
	titre.TextSize = 20
	titre.TextColor3 = Color3.new(1, 1, 1)
	titre.Text = "Code du coffre (4 chiffres)"
	titre.Parent = f

	local saisie = Instance.new("TextBox")
	saisie.Name = "Saisie"
	saisie.Size = UDim2.new(1, -40, 0, 50)
	saisie.Position = UDim2.new(0, 20, 0, 45)
	saisie.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
	saisie.TextColor3 = Color3.fromRGB(120, 255, 140)
	saisie.Font = Enum.Font.Code
	saisie.TextSize = 32
	saisie.PlaceholderText = "____"
	saisie.Text = ""
	saisie.ClearTextOnFocus = false
	saisie.Parent = f

	local function bouton(texte: string, x: number, couleur: Color3): TextButton
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0.5, -30, 0, 44)
		b.Position = UDim2.new(x, 20, 1, -60)
		b.BackgroundColor3 = couleur
		b.Font = Enum.Font.GothamBold
		b.TextSize = 18
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = texte
		b.Parent = f
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b
		return b
	end
	local valider = bouton("Valider", 0, Color3.fromRGB(40, 150, 70))
	local annuler = bouton("Annuler", 0.5, Color3.fromRGB(120, 50, 50))
	annuler.Position = UDim2.new(0.5, 10, 1, -60)

	-- Garder seulement les chiffres, 4 maximum
	saisie:GetPropertyChangedSignal("Text"):Connect(function()
		local propre = saisie.Text:gsub("%D", ""):sub(1, 4)
		if propre ~= saisie.Text then
			saisie.Text = propre
		end
	end)

	local function envoyer()
		if #saisie.Text == 4 then
			(remotes:WaitForChild("EntrerCode") :: RemoteEvent):FireServer(saisie.Text)
			gui.Enabled = false
		end
	end
	valider.Activated:Connect(envoyer)
	saisie.FocusLost:Connect(function(entree)
		if entree then
			envoyer()
		end
	end)
	annuler.Activated:Connect(function()
		gui.Enabled = false
	end)

	return gui
end

function Commandes.demarrer()
	local clavier = creerClavier()
	local saisie = clavier:FindFirstChild("Saisie", true) :: TextBox

	local ouvrir = remotes:WaitForChild("OuvrirClavier") :: RemoteEvent
	ouvrir.OnClientEvent:Connect(function()
		saisie.Text = ""
		clavier.Enabled = true
		saisie:CaptureFocus()
	end)

	etat:GetAttributeChangedSignal("Phase"):Connect(function()
		if etat:GetAttribute("Phase") ~= "Casse" then
			clavier.Enabled = false
		end
		majActions()
	end)
	joueur:GetAttributeChangedSignal("Roles"):Connect(majActions)
	majActions()
end

return Commandes
