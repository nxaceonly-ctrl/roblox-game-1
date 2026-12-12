--!strict
-- L'interface : barre d'infos, objectif du moment, notifications, rapport du matin, lettre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Grades = require(ReplicatedStorage.Shared.Grades)

local joueur = Players.LocalPlayer

export type EtatClient = {
	Argent: number,
	Abonnes: number,
	VuesTotales: number,
	Niveau: number,
	TitreNiveau: string,
	Progression: number,
	Jour: number,
	Heure: number,
	Energie: number,
	EnergieMax: number,
	Gammes: { [string]: number },
	Cartons: number,
	Commandes: number,
	Tuto: number,
	IntroVue: boolean,
	NombreVideos: number,
	Videos: { any },
	Grade: { Numero: number, Nom: string, Palier: string, Progression: number }?,
	Studio: any?,
	Vie: any?,
	Ville: {
		Defis: { { Texte: string, Fait: boolean } },
		Inspiration: number,
		Forme: number,
		Idees: number,
	}?,
}

local COULEURS = {
	Fond = Color3.fromRGB(14, 11, 31),
	Carte = Color3.fromRGB(28, 23, 54),
	Texte = Color3.fromRGB(255, 255, 255),
	Doux = Color3.fromRGB(169, 163, 201),
	Rouge = Color3.fromRGB(255, 59, 92),
	Violet = Color3.fromRGB(139, 108, 255),
	Turquoise = Color3.fromRGB(46, 211, 183),
	Or = Color3.fromRGB(255, 200, 69),
	Orange = Color3.fromRGB(255, 138, 61),
}

local METEO: { [string]: string } =
	{ soleil = "☀", nuages = "⛅", pluie = "🌧", orage = "⛈", neige = "❄", brouillard = "🌫" }

local Interface = {}
Interface.Couleurs = COULEURS

local ecran: ScreenGui
local labels: { [string]: TextLabel } = {}
local barreNiveau: Frame
local barreEnergie: Frame
local objectifTexte: TextLabel
local defisLignes: { TextLabel } = {}
local defisInfo: TextLabel
local pileNotifs: Frame
local fondu: Frame

-- ---------------------------------------------------------------- outils

local function coins(parent: GuiObject, rayon: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, rayon or 10)
	c.Parent = parent
end

