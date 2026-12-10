--!strict
-- La boutique du QG : masques, équipement et améliorations du van.
-- S'ouvre au comptoir (le serveur envoie OuvrirBoutique) ; les achats passent par
-- la RemoteFunction « Boutique », le serveur vérifie tout et renvoie (ok, message).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Interface = require(script.Parent.Interface)

local joueur = Players.LocalPlayer
local etat = ReplicatedStorage:WaitForChild("EtatPartie")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local Boutique = {}

local OR = Color3.fromRGB(255, 205, 80)
local FOND = Color3.fromRGB(16, 18, 28)
local CARTE = Color3.fromRGB(28, 32, 46)

local function formatArgent(n: number): string
	local s = tostring(math.floor(n))
	local res = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (res:gsub("^ ", "")) .. " $"
end

local function arrondir(o: GuiObject, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = o
end

local function label(
	parent: Instance,
	taille: UDim2,
	pos: UDim2,
	txt: string,
	police: number,
	font: Enum.Font?
): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = taille
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Font = font or Enum.Font.Gotham
	t.TextSize = police
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.TextWrapped = true
	t.RichText = true
	t.Text = txt
	t.Parent = parent
	return t
end

local function bouton(parent: Instance, taille: UDim2, pos: UDim2, txt: string, couleur: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = pos
	b.BackgroundColor3 = couleur
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = txt
	arrondir(b, 6)
	b.Parent = parent
	return b
end

local function contient(liste: any, id: string): boolean
	if typeof(liste) ~= "string" then
		return false
	end
	return table.find(string.split(liste, ","), id) ~= nil
end

function Boutique.demarrer()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Boutique"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = joueur:WaitForChild("PlayerGui")

	local fenetre = Instance.new("Frame")
	fenetre.Size = UDim2.fromOffset(660, 440)
	fenetre.Position = UDim2.fromScale(0.5, 0.5)
	fenetre.AnchorPoint = Vector2.new(0.5, 0.5)
	fenetre.BackgroundColor3 = FOND
	fenetre.BorderSizePixel = 0
	fenetre.Visible = false
	fenetre.Parent = gui
	arrondir(fenetre, 12)
	local contour = Instance.new("UIStroke")
	contour.Color = OR
	contour.Thickness = 2
	contour.Parent = fenetre
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.fromRGB(40, 36, 60), Color3.fromRGB(14, 16, 24))
	degrade.Rotation = 90
	degrade.Parent = fenetre

	label(fenetre, UDim2.new(1, -40, 0, 34), UDim2.fromOffset(20, 14), "PLANQUE DU QG", 26, Enum.Font.GothamBlack).TextColor3 =
		OR
	local solde = label(fenetre, UDim2.new(0, 260, 0, 24), UDim2.new(1, -310, 0, 20), "", 20, Enum.Font.GothamBold)
	solde.TextXAlignment = Enum.TextXAlignment.Right
	solde.TextColor3 = Color3.fromRGB(120, 255, 140)
	local fermer = bouton(fenetre, UDim2.fromOffset(34, 34), UDim2.new(1, -46, 0, 12), "X", Color3.fromRGB(170, 50, 60))

	-- Onglets
	local onglets = Instance.new("Frame")
	onglets.Size = UDim2.new(1, -40, 0, 36)
	onglets.Position = UDim2.fromOffset(20, 56)
	onglets.BackgroundTransparency = 1
	onglets.Parent = fenetre
	local rangee = Instance.new("UIListLayout")
	rangee.FillDirection = Enum.FillDirection.Horizontal
	rangee.Padding = UDim.new(0, 8)
	rangee.Parent = onglets

	local liste = Instance.new("ScrollingFrame")
	liste.Size = UDim2.new(1, -40, 1, -116)
	liste.Position = UDim2.fromOffset(20, 102)
	liste.BackgroundTransparency = 1
	liste.BorderSizePixel = 0
	liste.ScrollBarThickness = 6
	liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
	liste.CanvasSize = UDim2.new()
	liste.Parent = fenetre
	local grille = Instance.new("UIGridLayout")
	grille.CellSize = UDim2.fromOffset(300, 104)
	grille.CellPadding = UDim2.fromOffset(12, 10)
	grille.SortOrder = Enum.SortOrder.LayoutOrder
	grille.Parent = liste

	local ongletActif = "Masque"
	local boutonsOnglets: { [string]: TextButton } = {}

	type Article = {
		Id: string,
		Nom: string,
		Description: string,
		Couleur: Color3?,
		Bouton: string,
		Actif: boolean,
		Mis: boolean?,
	}

	local function articles(): { Article }
		local argent = joueur:GetAttribute("Argent") or 0
		local res: { Article } = {}
		if ongletActif == "Masque" then
			local casses = joueur:GetAttribute("CassesReussis") or 0
			for _, m in Catalogue.Masques do
				local possede = contient(joueur:GetAttribute("Masques"), m.Id)
				local porte = joueur:GetAttribute("MasqueChoisi") == m.Id
				local verrou: string? = nil
				if not possede then
					if m.CassesRequis and casses < m.CassesRequis then
						verrou = `{casses}/{m.CassesRequis} casses réussis`
					elseif m.Id == "Fantome" and not joueur:GetAttribute("CasseFantome") then
						verrou = "Réussis un casse sans alerte"
					end
				end
				local desc = if m.Id == "Role"
					then "Le masque aux couleurs de ton rôle."
					elseif m.Id == "Fantome" then "Pour les fantômes : 3 casses et un casse sans aucune alerte."
					else "Purement esthétique : montre ton style."
				table.insert(res, {
					Id = m.Id,
					Nom = m.Nom,
					Description = if verrou then `<font color="#ff9a9a">🔒 {verrou}</font>` else desc,
					Couleur = m.Couleur,
					Bouton = if porte
						then "Porté"
						elseif possede then "Porter"
						elseif verrou then "Verrouillé"
						elseif m.Prix == 0 then "Gratuit"
						else formatArgent(m.Prix),
					Actif = not porte and (possede or (not verrou and argent >= m.Prix)),
					Mis = porte,
				})
			end
		elseif ongletActif == "Equipement" then
			for _, e in Catalogue.Equipements do
				local possede = joueur:GetAttribute(`Equip_{e.Id}`) == true
				table.insert(res, {
					Id = e.Id,
					Nom = e.Nom,
					Description = e.Description,
					Bouton = if possede then "Possédé" else formatArgent(e.Prix),
					Actif = not possede and argent >= e.Prix,
					Mis = possede,
				})
			end
		else
			for _, a in Catalogue.Van do
				local niveau = joueur:GetAttribute(`Van_{a.Id}`) or 0
				local prix = a.Prix[niveau + 1]
				local etoiles = string.rep("★", niveau) .. string.rep("☆", #a.Prix - niveau)
				table.insert(res, {
					Id = a.Id,
					Nom = `{a.Nom}  <font color="#ffcd50">{etoiles}</font>`,
					Description = a.Description .. "\nEn mission, le van prend le meilleur niveau de l'équipe.",
					Bouton = if prix then formatArgent(prix) else "Niveau max",
					Actif = prix ~= nil and argent >= prix,
					Mis = prix == nil,
				})
			end
		end
		return res
	end

	local occupe = false
	local function rafraichir()
		solde.Text = `Argent : {formatArgent(joueur:GetAttribute("Argent") or 0)}`
		for id, b in boutonsOnglets do
			b.BackgroundColor3 = if id == ongletActif then OR else CARTE
			b.TextColor3 = if id == ongletActif then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
		end
		for _, c in liste:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i, a in articles() do
			local carte = Instance.new("Frame")
			carte.BackgroundColor3 = CARTE
			carte.BorderSizePixel = 0
			carte.LayoutOrder = i
			carte.Parent = liste
			arrondir(carte, 8)
			local trait = Instance.new("UIStroke")
			trait.Color = if a.Mis then OR else Color3.fromRGB(60, 66, 90)
			trait.Thickness = if a.Mis then 2 else 1
			trait.Parent = carte
			local decalage = 12
			if a.Couleur then
				local pastille = Instance.new("Frame")
				pastille.Size = UDim2.fromOffset(40, 40)
				pastille.Position = UDim2.fromOffset(12, 12)
				pastille.BackgroundColor3 = a.Couleur
				pastille.BorderSizePixel = 0
				pastille.Parent = carte
				arrondir(pastille, 20)
				decalage = 62
			end
			label(
				carte,
				UDim2.new(1, -decalage - 10, 0, 22),
				UDim2.fromOffset(decalage, 10),
				a.Nom,
				17,
				Enum.Font.GothamBold
			)
			local d =
				label(carte, UDim2.new(1, -decalage - 10, 0, 40), UDim2.fromOffset(decalage, 34), a.Description, 13)
			d.TextColor3 = Color3.fromRGB(200, 205, 220)
			local b = bouton(
				carte,
				UDim2.fromOffset(120, 26),
				UDim2.new(1, -130, 1, -34),
				a.Bouton,
				if a.Actif then Color3.fromRGB(40, 150, 80) else Color3.fromRGB(70, 72, 86)
			)
			b.AutoButtonColor = a.Actif
			b.Activated:Connect(function()
				if not a.Actif or occupe then
					return
				end
				occupe = true
				local fonction = remotes:WaitForChild("Boutique") :: RemoteFunction
				local ok, reussi, message = pcall(function()
					return fonction:InvokeServer(ongletActif, a.Id)
				end)
				occupe = false
				if ok then
					Interface.notifier(
						if typeof(message) == "string" then message else "",
						if reussi then Color3.fromRGB(120, 255, 140) else Color3.fromRGB(255, 120, 120)
					)
				end
				rafraichir()
			end)
		end
	end

	for i, o in { { "Masque", "Masques" }, { "Equipement", "Équipement" }, { "Van", "Améliorations du van" } } do
		local b = bouton(onglets, UDim2.fromOffset(if i == 3 then 220 else 150, 34), UDim2.new(), o[2], CARTE)
		b.LayoutOrder = i
		boutonsOnglets[o[1]] = b
		b.Activated:Connect(function()
			ongletActif = o[1]
			rafraichir()
		end)
	end

	local function ouvrir()
		rafraichir()
		fenetre.Visible = true
		fenetre.Size = UDim2.fromOffset(600, 400)
		TweenService:Create(fenetre, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(660, 440) })
			:Play()
	end
	local function fermerFenetre()
		fenetre.Visible = false
	end
	fermer.Activated:Connect(fermerFenetre)

	local evenement = remotes:WaitForChild("OuvrirBoutique") :: RemoteEvent
	evenement.OnClientEvent:Connect(ouvrir)
	joueur.AttributeChanged:Connect(function()
		if fenetre.Visible and not occupe then
			rafraichir()
		end
	end)
	etat:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = etat:GetAttribute("Phase")
		if phase ~= "Lobby" and phase ~= "Decompte" then
			fermerFenetre()
		end
	end)
end

return Boutique
