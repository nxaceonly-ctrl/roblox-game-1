--!strict
-- Lot 4, côté joueur : mode déco (déplacer les meubles), garde-robe, trophée livré,
-- carte vitrine, visite guidée de la maison, LED du thème qui défilent.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Maison = require(ReplicatedStorage.Shared.Maison)
local Interface = require(script.Parent.Interface)
local Cinematique = require(script.Parent.Cinematique)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local joueur = Players.LocalPlayer
local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local MaisonClient = {}

local TENUES = {
	{ Id = "", Nom = "Ma tenue de base" },
	{ Id = "sweat", Nom = "Sweat créateur" },
	{ Id = "jean", Nom = "Veste en jean" },
	{ Id = "sport", Nom = "Look sport" },
	{ Id = "ete", Nom = "Tenue d'été" },
	{ Id = "neon", Nom = "Hoodie néon" },
	{ Id = "gala", Nom = "Costume de gala" },
}

-- ---------------------------------------------------------------- LED du thème

local function animerLeds()
	local couleurs: { Color3 } = {}
	local function lire()
		couleurs = {}
		local brut = workspace:GetAttribute("ThemeCouleurs")
		if type(brut) ~= "string" then
			return
		end
		for _, morceau in brut:split(";") do
			local r, g, b = morceau:match("(%d+),(%d+),(%d+)")
			if r and g and b then
				table.insert(
					couleurs,
					Color3.fromRGB(tonumber(r) :: number, tonumber(g) :: number, tonumber(b) :: number)
				)
			end
		end
	end
	lire()
	workspace:GetAttributeChangedSignal("ThemeCouleurs"):Connect(lire)
	local t0 = os.clock()
	RunService.Heartbeat:Connect(function()
		if #couleurs < 2 then
			return
		end
		local t = (os.clock() - t0) * 0.4
		for _, part in CollectionService:GetTagged("LedTheme") do
			if part:IsA("BasePart") then
				local decal = (part.Position.X + part.Position.Z) * 0.02
				local x = (t + decal) % #couleurs
				local i = math.floor(x)
				local c = couleurs[i + 1]:Lerp(couleurs[(i + 1) % #couleurs + 1], x - i)
				part.Color = c
				for _, l in part:GetChildren() do
					if l:IsA("Light") then
						l.Color = c
					end
				end
			end
		end
	end)
end

-- ---------------------------------------------------------------- mode déco

local enDeco = false

function MaisonClient.Deplacer(idMeuble: string)
	if enDeco then
		return
	end
	local monde = workspace:FindFirstChild("Monde")
	local dossier = monde and monde:FindFirstChild("ObjetsDuJoueur", true)
	local modele: Model? = nil
	if dossier then
		for _, m in dossier:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("IdObjet") == idMeuble then
				modele = m
			end
		end
	end
	if not modele then
		Interface.Notifier("Ce meuble n'est pas installé.", "erreur")
		return
	end
	local m = modele :: Model
	enDeco = true
	local origine = m:GetPivot()
	local _, rotOrigine, _ = (Lieux.Appart:ToObjectSpace(origine)):ToOrientation()
	local rot = math.deg(rotOrigine)
	local camera = workspace.CurrentCamera
	-- vue de dessus de l'appart
	Cinematique.Debut(false)
	Cinematique.Placer({ Lieux.A(0, 40, 14), Lieux.A(0, 0, -1) }, 60)

	local aide = Ui.Boite(Interface.Ecran(), UDim2.fromOffset(560, 56), UDim2.new(0.5, -280, 1, -96), C.Fond, 12)
	aide.BackgroundTransparency = 0.1
	local texte = Ui.Texte(
		aide,
		"🛋 Bouge la souris pour placer · R pour tourner · clic pour poser · Échap pour annuler",
		UDim2.new(1, -20, 1, 0),
		UDim2.fromOffset(10, 0),
		15
	)
	texte.TextXAlignment = Enum.TextXAlignment.Center

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclus: { Instance } = { m }
	if joueur.Character then
		table.insert(exclus, joueur.Character)
	end
	params.FilterDescendantsInstances = exclus
	local pos = Lieux.Appart:PointToObjectSpace(origine.Position)
	local fini = false
	local valide = false
	local connexions: { RBXScriptConnection } = {}
	local hauteur = pos.Y
	table.insert(
		connexions,
		RunService.RenderStepped:Connect(function()
			local souris = UserInputService:GetMouseLocation()
			local rayon = camera:ViewportPointToRay(souris.X, souris.Y)
			-- intersection avec le plan du sol de l'appart
			local sol = Lieux.Appart.Position.Y + hauteur
			if math.abs(rayon.Direction.Y) > 1e-3 then
				local k = (sol - rayon.Origin.Y) / rayon.Direction.Y
				if k > 0 then
					local p = Lieux.Appart:PointToObjectSpace(rayon.Origin + rayon.Direction * k)
					pos = Vector3.new(
						math.clamp(math.floor(p.X * 2 + 0.5) / 2, -21.5, 21.5),
						hauteur,
						math.clamp(math.floor(p.Z * 2 + 0.5) / 2, -14.5, 14.5)
					)
				end
			end
			m:PivotTo(Lieux.Appart * CFrame.new(pos) * CFrame.Angles(0, math.rad(rot), 0))
		end)
	)
	table.insert(
		connexions,
		UserInputService.InputBegan:Connect(function(input, traite)
			if input.KeyCode == Enum.KeyCode.R then
				rot = (rot + 45) % 360
			elseif input.KeyCode == Enum.KeyCode.Escape then
				fini = true
			elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not traite then
				valide = true
				fini = true
			end
		end)
	)
	while not fini do
		task.wait()
	end
	for _, c in connexions do
		c:Disconnect()
	end
	aide:Destroy()
	Cinematique.Fin()
	if valide then
		ActionTel:FireServer("deco", idMeuble, { X = pos.X, Z = pos.Z, R = rot })
	else
		m:PivotTo(origine)
	end
	enDeco = false
end

-- ---------------------------------------------------------------- garde-robe

local function gardeRobe(etat: any)
	local fenetre, contenu = Ui.Fenetre("👔 Garde-robe", 620, 500, 60)
	Ui.Texte(contenu, "TENUES", UDim2.new(1, 0, 0, 20), UDim2.new(), 13, C.Or, true)
	local y = 24
	local col = 0
	for _, t in TENUES do
		if t.Id == "" or table.find(etat.Tenues, t.Id) then
			local porte = etat.Tenue == t.Id
			local b = Ui.Bouton(
				contenu,
				(if porte then "✓ " else "") .. t.Nom,
				UDim2.new(0.5, -6, 0, 40),
				UDim2.new(col * 0.5, col * 6, 0, y),
				if porte then C.Violet else C.Carte,
				14
			)
			b.Activated:Connect(function()
				ActionTel:FireServer("tenue", t.Id)
				fenetre:Destroy()
			end)
			col += 1
			if col == 2 then
				col = 0
				y += 46
			end
		end
	end
	if col == 1 then
		y += 46
	end
	y += 10
	Ui.Texte(contenu, "ACCESSOIRES", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, y), 13, C.Or, true)
	y += 24
	col = 0
	local n = 0
	for _, acc in Maison.Accessoires do
		if table.find(etat.Accessoires, acc.Id) then
			n += 1
			local porte = table.find(etat.Portes, acc.Id) ~= nil
			local b = Ui.Bouton(
				contenu,
				`{acc.Emoji} {acc.Nom}{if porte then " ✓" else ""}`,
				UDim2.new(0.5, -6, 0, 40),
				UDim2.new(col * 0.5, col * 6, 0, y),
				if porte then C.Violet else C.Carte,
				14
			)
			b.Activated:Connect(function()
				ActionTel:FireServer("porter", acc.Id)
				fenetre:Destroy()
			end)
			col += 1
			if col == 2 then
				col = 0
				y += 46
			end
		end
	end
	if n == 0 then
		Ui.Texte(
			contenu,
			"Aucun accessoire : passe chez Fil & Style, au centre-ville.",
			UDim2.new(1, 0, 0, 24),
			UDim2.fromOffset(0, y),
			14,
			C.Doux
		)
	end
	Ui.Texte(
		contenu,
		"Astuce : une tenue qui va avec le format = bonus d'étoiles. Et changer de look évite les remarques !",
		UDim2.new(1, 0, 0, 40),
		UDim2.new(0, 0, 1, -100),
		13,
		C.Doux
	).TextWrapped =
		true
	local fermer = Ui.Bouton(contenu, "Fermer", UDim2.fromOffset(140, 40), UDim2.new(0.5, -70, 1, -44), C.Fond, 15)
	fermer.Activated:Connect(function()
		fenetre:Destroy()
	end)
end

-- ---------------------------------------------------------------- scènes

local function trophee(d: any)
	Cinematique.Debut(true)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = if racine then racine.CFrame * CFrame.new(0, -2.5, -5) else CFrame.new(0, 2, -30)
	-- un colis de la plateforme qui s'ouvre
	local colis = Instance.new("Model")
	colis.Name = "ColisTrophee"
	local function p(nom: string, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material): Part
		local x = Instance.new("Part")
		x.Name = nom
		x.Size = taille
		x.CFrame = cf
		x.Color = couleur
		x.Material = mat
		x.Anchored = true
		x.CanCollide = false
		x.Parent = colis
		return x
	end
	p(
		"Boite",
		Vector3.new(3, 2, 2.4),
		base * CFrame.new(0, 1, 0),
		Color3.fromRGB(230, 40, 60),
		Enum.Material.SmoothPlastic
	)
	local couvercle = p(
		"Couvercle",
		Vector3.new(3.1, 0.3, 2.5),
		base * CFrame.new(0, 2.15, 0),
		Color3.fromRGB(250, 250, 250),
		Enum.Material.SmoothPlastic
	)
	local plaque = p("Plaque", Vector3.new(2, 1.5, 0.15), base * CFrame.new(0, 1.2, 0), d.Couleur, Enum.Material.Foil)
	plaque.Reflectance = 0.3
	local lumiere = Instance.new("PointLight")
	lumiere.Color = d.Couleur
	lumiere.Range = 12
	lumiere.Brightness = 0
	lumiere.Parent = plaque
	colis.Parent = workspace
	local centre = (base * CFrame.new(0, 1.5, 0)).Position
	Cinematique.Placer({ (base * CFrame.new(2.5, 3.5, 6)).Position, centre }, 50)
	task.wait(1)
	TweenService:Create(
		couvercle,
		TweenInfo.new(0.6, Enum.EasingStyle.Back),
		{ CFrame = base * CFrame.new(-2.5, 3, 0) * CFrame.Angles(0, 0, math.rad(60)) }
	):Play()
	task.wait(0.5)
	TweenService:Create(plaque, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { CFrame = base * CFrame.new(0, 4.2, 0.8) })
		:Play()
	TweenService:Create(lumiere, TweenInfo.new(1.4), { Brightness = 3 }):Play()
	Cinematique.Mouvement(
		{ (base * CFrame.new(2.5, 3.5, 6)).Position, centre },
		{ (base * CFrame.new(0, 4.4, 4.2)).Position, (base * CFrame.new(0, 4.2, 0.8)).Position },
		1.6,
		50,
		40
	)
	Interface.Confettis()
	Interface.SousTitre(`🏆 {d.Nom}\n{d.Recompense}`, 3.5)
	task.wait(0.4)
	colis:Destroy()
	Cinematique.Fin()
end

local function visite(d: any)
	Cinematique.Debut(true)
	for i, plan in d.Plans do
		local de = plan.De :: Vector3
		local vers = plan.Vers :: Vector3
		local glisse = (vers - de) * Vector3.new(1, 0, 1)
		local fin = de + (if glisse.Magnitude > 0 then glisse.Unit * 3 else Vector3.zero)
		task.spawn(
			Interface.SousTitre,
			`{plan.Nom}{if i == 1 then `  ·  note de la maison : {d.Note}/100` else ""}`,
			2.6
		)
		Cinematique.Mouvement({ de, vers }, { fin, vers }, 3, 60, 55)
	end
	Cinematique.Fin()
end

local function vitrine(d: any)
	local fenetre, contenu = Ui.Fenetre("📸 Ma carte vitrine", 560, 520, 70)
	local carte = Ui.Boite(contenu, UDim2.new(1, 0, 1, -56), UDim2.new(), Color3.fromRGB(24, 18, 48), 16)
	Ui.Contour(carte, C.Or, 2)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.fromRGB(70, 40, 140), Color3.fromRGB(20, 16, 40))
	degrade.Rotation = 90
	degrade.Parent = carte
	local function t(txt: string, y: number, taille: number, couleur: Color3?, gras: boolean?)
		local l = Ui.Texte(
			carte,
			txt,
			UDim2.new(1, -32, 0, taille + 10),
			UDim2.fromOffset(16, y),
			taille,
			couleur or C.Texte,
			gras
		)
		l.TextXAlignment = Enum.TextXAlignment.Center
		return l
	end
	t(d.Nom, 16, 30, C.Texte, true)
	t(`{d.Niveau} · {Ui.Nombre(d.Abonnes)} abonnés · {d.Videos} vidéos`, 58, 15, C.Doux)
	t(`{d.Note}/100`, 90, 54, C.Or, true)
	t("NOTE DE LA MAISON", 154, 13, C.Doux, true)
	t(d.Logement, 184, 18)
	t(`Thème du setup : {d.Theme}`, 212, 15, C.Doux)
	local y = 244
	for _, ligne in d.Details do
		t(ligne, y, 14, C.Doux)
		y += 22
	end
	if #d.Trophees > 0 then
		t("🏆 " .. table.concat(d.Trophees, " · "), y + 6, 13, C.Or)
	end
	local fermer = Ui.Bouton(
		contenu,
		"Fermer (fais une capture pour la partager !)",
		UDim2.new(1, 0, 0, 44),
		UDim2.new(0, 0, 1, -44),
		C.Carte,
		14
	)
	fermer.Activated:Connect(function()
		fenetre:Destroy()
	end)
	Interface.Confettis()
end

function MaisonClient.Scene(nom: string, d: any): boolean
	if nom == "Trophee" then
		trophee(d)
	elseif nom == "NouvelleMaison" then
		Interface.Confettis()
		Interface.SousTitre(`🏠 {d.Nom} : c'est chez toi maintenant !`, 3)
	elseif nom == "Travaux" then
		Interface.Fondu(true, 0.6)
		Interface.TexteNoir(`🔨 Les ouvriers construisent : {d.Nom}…`, 1.6)
		Interface.Fondu(false, 0.6)
		Interface.Confettis()
	elseif nom == "Ascenseur" then
		Interface.Fondu(true, 0.5)
		task.wait(0.8)
		Interface.Fondu(false, 0.6)
	elseif nom == "GardeRobe" then
		gardeRobe(d)
	elseif nom == "Vitrine" then
		vitrine(d)
	elseif nom == "Visite" then
		visite(d)
	else
		return false
	end
	return true
end

function MaisonClient.Demarrer()
	task.spawn(animerLeds)
end

return MaisonClient
