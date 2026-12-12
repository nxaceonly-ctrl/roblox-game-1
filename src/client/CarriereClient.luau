--!strict
-- Lot 5 côté joueur : bannière de l'histoire, succès, récompense du jour, objets exclusifs,
-- naissance de la marque, passage télé, cérémonie des Pépites d'Or, mode photo + carte de profil,
-- et la fin cachée (les retrouvailles sur la plage, puis le générique).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Anims = require(ReplicatedStorage.Shared.Anims)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Interface = require(script.Parent.Interface)
local Cinematique = require(script.Parent.Cinematique)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local V = Vector3.new
local joueur = Players.LocalPlayer
local T = Lieux.HauteurTrottoir

local CarriereClient = {}
local etat: any = nil
local bandeau: Frame? = nil
local bandeauTitre: TextLabel? = nil
local bandeauLignes: { TextLabel } = {}

-- ---------------------------------------------------------------- outils

local function nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function perso(): (Model?, Humanoid?, BasePart?)
	local p = joueur.Character
	if not p then
		return nil, nil, nil
	end
	return p, p:FindFirstChildOfClass("Humanoid"), p:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function copierPnj(nom: string): Model?
	local dossier = ReplicatedStorage:FindFirstChild("Modeles")
	local modele = dossier and dossier:FindFirstChild(nom)
	if not modele then
		return nil
	end
	local m = (modele :: Model):Clone()
	m.Parent = workspace
	return m
end

local function poser(m: Model, pos: Vector3, regard: Vector3)
	m:PivotTo(CFrame.lookAt(pos + V(0, 2.95, 0), V(regard.X, pos.Y + 2.95, regard.Z)))
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		Anims.Jouer(h, "idle", true)
	end
end

local function marcher(m: Model, de: Vector3, a: Vector3, vitesse: number)
	local h = m:FindFirstChildOfClass("Humanoid")
	local piste = h and Anims.Jouer(h, "walk", true, vitesse / 14)
	local direction = (a - de) * V(1, 0, 1)
	local duree = direction.Magnitude / vitesse
	local t0 = os.clock()
	while os.clock() - t0 < duree do
		local pos = de:Lerp(a, (os.clock() - t0) / duree)
		m:PivotTo(CFrame.lookAt(pos + V(0, 2.95, 0), pos + V(0, 2.95, 0) + direction))
		RunService.RenderStepped:Wait()
	end
	if piste then
		piste:Stop(0.2)
	end
end

local function geste(h: Humanoid?, nom: string)
	if h then
		local piste = Anims.Jouer(h, nom, false)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
end

local function sousTitre(texte: string, duree: number)
	task.spawn(Interface.SousTitre, texte, duree)
end

local function fondu(objet: GuiObject, visible: boolean, duree: number?)
	local props: { [string]: any } = { BackgroundTransparency = if visible then 0 else 1 }
	TweenService:Create(objet, TweenInfo.new(duree or 0.4), props):Play()
end

-- ---------------------------------------------------------------- toasts (succès, exclusifs)

local fileToasts: { { Titre: string, Emoji: string, Nom: string, Texte: string, Couleur: Color3 } } = {}
local toastEnCours = false

local function afficherToasts()
	if toastEnCours then
		return
	end
	toastEnCours = true
	while #fileToasts > 0 do
		local t = table.remove(fileToasts, 1) :: any
		local carte = Ui.Boite(Interface.Ecran(), UDim2.fromOffset(420, 84), UDim2.new(0.5, -210, 0, -100), C.Fond, 16)
		carte.ZIndex = 80
		Ui.Contour(carte, t.Couleur, 2)
		local e = Ui.Texte(carte, t.Emoji, UDim2.fromOffset(64, 64), UDim2.fromOffset(12, 10), 40)
		e.TextXAlignment = Enum.TextXAlignment.Center
		e.ZIndex = 81
		local a = Ui.Texte(carte, t.Titre, UDim2.new(1, -96, 0, 18), UDim2.fromOffset(84, 10), 12, t.Couleur, true)
		a.ZIndex = 81
		local b = Ui.Texte(carte, t.Nom, UDim2.new(1, -96, 0, 24), UDim2.fromOffset(84, 28), 19, C.Texte, true)
		b.ZIndex = 81
		local c = Ui.Texte(carte, t.Texte, UDim2.new(1, -96, 0, 20), UDim2.fromOffset(84, 54), 13, C.Doux)
		c.ZIndex = 81
		c.TextTruncate = Enum.TextTruncate.AtEnd
		TweenService
			:Create(carte, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, -210, 0, 16) })
			:Play()
		task.wait(3.6)
		TweenService:Create(carte, TweenInfo.new(0.35), { Position = UDim2.new(0.5, -210, 0, -100) }):Play()
		task.wait(0.4)
		carte:Destroy()
	end
	toastEnCours = false
end

local function toast(titre: string, emoji: string, nom: string, texte: string, couleur: Color3)
	table.insert(fileToasts, { Titre = titre, Emoji = emoji, Nom = nom, Texte = texte, Couleur = couleur })
	task.spawn(afficherToasts)
end

-- ---------------------------------------------------------------- bandeau de l'histoire (HUD)

