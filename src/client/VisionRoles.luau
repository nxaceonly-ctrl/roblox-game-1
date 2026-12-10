--!strict
-- Ce que chaque rôle voit en plus des autres (uniquement sur son écran) :
--   Guetteur       : les gardes à travers les murs
--   Tireur d'élite : les gardes aussi, en plus discret
--   Hacker         : les caméras à travers les murs
--   Voleur         : le butin à travers les murs
-- Un garde marqué par le guetteur est visible par toute l'équipe.
-- Gère aussi les actions réservées à un rôle (on cache celles des autres rôles).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Roles = require(ReplicatedStorage.Shared.Roles)

local joueur = Players.LocalPlayer

local VisionRoles = {}

type Regle = { Tag: string, Couleur: Color3, Visible: () -> number? }

-- Renvoie la transparence du remplissage si le joueur doit voir ce tag, sinon nil.
local REGLES: { Regle } = {
	{
		Tag = "Garde",
		Couleur = Color3.fromRGB(255, 90, 70),
		Visible = function()
			if Roles.aLeRole(joueur, "Guetteur") then
				return 0.6
			elseif Roles.aLeRole(joueur, "TireurElite") then
				return 0.85
			end
			return nil
		end,
	},
	{
		Tag = "CameraSecurite",
		Couleur = Color3.fromRGB(80, 200, 255),
		Visible = function()
			return if Roles.aLeRole(joueur, "Hacker") then 0.5 else nil
		end,
	},
	{
		Tag = "Butin",
		Couleur = Color3.fromRGB(255, 210, 60),
		Visible = function()
			return if Roles.aLeRole(joueur, "Voleur") then 0.6 else nil
		end,
	},
}

local surbrillances: { [Instance]: { H: Highlight, R: Regle } } = {}

local function majSurbrillance(objet: Instance)
	local entree = surbrillances[objet]
	if not entree then
		return
	end
	local transparence = entree.R.Visible()
	-- Garde marqué : tout le monde le voit
	if entree.R.Tag == "Garde" and objet:GetAttribute("Marque") then
		transparence = 0.3
	end
	entree.H.Enabled = transparence ~= nil
	entree.H.FillTransparency = transparence or 1
end

local function ajouter(regle: Regle, objet: Instance)
	if surbrillances[objet] then
		return
	end
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillColor = regle.Couleur
	h.OutlineColor = regle.Couleur
	h.Enabled = false
	h.Parent = objet
	surbrillances[objet] = { H = h, R = regle }
	objet:GetAttributeChangedSignal("Marque"):Connect(function()
		majSurbrillance(objet)
	end)
	majSurbrillance(objet)
end

local function retirer(objet: Instance)
	local entree = surbrillances[objet]
	if entree then
		entree.H:Destroy()
		surbrillances[objet] = nil
	end
end

-- Actions (ProximityPrompt) réservées à un rôle, et actions plus rapides pour le voleur
local durees: { [ProximityPrompt]: number } = {}

local function majInvite(p: ProximityPrompt)
	local requis = p:GetAttribute("RoleRequis")
	if typeof(requis) == "string" then
		p.Enabled = Roles.aLeRole(joueur, requis)
	end
	-- Pas d'action sur soi-même (ex. se relever tout seul)
	if p:GetAttribute("Proprietaire") == joueur.UserId then
		p.Enabled = false
	end
	-- Actions plus rapides pour un rôle (voleur : vitrines et or ; médecin : relever)
	local rapide = p:GetAttribute("RapideRole")
	if typeof(rapide) == "string" then
		if not durees[p] then
			durees[p] = p.HoldDuration
			p.Destroying:Connect(function()
				durees[p] = nil
			end)
		end
		local facteur = p:GetAttribute("Facteur")
		local f = if typeof(facteur) == "number" then facteur else 0.5
		p.HoldDuration = if Roles.aLeRole(joueur, rapide) then durees[p] * f else durees[p]
	end
end

local function toutMettreAJour()
	for objet in surbrillances do
		majSurbrillance(objet)
	end
	for _, d in Workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			majInvite(d)
		end
	end
end

function VisionRoles.demarrer()
	for _, regle in REGLES do
		for _, objet in CollectionService:GetTagged(regle.Tag) do
			ajouter(regle, objet)
		end
		CollectionService:GetInstanceAddedSignal(regle.Tag):Connect(function(objet)
			ajouter(regle, objet)
		end)
		CollectionService:GetInstanceRemovedSignal(regle.Tag):Connect(retirer)
	end

	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			-- Les attributs arrivent avec l'objet, mais on attend une frame par sécurité
			task.defer(majInvite, d)
		end
	end)

	joueur:GetAttributeChangedSignal("Roles"):Connect(toutMettreAJour)
	toutMettreAJour()
end

return VisionRoles
