--!strict
-- Les écrans de création : menu de tournage, montage, miniature, titre et fiche de la vidéo publiée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Formats = require(ReplicatedStorage.Shared.Formats)
local Miniature = require(ReplicatedStorage.Shared.Miniature)
local Ui = require(script.Parent.Ui)
local Interface = require(script.Parent.Interface)

local C = Ui.C
local Publication = {}

-- ---------------------------------------------------------------- 1. menu de tournage

export type OptionFormat = { Id: string, Heures: number, Bloque: string?, Tendance: string?, Sujet: boolean }
export type DonneesMenu = {
	Lieu: string,
	NomLieu: string,
	Nouveau: boolean,
	Formats: { OptionFormat },
	Series: { { Id: number, Nom: string, Format: string, Episodes: number, Fideles: number } },
	Sujet: { Nom: string, Mot: string },
	Collab: { Id: string, Nom: string, Niche: string }?,
	Drone: number,
	Inspiration: number,
	Live: { Bloque: string? }?,
	Carriere: {
		Sponsor: { Nom: string, Emoji: string, Formats: { string }, Reste: number }?,
		Merch: string?,
	}?,
}

local function interrupteur(parent: Instance, y: number, texte: string, actif: boolean, auChangement: (boolean) -> ())
	local b = Ui.Bouton(parent, "", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, y), C.Carte, 14)
	b.TextXAlignment = Enum.TextXAlignment.Left
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.Parent = b
	local etat = actif
	local function maj()
		b.Text = (if etat then "☑  " else "☐  ") .. texte
		b.BackgroundColor3 = if etat then Color3.fromRGB(40, 80, 70) else C.Carte
	end
	maj()
	b.Activated:Connect(function()
		etat = not etat
		maj()
		auChangement(etat)
	end)
	return b
end