local function creerBandeau()
	local f = Ui.Boite(Interface.Ecran(), UDim2.fromOffset(320, 100), UDim2.new(1, -336, 0, 290), C.Fond, 10)
	f.Name = "Histoire"
	f.BackgroundTransparency = 0.08
	local t = Ui.Texte(f, "", UDim2.new(1, -28, 0, 18), UDim2.fromOffset(14, 8), 13, C.Violet, true)
	t.TextTruncate = Enum.TextTruncate.AtEnd
	bandeauTitre = t
	for i = 1, 3 do
		local l = Ui.Texte(f, "", UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 8 + i * 22), 13)
		l.TextTruncate = Enum.TextTruncate.AtEnd
		bandeauLignes[i] = l
	end
	bandeau = f
end

local function majBandeau()
	local b = bandeau
	local c = etat and etat.Carriere
	if not b or not bandeauTitre then
		return
	end
	local ch = c and c.Chapitre
	if not ch or not etat.IntroVue then
		b.Visible = false
		return
	end
	b.Visible = not Cinematique.Active()
	bandeauTitre.Text = `📖 CHAPITRE {ch.Numero} · {string.upper(ch.Titre)}`
	for i, l in bandeauLignes do
		local o = ch.Objectifs[i]
		if o then
			local fait = o.Valeur >= o.But
			l.Text = (if fait then "✓ " else "○ ")
				.. o.Texte
				.. (if fait or o.But <= 1 then "" else `  ({nombre(o.Valeur)}/{nombre(o.But)})`)
			l.TextColor3 = if fait then C.Turquoise else C.Texte
		else
			l.Text = ""
		end
	end
	b.Size = UDim2.fromOffset(320, 22 + #ch.Objectifs * 22 + 10)
end

-- ---------------------------------------------------------------- scènes simples

local function chapitre(d: any)
	task.wait(1)
	local fin: (boolean) -> (), attendre: () -> boolean = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre(`📖 Chapitre {d.Numero} terminé`, 620, 380, 75)
	Ui.Texte(contenu, d.Titre, UDim2.new(1, 0, 0, 30), UDim2.new(), 22, C.Or, true)
	local y = 36
	if d.Fin ~= "" then
		local f = Ui.Texte(contenu, d.Fin, UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, y), 16, C.Texte)
		f.TextYAlignment = Enum.TextYAlignment.Top
		y += 64
	end
	if d.Recompense > 0 then
		Ui.Texte(
			contenu,
			`🎁 Récompense : +{nombre(d.Recompense)} €`,
			UDim2.new(1, 0, 0, 24),
			UDim2.fromOffset(0, y),
			17,
			C.Turquoise,
			true
		)
		y += 34
	end
	if d.Suivant then
		Ui.Texte(
			contenu,
			`Chapitre {d.Suivant.Numero} : {d.Suivant.Titre}`,
			UDim2.new(1, 0, 0, 24),
			UDim2.fromOffset(0, y),
			18,
			C.Violet,
			true
		)
		local i = Ui.Texte(contenu, d.Suivant.Intro, UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, y + 26), 15, C.Doux)
		i.TextYAlignment = Enum.TextYAlignment.Top
	end
	Ui.Bouton(contenu, "Continuer", UDim2.fromOffset(200, 44), UDim2.new(0.5, -100, 1, -46), C.Violet, 18).Activated
		:Connect(function()
			fin(true)
		end)
	Interface.Confettis()
	task.delay(25, fin, true)
	attendre()
	fenetre:Destroy()
end

