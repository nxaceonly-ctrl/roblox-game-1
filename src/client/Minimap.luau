--!strict
-- Minimap en bas à gauche pendant le casse et la fuite.
-- Le nord est toujours en haut, la carte suit le joueur.
--   Blanc        : toi (la flèche montre ta direction)
--   Couleur rôle : tes coéquipiers
--   Rouge        : gardes (visibles par le guetteur et le tireur d'élite, ou s'ils sont marqués)
--   Bleu ciel    : le van de l'équipe
--   Bleu/rouge   : voitures de police
--   Vert         : la sortie de la ville pendant la fuite
-- Les murs, bâtiments et voitures garées sont dessinés en gris.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Roles = require(ReplicatedStorage.Shared.Roles)

local joueur = Players.LocalPlayer
local etat = ReplicatedStorage:WaitForChild("EtatPartie")

local Minimap = {}

local TAILLE = 210 -- pixels
local ECHELLE_CASSE = 1.1 -- pixels par stud
local ECHELLE_FUITE = 0.45

local function point(parent: Instance, taille: number, couleur: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(taille, taille)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = couleur
	f.BorderSizePixel = 0
	f.ZIndex = z
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(1, 0)
	coin.Parent = f
	local contour = Instance.new("UIStroke")
	contour.Color = Color3.new(0, 0, 0)
	contour.Thickness = 1
	contour.Parent = f
	f.Parent = parent
	return f
end

local function yaw(cf: CFrame): number
	local regard = cf.LookVector
	return math.deg(math.atan2(regard.X, -regard.Z))
end

function Minimap.demarrer()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Minimap"
	gui.ResetOnSpawn = false
	gui.Parent = joueur:WaitForChild("PlayerGui")

	-- Cadre rond avec contour lumineux
	local cadre = Instance.new("CanvasGroup")
	cadre.Size = UDim2.fromOffset(TAILLE, TAILLE)
	cadre.Position = UDim2.new(0, 14, 1, -14)
	cadre.AnchorPoint = Vector2.new(0, 1)
	cadre.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
	cadre.BackgroundTransparency = 0.15
	cadre.BorderSizePixel = 0
	cadre.Visible = false
	cadre.Parent = gui
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 16)
	coin.Parent = cadre
	local contour = Instance.new("UIStroke")
	contour.Color = Color3.fromRGB(90, 200, 255)
	contour.Thickness = 2
	contour.Transparency = 0.2
	contour.Parent = cadre

	-- La toile contient tout le décor en coordonnées monde (1 stud = 1 unité avant échelle)
	local toile = Instance.new("Frame")
	toile.Size = UDim2.fromOffset(0, 0)
	toile.BackgroundTransparency = 1
	toile.Parent = cadre
	local echelle = ECHELLE_CASSE

	local formes: { [Instance]: Frame } = {}
	local function dessiner(obj: Instance)
		task.defer(function()
			if formes[obj] or not obj.Parent then
				return
			end
			local cf: CFrame, taille: Vector3
			if obj:IsA("Model") then
				cf, taille = obj:GetBoundingBox()
			elseif obj:IsA("BasePart") then
				cf, taille = obj.CFrame, obj.Size
			else
				return
			end
			if taille.X < 1.5 and taille.Z < 1.5 then
				return
			end
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.BackgroundColor3 = Color3.fromRGB(70, 78, 95)
			f.BorderSizePixel = 0
			f.ZIndex = 1
			f:SetAttribute("X", cf.Position.X)
			f:SetAttribute("Z", cf.Position.Z)
			f:SetAttribute("L", taille.X)
			f:SetAttribute("P", taille.Z)
			f.Rotation = yaw(cf)
			f.Parent = toile
			formes[obj] = f
		end)
	end
	local function placerForme(f: Frame)
		local x = f:GetAttribute("X") :: number
		local z = f:GetAttribute("Z") :: number
		local l = f:GetAttribute("L") :: number
		local p = f:GetAttribute("P") :: number
		f.Position = UDim2.fromOffset(x * echelle, z * echelle)
		f.Size = UDim2.fromOffset(math.max(1, l * echelle), math.max(1, p * echelle))
	end
	for _, o in CollectionService:GetTagged("Obstacle") do
		dessiner(o)
	end
	CollectionService:GetInstanceAddedSignal("Obstacle"):Connect(dessiner)
	CollectionService:GetInstanceRemovedSignal("Obstacle"):Connect(function(o)
		local f = formes[o]
		if f then
			f:Destroy()
			formes[o] = nil
		end
	end)

	-- Marqueurs dynamiques (recréés chaque frame à partir d'un petit pool)
	local pool: { Frame } = {}
	local utilises = 0
	local function marqueur(pos: Vector3, couleur: Color3, taille: number, z: number)
		utilises += 1
		local f = pool[utilises]
		if not f then
			f = point(toile, taille, couleur, z)
			pool[utilises] = f
		end
		f.Visible = true
		f.BackgroundColor3 = couleur
		f.Size = UDim2.fromOffset(taille, taille)
		f.ZIndex = z
		f.Position = UDim2.fromOffset(pos.X * echelle, pos.Z * echelle)
	end

	-- Le joueur : une flèche au centre
	local moi = Instance.new("TextLabel")
	moi.Size = UDim2.fromOffset(18, 18)
	moi.AnchorPoint = Vector2.new(0.5, 0.5)
	moi.Position = UDim2.fromScale(0.5, 0.5)
	moi.BackgroundTransparency = 1
	moi.Text = "▲"
	moi.TextSize = 16
	moi.Font = Enum.Font.GothamBlack
	moi.TextColor3 = Color3.new(1, 1, 1)
	moi.TextStrokeTransparency = 0
	moi.ZIndex = 10
	moi.Parent = cadre

	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.new(1, 0, 0, 18)
	titre.Position = UDim2.fromOffset(0, 4)
	titre.BackgroundTransparency = 1
	titre.Font = Enum.Font.GothamBold
	titre.TextSize = 12
	titre.TextColor3 = Color3.fromRGB(150, 215, 255)
	titre.ZIndex = 11
	titre.Parent = cadre

	local sortie: BasePart? = nil
	local t = 0

	RunService.RenderStepped:Connect(function(dt)
		local phase = etat:GetAttribute("Phase")
		local actif = (phase == "Casse" or phase == "Fuite") and #Roles.duJoueur(joueur) > 0
		cadre.Visible = actif
		if not actif then
			return
		end
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		if not racine or not racine:IsA("BasePart") then
			return
		end
		t += dt

		local nouvelle = if phase == "Fuite" then ECHELLE_FUITE else ECHELLE_CASSE
		if nouvelle ~= echelle then
			echelle = nouvelle
			for _, f in formes do
				placerForme(f)
			end
		end
		local nomLieu = etat:GetAttribute("NomLieu")
		titre.Text = if phase == "Fuite"
			then "FUITE"
			else string.upper(if typeof(nomLieu) == "string" then nomLieu else "")

		local centre = racine.Position
		toile.Position = UDim2.fromOffset(TAILLE / 2 - centre.X * echelle, TAILLE / 2 - centre.Z * echelle)
		moi.Rotation = yaw(racine.CFrame)

		-- Les formes créées depuis la dernière frame n'ont pas encore de taille
		for _, f in formes do
			if f.Size.X.Offset == 0 then
				placerForme(f)
			end
		end

		utilises = 0
		-- Coéquipiers
		for _, autre in Players:GetPlayers() do
			if autre ~= joueur then
				local roles = Roles.duJoueur(autre)
				local r = autre.Character and autre.Character:FindFirstChild("HumanoidRootPart")
				if #roles > 0 and r and r:IsA("BasePart") then
					local info = Roles.Infos[roles[1]]
					local couleur = if autre:GetAttribute("ATerre")
						then Color3.fromRGB(255, 255, 255)
						elseif info then info.Couleur
						else Color3.new(1, 1, 1)
					marqueur(r.Position, couleur, 9, 6)
				end
			end
		end
		-- Gardes
		local voitGardes = Roles.aLeRole(joueur, "Guetteur") or Roles.aLeRole(joueur, "TireurElite")
		for _, g in CollectionService:GetTagged("Garde") do
			if g:IsA("Model") and (voitGardes or g:GetAttribute("Marque")) then
				marqueur(g:GetPivot().Position, Color3.fromRGB(255, 70, 60), 8, 5)
			end
		end
		-- Van
		for _, v in CollectionService:GetTagged("VanEquipe") do
			if v:IsA("Model") then
				marqueur(v:GetPivot().Position, Color3.fromRGB(120, 210, 255), 12, 4)
			end
		end
		-- Police (gyrophare qui clignote)
		local rouge = math.floor(t * 4) % 2 == 0
		for _, v in CollectionService:GetTagged("VoiturePolice") do
			if v:IsA("Model") then
				marqueur(
					v:GetPivot().Position,
					if rouge then Color3.fromRGB(255, 50, 50) else Color3.fromRGB(60, 120, 255),
					11,
					5
				)
			end
		end
		-- Sortie de la ville
		if phase == "Fuite" then
			if not sortie or not sortie.Parent then
				local s = Workspace:FindFirstChild("PanneauSortie", true)
				sortie = if s and s:IsA("BasePart") then s else nil
			end
			if sortie then
				-- Collée au bord si elle est hors de la carte
				local d = (sortie.Position - centre) * echelle
				local plat = Vector2.new(d.X, d.Z)
				local limite = TAILLE / 2 - 10
				if plat.Magnitude > limite then
					plat = plat.Unit * limite
				end
				local pos = Vector3.new(centre.X + plat.X / echelle, 0, centre.Z + plat.Y / echelle)
				marqueur(pos, Color3.fromRGB(80, 255, 120), 14, 7)
			end
		end
		for i = utilises + 1, #pool do
			pool[i].Visible = false
		end
	end)
end

return Minimap