function Publication.Menu(d: DonneesMenu): any?
	local fin: (any) -> (), attendre: () -> any = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre(`🎬 Tourner une vidéo · {d.NomLieu}`, 820, 540)
	if d.Nouveau then
		Ui.Texte(
			fenetre,
			"📍 Nouveau décor : +0,5 ★",
			UDim2.fromOffset(260, 24),
			UDim2.new(1, -280, 0, 18),
			15,
			C.Or,
			true
		).TextXAlignment =
			Enum.TextXAlignment.Right
	end

	-- à gauche : les formats
	local grille = Instance.new("ScrollingFrame")
	grille.BackgroundTransparency = 1
	grille.BorderSizePixel = 0
	grille.Size = UDim2.new(0, 490, 1, 0)
	grille.ScrollBarThickness = 5
	grille.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grille.CanvasSize = UDim2.new()
	grille.Parent = contenu
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(236, 104)
	g.CellPadding = UDim2.fromOffset(10, 10)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = grille

	-- à droite : le détail et les options
	local droite = Instance.new("Frame")
	droite.BackgroundTransparency = 1
	droite.Size = UDim2.new(0, 280, 1, 0)
	droite.Position = UDim2.new(1, -280, 0, 0)
	droite.Parent = contenu
	local nom = Ui.Texte(droite, "", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 0), 22, C.Texte, true)
	local desc = Ui.Texte(droite, "Choisis un format.", UDim2.new(1, 0, 0, 64), UDim2.fromOffset(0, 32), 14, C.Doux)
	desc.TextYAlignment = Enum.TextYAlignment.Top
	local options = Instance.new("ScrollingFrame")
	options.BorderSizePixel = 0
	options.ScrollBarThickness = 4
	options.CanvasSize = UDim2.new()
	options.AutomaticCanvasSize = Enum.AutomaticSize.Y
	options.BackgroundTransparency = 1
	options.Size = UDim2.new(1, 0, 1, -170)
	options.Position = UDim2.fromOffset(0, 100)
	options.Parent = droite
	local tourner = Ui.Bouton(droite, "Tourner !", UDim2.new(1, 0, 0, 46), UDim2.new(0, 0, 1, -50), C.Rouge, 20)
	tourner.Visible = false
	Ui.Bouton(fenetre, "✕", UDim2.fromOffset(36, 36), UDim2.new(1, -48, 0, 12), C.Carte, 18).Activated
		:Connect(function()
			fin(nil)
		end)

	local choix: any = {
		Format = "",
		Serie = 0,
		NomSerie = 1,
		Sujet = false,
		Collab = false,
		Drone = false,
		Finale = false,
		Sponsor = false,
		Merch = false,
	}
	local cartes: { [string]: TextButton } = {}

	local function afficherOptions(opt: OptionFormat)
		for _, e in options:GetChildren() do
			e:Destroy()
		end
		local format = Formats.Obtenir(opt.Id) :: Formats.Format
		local y = 0
		-- série : on fait défiler les possibilités
		local possibles: { { Serie: number, NomSerie: number, Texte: string, Episodes: number } } = {
			{ Serie = 0, NomSerie = 1, Texte = "Vidéo unique", Episodes = 0 },
		}
		for _, s in d.Series do
			if s.Format == opt.Id then
				table.insert(possibles, {
					Serie = s.Id,
					NomSerie = 1,
					Texte = `Épisode {s.Episodes + 1} de « {s.Nom} » ({s.Fideles} fans)`,
					Episodes = s.Episodes,
				})
			end
		end
		for i, n in format.NomsSeries do
			table.insert(possibles, { Serie = -1, NomSerie = i, Texte = `Nouvelle série : « {n} »`, Episodes = 0 })
		end
		local index = 1
		local boutonSerie = Ui.Bouton(options, "", UDim2.new(1, 0, 0, 52), UDim2.fromOffset(0, y), C.Carte, 13)
		y += 58
		local finale: TextButton? = nil
		local function majSerie()
			local p = possibles[index]
			choix.Serie = p.Serie
			choix.NomSerie = p.NomSerie
			boutonSerie.Text = `📺 {p.Texte}  ⟳`
			if finale then
				finale:Destroy()
				finale = nil
				choix.Finale = false
			end
			if p.Serie > 0 and p.Episodes >= 3 then
				finale = interrupteur(options, 58, "🏁 Épisode final (vues ×1,5)", false, function(v)
					choix.Finale = v
				end)
			end
		end
		boutonSerie.Activated:Connect(function()
			index = index % #possibles + 1
			majSerie()
		end)
		majSerie()
		y += 46
		if opt.Sujet then
			choix.Sujet = false
			interrupteur(options, y, `#️⃣ Parler de « {d.Sujet.Nom} »`, false, function(v)
				choix.Sujet = v
			end)
			y += 46
		else
			choix.Sujet = false
		end
		if d.Collab then
			local c = d.Collab
			local reduit = if c.Niche == opt.Id then "" else " (bonus réduit)"
			choix.Collab = true
			interrupteur(options, y, `🤝 Avec {c.Nom}{reduit}`, true, function(v)
				choix.Collab = v
			end)
			y += 46
		end
		if d.Drone > 0 then
			choix.Drone = true
			interrupteur(options, y, "🚁 Plans au drone", true, function(v)
				choix.Drone = v
			end)
			y += 46
		end
		local carriere = d.Carriere
		local sponsor = carriere and carriere.Sponsor
		if sponsor then
			local va = table.find(sponsor.Formats, opt.Id) ~= nil
			choix.Sponsor = va
			interrupteur(
				options,
				y,
				`{sponsor.Emoji} Placement {sponsor.Nom}{if va then "" else " (forcé ici)"} · reste {sponsor.Reste}`,
				va,
				function(v)
					choix.Sponsor = v
				end
			)
			y += 46
		else
			choix.Sponsor = false
		end
		if carriere and carriere.Merch then
			choix.Merch = false
			interrupteur(options, y, `👕 Porter et montrer « {carriere.Merch} »`, false, function(v)
				choix.Merch = v
			end)
			y += 46
		end
		if d.Inspiration > 0 then
			Ui.Texte(
				options,
				`💡 Inspiration en réserve : {d.Inspiration} (bonus d'étoiles)`,
				UDim2.new(1, 0, 0, 30),
				UDim2.fromOffset(0, y),
				13,
				C.Or
			)
		end
	end

	for i, opt in d.Formats do
		local f = Formats.Obtenir(opt.Id)
		if not f then
			continue
		end
		local carte = Ui.Bouton(grille, "", UDim2.new(), UDim2.new(), C.Carte)
		carte.LayoutOrder = if opt.Bloque then 100 + i else i
		cartes[opt.Id] = carte
		Ui.Texte(carte, `{f.Emoji}  {f.Nom}`, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(10, 8), 18, C.Texte, true)
		local energie = if f.Energie < 0 then `+{-f.Energie} ⚡` else `-{f.Energie} ⚡`
		local cout = if f.Cout > 0 then ` · {f.Cout} €` else ""
		Ui.Texte(
			carte,
			`{Ui.Nombre(opt.Heures)} h · {energie}{cout}`,
			UDim2.new(1, -16, 0, 20),
			UDim2.fromOffset(10, 36),
			14,
			C.Doux
		)
		local badge = ""
		if opt.Bloque then
			badge = `🔒 {opt.Bloque}`
		elseif opt.Tendance == "hausse" then
			badge = "📈 En tendance"
		elseif opt.Tendance == "baisse" then
			badge = "📉 En baisse"
		end
		if opt.Sujet and not opt.Bloque then
			badge ..= (if badge ~= "" then " · " else "") .. `#{d.Sujet.Mot}`
		end
		local couleurBadge = if opt.Bloque
			then C.Doux
			elseif opt.Tendance == "hausse" then C.Turquoise
			elseif opt.Tendance == "baisse" then C.Orange
			else C.Or
		Ui.Texte(carte, badge, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 64), 13, couleurBadge, true)
		if opt.Bloque then
			carte.BackgroundTransparency = 0.5
		end
		carte.Activated:Connect(function()
			for id, autre in cartes do
				Ui.Contour(autre, if id == opt.Id then C.Rouge else C.Carte, if id == opt.Id then 3 else 0)
			end
			choix.Format = opt.Id
			nom.Text = `{f.Emoji} {f.Nom}`
			desc.Text = f.Description
			tourner.Visible = opt.Bloque == nil
			if opt.Bloque then
				for _, e in options:GetChildren() do
					e:Destroy()
				end
				Ui.Texte(
					options,
					`🔒 {opt.Bloque}`,
					UDim2.new(1, 0, 0, 30),
					UDim2.fromOffset(0, 0),
					16,
					C.Orange,
					true
				)
			else
				afficherOptions(opt)
			end
		end)
	end

	tourner.Activated:Connect(function()
		if choix.Format ~= "" then
			fin(choix)
		end
	end)

	-- le live (au bureau seulement)
	local live = d.Live
	if live then
		local bLive = Ui.Bouton(fenetre, "🔴 Live", UDim2.fromOffset(100, 36), UDim2.new(1, -158, 0, 12), C.Rouge, 16)
		bLive.Activated:Connect(function()
			for _, c in cartes do
				Ui.Contour(c, C.Carte, 0)
			end
			tourner.Visible = false
			nom.Text = "🔴 Lancer un live"
			desc.Text =
				"Réponds au chat, lis les dons, lance un sondage, bannis les trolls. Un créateur ami peut lancer un raid ! Un live par jour, 15 ⚡ par heure."
			for _, e in options:GetChildren() do
				e:Destroy()
			end
			if live.Bloque then
				Ui.Texte(
					options,
					`🔒 {live.Bloque}`,
					UDim2.new(1, 0, 0, 30),
					UDim2.fromOffset(0, 0),
					16,
					C.Orange,
					true
				)
				return
			end
			for h = 1, 3 do
				Ui.Bouton(
					options,
					`{h} h de live · -{h * 15} ⚡`,
					UDim2.new(1, 0, 0, 48),
					UDim2.fromOffset(0, (h - 1) * 56),
					C.Carte,
					16
				).Activated
					:Connect(function()
						fin({ Live = h })
					end)
			end
		end)
	end
	local resultat = attendre()
	fenetre:Destroy()
	return resultat