local function recompense(d: any)
	local fin: (boolean) -> (), attendre: () -> boolean = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre("🎁 Récompense du jour", 800, 420, 75)
	Ui.Texte(
		contenu,
		`Série : <b>{d.Serie} jour(s)</b> de suite. Reviens demain pour la suite (le 7e jour : cadeau exclusif) !`,
		UDim2.new(1, 0, 0, 24),
		UDim2.new(),
		15,
		C.Doux
	)
	for i, texte in d.Textes do
		local x = (i - 1) * 108
		local actuel = i == d.Index
		local passe = i < d.Index
		local case = Ui.Boite(
			contenu,
			UDim2.fromOffset(100, 130),
			UDim2.fromOffset(x, 40),
			if actuel then Color3.fromRGB(90, 60, 20) elseif passe then Color3.fromRGB(30, 60, 55) else C.Carte,
			12
		)
		if actuel then
			Ui.Contour(case, C.Or, 3)
		end
		local j = Ui.Texte(case, `JOUR {i}`, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 8), 12, C.Doux, true)
		j.TextXAlignment = Enum.TextXAlignment.Center
		local e = Ui.Texte(
			case,
			if passe then "✓" elseif i == 7 then "🎁" else "💰",
			UDim2.new(1, 0, 0, 40),
			UDim2.fromOffset(0, 30),
			30
		)
		e.TextXAlignment = Enum.TextXAlignment.Center
		local t = Ui.Texte(case, texte, UDim2.new(1, -8, 0, 50), UDim2.fromOffset(4, 74), 12, C.Texte, true)
		t.TextXAlignment = Enum.TextXAlignment.Center
	end
	Ui.Texte(contenu, `Aujourd'hui : {d.Cadeau}`, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 182), 18, C.Or, true).TextXAlignment =
		Enum.TextXAlignment.Center
	-- la case VIP (idée 43)
	local vip = Ui.Boite(
		contenu,
		UDim2.new(1, 0, 0, 64),
		UDim2.fromOffset(0, 220),
		if d.CaseVip then Color3.fromRGB(70, 50, 10) else Color3.fromRGB(30, 26, 40),
		12
	)
	Ui.Contour(vip, C.Or, if d.CaseVip then 3 else 1)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 220, 140))
	degrade.Rotation = 0
	degrade.Parent = vip
	Ui.Texte(vip, if d.CaseVip then "👑" else "🔒", UDim2.fromOffset(56, 64), UDim2.fromOffset(10, 0), 32).TextXAlignment =
		Enum.TextXAlignment.Center
	Ui.Texte(
		vip,
		if d.CaseVip then `CASE VIP DU JOUR · {d.CaseVip}` else "CASE VIP : une 2e récompense chaque jour",
		UDim2.new(1, -260, 0, 26),
		UDim2.fromOffset(72, 8),
		17,
		C.Or,
		true
	)
	Ui.Texte(
		vip,
		if d.CaseVip
			then "Merci d'être VIP ! Plus ton rang VIP est haut, plus la case est grosse."
			else "Jusqu'à +1 560 € par jour, des inspirations et une vidéo boostée le 7e jour.",
		UDim2.new(1, -260, 0, 22),
		UDim2.fromOffset(72, 34),
		13,
		C.Doux
	)
	if not d.CaseVip then
		Ui.Bouton(vip, "👑 Voir le VIP", UDim2.fromOffset(160, 40), UDim2.new(1, -172, 0, 12), C.Or, 15).Activated
			:Connect(function()
				fin(true)
				task.defer(function()
					require(script.Parent.ClassementClient).OuvrirBoutique("vip")
				end)
			end)
	else
		task.spawn(function()
			local t0 = os.clock()
			while vip.Parent do
				degrade.Offset = Vector2.new(math.sin((os.clock() - t0) * 2) * 0.5, 0)
				task.wait()
			end
		end)
	end
	Ui.Bouton(contenu, "Récupérer !", UDim2.fromOffset(220, 44), UDim2.new(0.5, -110, 1, -46), C.Rouge, 18).Activated
		:Connect(function()
			fin(true)
		end)
	attendre()
	Interface.Confettis()
	fenetre:Destroy()
end

local COULEURS_MERCH: { [string]: Color3 } = {
	noir = Color3.fromRGB(25, 25, 28),
	blanc = Color3.fromRGB(240, 240, 240),
	rouge = Color3.fromRGB(220, 40, 60),
	violet = Color3.fromRGB(139, 108, 255),
	turquoise = Color3.fromRGB(46, 211, 183),
}