local function cadre(nom: string, taille: UDim2, position: UDim2, parent: Instance, couleur: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = nom
	f.Size = taille
	f.Position = position
	f.BackgroundColor3 = couleur or COULEURS.Carte
	f.BorderSizePixel = 0
	f.Parent = parent
	coins(f)
	return f
end

local function texte(
	nom: string,
	contenu: string,
	taille: UDim2,
	position: UDim2,
	parent: Instance,
	police: number?,
	couleur: Color3?
): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.Text = contenu
	t.Size = taille
	t.Position = position
	t.BackgroundTransparency = 1
	t.TextColor3 = couleur or COULEURS.Texte
	t.Font = Enum.Font.GothamMedium
	t.TextSize = police or 16
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.TextWrapped = true
	t.RichText = true
	t.Parent = parent
	return t
end

local function bouton(contenu: string, taille: UDim2, position: UDim2, parent: Instance, couleur: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Text = contenu
	b.Size = taille
	b.Position = position
	b.BackgroundColor3 = couleur or COULEURS.Rouge
	b.TextColor3 = COULEURS.Texte
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.Parent = parent
	coins(b, 8)
	return b
end

Interface.Cadre = cadre
Interface.Texte = texte
Interface.Bouton = bouton
Interface.Coins = coins

local function formatNombre(n: number): string
	n = math.floor(n)
	if n >= 1000000 then
		return (string.format("%.1f M", n / 1000000):gsub("%.0 M", " M"))
	elseif n >= 10000 then
		return string.format("%d k", math.floor(n / 1000))
	elseif n >= 1000 then
		return (string.format("%.1f k", n / 1000):gsub("%.0 k", " k"))
	end
	return tostring(n)
end
Interface.FormatNombre = formatNombre

local function formatHeure(h: number): string
	local heures = math.floor(h)
	local minutes = math.floor((h - heures) * 60 + 0.5)
	return string.format("%dh%02d", heures, minutes)
end

-- ---------------------------------------------------------------- création

function Interface.Creer(): ScreenGui
	ecran = Instance.new("ScreenGui")
	ecran.Name = "ZeroAbonne"
	ecran.ResetOnSpawn = false
	ecran.IgnoreGuiInset = true
	ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ecran.Parent = joueur:WaitForChild("PlayerGui")

	-- Barre d'infos en haut à gauche
	local infos = cadre("Infos", UDim2.fromOffset(300, 196), UDim2.fromOffset(16, 56), ecran)
	infos.BackgroundTransparency = 0.08
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 10)
	pad.Parent = infos

	labels.Jour = texte("Jour", "Jour 1 · 8h00", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 0), infos, 18)
	labels.Jour.Font = Enum.Font.GothamBold
	labels.Abonnes =
		texte("Abonnes", "0 abonné", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 26), infos, 26, COULEURS.Rouge)
	labels.Abonnes.Font = Enum.Font.GothamBlack
	labels.Niveau = texte(
		"Niveau",
		"Niveau 1 · Débutant",
		UDim2.new(1, 0, 0, 18),
		UDim2.fromOffset(0, 60),
		infos,
		14,
		COULEURS.Or
	)

	local fondNiveau = cadre("FondNiveau", UDim2.new(1, 0, 0, 8), UDim2.fromOffset(0, 82), infos, COULEURS.Fond)
	barreNiveau = cadre("BarreNiveau", UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), fondNiveau, COULEURS.Or)

	labels.Argent =
		texte("Argent", "300 €", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 98), infos, 20, COULEURS.Turquoise)
	labels.Argent.Font = Enum.Font.GothamBold
	labels.Energie = texte(
		"Energie",
		"Énergie 100 / 100",
		UDim2.new(1, 0, 0, 18),
		UDim2.fromOffset(0, 128),
		infos,
		14,
		COULEURS.Doux
	)
	local fondEnergie = cadre("FondEnergie", UDim2.new(1, 0, 0, 8), UDim2.fromOffset(0, 150), infos, COULEURS.Fond)
	barreEnergie = cadre("BarreEnergie", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), fondEnergie, COULEURS.Violet)
	labels.Colis = texte("Colis", "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 164), infos, 13, COULEURS.Orange)

	-- Objectif en haut à droite
	local objectif = cadre("Objectif", UDim2.fromOffset(320, 84), UDim2.new(1, -336, 0, 56), ecran)
	objectif.BackgroundTransparency = 0.08
	texte("Titre", "OBJECTIF", UDim2.new(1, -28, 0, 18), UDim2.fromOffset(14, 8), objectif, 13, COULEURS.Rouge).Font =
		Enum.Font.GothamBold
	objectifTexte = texte("Texte", "", UDim2.new(1, -28, 0, 50), UDim2.fromOffset(14, 28), objectif, 15)
	objectifTexte.TextYAlignment = Enum.TextYAlignment.Top

	-- Défis du jour, sous l'objectif
	local defis = cadre("Defis", UDim2.fromOffset(320, 132), UDim2.new(1, -336, 0, 148), ecran)
	defis.BackgroundTransparency = 0.08
	texte("Titre", "DÉFIS DU JOUR", UDim2.new(1, -28, 0, 18), UDim2.fromOffset(14, 8), defis, 13, COULEURS.Or).Font =
		Enum.Font.GothamBold
	for i = 1, 3 do
		local l = texte("Defi" .. i, "", UDim2.new(1, -28, 0, 22), UDim2.fromOffset(14, 6 + i * 24), defis, 14)
		l.TextTruncate = Enum.TextTruncate.AtEnd
		defisLignes[i] = l
	end
	defisInfo = texte("Info", "", UDim2.new(1, -28, 0, 18), UDim2.fromOffset(14, 106), defis, 13, COULEURS.Turquoise)

	-- Notifications en bas au centre
	pileNotifs = Instance.new("Frame")
	pileNotifs.Name = "Notifs"
	pileNotifs.BackgroundTransparency = 1
	pileNotifs.Size = UDim2.fromOffset(560, 300)
	pileNotifs.AnchorPoint = Vector2.new(0.5, 1)
	pileNotifs.Position = UDim2.new(0.5, 0, 1, -110)
	pileNotifs.Parent = ecran
	local liste = Instance.new("UIListLayout")
	liste.VerticalAlignment = Enum.VerticalAlignment.Bottom
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	liste.Padding = UDim.new(0, 8)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = pileNotifs

	-- Écran noir (sommeil, intro)
	fondu = Instance.new("Frame")
	fondu.Name = "Fondu"
	fondu.Size = UDim2.fromScale(1, 1)
	fondu.BackgroundColor3 = Color3.new(0, 0, 0)
	fondu.BackgroundTransparency = 1
	fondu.ZIndex = 50
	fondu.Parent = ecran

	return ecran
end

function Interface.Ecran(): ScreenGui
	return ecran
end

-- ---------------------------------------------------------------- mises à jour

local OBJECTIFS = {
	"Filme ta première vidéo : va au bureau du coin setup.",
	"Va dormir dans ton lit pour voir combien de vues elle fait.",
	"Traverse la rue et achète quelque chose au magasin d'en face.",
	"Va dormir : ta commande arrive demain matin devant ta porte.",
	"Ouvre le carton devant ta porte.",
	"Atteins 50 abonnés pour passer au niveau 2.",
}

function Interface.MettreAJour(etat: EtatClient)
	local vie = etat.Vie
	local meteo = if vie then (METEO[vie.Meteo] or "") else ""
	labels.Jour.Text = `Jour {etat.Jour} · {formatHeure(etat.Heure)}  {meteo}`
	labels.Abonnes.Text = if etat.Abonnes <= 1
		then `{etat.Abonnes} abonné`
		else `{formatNombre(etat.Abonnes)} abonnés`
	local grade = etat.Grade
	if grade then
		local palier = Grades.Paliers[grade.Palier]
		labels.Niveau.Text = `{palier.Icone} {grade.Nom}`
		labels.Niveau.TextColor3 = palier.Couleur
	else
		labels.Niveau.Text = etat.TitreNiveau
	end
	labels.Argent.Text = `{formatNombre(etat.Argent)} €`
	labels.Energie.Text = `Énergie {math.floor(etat.Energie)} / {etat.EnergieMax}`
	if vie then
		local faim = if vie.Faim < 25 then `⚠🍔 {vie.Faim}` else `🍔 {vie.Faim}`
		local hyg = if vie.Hygiene < 30 then `⚠🚿 {vie.Hygiene}` else `🚿 {vie.Hygiene}`
		labels.Energie.Text ..= `   {faim}   {hyg}`
	end
	local morceaux = {}
	if etat.Cartons > 0 then
		table.insert(morceaux, `{etat.Cartons} carton(s) devant la porte`)
	end
	if etat.Commandes > 0 then
		table.insert(morceaux, `{etat.Commandes} livré(s) demain`)
	end
	labels.Colis.Text = table.concat(morceaux, " · ")

	TweenService:Create(barreNiveau, TweenInfo.new(0.5), { Size = UDim2.fromScale(etat.Progression, 1) }):Play()
	TweenService:Create(
		barreEnergie,
		TweenInfo.new(0.5),
		{ Size = UDim2.fromScale(math.clamp(etat.Energie / etat.EnergieMax, 0, 1), 1) }
	):Play()

	local ville = etat.Ville
	if ville then
		for i, l in defisLignes do
			local d = ville.Defis[i]
			if d then
				l.Text = (if d.Fait then "✓ " else "○ ") .. d.Texte
				l.TextColor3 = if d.Fait then COULEURS.Turquoise else COULEURS.Texte
			else
				l.Text = ""
			end
		end
		local infos = { `💡 Inspiration {ville.Inspiration}` }
		if ville.Forme > 0 then
			table.insert(infos, `💪 Forme {ville.Forme}/10`)
		end
		table.insert(infos, `{ville.Idees} idée(s) cachée(s)`)
		defisInfo.Text = table.concat(infos, "  ·  ")
	end

	if etat.Tuto <= #OBJECTIFS then
		objectifTexte.Text = OBJECTIFS[etat.Tuto]
	else
		local suivant = Niveaux.Suivant(etat.Niveau)
		objectifTexte.Text = if suivant
			then `Atteins {formatNombre(suivant.Abonnes)} abonnés pour devenir « {suivant.Titre} » : {suivant.Debloque}.`
			else "Tu es une légende. Continue de battre tes records !"
	end
end

-- ---------------------------------------------------------------- notifications

local COULEUR_NOTIF: { [string]: Color3 } = {
	info = COULEURS.Violet,
	erreur = COULEURS.Rouge,
	video = COULEURS.Rouge,
	achat = COULEURS.Or,
	argent = COULEURS.Turquoise,
	carton = COULEURS.Orange,
	defi = COULEURS.Or,
	quete = COULEURS.Turquoise,
	idee = COULEURS.Or,
}

-- Une seule file de notifications : un message à la fois, en bas de l'écran.
-- Les doublons en attente sont ignorés ; quand la file est longue, chaque message reste moins longtemps.
local ordre = 0
local file: { { Message: string, Genre: string } } = {}
local enCours = false

local function montrer(message: string, genre: string, restants: number)
	ordre += 1
	local carte = cadre("Notif", UDim2.fromOffset(540, 0), UDim2.fromOffset(0, 0), pileNotifs)
	carte.AutomaticSize = Enum.AutomaticSize.Y
	carte.LayoutOrder = ordre
	carte.BackgroundTransparency = 1
	local trait = Instance.new("UIStroke")
	trait.Color = COULEUR_NOTIF[genre] or COULEURS.Violet
	trait.Thickness = 2
	trait.Transparency = 1
	trait.Parent = carte
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = carte
	local t = texte("Message", message, UDim2.fromScale(1, 0), UDim2.fromOffset(0, 0), carte, 16)
	t.AutomaticSize = Enum.AutomaticSize.Y
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.TextTransparency = 1
	if restants > 0 then
		local badge =
			texte("Reste", `+{restants}`, UDim2.fromOffset(40, 20), UDim2.new(1, -30, 0, -14), carte, 12, COULEURS.Doux)
		badge.TextXAlignment = Enum.TextXAlignment.Right
	end
	local info = TweenInfo.new(0.2)
	TweenService:Create(carte, info, { BackgroundTransparency = 0 }):Play()
	TweenService:Create(t, info, { TextTransparency = 0 }):Play()
	TweenService:Create(trait, info, { Transparency = 0 }):Play()
	local duree = if restants >= 3 then 2.2 elseif restants >= 1 then 3 else 4.2
	if genre == "erreur" then
		duree += 0.6
	end
	task.wait(duree)
	TweenService:Create(carte, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
	TweenService:Create(trait, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	task.wait(0.28)
	carte:Destroy()
end

function Interface.Notifier(message: string, genre: string)
	for _, n in file do
		if n.Message == message then
			return -- déjà en attente
		end
	end
	table.insert(file, { Message = message, Genre = genre })
	-- au-delà de 8 en attente, on lâche les plus anciennes (sauf les erreurs)
	while #file > 8 do
		local retire = false
		for i, n in file do
			if n.Genre ~= "erreur" then
				table.remove(file, i)
				retire = true
				break
			end
		end
		if not retire then
			table.remove(file, 1)
		end
	end
	if enCours then
		return
	end
	enCours = true
	task.spawn(function()
		while #file > 0 do
			local n = table.remove(file, 1) :: { Message: string, Genre: string }
			montrer(n.Message, n.Genre, #file)
		end
		enCours = false
	end)
end

-- ---------------------------------------------------------------- dialogue des voisins

local bulleDialogue: Frame? = nil
function Interface.Dialogue(nom: string, message: string)
	if bulleDialogue then
		bulleDialogue:Destroy()
	end
	local fond = cadre("Dialogue", UDim2.new(0, 620, 0, 0), UDim2.new(0.5, -310, 1, -250), ecran, COULEURS.Fond)
	fond.AutomaticSize = Enum.AutomaticSize.Y
	fond.BackgroundTransparency = 0.05
	bulleDialogue = fond
	local trait = Instance.new("UIStroke")
	trait.Color = COULEURS.Turquoise
	trait.Thickness = 2
	trait.Parent = fond
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 18)
	pad.Parent = fond
	local liste = Instance.new("UIListLayout")
	liste.Padding = UDim.new(0, 6)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = fond
	local n = texte("Nom", nom, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 0), fond, 16, COULEURS.Turquoise)
	n.Font = Enum.Font.GothamBold
	n.LayoutOrder = 1
	local t = texte("Texte", "", UDim2.fromScale(1, 0), UDim2.fromOffset(0, 0), fond, 19)
	t.AutomaticSize = Enum.AutomaticSize.Y
	t.LayoutOrder = 2
	-- le texte s'écrit lettre par lettre
	task.spawn(function()
		local lettres = utf8.len(message) or #message
		for i = 1, lettres do
			if fond.Parent == nil then
				return
			end
			local fin = utf8.offset(message, i + 1)
			t.Text = if fin then message:sub(1, fin - 1) else message
			task.wait(0.015)
		end
	end)
	task.delay(4 + #message / 30, function()
		if bulleDialogue == fond then
			fond:Destroy()
			bulleDialogue = nil
		end
	end)
end

-- ---------------------------------------------------------------- fondu

function Interface.Fondu(versNoir: boolean, duree: number?)
	local tween =
		TweenService:Create(fondu, TweenInfo.new(duree or 1), { BackgroundTransparency = if versNoir then 0 else 1 })
	tween:Play()
	tween.Completed:Wait()
end

-- Texte centré sur l'écran noir (intro)
function Interface.TexteNoir(message: string, duree: number)
	local t = texte("TexteIntro", message, UDim2.new(0.7, 0, 0, 120), UDim2.new(0.15, 0, 0.42, 0), ecran, 28)
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.ZIndex = 51
	t.TextTransparency = 1
	TweenService:Create(t, TweenInfo.new(0.6), { TextTransparency = 0 }):Play()
	task.wait(duree)
	local fin = TweenService:Create(t, TweenInfo.new(0.6), { TextTransparency = 1 })
	fin:Play()
	fin.Completed:Wait()
	t:Destroy()
end

-- Sous-titre en bas de l'écran (intro)
function Interface.SousTitre(message: string, duree: number)
	local fond = cadre("SousTitre", UDim2.new(0.6, 0, 0, 0), UDim2.new(0.2, 0, 1, -170), ecran, Color3.new(0, 0, 0))
	fond.AutomaticSize = Enum.AutomaticSize.Y
	fond.BackgroundTransparency = 0.35
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 18)
	pad.Parent = fond
	local t = texte("Texte", message, UDim2.fromScale(1, 0), UDim2.fromOffset(0, 0), fond, 22)
	t.AutomaticSize = Enum.AutomaticSize.Y
	t.TextXAlignment = Enum.TextXAlignment.Center
	task.wait(duree)
	fond:Destroy()
end

-- Cache ou montre l'interface de jeu (pendant les cinématiques)
function Interface.Visible(visible: boolean)
	for _, nom in
		{
			"Infos",
			"Objectif",
			"Defis",
			"BoutonTel",
			"Histoire",
			"BoutonClassement",
			"BoutonBoutique",
			"BoutonRaccourcis",
		}
	do
		local f = ecran:FindFirstChild(nom)
		if f and f:IsA("GuiObject") then
			f.Visible = visible
		end
	end
end

-- Barre de progression centrée (montage, mise en ligne…)
function Interface.Progression(titre: string, duree: number)
	local fond = cadre("Progression", UDim2.fromOffset(420, 70), UDim2.new(0.5, -210, 0.78, 0), ecran, COULEURS.Fond)
	fond.BackgroundTransparency = 0.15
	fond.ZIndex = 46
	local t = texte("Titre", titre .. "…", UDim2.new(1, -32, 0, 24), UDim2.fromOffset(16, 8), fond, 17)
	t.ZIndex = 47
	t.Font = Enum.Font.GothamBold
	local barreFond = cadre("Fond", UDim2.new(1, -32, 0, 12), UDim2.fromOffset(16, 42), fond, COULEURS.Carte)
	barreFond.ZIndex = 47
	local barre = cadre("Barre", UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), barreFond, COULEURS.Rouge)
	barre.ZIndex = 48
	local tween = TweenService:Create(
		barre,
		TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
		{ Size = UDim2.fromScale(1, 1) }
	)
	tween:Play()
	tween.Completed:Wait()
	t.Text = titre .. " ✓"
	task.wait(0.25)
	fond:Destroy()