end

-- ---------------------------------------------------------------- 2. montage

type Rush = { Emoji: string, Texte: string, Bon: boolean, Accroche: number }

local BONS: { Rush } = {
	{ Emoji = "🎬", Texte = "Prise nette", Bon = true, Accroche = 0.3 },
	{ Emoji = "🎬", Texte = "Bonne explication", Bon = true, Accroche = 0.3 },
	{ Emoji = "😂", Texte = "Moment drôle", Bon = true, Accroche = 0.7 },
	{ Emoji = "🎬", Texte = "Plan de coupe", Bon = true, Accroche = 0.2 },
	{ Emoji = "👍", Texte = "Conclusion propre", Bon = true, Accroche = 0.1 },
}
local MAUVAIS: { Rush } = {
	{ Emoji = "🗣", Texte = "« Euh… euh… »", Bon = false, Accroche = 0 },
	{ Emoji = "😶", Texte = "Blanc de 6 s", Bon = false, Accroche = 0 },
	{ Emoji = "🌫", Texte = "Image floue", Bon = false, Accroche = 0 },
	{ Emoji = "🔇", Texte = "Son coupé", Bon = false, Accroche = 0 },
	{ Emoji = "🙈", Texte = "Caméra tombée", Bon = false, Accroche = 0 },
}
local FORT: Rush = { Emoji = "💥", Texte = "MOMENT FORT", Bon = true, Accroche = 1 }

-- Renvoie le score du montage (0 à 1), la musique choisie et si on garde le bêtisier
-- Léa, la monteuse (lot 4), peut s'occuper du montage
function Publication.ConfierMontage(): boolean
	local fin: (any) -> (), attendre: () -> any = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre("🎞 Léa, ta monteuse", 520, 220)
	Ui.Texte(
		contenu,
		"« Je m'occupe du montage ? Ça te fait gagner du temps, et ce sera propre (85 %). »",
		UDim2.new(1, 0, 0, 60),
		UDim2.new(),
		16,
		C.Doux
	).TextWrapped =
		true
	local oui =
		Ui.Bouton(contenu, "Oui, merci Léa !", UDim2.new(0.5, -6, 0, 48), UDim2.fromOffset(0, 80), C.Violet, 16)
	local non =
		Ui.Bouton(contenu, "Je monte moi-même", UDim2.new(0.5, -6, 0, 48), UDim2.new(0.5, 6, 0, 80), C.Carte, 16)
	oui.Activated:Connect(function()
		fin(true)
	end)
	non.Activated:Connect(function()
		fin(false)
	end)
	local r = attendre() == true
	fenetre:Destroy()
	return r