local function marque(d: any)
	local couleur = COULEURS_MERCH[d.Couleur] or C.Violet
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 1
	f.ZIndex = 85
	f.Parent = Interface.Ecran()
	fondu(f, true, 0.4)
	task.wait(0.4)
	local t = Ui.Texte(
		f,
		d.Nom,
		UDim2.new(1, 0, 0, 120),
		UDim2.new(0, 0, 0.5, -60),
		90,
		couleur:Lerp(Color3.new(1, 1, 1), 0.25),
		true
	)
	t.Font = Enum.Font.GothamBlack
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.ZIndex = 86
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.3
	echelle.Parent = t
	TweenService:Create(echelle, TweenInfo.new(0.8, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local s = Ui.Texte(f, "TA MARQUE EST NÉE", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.5, 70), 20, C.Doux, true)
	s.TextXAlignment = Enum.TextXAlignment.Center
	s.ZIndex = 86
	Interface.Confettis()
	task.wait(2.8)
	t:Destroy()
	s:Destroy()
	fondu(f, false, 0.5)
	task.wait(0.5)
	f:Destroy()
end

local function tele(d: any)
	local _, humanoide, racine = perso()
	Cinematique.Debut(false)
	if racine then
		local cf = racine.CFrame
		Cinematique.Placer({ (cf * CFrame.new(1.5, 1.5, -6)).Position, (cf * CFrame.new(0, 1.5, 0)).Position }, 40)
	end
	geste(humanoide, "wave")
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.ZIndex = 70
	f.Parent = Interface.Ecran()
	local direct = Ui.Boite(f, UDim2.fromOffset(150, 34), UDim2.fromOffset(30, 30), C.Rouge, 6)
	Ui.Texte(direct, "● EN DIRECT", UDim2.fromScale(1, 1), UDim2.new(), 16, C.Texte, true).TextXAlignment =
		Enum.TextXAlignment.Center
	local bas = Ui.Boite(f, UDim2.new(0.6, 0, 0, 74), UDim2.new(0.05, 0, 1, -130), Color3.fromRGB(240, 240, 245), 4)
	local bloc = Ui.Boite(bas, UDim2.new(0, 12, 1, 0), UDim2.new(), C.Rouge, 0)
	bloc.BorderSizePixel = 0
	Ui.Texte(
		bas,
		joueur.DisplayName,
		UDim2.new(1, -30, 0, 34),
		UDim2.fromOffset(24, 6),
		26,
		Color3.fromRGB(20, 20, 25),
		true
	)
	Ui.Texte(
		bas,
		`Le créateur qui fait parler toute la ville · +{nombre(d.Gain)} abonnés ce matin`,
		UDim2.new(1, -30, 0, 24),
		UDim2.fromOffset(24, 42),
		15,
		Color3.fromRGB(70, 70, 80)
	)
	task.wait(1)
	sousTitre("Présentatrice : « Alors, comment on passe de zéro abonné à… tout ça ? »", 3)
	task.wait(3.2)
	geste(humanoide, "laugh")
	sousTitre(`{joueur.DisplayName} : « Une vidéo par jour, et beaucoup de café. »`, 3)
	task.wait(3.4)
	f:Destroy()
	Cinematique.Fin()
end

-- ---------------------------------------------------------------- cérémonie des Pépites d'Or

local SCENE = V(-605, T, 0) -- plateau de la Grande Place (dessus à T + 4)
local PUBLIC = V(-570, T + 3, 6)

local function ceremonie(d: any)
	local _, humanoide, racine = perso()
	Cinematique.Debut()
	Interface.Fondu(true, 0.5)
	task.wait(0.5)
	-- les projecteurs de la scène s'allument (seulement chez toi)
	local lumieres = {}
	for _, spot in CollectionService:GetTagged("SpotConcert") do
		local l = spot:FindFirstChildWhichIsA("Light")
		if l then
			table.insert(lumieres, { L = l, Avant = l.Enabled, Couleur = l.Color })
			l.Enabled = true
			l.Color = Color3.fromRGB(255, 210, 120)
		end
	end
	Interface.TexteNoir(`🏅 Cérémonie des Pépites d'Or\nSaison {d.Saison}`, 2.2)
	Cinematique.Placer({ V(-528, T + 16, -18), SCENE + V(0, 8, 0) }, 50)
	Interface.Fondu(false, 0.8)
	Cinematique.Mouvement(
		{ V(-528, T + 16, -18), SCENE + V(0, 8, 0) },
		{ V(-548, T + 9, 10), SCENE + V(0, 7, 0) },
		3.5,
		50,
		45
	)
	sousTitre("Le maire : « Bienvenue à tous ! Place aux créateurs de notre ville ! »", 2.5)
	task.wait(1.5)

	for _, cat in d.Categories do
		local panneau = Ui.Boite(
			Interface.Ecran(),
			UDim2.fromOffset(380, 70 + #cat.Nommes * 34),
			UDim2.new(0, 40, 0.5, -110),
			C.Fond,
			14
		)
		panneau.ZIndex = 72
		panneau.BackgroundTransparency = 0.1
		Ui.Contour(panneau, C.Or, 2)
		Ui.Texte(panneau, "CATÉGORIE", UDim2.new(1, -24, 0, 16), UDim2.fromOffset(12, 10), 12, C.Doux, true).ZIndex =
			73
		Ui.Texte(panneau, cat.Nom, UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 28), 20, C.Or, true).ZIndex = 73
		local lignes = {}
		Cinematique.Placer({ V(-578, T + 8, -9), SCENE + V(4, 6.5, 0) }, 40)
		for i, nom in cat.Nommes do
			local l = Ui.Texte(
				panneau,
				`○ {nom}`,
				UDim2.new(1, -24, 0, 28),
				UDim2.fromOffset(12, 60 + (i - 1) * 34),
				17,
				C.Texte
			)
			l.ZIndex = 73
			lignes[i] = l
			task.wait(0.45)
		end
		sousTitre("« Et la Pépite d'Or est attribuée à… »", 1.8)
		task.wait(2)
		local gagnant = cat.Gagnant
		for i, l in lignes do
			if i == gagnant then
				l.Text = `🏅 {cat.Nommes[i]}`
				l.TextColor3 = C.Or
				l.Font = Enum.Font.GothamBlack
			else
				l.TextTransparency = 0.55
			end
		end
		if gagnant == 1 and racine then
			-- on monte sur scène chercher la Pépite
			racine.Anchored = true
			racine.CFrame = CFrame.lookAt(SCENE + V(6, 7, 0), SCENE + V(30, 7, 0))
			Interface.Confettis()
			geste(humanoide, "cheer")
			Cinematique.Mouvement(
				{ V(-585, T + 8, -6), SCENE + V(6, 6.5, 0) },
				{ V(-592, T + 7.5, -2), SCENE + V(6, 6.8, 0) },
				2.6,
				40,
				32
			)
			sousTitre(`🏅 {d.Pseudo} : « Merci à mes abonnés, je vous aime ! »`, 2.2)
			task.wait(1.4)
			racine.CFrame = CFrame.lookAt(PUBLIC, SCENE + V(0, 3, 0))
			racine.Anchored = false
		else
			if racine then
				Cinematique.Placer(
					{ (racine.CFrame * CFrame.new(2, 1.5, -6)).Position, racine.Position + V(0, 1.5, 0) },
					45
				)
			end
			geste(humanoide, "point")
			sousTitre(`Bravo à {cat.Nommes[gagnant]} ! Tu applaudis.`, 2)
			task.wait(4)
		end
		panneau:Destroy()
		task.wait(0.3)
	end
	Interface.Fondu(true, 0.6)
	task.wait(0.7)
	for _, x in lumieres do
		x.L.Enabled = x.Avant
		x.L.Color = x.Couleur
	end
	Cinematique.Fin()
	Interface.Fondu(false, 0.8)
end

-- ---------------------------------------------------------------- la fin cachée

local function generique(d: any)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 1
	f.ZIndex = 90
	f.Parent = Interface.Ecran()
	fondu(f, true, 1.5)
	task.wait(1.6)
	local lignes: { { T: string, N: number, C: Color3 } } = {
		{ T = "CREATOR LIFE", N = 54, C = C.Rouge },
		{ T = "", N = 20, C = C.Texte },
		{ T = `L'histoire de {d.Pseudo}`, N = 26, C = C.Texte },
		{ T = "", N = 20, C = C.Texte },
		{ T = `{nombre(d.Jours)} jours`, N = 22, C = C.Doux },
		{ T = `{nombre(d.Videos)} vidéos`, N = 22, C = C.Doux },
		{ T = `{nombre(d.Vues)} vues`, N = 22, C = C.Doux },
		{ T = `{nombre(d.Abonnes)} abonnés`, N = 22, C = C.Or },
		{ T = `{d.Succes} succès · {d.Pepites} Pépite(s) d'Or`, N = 22, C = C.Doux },
		{ T = if d.Marque then `La marque « {d.Marque} »` else "", N = 22, C = C.Doux },
		{ T = "", N = 20, C = C.Texte },
		{ T = "Merci à Maman et Papa,", N = 22, C = C.Texte },
		{ T = "à Marco, Inès, Sami et tout le quartier,", N = 22, C = C.Texte },
		{ T = "à Kévin Buzz (oui, lui aussi),", N = 22, C = C.Texte },
		{ T = "et à chaque abonné.", N = 22, C = C.Texte },
		{ T = "", N = 40, C = C.Texte },
		{ T = "Un jeu ELYX Studio", N = 30, C = C.Rouge },
		{ T = "", N = 30, C = C.Texte },
		{ T = "Ta chaîne continue…", N = 24, C = C.Turquoise },
	}
	local bloc = Instance.new("Frame")
	bloc.BackgroundTransparency = 1
	bloc.Size = UDim2.new(1, 0, 0, 0)
	bloc.AutomaticSize = Enum.AutomaticSize.Y
	bloc.Position = UDim2.new(0, 0, 1, 20)
	bloc.ZIndex = 91
	bloc.Parent = f
	local liste = Instance.new("UIListLayout")
	liste.Padding = UDim.new(0, 8)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = bloc
	for i, l in lignes do
		local t = Ui.Texte(
			bloc,
			l[1] :: string,
			UDim2.new(1, 0, 0, (l[2] :: number) + 10),
			UDim2.new(),
			l[2] :: number,
			l[3] :: Color3,
			true
		)
		t.TextXAlignment = Enum.TextXAlignment.Center
		t.LayoutOrder = i
		t.ZIndex = 92
		if i == 1 or i == 17 then
			t.Font = Enum.Font.GothamBlack
		end
	end
	task.wait()
	local hauteur = bloc.AbsoluteSize.Y
	local defilement = TweenService:Create(
		bloc,
		TweenInfo.new(24, Enum.EasingStyle.Linear),
		{ Position = UDim2.new(0, 0, 0.5, -hauteur + 40) }
	)
	defilement:Play()
	defilement.Completed:Wait()
	task.wait(3)
	fondu(f, false, 1.5)
	bloc:Destroy()
	task.wait(1.5)
	f:Destroy()
end

local function retrouvailles(d: any)
	local _, humanoide, racine = perso()
	Cinematique.Debut()
	Interface.Fondu(true, 0.8)
	task.wait(0.9)
	local heureAvant = Lighting.ClockTime
	Lighting.ClockTime = 18.1
	Interface.TexteNoir("10 millions d'abonnés.", 2.4)
	Interface.TexteNoir("Et au bout du chemin, quelqu'un t'attendait.", 2.6)
	local moi = V(596, 0.5, 30)
	if racine then
		racine.Anchored = true
		racine.CFrame = CFrame.lookAt(moi + V(0, 3, 0), V(660, 3, 30))
	end
	local mere = copierPnj("Mere")
	local pere = copierPnj("Pere")
	if mere then
		poser(mere, V(640, 0.5, 26), moi)
	end
	if pere then
		poser(pere, V(640, 0.5, 34), moi)
	end
	-- plan 1 : de dos, face au soleil couchant
	Cinematique.Placer({ V(584, 6, 23), V(650, 4, 30) }, 55)
	Interface.Fondu(false, 1.5)
	task.spawn(function()
		TweenService:Create(Lighting, TweenInfo.new(40, Enum.EasingStyle.Linear), { ClockTime = 18.55 }):Play()
	end)
	Cinematique.Mouvement({ V(584, 6, 23), V(650, 4, 30) }, { V(588, 4.5, 26), V(650, 3.5, 30) }, 4, 55, 45)
	-- les parents arrivent
	local fils = {}
	if mere then
		table.insert(fils, task.spawn(marcher, mere, V(640, 0.5, 26), V(600, 0.5, 28.2), 6))
	end
	if pere then
		table.insert(fils, task.spawn(marcher, pere, V(640, 0.5, 34), V(600, 0.5, 31.8), 6))
	end
	Cinematique.Mouvement({ V(588, 4.5, 26), V(650, 3.5, 30) }, { V(608, 4, 20), V(598, 3.5, 30) }, 6.6, 45, 40)
	if mere then
		poser(mere, V(600, 0.5, 28.2), moi)
	end
	if pere then
		poser(pere, V(600, 0.5, 31.8), moi)
	end
	-- face à face
	Cinematique.Placer({ V(603, 4.2, 22.5), V(597.5, 3.6, 30) }, 38)
	sousTitre("Maman : « On t'a regardé tous les jours. Chaque vidéo. »", 3.4)
	geste(mere and mere:FindFirstChildOfClass("Humanoid"), "wave")
	task.wait(3.6)
	sousTitre("Papa : « Même les ratées. Surtout les ratées. »", 3)
	geste(pere and pere:FindFirstChildOfClass("Humanoid"), "laugh")
	task.wait(3.2)
	Cinematique.Placer({ V(592, 4, 25), V(600, 3.8, 30) }, 35)
	sousTitre("Maman : « Tu as commencé avec zéro abonné… »", 3)
	task.wait(3.2)
	sousTitre("Papa : « …et regarde-toi. On est tellement fiers. »", 3.2)
	geste(humanoide, "cheer")
	task.wait(3.4)
	-- tout le monde se rapproche, la caméra tourne autour
	if mere then
		marcher(mere, V(600, 0.5, 28.2), V(597.6, 0.5, 28.9), 3)
	end
	if pere then
		marcher(pere, V(600, 0.5, 31.8), V(597.6, 0.5, 31.1), 3)
	end
	Interface.Confettis()
	sousTitre(`{d.Pseudo} : « Vous m'avez manqué. »`, 3.4)
	local centre = V(597, 3.5, 30)
	Cinematique.Suivre(8, function(t: number)
		local a = math.rad(200 + t * 16)
		return centre + V(math.cos(a) * 11, 3 + t * 0.4, math.sin(a) * 11), centre
	end)
	-- le soleil se couche, plan large
	Cinematique.Mouvement({ V(590, 7, 14), centre }, { V(560, 22, 2), V(680, 4, 30) }, 5, 45, 60)
	generique(d)
	if mere then
		mere:Destroy()
	end
	if pere then
		pere:Destroy()
	end
	Lighting.ClockTime = heureAvant
	if racine then
		racine.Anchored = false
	end
	Cinematique.Fin()
end

-- ---------------------------------------------------------------- mode photo et carte de profil

local photoActif = false
local FILTRES = {
	{ Nom = "Normal", Saturation = 0, Contraste = 0, Teinte = Color3.new(1, 1, 1), Luminosite = 0 },
	{ Nom = "Noir & blanc", Saturation = -1, Contraste = 0.25, Teinte = Color3.new(1, 1, 1), Luminosite = 0 },
	{ Nom = "Vintage", Saturation = -0.35, Contraste = 0.1, Teinte = Color3.fromRGB(255, 225, 185), Luminosite = 0.02 },
	{ Nom = "Néon", Saturation = 0.6, Contraste = 0.3, Teinte = Color3.fromRGB(235, 200, 255), Luminosite = 0 },
	{
		Nom = "Coucher de soleil",
		Saturation = 0.25,
		Contraste = 0.1,
		Teinte = Color3.fromRGB(255, 200, 160),
		Luminosite = 0.03,
	},
	{ Nom = "Froid", Saturation = -0.1, Contraste = 0.15, Teinte = Color3.fromRGB(190, 215, 255), Luminosite = 0 },
}
local POSES = { "wave", "cheer", "point", "laugh", "dance" }

local function carteProfil(parent: Instance, c: any): Frame
	local carte = Ui.Boite(parent, UDim2.fromOffset(360, 200), UDim2.new(0, 30, 1, -300), C.Fond, 18)
	carte.ZIndex = 72
	carte.BackgroundTransparency = 0.05
	Ui.Contour(carte, C.Rouge, 2)
	local photo = Instance.new("ImageLabel")
	photo.Size = UDim2.fromOffset(96, 96)
	photo.Position = UDim2.fromOffset(16, 16)
	photo.BackgroundColor3 = C.Carte
	photo.ZIndex = 73
	photo.Parent = carte
	Interface.Coins(photo, 48)
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(
				joueur.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size150x150
			)
		end)
		if ok then
			photo.Image = image
		end
	end)
	local function t(texte: string, y: number, taille: number, couleur: Color3, gras: boolean?)
		local l =
			Ui.Texte(carte, texte, UDim2.new(1, -140, 0, taille + 6), UDim2.fromOffset(126, y), taille, couleur, gras)
		l.ZIndex = 73
		l.TextTruncate = Enum.TextTruncate.AtEnd
	end
	local niveau = Niveaux.Pour(etat and etat.Abonnes or 0)
	t(joueur.DisplayName, 16, 22, C.Texte, true)
	t(`Niv. {niveau.Numero} · {niveau.Titre}`, 44, 14, C.Or, true)
	t(`{nombre(etat and etat.Abonnes or 0)} abonnés`, 66, 15, C.Rouge, true)
	t(`{nombre(etat and etat.VuesTotales or 0)} vues`, 88, 14, C.Doux)
	local p = c and c.Profil
	local bas = Ui.Texte(
		carte,
		if p
			then `🏆 {c.NbSucces} succès  ·  🏅 {#c.Pepites} Pépite(s)  ·  🎬 {nombre(p.Videos)} vidéos\nFormat préféré : {p.Format}{if c.Merch
					and c.Merch.Cree
				then `  ·  👕 {c.Merch.Nom}`
				else ""}`
			else "",
		UDim2.new(1, -32, 0, 50),
		UDim2.fromOffset(16, 128),
		13,
		C.Texte
	)
	bas.ZIndex = 73
	local tampon =
		Ui.Texte(carte, "CREATOR LIFE", UDim2.fromOffset(160, 16), UDim2.new(1, -170, 1, -22), 11, C.Doux, true)
	tampon.TextXAlignment = Enum.TextXAlignment.Right
	tampon.ZIndex = 73
	return carte