end

-- Pluie de confettis (montée de niveau, buzz)
function Interface.Confettis()
	local couleurs = { COULEURS.Rouge, COULEURS.Or, COULEURS.Turquoise, COULEURS.Violet, COULEURS.Orange }
	for _ = 1, 70 do
		local c = Instance.new("Frame")
		c.BorderSizePixel = 0
		c.BackgroundColor3 = couleurs[math.random(1, #couleurs)]
		c.Size = UDim2.fromOffset(math.random(6, 12), math.random(10, 18))
		c.Position = UDim2.new(math.random(), 0, -0.05, 0)
		c.Rotation = math.random(0, 360)
		c.ZIndex = 55
		c.Parent = ecran
		local duree = 2 + math.random() * 1.5
		TweenService:Create(c, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.05, 0),
			Rotation = c.Rotation + math.random(-360, 360),
		}):Play()
		task.delay(duree, function()
			c:Destroy()
		end)
	end
end

-- ---------------------------------------------------------------- lettre

local lettreOuverte = false
function Interface.Lettre(): RBXScriptSignal
	local fini = Instance.new("BindableEvent")
	if lettreOuverte then
		return fini.Event
	end
	lettreOuverte = true
	local papier = cadre(
		"Lettre",
		UDim2.fromOffset(520, 420),
		UDim2.new(0.5, -260, 0.5, -210),
		ecran,
		Color3.fromRGB(250, 246, 235)
	)
	papier.ZIndex = 60
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 30)
	pad.PaddingRight = UDim.new(0, 30)
	pad.PaddingTop = UDim.new(0, 24)
	pad.Parent = papier
	local corps = texte(
		"Corps",
		"Mon grand,\n\nOn y est : on part enfin au soleil ! L'appartement est à toi maintenant. Il est un peu vide, on sait… mais c'est chez toi.\n\nOn t'a laissé 300 € sur ton compte et notre vieux téléphone. Il est fêlé, mais il filme encore.\n\nTu nous parles de tes vidéos depuis des années. Alors lance-toi. On regardera toutes tes vidéos (même si on ne comprend rien).\n\nOn t'aime,\nPapa et Maman\n\nPS : le magasin d'en face livre le lendemain, devant la porte.",
		UDim2.new(1, 0, 1, -80),
		UDim2.fromOffset(0, 0),
		papier,
		17,
		Color3.fromRGB(50, 40, 35)
	)
	corps.Font = Enum.Font.Gotham
	corps.TextYAlignment = Enum.TextYAlignment.Top
	corps.ZIndex = 61
	local ok = bouton("Prendre les clés", UDim2.fromOffset(220, 44), UDim2.new(0.5, -110, 1, -64), papier)
	ok.ZIndex = 61
	ok.Activated:Connect(function()
		papier:Destroy()
		lettreOuverte = false
		fini:Fire()
	end)
	return fini.Event
