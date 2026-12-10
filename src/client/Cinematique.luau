--!strict
-- Cinématique d'arrivée : la caméra tourne autour du van qui arrive par l'avenue,
-- avec des bandes noires et le titre de la mission.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local joueur = Players.LocalPlayer
local etat = ReplicatedStorage:WaitForChild("EtatPartie")

local Cinematique = {}

local function bande(parent: Instance, haut: boolean): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AnchorPoint = if haut then Vector2.new(0, 0) else Vector2.new(0, 1)
	f.Position = if haut then UDim2.new() else UDim2.fromScale(0, 1)
	f.Parent = parent
	return f
end

function Cinematique.demarrer()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Cinematique"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Enabled = false
	gui.Parent = joueur:WaitForChild("PlayerGui")
	local haut = bande(gui, true)
	local bas = bande(gui, false)
	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.new(1, 0, 0, 60)
	titre.Position = UDim2.new(0, 0, 1, -110)
	titre.BackgroundTransparency = 1
	titre.Font = Enum.Font.GothamBlack
	titre.TextSize = 42
	titre.TextColor3 = Color3.fromRGB(255, 230, 120)
	titre.TextTransparency = 1
	titre.Text = "OPÉRATION MINUIT"
	titre.Parent = gui
	local sousTitre = Instance.new("TextLabel")
	sousTitre.Size = UDim2.new(1, 0, 0, 30)
	sousTitre.Position = UDim2.new(0, 0, 1, -60)
	sousTitre.BackgroundTransparency = 1
	sousTitre.Font = Enum.Font.GothamMedium
	sousTitre.TextSize = 22
	sousTitre.TextColor3 = Color3.new(1, 1, 1)
	sousTitre.TextTransparency = 1
	sousTitre.Parent = gui

	local connexion: RBXScriptConnection? = nil

	local function arreter()
		if connexion then
			connexion:Disconnect()
			connexion = nil
		end
		gui.Enabled = false
		haut.Size = UDim2.new(1, 0, 0, 0)
		bas.Size = UDim2.new(1, 0, 0, 0)
		titre.TextTransparency = 1
		sousTitre.TextTransparency = 1
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			local perso = joueur.Character
			local h = perso and perso:FindFirstChildOfClass("Humanoid")
			if h then
				camera.CameraSubject = h
			end
		end
	end

	local function lancer()
		if
			#string.split(tostring(joueur:GetAttribute("Roles") or ""), ",") == 0 or not joueur:GetAttribute("Roles")
		then
			return -- pas dans l'équipe
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		gui.Enabled = true
		local nb = etat:GetAttribute("NbJoueursCasse") or 0
		sousTitre.Text = `Bijouterie Éclat  ·  minuit  ·  équipe de {nb}`
		local info = TweenInfo.new(0.8)
		TweenService:Create(haut, info, { Size = UDim2.new(1, 0, 0.12, 0) }):Play()
		TweenService:Create(bas, info, { Size = UDim2.new(1, 0, 0.12, 0) }):Play()
		task.delay(1, function()
			TweenService:Create(titre, TweenInfo.new(1), { TextTransparency = 0 }):Play()
			TweenService:Create(sousTitre, TweenInfo.new(1.2), { TextTransparency = 0 }):Play()
		end)

		camera.CameraType = Enum.CameraType.Scriptable
		local debut = os.clock()
		connexion = RunService.RenderStepped:Connect(function()
			local van = CollectionService:GetTagged("VanEquipe")[1]
			if not van or not van:IsA("Model") then
				return
			end
			local t = os.clock() - debut
			local f = math.clamp(t / Config.Van.DureeArrivee, 0, 1)
			local pivot = van:GetPivot()
			-- Plan large devant le van, puis la caméra tourne sur le côté
			local angle = math.rad(-30 + 150 * f)
			local distance = 34 - 12 * f
			local position = pivot.Position
				+ (pivot.LookVector * math.cos(angle) + pivot.RightVector * math.sin(angle)) * distance
				+ Vector3.new(0, 9 - 4 * f, 0)
			camera.CFrame = CFrame.lookAt(position, pivot.Position + Vector3.new(0, 3, 0))
		end)
	end

	etat:GetAttributeChangedSignal("Phase"):Connect(function()
		if etat:GetAttribute("Phase") == "Arrivee" then
			task.defer(lancer)
		else
			arreter()
		end
	end)
end

return Cinematique