end

function CarriereClient.ModePhoto()
	if photoActif or Cinematique.Active() then
		return
	end
	local _, humanoide, racine = perso()
	if not racine then
		return
	end
	photoActif = true
	Cinematique.Debut(false)
	local camera = workspace.CurrentCamera
	local cf = camera.CFrame
	local fov = 60
	local filtre = 1
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "FiltrePhoto"
	cc.Parent = Lighting
	local flou = Instance.new("DepthOfFieldEffect")
	flou.Name = "FlouPhoto"
	flou.Enabled = false
	flou.FarIntensity = 0.6
	flou.NearIntensity = 0
	flou.InFocusRadius = 6
	flou.Parent = Lighting
	local ecran = Instance.new("Frame")
	ecran.Size = UDim2.fromScale(1, 1)
	ecran.BackgroundTransparency = 1
	ecran.ZIndex = 70
	ecran.Parent = Interface.Ecran()
	local barre = Ui.Boite(ecran, UDim2.fromOffset(860, 64), UDim2.new(0.5, -430, 1, -84), C.Fond, 16)
	barre.ZIndex = 71
	barre.BackgroundTransparency = 0.1
	local aide = Ui.Texte(
		ecran,
		"ZQSD / WASD : bouger · E / C : monter, descendre · clic droit : tourner · molette : zoom · H : cacher",
		UDim2.new(1, 0, 0, 20),
		UDim2.new(0, 0, 1, -108),
		13,
		C.Texte
	)
	aide.TextXAlignment = Enum.TextXAlignment.Center
	aide.TextStrokeTransparency = 0.5
	aide.ZIndex = 71
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 8)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Parent = barre
	local carte: Frame? = nil
	local fini = false
	local function bouton(texte: string, couleur: Color3?, action: (TextButton) -> ()): TextButton
		local b = Ui.Bouton(barre, texte, UDim2.fromOffset(0, 46), UDim2.new(), couleur or C.Carte, 15)
		b.AutomaticSize = Enum.AutomaticSize.X
		b.ZIndex = 72
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = b
		b.Activated:Connect(function()
			action(b)
		end)
		return b
	end
	local function appliquerFiltre()
		local f = FILTRES[filtre]
		cc.Saturation = f.Saturation
		cc.Contrast = f.Contraste
		cc.TintColor = f.Teinte
		cc.Brightness = f.Luminosite
	end
	bouton(`🎨 {FILTRES[1].Nom}`, nil, function(b)
		filtre = filtre % #FILTRES + 1
		appliquerFiltre()
		b.Text = `🎨 {FILTRES[filtre].Nom}`
	end)
	bouton("🔍 Flou : non", nil, function(b)
		flou.Enabled = not flou.Enabled
		b.Text = if flou.Enabled then "🔍 Flou : oui" else "🔍 Flou : non"
	end)
	local pose = 0
	bouton("🕺 Pose", nil, function()
		pose = pose % #POSES + 1
		if humanoide then
			Anims.ToutArreter(humanoide)
			local piste = Anims.Jouer(humanoide, POSES[pose], POSES[pose] == "dance")
			if piste then
				piste.Priority = Enum.AnimationPriority.Action
			end
		end
	end)
	bouton("🪪 Carte de profil", nil, function()
		if carte then
			carte:Destroy()
			carte = nil
		else
			carte = carteProfil(ecran, etat and etat.Carriere)
		end
	end)
	local function cliche()
		barre.Visible = false
		aide.Visible = false
		task.wait(0.05)
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.ZIndex = 95
		flash.Parent = Interface.Ecran()
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		task.delay(0.55, function()
			flash:Destroy()
		end)
		-- vraie capture d'écran Roblox si possible (galerie des captures)
		local ok = pcall(function()
			local CaptureService = game:GetService("CaptureService") :: any
			CaptureService:CaptureScreenshot(function(contenu: string)
				local polaroid =
					Ui.Boite(ecran, UDim2.fromOffset(250, 190), UDim2.new(1, -280, 1, -320), Color3.new(1, 1, 1), 4)
				polaroid.ZIndex = 80
				polaroid.Rotation = 4
				local img = Instance.new("ImageLabel")
				img.Size = UDim2.new(1, -16, 1, -46)
				img.Position = UDim2.fromOffset(8, 8)
				img.Image = contenu
				img.ZIndex = 81
				img.Parent = polaroid
				local txt = Ui.Texte(
					polaroid,
					`Jour {etat and etat.Jour or 1}`,
					UDim2.new(1, 0, 0, 30),
					UDim2.new(0, 0, 1, -34),
					16,
					Color3.fromRGB(40, 40, 40),
					true
				)
				txt.TextXAlignment = Enum.TextXAlignment.Center
				txt.ZIndex = 81
				task.delay(4, function()
					polaroid:Destroy()
				end)
				pcall(function()
					CaptureService:PromptSaveCapturesToGallery({ contenu }, function() end)
				end)
			end)
		end)
		if not ok then
			Interface.Notifier("📸 Clic ! (fais une capture d'écran pour la garder)", "info")
		end
		task.wait(0.6)
		barre.Visible = true
		aide.Visible = true
	end
	bouton("📸 Photo", C.Rouge, function()
		task.spawn(cliche)
	end)
	bouton("✕", nil, function()
		fini = true
	end)

	local tourne = false
	local connexions = {}
	table.insert(
		connexions,
		UserInputService.InputBegan:Connect(function(input, traite)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				tourne = true
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			elseif traite then
				return
			elseif input.KeyCode == Enum.KeyCode.H then
				barre.Visible = not barre.Visible
				aide.Visible = barre.Visible
			elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.K then
				fini = true
			end
		end)
	)
	table.insert(
		connexions,
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				tourne = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end)
	)
	table.insert(
		connexions,
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseWheel then
				fov = math.clamp(fov - input.Position.Z * 4, 15, 90)
			elseif input.UserInputType == Enum.UserInputType.MouseMovement and tourne then
				local dx, dy = input.Delta.X, input.Delta.Y
				local _, ry, _ = cf:ToOrientation()
				local rx = select(1, cf:ToOrientation())
				rx = math.clamp(rx - math.rad(dy * 0.3), -1.4, 1.4)
				ry -= math.rad(dx * 0.3)
				cf = CFrame.new(cf.Position) * CFrame.fromOrientation(rx, ry, 0)
			elseif input.UserInputType == Enum.UserInputType.Touch then
				local _, ry, _ = cf:ToOrientation()
				local rx = select(1, cf:ToOrientation())
				rx = math.clamp(rx - math.rad(input.Delta.Y * 0.3), -1.4, 1.4)
				ry -= math.rad(input.Delta.X * 0.3)
				cf = CFrame.new(cf.Position) * CFrame.fromOrientation(rx, ry, 0)
			end
		end)
	)
	local function touche(k: Enum.KeyCode): number
		return if UserInputService:IsKeyDown(k) then 1 else 0
	end
	table.insert(
		connexions,
		RunService.RenderStepped:Connect(function(dt: number)
			local avant = touche(Enum.KeyCode.W) + touche(Enum.KeyCode.Z) - touche(Enum.KeyCode.S)
			local cote = touche(Enum.KeyCode.D) - touche(Enum.KeyCode.A) - touche(Enum.KeyCode.Q)
			local haut = touche(Enum.KeyCode.E) - touche(Enum.KeyCode.C)
			local vitesse = 14 * dt
			local pos = cf.Position
				+ cf.LookVector * avant * vitesse
				+ cf.RightVector * cote * vitesse
				+ V(0, haut * vitesse, 0)
			-- la caméra reste près de toi
			local centre = racine.Position
			if (pos - centre).Magnitude > 45 then
				pos = centre + (pos - centre).Unit * 45
			end
			cf = CFrame.new(pos) * cf.Rotation
			camera.CFrame = cf
			camera.FieldOfView = fov
			flou.FocusDistance = (racine.Position - pos).Magnitude
		end)
	)
	while not fini do
		task.wait()
	end
	for _, c in connexions do
		c:Disconnect()
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	if humanoide then
		Anims.ToutArreter(humanoide)
	end
	ecran:Destroy()
	cc:Destroy()
	flou:Destroy()
	Cinematique.Fin()
	photoActif = false