end

-- ---------------------------------------------------------------- rapport du matin

-- Rapport du matin, en cartes : en-tête, événement de la nuit, 3 grands chiffres,
-- la vidéo star de la nuit, puis les petites cartes (merch, salaires, colis, cadeau, déblocage).
function Interface.Rapport(r: any)
	local LARGEUR = 620
	local fondRapport =
		cadre("Rapport", UDim2.fromOffset(LARGEUR, 0), UDim2.new(0.5, -LARGEUR / 2, 0.14, 0), ecran, COULEURS.Fond)
	fondRapport.AutomaticSize = Enum.AutomaticSize.Y
	fondRapport.ZIndex = 40
	local echelle = Instance.new("UIScale")
	local vue = workspace.CurrentCamera.ViewportSize
	echelle.Scale = math.min(1, (vue.X - 20) / LARGEUR, (vue.Y - 40) / 560)
	echelle.Parent = fondRapport
	local trait = Instance.new("UIStroke")
	trait.Color = if r.Buzz then COULEURS.Rouge else COULEURS.Violet
	trait.Thickness = 2
	trait.Parent = fondRapport
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 20)
	pad.PaddingRight = UDim.new(0, 20)
	pad.PaddingTop = UDim.new(0, 18)
	pad.PaddingBottom = UDim.new(0, 18)
	pad.Parent = fondRapport
	local liste = Instance.new("UIListLayout")
	liste.Padding = UDim.new(0, 10)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = fondRapport

	local n = 0
	local function suivant(): number
		n += 1
		return n
	end
	local function ligne(parent: Instance, contenu: string, taille: number, couleur: Color3?): TextLabel
		local t = texte("Ligne", contenu, UDim2.new(1, 0, 0, 0), UDim2.fromOffset(0, 0), parent, taille, couleur)
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.LayoutOrder = suivant()
		t.ZIndex = 41
		return t
	end
	local function carte(parent: Instance, taille: UDim2, couleur: Color3?, contour: Color3?): Frame
		local c = cadre("Carte", taille, UDim2.new(), parent, couleur or COULEURS.Carte)
		c.ZIndex = 41
		c.LayoutOrder = suivant()
		if contour then
			local s = Instance.new("UIStroke")
			s.Color = contour
			s.Thickness = 2
			s.Parent = c
		end
		return c
	end
	local function rangee(hauteur: number): Frame
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.new(1, 0, 0, hauteur)
		f.LayoutOrder = suivant()
		f.Parent = fondRapport
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.Padding = UDim.new(0, 10)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = f
		return f
	end

	-- en-tête
	local titre = ligne(fondRapport, `☀ Jour {r.Jour} · Bonjour !`, 26, COULEURS.Texte)
	titre.Font = Enum.Font.GothamBlack
	if r.Grade then
		local g = Grades.Liste[r.Grade]
		local palier = Grades.Paliers[g.Palier]
		local suivantG = Grades.Liste[r.Grade + 1]
		ligne(
			fondRapport,
			`{palier.Icone} {g.Nom} · {formatNombre(r.TotalAbonnes or 0)} abonnés{if suivantG
				then ` · {math.floor((r.ProgressionTitre or 0) * 100)} % vers « {suivantG.Nom} »`
				else ""}`,
			15,
			palier.Couleur
		)
	end

	-- l'événement de la nuit
	if r.Buzz then
		local c = carte(fondRapport, UDim2.new(1, 0, 0, 56), Color3.fromRGB(70, 18, 32), COULEURS.Rouge)
		local t = texte(
			"T",
			`🔥 « {r.Buzz} » est en train de BUZZER !`,
			UDim2.new(1, -24, 1, 0),
			UDim2.fromOffset(12, 0),
			c,
			19,
			COULEURS.Texte
		)
		t.Font = Enum.Font.GothamBlack
		t.ZIndex = 42
	end
	if r.Fail then
		local c = carte(fondRapport, UDim2.new(1, 0, 0, 56), Color3.fromRGB(60, 48, 14), COULEURS.Or)
		local t = texte(
			"T",
			`😂 « {r.Fail} » est devenue un mème : tout le monde reprend ton bafouillage !`,
			UDim2.new(1, -24, 1, 0),
			UDim2.fromOffset(12, 0),
			c,
			16,
			COULEURS.Texte
		)
		t.Font = Enum.Font.GothamBold
		t.ZIndex = 42
	end

	-- les 3 grands chiffres
	local chiffres = rangee(104)
	local function stat(icone: string, valeur: string, etiquette: string, couleur: Color3)
		local c = carte(chiffres, UDim2.new(1 / 3, -7, 1, 0))
		local i = texte("I", icone, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 10), c, 22)
		i.TextXAlignment = Enum.TextXAlignment.Center
		i.ZIndex = 42
		local v = texte("V", valeur, UDim2.new(1, -10, 0, 34), UDim2.fromOffset(5, 38), c, 28, couleur)
		v.Font = Enum.Font.GothamBlack
		v.TextXAlignment = Enum.TextXAlignment.Center
		v.TextScaled = true
		v.ZIndex = 42
		local e = texte("E", etiquette, UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 76), c, 13, COULEURS.Doux)
		e.TextXAlignment = Enum.TextXAlignment.Center
		e.ZIndex = 42
	end
	stat("👁", formatNombre(r.Vues), "vues cette nuit", COULEURS.Texte)
	stat("👥", `+{formatNombre(r.Abonnes)}`, "abonnés", COULEURS.Rouge)
	stat("💶", `+{formatNombre(r.Argent)} €`, "de pub", COULEURS.Turquoise)

	-- la vidéo star de la nuit
	if r.Meilleure then
		local c = carte(fondRapport, UDim2.new(1, 0, 0, 50))
		local t = texte(
			"T",
			`🎬 Vidéo star : <b>« {r.Meilleure.Titre} »</b> · {formatNombre(r.Meilleure.Vues)} vues`,
			UDim2.new(1, -24, 1, 0),
			UDim2.fromOffset(12, 0),
			c,
			15
		)
		t.RichText = true
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.ZIndex = 42
	end

	-- petites cartes
	local petites: { { I: string, T: string, C: Color3 } } = {}
	if r.Merch and r.Merch > 0 then
		table.insert(petites, { I = "👕", T = `+{formatNombre(r.Merch)} € de merch`, C = COULEURS.Turquoise })
	end
	if r.Cadeau and r.Cadeau > 0 then
		table.insert(petites, { I = "🎁", T = `+{formatNombre(r.Cadeau)} € cadeau VIP`, C = COULEURS.Or })
	end
	if r.Colis > 0 then
		table.insert(petites, { I = "📦", T = `{r.Colis} carton(s) devant ta porte`, C = COULEURS.Orange })
	end
	if r.Prod and r.Prod > 0 then
		table.insert(petites, { I = "🎬", T = `+{formatNombre(r.Prod)} € de ta boîte de prod`, C = COULEURS.Or })
	end
	if r.Salaires and r.Salaires > 0 then
		table.insert(
			petites,
			{ I = "🧑‍💼", T = `-{formatNombre(r.Salaires)} € de salaires`, C = COULEURS.Doux }
		)
	end
	local rang: Frame? = nil
	for i, p in petites do
		if (i - 1) % 2 == 0 then
			rang = rangee(46)
		end
		local c = carte(rang :: Frame, UDim2.new(0.5, -5, 1, 0))
		local t = texte("T", `{p.I}  {p.T}`, UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), c, 15, p.C)
		t.Font = Enum.Font.GothamBold
		t.ZIndex = 42
	end

	if r.NiveauApres > r.NiveauAvant then
		local c = carte(fondRapport, UDim2.new(1, 0, 0, 56), Color3.fromRGB(56, 44, 12), COULEURS.Or)
		local t = texte(
			"T",
			`🔓 Ton titre « {r.TitreNiveau} » débloque : {r.Debloque}.`,
			UDim2.new(1, -24, 1, 0),
			UDim2.fromOffset(12, 0),
			c,
			16,
			COULEURS.Or
		)
		t.Font = Enum.Font.GothamBold
		t.ZIndex = 42
	end

	local b = bouton("Commencer la journée", UDim2.new(1, 0, 0, 46), UDim2.fromOffset(0, 0), fondRapport)
	b.LayoutOrder = suivant()
	b.ZIndex = 41
	b.Activated:Connect(function()
		fondRapport:Destroy()
	end)
end

return Interface