end

function Publication.Montage(
	formatId: string,
	scoreTournage: number,
	gammeOrdi: number
): (number, string, boolean, string)
	local format = Formats.Obtenir(formatId) :: Formats.Format
	local fin, attendre = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre("✂ Montage · coupe les mauvaises prises", 860, 440)
	local consigne = Ui.Texte(
		contenu,
		"Clique les rushs ratés pour les couper. Garde le reste.",
		UDim2.new(1, -120, 0, 24),
		UDim2.fromOffset(0, 0),
		16,
		C.Doux
	)
	local chrono = Ui.Texte(contenu, "", UDim2.fromOffset(110, 24), UDim2.new(1, -110, 0, 0), 20, C.Or, true)
	chrono.TextXAlignment = Enum.TextXAlignment.Right
	chrono.Font = Enum.Font.Code

	-- les rushs : plus le tournage était bon, plus il y a de bonnes prises
	local nMauvais = math.clamp(math.floor((1 - scoreTournage) * 5 + 0.5), 1, 5)
	local rushs: { Rush } = {}
	if scoreTournage >= 0.3 then
		table.insert(rushs, FORT)
	end
	local bons = table.clone(BONS)
	while #rushs < 7 - nMauvais do
		table.insert(rushs, table.remove(bons, math.random(1, #bons)) :: Rush)
	end
	local mauvais = table.clone(MAUVAIS)
	for _ = 1, nMauvais do
		table.insert(rushs, table.remove(mauvais, math.random(1, #mauvais)) :: Rush)
	end
	for i = #rushs, 2, -1 do
		local j = math.random(1, i)
		rushs[i], rushs[j] = rushs[j], rushs[i]
	end

	local frise = Ui.Boite(contenu, UDim2.new(1, 0, 0, 150), UDim2.fromOffset(0, 40), Color3.fromRGB(20, 17, 40), 12)
	local coupes: { boolean } = {}
	local cartes: { TextButton } = {}
	local largeur = 104
	for i, r in rushs do
		coupes[i] = false
		local carte = Ui.Bouton(
			frise,
			"",
			UDim2.fromOffset(largeur, 120),
			UDim2.fromOffset(12 + (i - 1) * (largeur + 9), 15),
			C.Carte
		)
		Ui.Texte(carte, r.Emoji, UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 34).TextXAlignment =
			Enum.TextXAlignment.Center
		local t = Ui.Texte(carte, r.Texte, UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 64), 13, C.Texte, true)
		t.TextXAlignment = Enum.TextXAlignment.Center
		local croix = Ui.Texte(carte, "✂", UDim2.fromScale(1, 1), UDim2.new(), 60, C.Rouge, true)
		croix.TextXAlignment = Enum.TextXAlignment.Center
		croix.Visible = false
		cartes[i] = carte
		carte.Activated:Connect(function()
			coupes[i] = not coupes[i]
			croix.Visible = coupes[i]
			carte.BackgroundTransparency = if coupes[i] then 0.6 else 0
		end)
	end
	local valider =
		Ui.Bouton(contenu, "Coupes terminées ✓", UDim2.fromOffset(240, 44), UDim2.new(1, -240, 1, -48), C.Rouge, 17)
	valider.Activated:Connect(function()
		fin(true)
	end)

	-- un meilleur ordinateur laisse plus de temps
	local duree = 14 + gammeOrdi * 3
	local debut = os.clock()
	local connexion = RunService.RenderStepped:Connect(function()
		local reste = duree - (os.clock() - debut)
		chrono.Text = string.format("%02d s", math.max(0, math.ceil(reste)))
		if reste <= 0 then
			fin(true)
		end
	end)
	attendre()
	connexion:Disconnect()
	valider:Destroy()
	chrono.Text = ""
	local justes = 0
	for i, r in rushs do
		local bonneDecision = (r.Bon and not coupes[i]) or (not r.Bon and coupes[i])
		if bonneDecision then
			justes += 1
		end
		cartes[i].Active = false
		Ui.Contour(cartes[i], if bonneDecision then C.Turquoise else C.Rouge, 3)
	end
	task.wait(1.2)

	-- l'accroche : quel rush mettre en tout premier ?
	consigne.Text = "Choisis l'accroche : le rush qui ouvre la vidéo et retient les gens."
	local finA, attendreA = Ui.Attendre()
	for i, r in rushs do
		if not coupes[i] then
			cartes[i].Active = true
			Ui.Contour(cartes[i], C.Or, 2)
			cartes[i].Activated:Connect(function()
				finA(r.Accroche)
			end)
		else
			cartes[i].Visible = false
		end
	end
	local accroche: number = attendreA()

	-- la musique
	for _, e in contenu:GetChildren() do
		if e ~= consigne then
			e:Destroy()
		end
	end
	consigne.Text = `La musique de fond pour un(e) {format.Nom} ?`
	local finM, attendreM = Ui.Attendre()
	for i, m in Formats.Musiques do
		local emoji = ({ chill = "🌊", epique = "⚔", drole = "🤪", aucune = "🔇" } :: { [string]: string })[m.Id]
			or "🎵"
		Ui.Bouton(
			contenu,
			`{emoji}  {m.Nom}`,
			UDim2.fromOffset(190, 70),
			UDim2.fromOffset((i - 1) * 205, 60),
			C.Carte,
			18
		).Activated
			:Connect(function()
				finM(m.Id)
			end)
	end
	local musique: string = attendreM()

	-- le rythme des coupes (idée 35)
	for _, e in contenu:GetChildren() do
		if e ~= consigne then
			e:Destroy()
		end
	end
	consigne.Text = `Quel rythme pour ce(tte) {format.Nom} ?`
	local finR, attendreR = Ui.Attendre()
	for i, r in Formats.Rythmes do
		local b = Ui.Bouton(contenu, "", UDim2.fromOffset(265, 110), UDim2.fromOffset((i - 1) * 280, 50), C.Carte, 18)
		Ui.Texte(b, `{r.Emoji}  {r.Nom}`, UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 12), 20, C.Texte, true)
		Ui.Texte(b, r.Texte, UDim2.new(1, -20, 0, 50), UDim2.fromOffset(10, 48), 14, C.Doux, true).TextWrapped = true
		b.Activated:Connect(function()
			finR(r.Id)
		end)
	end
	local rythme: string = attendreR()

	-- aperçu de la courbe de rétention : où les gens décrochent
	local scoreMontage = math.clamp(0.7 * (justes / #rushs) + 0.3 * accroche, 0, 1)
	local musiqueOk = musique == format.Musique
	local retention =
		Formats.Retention(format.Id, scoreMontage * (if musiqueOk then 1 else 0.75), rythme, musiqueOk, scoreTournage)
	for _, e in contenu:GetChildren() do
		if e ~= consigne then
			e:Destroy()
		end
	end
	consigne.Text = `📈 Aperçu de la rétention : les gens regardent {math.floor(retention * 100)} % de ta vidéo`
	local graphe = Ui.Boite(contenu, UDim2.new(1, 0, 0, 190), UDim2.fromOffset(0, 36), Color3.fromRGB(20, 17, 40), 12)
	local pts = Formats.Courbe(retention)
	local largeurG = 780
	for i, v in pts do
		local barre = Instance.new("Frame")
		barre.BorderSizePixel = 0
		barre.AnchorPoint = Vector2.new(0, 1)
		barre.BackgroundColor3 = if v >= 0.5 then C.Turquoise elseif v >= 0.25 then C.Or else C.Rouge
		barre.Size = UDim2.fromOffset(largeurG / #pts - 10, 0)
		barre.Position = UDim2.fromOffset(24 + (i - 1) * largeurG / #pts, 170)
		barre.Parent = graphe
		Interface.Coins(barre, 4)
		TweenService:Create(
			barre,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.06),
			{ Size = UDim2.fromOffset(largeurG / #pts - 10, math.max(4, v * 140)) }
		):Play()
	end
	local conseils: { string } = {}
	local ideal = Formats.RythmeIdeal[format.Id]
	if rythme ~= ideal then
		local r = nil
		for _, x in Formats.Rythmes do
			if x.Id == ideal then
				r = x
			end
		end
		table.insert(conseils, `Rythme : le public des {format.Nom} préfère « {if r then r.Nom else ideal} »`)
	else
		table.insert(conseils, "Rythme parfait pour le format ✓")
	end
	if accroche < 0.6 then
		table.insert(conseils, "L'accroche est faible : beaucoup partent dans les 10 premières secondes")
	end
	if not musiqueOk then
		table.insert(conseils, "La musique ne colle pas au format")
	end
	Ui.Texte(contenu, table.concat(conseils, "   ·   "), UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 236), 14, C.Doux).TextWrapped =
		true
	task.wait(2.6)

	-- le bêtisier
	for _, e in contenu:GetChildren() do
		if e ~= consigne then
			e:Destroy()
		end
	end
	consigne.Text = "🤣 Tu as un fou rire en boîte. Tu le mets en bêtisier à la fin ?"
	Ui.Texte(
		contenu,
		"Les gens adorent les ratés… Une vidéo ratée avec bêtisier a plus de chances de devenir un mème.",
		UDim2.new(1, 0, 0, 40),
		UDim2.fromOffset(0, 30),
		14,
		C.Doux
	)
	local finB, attendreB = Ui.Attendre()
	Ui.Bouton(contenu, "Oui, garde le bêtisier", UDim2.fromOffset(260, 56), UDim2.fromOffset(0, 90), C.Violet, 17).Activated
		:Connect(function()
			finB(true)
		end)
	Ui.Bouton(contenu, "Non, reste pro", UDim2.fromOffset(260, 56), UDim2.fromOffset(280, 90), C.Carte, 17).Activated
		:Connect(function()
			finB(false)
		end)
	local betisier: boolean = attendreB()
	fenetre:Destroy()
	return scoreMontage, musique, betisier, rythme
end

-- ---------------------------------------------------------------- 3. miniature

function Publication.Miniature(formatId: string, avecDrone: boolean, jour: number?): any
	local format = Formats.Obtenir(formatId) :: Formats.Format
	local fin, attendre = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre("🖼 Miniature · donne envie de cliquer", 900, 520)
	local choix = Miniature.ParDefaut()
	local versionA: Miniature.Choix? = nil

	-- l'aperçu
	local apercu = Ui.Boite(contenu, UDim2.fromOffset(400, 225), UDim2.fromOffset(0, 0), C.Carte, 8)
	apercu.ClipsDescendants = true
	local visage = Ui.Texte(apercu, "", UDim2.fromOffset(200, 200), UDim2.fromOffset(196, 20), 150)
	visage.TextXAlignment = Enum.TextXAlignment.Center
	local mot = Ui.Texte(apercu, "", UDim2.fromOffset(230, 120), UDim2.fromOffset(14, 50), 40, C.Texte, true)
	mot.Font = Enum.Font.GothamBlack
	mot.TextStrokeTransparency = 0
	mot.TextScaled = true
	local accessoire = Ui.Texte(apercu, "", UDim2.fromOffset(90, 90), UDim2.fromOffset(200, 110), 70, C.Rouge, true)
	accessoire.TextXAlignment = Enum.TextXAlignment.Center
	local logo = Ui.Texte(apercu, format.Emoji, UDim2.fromOffset(40, 40), UDim2.fromOffset(8, 6), 28)
	logo.TextXAlignment = Enum.TextXAlignment.Center
	local duree = Ui.Boite(apercu, UDim2.fromOffset(52, 22), UDim2.new(1, -60, 1, -30), Color3.new(0, 0, 0), 4)
	Ui.Texte(duree, "12:34", UDim2.fromScale(1, 1), UDim2.new(), 13, C.Texte, true).TextXAlignment =
		Enum.TextXAlignment.Center

	local jauge = Ui.Boite(contenu, UDim2.fromOffset(400, 14), UDim2.fromOffset(0, 270), C.Carte, 7)
	local remplissage = Ui.Boite(jauge, UDim2.fromScale(0.3, 1), UDim2.new(), C.Turquoise, 7)
	local ctrTexte = Ui.Texte(contenu, "", UDim2.fromOffset(400, 26), UDim2.fromOffset(0, 238), 17, C.Texte, true)
	local conseils = Ui.Texte(contenu, "", UDim2.fromOffset(400, 120), UDim2.fromOffset(0, 294), 14, C.Doux)
	conseils.TextYAlignment = Enum.TextYAlignment.Top

	local function maj()
		local fond = Miniature.Trouver(Miniature.Fonds, choix.Fond)
		apercu.BackgroundColor3 = fond and fond.Couleur or C.Carte
		local v = Miniature.Trouver(Miniature.Visages, choix.Visage)
		visage.Text = if v and v.Id ~= "aucun" then v.Emoji else ""
		mot.Text = if choix.Texte > 0 then format.Mots[choix.Texte] else ""
		local couleur = Miniature.Trouver(Miniature.Couleurs, choix.Couleur)
		mot.TextColor3 = couleur and couleur.Couleur or C.Texte
		mot.TextStrokeColor3 = if choix.Couleur == "noir" then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		local a = Miniature.Trouver(Miniature.Accessoires, choix.Accessoire)
		accessoire.Text = a and a.Emoji or ""
		local ctr, liste = Miniature.Calculer(formatId, choix, jour)
		ctrTexte.Text = `{if versionA then "Version B · " else ""}Taux de clic estimé : {Ui.Nombre(ctr)} %`
		remplissage.Size = UDim2.fromScale(math.clamp(ctr / 13, 0.05, 1), 1)
		remplissage.BackgroundColor3 = if ctr >= 8 then C.Turquoise elseif ctr >= 5 then C.Or else C.Rouge
		conseils.Text = table.concat(liste, "\n")
	end

	-- les options, à droite
	local x0 = 430
	local y = 0
	local function rangee(titre: string, elements: { { Id: any, Texte: string, Couleur: Color3? } }, cle: string)
		Ui.Texte(contenu, titre, UDim2.fromOffset(400, 20), UDim2.fromOffset(x0, y), 14, C.Doux, true)
		y += 22
		local boutons: { TextButton } = {}
		local largeur = math.min(86, math.floor((420 - (#elements - 1) * 6) / #elements))
		for i, e in elements do
			local b = Ui.Bouton(
				contenu,
				e.Texte,
				UDim2.fromOffset(largeur, 40),
				UDim2.fromOffset(x0 + (i - 1) * (largeur + 6), y),
				e.Couleur or C.Carte,
				15
			)
			if e.Couleur then
				b.TextColor3 = if e.Couleur.R + e.Couleur.G + e.Couleur.B > 1.8 then Color3.new(0, 0, 0) else C.Texte
			end
			boutons[i] = b
			b.Activated:Connect(function()
				(choix :: any)[cle] = e.Id
				for j, autre in boutons do
					Ui.Contour(autre, C.Texte, if j == i then 3 else 0)
				end
				maj()
			end)
			if (choix :: any)[cle] == e.Id then
				Ui.Contour(b, C.Texte, 3)
			end
		end
		y += 52
	end
	local fonds = {}
	for _, f in Miniature.Fonds do
		if not f.Drone or avecDrone then
			table.insert(fonds, { Id = f.Id, Texte = f.Nom, Couleur = f.Couleur })
		end
	end
	rangee("Fond", fonds, "Fond")
	local visages = {}
	for _, v in Miniature.Visages do
		table.insert(visages, { Id = v.Id, Texte = v.Emoji })
	end
	rangee("Ton expression", visages, "Visage")
	local mots = { { Id = 0, Texte = "Aucun" } }
	for i, m in format.Mots do
		if m ~= "" then
			table.insert(mots, { Id = i, Texte = m })
		end
	end
	rangee("Texte", mots, "Texte")
	local accessoires = {}
	for _, a in Miniature.Accessoires do
		table.insert(accessoires, { Id = a.Id, Texte = if a.Emoji ~= "" then a.Emoji .. " " .. a.Nom else a.Nom })
	end
	rangee("Accessoire", accessoires, "Accessoire")
	local couleurs = {}
	for _, c in Miniature.Couleurs do
		table.insert(couleurs, { Id = c.Id, Texte = c.Nom, Couleur = c.Couleur })
	end
	rangee("Couleur du texte", couleurs, "Couleur")
	if jour then
		local f = Miniature.Trouver(Miniature.Fonds, Miniature.FondDuJour(jour))
		Ui.Texte(
			contenu,
			`🎨 Tendance du jour : fond « {if f then f.Nom else "?"} »`,
			UDim2.fromOffset(400, 20),
			UDim2.fromOffset(x0, y),
			14,
			C.Or,
			true
		)
	end

	-- test A/B : on fait une 2e version, le public choisit (idée 28)
	local boutonAB = Ui.Bouton(
		contenu,
		"🧪 Tester une version B",
		UDim2.fromOffset(240, 44),
		UDim2.new(1, -510, 1, -48),
		C.Violet,
		16
	)
	boutonAB.Activated:Connect(function()
		if versionA then
			choix = versionA
			versionA = nil
			boutonAB.Text = "🧪 Tester une version B"
		else
			versionA = table.clone(choix)
			boutonAB.Text = "↩ Garder seulement la A"
		end
		maj()
	end)
	Ui.Bouton(contenu, "Valider la miniature ✓", UDim2.fromOffset(260, 44), UDim2.new(1, -260, 1, -48), C.Rouge, 17).Activated
		:Connect(function()
			fin(true)
		end)
	maj()
	attendre()
	fenetre:Destroy()
	if versionA then
		local res: any = table.clone(versionA)
		res.B = choix
		return res
	end
	return choix
end

-- ---------------------------------------------------------------- 4. titre

-- Mise en ligne maintenant ou programmée à une meilleure heure (idée 27). Renvoie l'heure choisie (nil : maintenant).
function Publication.Programmer(formatId: string, heureFin: number): number?
	local maintenant = math.floor(heureFin % 24 + 0.5)
	if heureFin >= 24 or maintenant >= 23 then
		return nil
	end
	-- les meilleurs créneaux à venir aujourd'hui
	local options: { { H: number, M: number, Nom: string } } = {}
	local meilleure = { H = maintenant, M = (Formats.MultHeure(formatId, heureFin % 24)), Nom = "" }
	for h = maintenant + 1, 23 do
		local m, nom = Formats.MultHeure(formatId, h)
		if m > meilleure.M + 0.04 then
			meilleure = { H = h, M = m, Nom = nom }
		end
	end
	if meilleure.H == maintenant then
		return nil -- c'est déjà le bon moment
	end
	table.insert(options, meilleure)
	local fin, attendre = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre("🕒 Quand la mettre en ligne ?", 640, 250)
	local mNow, nomNow = Formats.MultHeure(formatId, heureFin % 24)
	Ui.Texte(
		contenu,
		"Ton public n'est pas devant son écran à toute heure. Programmer ne te coûte rien.",
		UDim2.new(1, 0, 0, 24),
		UDim2.fromOffset(0, 0),
		15,
		C.Doux
	)
	local function choix(texte: string, sous: string, x: number, couleur: Color3, valeur: number?)
		local b = Ui.Bouton(contenu, "", UDim2.fromOffset(290, 110), UDim2.fromOffset(x, 40), couleur, 18)
		Ui.Texte(b, texte, UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 16), 20, C.Texte, true)
		Ui.Texte(b, sous, UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 56), 15, C.Texte).TextWrapped = true
		b.Activated:Connect(function()
			fin(valeur or 0)
		end)
	end
	choix(`▶ Maintenant ({maintenant} h)`, `{nomNow} · vues ×{string.format("%.2f", mNow)}`, 0, C.Carte, nil)
	choix(
		`📅 Programmer à {meilleure.H} h`,
		`{meilleure.Nom} · vues ×{string.format("%.2f", meilleure.M)}`,
		305,
		C.Violet,
		meilleure.H
	)
	local h: number = attendre()
	fenetre:Destroy()
	return if h > 0 then h else nil
end

function Publication.Titre(titres: { [string]: string }): string
	local fin, attendre = Ui.Attendre()
	local fenetre, contenu = Ui.Fenetre("✏ Le titre de ta vidéo", 760, 420)
	Ui.Texte(
		contenu,
		"Un titre honnête fidélise. Un titre putaclic attire… puis déçoit.",
		UDim2.new(1, 0, 0, 22),
		UDim2.new(),
		15,
		C.Doux
	)
	local infos: { { any } } = {
		{ "honnete", "😇 Honnête", "Abonnés +15 % · confiance du public +2", C.Turquoise },
		{ "accrocheur", "👀 Accrocheur", "Vues +25 %", C.Or },
		{ "putaclic", "⚠ Putaclic", "Vues +60 % · abonnés -40 % · pouces rouges · confiance -5", C.Rouge },
	}
	for i, info in infos do
		local carte = Ui.Bouton(contenu, "", UDim2.new(1, 0, 0, 96), UDim2.fromOffset(0, 32 + (i - 1) * 106), C.Carte)
		Ui.Contour(carte, info[4] :: Color3, 2)
		Ui.Texte(
			carte,
			`« {titres[info[1] :: string] or ""} »`,
			UDim2.new(1, -24, 0, 48),
			UDim2.fromOffset(12, 8),
			18,
			C.Texte,
			true
		)
		Ui.Texte(
			carte,
			`{info[2]} · {info[3]}`,
			UDim2.new(1, -24, 0, 26),
			UDim2.fromOffset(12, 60),
			14,
			info[4] :: Color3,
			true
		)
		carte.Activated:Connect(function()
			fin(info[1] :: string)
		end)
	end
	local ton = attendre()
	fenetre:Destroy()
	return ton
end

-- ---------------------------------------------------------------- 5. fiche de la vidéo publiée

function Publication.Fiche(r: any)
	local fenetre, contenu = Ui.Fenetre("✅ Vidéo publiée !", 620, 470, 58)
	local format = Formats.Obtenir(r.Format)
	Ui.Texte(contenu, `« {r.Titre} »`, UDim2.new(1, 0, 0, 50), UDim2.new(), 19, C.Texte, true)
	local tons = Formats.Tons[r.Ton]
	Ui.Texte(
		contenu,
		`{if format then format.Emoji .. " " .. format.Nom else ""} · <font color="#FFC845">{Ui.Etoiles(r.Etoiles)}</font> ({Ui.Nombre(
			r.Etoiles
		)}) · {Ui.Nombre(r.CTR)} % de clics · titre {if tons then tons.Nom:lower() else ""}`,
		UDim2.new(1, 0, 0, 24),
		UDim2.fromOffset(0, 54),
		16,
		C.Doux
	)
	local liste = Ui.Liste(contenu, UDim2.new(1, 0, 1, -170), UDim2.fromOffset(0, 88), 4)
	for i, l in r.Lignes do
		local t = Ui.Texte(liste, l, UDim2.new(1, -10, 0, 22), UDim2.new(), 15)
		t.LayoutOrder = i
	end
	Ui.Texte(
		contenu,
		`Confiance du public : {r.Confiance} / 100`,
		UDim2.new(1, 0, 0, 20),
		UDim2.new(0, 0, 1, -76),
		14,
		C.Doux
	)
	local barre = Ui.Boite(contenu, UDim2.new(1, 0, 0, 10), UDim2.new(0, 0, 1, -54), C.Carte, 5)
	Ui.Boite(
		barre,
		UDim2.fromScale(r.Confiance / 100, 1),
		UDim2.new(),
		if r.Confiance >= 50 then C.Turquoise else C.Orange,
		5
	)
	local ok = Ui.Bouton(
		contenu,
		"Les vues arrivent cette nuit 🌙",
		UDim2.new(1, 0, 0, 36),
		UDim2.new(0, 0, 1, -36),
		C.Rouge,
		16
	)
	local fini = false
	ok.Activated:Connect(function()
		fini = true
	end)
	local debut = os.clock()
	while not fini and os.clock() - debut < 14 do
		task.wait(0.1)
	end
	fenetre:Destroy()
	Interface.Notifier(`Vidéo en ligne. Le téléphone (touche P) montre tes stats.`, "video")
end

return Publication