end

-- ---------------------------------------------------------------- branchements

function CarriereClient.Scene(nom: string, d: any): boolean
	if nom == "Succes" then
		toast(`SUCCÈS DÉBLOQUÉ · {d.Total}/33`, d.Emoji, d.Nom, `{d.Texte} · +100 €`, C.Or)
	elseif nom == "Exclusif" then
		toast("OBJET EXCLUSIF", d.Emoji, d.Nom, d.Texte, C.Turquoise)
	elseif nom == "Chapitre" then
		task.spawn(chapitre, d)
	elseif nom == "Recompense" then
		task.spawn(recompense, d)
	elseif nom == "Marque" then
		task.spawn(marque, d)
	elseif nom == "Tele" then
		task.spawn(tele, d)
	elseif nom == "Ceremonie" then
		task.spawn(ceremonie, d)
	elseif nom == "Retrouvailles" then
		task.spawn(retrouvailles, d)
	else
		return false
	end
	return true
end

function CarriereClient.MettreAJour(nouvelEtat: any)
	etat = nouvelEtat
	majBandeau()
end

function CarriereClient.Demarrer()
	creerBandeau()
	UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and input.KeyCode == Enum.KeyCode.K and not photoActif then
			task.spawn(CarriereClient.ModePhoto)
		end
	end)
	-- le bandeau se cache pendant les cinématiques
	task.spawn(function()
		while true do
			task.wait(0.5)
			local b = bandeau
			if b and etat and etat.Carriere and etat.Carriere.Chapitre and etat.IntroVue then
				b.Visible = not Cinematique.Active()
			end
		end
	end)
end

return CarriereClient
