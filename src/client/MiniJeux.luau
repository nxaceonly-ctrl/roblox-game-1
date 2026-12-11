--!strict
-- Les mini-jeux (tournage, borne d'arcade, basket). Chacun dure un temps fixe et renvoie un score de 0 à 1.
-- Ils se jouent dans une « zone » (Frame) fournie par l'appelant : le viseur de la caméra, l'écran de la borne…

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Interface = require(script.Parent.Interface)

local C = Interface.Couleurs

export type Contexte = {
	Zone: Frame, -- où dessiner le jeu
	Facilite: number, -- 0 à 1 (meilleur matériel = plus facile)
	Duree: number,
	Aide: (texte: string) -> (),
	Compteur: (texte: string) -> (),
	Chrono: (reste: number) -> (),
}

local MiniJeux = {}

MiniJeux.Noms = {
	bulles = "Bonnes idées",
	chat = "Réponds au chat",
	cadrage = "Reste dans le cadre",
	memoire = "Mémoire du script",
	esquive = "Esquive le lag",
	rythme = "Rythme",
	timing = "Le bon moment",
	caisse = "Rends la monnaie",
	commandes = "Retiens la commande",
}

-- ---------------------------------------------------------------- outils

local function bouton(parent: Instance, texte: string, couleur: Color3, taille: UDim2, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = pos
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = couleur
	b.Text = texte
	b.TextColor3 = C.Texte
	b.Font = Enum.Font.GothamBold
	b.TextSize = 17
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.ZIndex = 33
	b.Parent = parent
	Interface.Coins(b, 14)
	return b
end

local function boite(parent: Instance, couleur: Color3, taille: UDim2, pos: UDim2, rayon: number?): Frame
	local f = Instance.new("Frame")
	f.Size = taille
	f.Position = pos
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = couleur
	f.BorderSizePixel = 0
	f.ZIndex = 32
	f.Parent = parent
	if rayon then
		Interface.Coins(f, rayon)
	end
	return f
end

-- position de la souris (ou du doigt) en fraction de la zone
local function souris(zone: Frame): Vector2
	local m = UserInputService:GetMouseLocation()
	local p = zone.AbsolutePosition
	local t = zone.AbsoluteSize
	-- GetMouseLocation compte la barre du haut, AbsolutePosition non (ScreenGui en IgnoreGuiInset)
	return Vector2.new(math.clamp((m.X - p.X) / t.X, 0, 1), math.clamp((m.Y - p.Y) / t.Y, 0, 1))
end

local function boucle(ctx: Contexte, pas: (t: number, dt: number) -> ())
	local debut = os.clock()
	local fini = false
	local connexion = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - debut
		ctx.Chrono(math.max(0, ctx.Duree - t))
		if t >= ctx.Duree then
			fini = true
			return
		end
		pas(t, dt)
	end)
	while not fini do
		task.wait()
	end
	connexion:Disconnect()
end

local function pop(objet: GuiObject)
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.3
	echelle.Parent = objet
	TweenService:Create(echelle, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- ---------------------------------------------------------------- 1. bulles d'idées

local BONNES = { "Bonne idée !", "Blague", "Moment fort", "Réaction", "Anecdote", "Défi", "Punchline" }
local MAUVAISES = { "Euh…", "Bafouillage", "Silence gênant", "Hors sujet", "Trou de mémoire" }

local function bulles(ctx: Contexte): number
	ctx.Aide("Clique les bonnes idées (vert), évite les bafouillages (rouge) !")
	local reussies, ratees, apparues = 0, 0, 0
	local vie = 1.1 + ctx.Facilite * 0.9
	local function maj()
		ctx.Compteur(`Bonnes idées : {reussies}   Erreurs : {ratees}`)
	end
	maj()
	local prochaine = 0
	boucle(ctx, function(t)
		if t < prochaine then
			return
		end
		prochaine = t + 0.55 + math.random() * 0.25
		local bonne = math.random() < 0.72
		if bonne then
			apparues += 1
		end
		local liste = if bonne then BONNES else MAUVAISES
		local b = bouton(
			ctx.Zone,
			liste[math.random(1, #liste)],
			if bonne then C.Turquoise else C.Rouge,
			UDim2.fromOffset(150, 50),
			UDim2.fromScale(0.08 + math.random() * 0.84, 0.08 + math.random() * 0.84)
		)
		b.TextColor3 = if bonne then C.Fond else C.Texte
		Interface.Coins(b, 25)
		pop(b)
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
			maj()
			b:Destroy()
		end)
		task.delay(vie, function()
			if b.Parent then
				b:Destroy()
			end
		end)
	end)
	return math.clamp((reussies - ratees * 0.5) / math.max(1, apparues * 0.8), 0, 1)
end

-- ---------------------------------------------------------------- 2. réponds au chat

local QUESTIONS: { { string } } = {
	{ "Tu joues à quoi ce soir ?", "Vous votez en commentaire !", "Je sais pas, bye", "Pourquoi tu demandes ?" },
	{ "Ton micro grésille un peu", "Merci, je règle ça tout de suite !", "Non c'est toi", "On s'en fiche" },
	{ "C'est ma première vidéo de toi !", "Bienvenue dans la team !", "Ok.", "Tu étais où avant ?" },
	{ "Tu peux dire bonjour à Léa ?", "Coucou Léa, merci d'être là !", "Je connais pas de Léa", "Non" },
	{ "Ton appart est trop beau", "Merci ! Je vous fais la visite bientôt", "Il est nul", "Ça te regarde pas" },
	{ "C'est quoi ta prochaine vidéo ?", "Surprise… mais ça va être fou", "Aucune idée", "Rien" },
	{
		"J'ai raté le début, c'était quoi ?",
		"Je te fais un petit résumé !",
		"Tant pis pour toi",
		"Regarde ailleurs",
	},
	{ "Tu fais une collab bientôt ?", "Proposez-moi des noms !", "Jamais de la vie", "Je travaille seul" },
	{ "Ton chat est trop mignon", "C'est celui de ma voisine, haha !", "J'ai pas de chat", "Arrête" },
	{ "Je suis malade aujourd'hui", "Courage, cette vidéo est pour toi !", "Bof", "Va dormir" },
}

local function chat(ctx: Contexte): number
	ctx.Aide("Choisis la meilleure réponse au message du chat, vite !")
	local bonnes, posees = 0, 0
	local tempsReponse = 2.4 + ctx.Facilite * 1.2
	local panneau = boite(ctx.Zone, C.Carte, UDim2.fromScale(0.62, 0.78), UDim2.fromScale(0.5, 0.5), 16)
	panneau.BackgroundTransparency = 0.1
	local pseudo = Instance.new("TextLabel")
	pseudo.BackgroundTransparency = 1
	pseudo.Size = UDim2.fromScale(0.9, 0.12)
	pseudo.Position = UDim2.fromScale(0.05, 0.05)
	pseudo.Font = Enum.Font.GothamBold
	pseudo.TextSize = 16
	pseudo.TextColor3 = C.Violet
	pseudo.TextXAlignment = Enum.TextXAlignment.Left
	pseudo.ZIndex = 33
	pseudo.Parent = panneau
	local message = pseudo:Clone()
	message.Font = Enum.Font.Gotham
	message.TextColor3 = C.Texte
	message.TextSize = 22
	message.TextWrapped = true
	message.Size = UDim2.fromScale(0.9, 0.22)
	message.Position = UDim2.fromScale(0.05, 0.17)
	message.Parent = panneau
	local barre = boite(panneau, C.Or, UDim2.new(0.9, 0, 0, 5), UDim2.fromScale(0.5, 0.42))
	local reponses: { TextButton } = {}
	local PSEUDOS = { "lucas_42", "mila.dessine", "NoaGamer", "tata_josette", "Kenji", "sarah_m", "PixelBob" }
	local enCours = false
	local debutQuestion = 0
	local function maj()
		ctx.Compteur(`Bonnes réponses : {bonnes} / {posees}`)
	end
	local function nouvelle(t: number)
		for _, r in reponses do
			r:Destroy()
		end
		table.clear(reponses)
		local q = QUESTIONS[math.random(1, #QUESTIONS)]
		posees += 1
		maj()
		pseudo.Text = PSEUDOS[math.random(1, #PSEUDOS)]
		message.Text = q[1]
		local ordre = { 2, 3, 4 }
		for i = 3, 2, -1 do
			local j = math.random(1, i)
			ordre[i], ordre[j] = ordre[j], ordre[i]
		end
		for i, k in ordre do
			local r = bouton(panneau, q[k], C.Fond, UDim2.fromScale(0.9, 0.15), UDim2.fromScale(0.5, 0.48 + i * 0.16))
			r.TextSize = 16
			table.insert(reponses, r)
			r.Activated:Connect(function()
				if not enCours then
					return
				end
				enCours = false
				if k == 2 then
					bonnes += 1
					r.BackgroundColor3 = C.Turquoise
				else
					r.BackgroundColor3 = C.Rouge
				end
				maj()
			end)
		end
		enCours = true
		debutQuestion = t
	end
	boucle(ctx, function(t)
		local ecoule = t - debutQuestion
		if posees == 0 or ecoule > tempsReponse + 0.4 then
			nouvelle(t)
			return
		end
		if enCours and ecoule > tempsReponse then
			enCours = false
		end
		barre.Size = UDim2.new(0.9 * math.clamp(1 - ecoule / tempsReponse, 0, 1), 0, 0, 5)
	end)
	return math.clamp(bonnes / math.max(1, posees - 0.5), 0, 1)
end

-- ---------------------------------------------------------------- 3. reste dans le cadre

local function cadrage(ctx: Contexte): number
	ctx.Aide("Garde ton visage dans le cadre : suis-le avec la souris (ou le doigt) !")
	local cible = boite(ctx.Zone, C.Or, UDim2.fromOffset(44, 44), UDim2.fromScale(0.5, 0.5), 22)
	local visage = Instance.new("TextLabel")
	visage.BackgroundTransparency = 1
	visage.Size = UDim2.fromScale(1, 1)
	visage.Text = "☺"
	visage.TextScaled = true
	visage.TextColor3 = C.Fond
	visage.ZIndex = 33
	visage.Parent = cible
	local taille = 120 + ctx.Facilite * 60
	local cadre = boite(ctx.Zone, Color3.new(1, 1, 1), UDim2.fromOffset(taille, taille), UDim2.fromScale(0.5, 0.5))
	cadre.BackgroundTransparency = 1
	local trait = Instance.new("UIStroke")
	trait.Color = C.Turquoise
	trait.Thickness = 4
	trait.Parent = cadre
	local dedans, total = 0, 0
	local phase = math.random() * 10
	boucle(ctx, function(t, dt)
		local v = 0.55 + t * 0.06
		local x = 0.5 + 0.38 * math.sin(t * v * 1.3 + phase) * math.cos(t * 0.37)
		local y = 0.5 + 0.36 * math.sin(t * v * 1.9 + phase * 0.5)
		cible.Position = UDim2.fromScale(x, y)
		local s = souris(ctx.Zone)
		cadre.Position = UDim2.fromScale(s.X, s.Y)
		local ecart = (cible.AbsolutePosition + cible.AbsoluteSize / 2)
			- (cadre.AbsolutePosition + cadre.AbsoluteSize / 2)
		local ok = math.abs(ecart.X) < taille / 2 and math.abs(ecart.Y) < taille / 2
		trait.Color = if ok then C.Turquoise else C.Rouge
		total += dt
		if ok then
			dedans += dt
		end
		ctx.Compteur(`Dans le cadre : {math.floor(dedans / math.max(0.01, total) * 100)} %`)
	end)
	return math.clamp((dedans / math.max(0.01, total) - 0.15) / 0.75, 0, 1)
end

-- ---------------------------------------------------------------- 4. mémoire du script

local function memoire(ctx: Contexte): number
	ctx.Aide("Retiens l'ordre des cases qui s'allument, puis refais-le !")
	local couleurs = { C.Rouge, C.Turquoise, C.Or, C.Violet }
	local noms = { "INTRO", "BLAGUE", "ASTUCE", "OUTRO" }
	local pads: { TextButton } = {}
	for i = 1, 4 do
		local col = (i - 1) % 2
		local lig = (i - 1) // 2
		local p = bouton(
			ctx.Zone,
			noms[i],
			couleurs[i],
			UDim2.fromScale(0.2, 0.28),
			UDim2.fromScale(0.39 + col * 0.22, 0.33 + lig * 0.34)
		)
		p.AutoButtonColor = false
		p.BackgroundTransparency = 0.55
		table.insert(pads, p)
	end
	local sequence: { number } = {}
	local reussies = 0
	local position = 1
	local ecoute = false
	local vitesse = 0.42 - ctx.Facilite * 0.12
	local function allumer(i: number, duree: number)
		pads[i].BackgroundTransparency = 0
		task.delay(duree, function()
			pads[i].BackgroundTransparency = 0.55
		end)
	end
	local function montrer()
		ecoute = false
		table.insert(sequence, math.random(1, 4))
		task.spawn(function()
			task.wait(0.4)
			for _, i in sequence do
				allumer(i, vitesse)
				task.wait(vitesse + 0.12)
			end
			position = 1
			ecoute = true
		end)
	end
	for i, p in pads do
		p.Activated:Connect(function()
			if not ecoute then
				return
			end
			allumer(i, 0.15)
			if sequence[position] == i then
				position += 1
				if position > #sequence then
					reussies += 1
					ctx.Compteur(`Séquences réussies : {reussies}`)
					montrer()
				end
			else
				-- erreur : on rejoue une séquence plus courte
				ctx.Compteur(`Raté ! Séquences réussies : {reussies}`)
				sequence = {}
				montrer()
			end
		end)
	end
	ctx.Compteur("Séquences réussies : 0")
	sequence = { math.random(1, 4) }
	montrer()
	boucle(ctx, function() end)
	return math.clamp(reussies / 4, 0, 1)
end

-- ---------------------------------------------------------------- 5. esquive le lag

local function esquive(ctx: Contexte): number
	ctx.Aide("Bouge avec la souris : attrape les combos dorés, évite les blocs de lag rouges !")
	local joueurBloc = boite(ctx.Zone, C.Turquoise, UDim2.fromOffset(70, 22), UDim2.fromScale(0.5, 0.92), 6)
	type Chute = { Ui: Frame, X: number, Y: number, Bon: boolean, V: number }
	local chutes: { Chute } = {}
	local attrapes, touches = 0, 0
	local prochaine = 0
	local x = 0.5
	boucle(ctx, function(t, dt)
		x += (souris(ctx.Zone).X - x) * math.min(1, dt * 14)
		joueurBloc.Position = UDim2.fromScale(x, 0.92)
		if t > prochaine then
			prochaine = t + 0.32 - ctx.Facilite * 0.06
			local bon = math.random() < 0.4
			local ui = boite(
				ctx.Zone,
				if bon then C.Or else C.Rouge,
				if bon then UDim2.fromOffset(28, 28) else UDim2.fromOffset(46, 30),
				UDim2.fromScale(0, 0),
				if bon then 14 else 4
			)
			table.insert(
				chutes,
				{ Ui = ui, X = 0.05 + math.random() * 0.9, Y = -0.05, Bon = bon, V = 0.45 + t * 0.025 }
			)
		end
		for i = #chutes, 1, -1 do
			local c = chutes[i]
			c.Y += c.V * dt
			c.Ui.Position = UDim2.fromScale(c.X, c.Y)
			if c.Y > 0.89 and c.Y < 0.95 and math.abs(c.X - x) < 0.07 then
				if c.Bon then
					attrapes += 1
				else
					touches += 1
					joueurBloc.BackgroundColor3 = C.Rouge
					task.delay(0.2, function()
						joueurBloc.BackgroundColor3 = C.Turquoise
					end)
				end
				c.Ui:Destroy()
				table.remove(chutes, i)
			elseif c.Y > 1.05 then
				c.Ui:Destroy()
				table.remove(chutes, i)
			end
		end
		ctx.Compteur(`Combos : {attrapes}   Lag : {touches}`)
	end)
	for _, c in chutes do
		c.Ui:Destroy()
	end
	return math.clamp(0.35 + attrapes * 0.06 - touches * 0.12, 0, 1)
end

-- ---------------------------------------------------------------- 6. rythme

local function rythme(ctx: Contexte): number
	ctx.Aide("Clique la colonne (ou touches 1, 2, 3) quand la note arrive sur la ligne !")
	local couleurs = { C.Rouge, C.Or, C.Turquoise }
	local colonnes = { 0.35, 0.5, 0.65 }
	local ligne = boite(ctx.Zone, Color3.new(1, 1, 1), UDim2.new(0.42, 0, 0, 4), UDim2.fromScale(0.5, 0.82))
	ligne.BackgroundTransparency = 0.3
	type Note = { Ui: Frame, Col: number, Y: number }
	local notes: { Note } = {}
	local touchees, ratees, total = 0, 0, 0
	local tolerance = 0.06 + ctx.Facilite * 0.03
	local function frapper(col: number)
		local meilleure: number? = nil
		for i, n in notes do
			if n.Col == col and math.abs(n.Y - 0.82) < tolerance then
				meilleure = i
				break
			end
		end
		if meilleure then
			notes[meilleure].Ui:Destroy()
			table.remove(notes, meilleure)
			touchees += 1
		else
			ratees += 1
		end
	end
	for i, x in colonnes do
		local b = bouton(ctx.Zone, tostring(i), couleurs[i], UDim2.fromScale(0.13, 0.1), UDim2.fromScale(x, 0.93))
		b.BackgroundTransparency = 0.3
		b.Activated:Connect(function()
			frapper(i)
		end)
	end
	local connexion = UserInputService.InputBegan:Connect(function(input, traite)
		if traite then
			return
		end
		local touches = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
		local i = table.find(touches, input.KeyCode)
		if i then
			frapper(i)
		end
	end)
	local prochaine = 0.6
	boucle(ctx, function(t, dt)
		if t > prochaine and t < ctx.Duree - 1.5 then
			prochaine = t + 0.45 + math.random() * 0.35
			local col = math.random(1, 3)
			local ui = boite(ctx.Zone, couleurs[col], UDim2.fromScale(0.12, 0.05), UDim2.fromScale(colonnes[col], 0), 8)
			table.insert(notes, { Ui = ui, Col = col, Y = 0 })
			total += 1
		end
		for i = #notes, 1, -1 do
			local n = notes[i]
			n.Y += 0.55 * dt
			n.Ui.Position = UDim2.fromScale(colonnes[n.Col], n.Y)
			if n.Y > 0.82 + tolerance + 0.02 then
				n.Ui:Destroy()
				table.remove(notes, i)
			end
		end
		ctx.Compteur(`Notes : {touchees} / {total}`)
	end)
	connexion:Disconnect()
	return math.clamp((touchees - ratees * 0.3) / math.max(1, total * 0.85), 0, 1)
end

-- ---------------------------------------------------------------- 7. le bon moment (basket, etc.)

local function timing(ctx: Contexte): number
	ctx.Aide("Clique (ou Espace) quand le curseur est dans la zone verte !")
	local fond = boite(ctx.Zone, C.Fond, UDim2.fromScale(0.7, 0.09), UDim2.fromScale(0.5, 0.55), 10)
	local largeurZone = 0.14 + ctx.Facilite * 0.08
	local zoneVerte = boite(fond, C.Turquoise, UDim2.fromScale(largeurZone, 1), UDim2.fromScale(0.5, 0.5), 6)
	local curseur = boite(fond, Color3.new(1, 1, 1), UDim2.new(0, 8, 1.4, 0), UDim2.fromScale(0, 0.5), 4)
	curseur.ZIndex = 34
	local essais, reussis = 0, 0
	local pos, sens = 0, 1
	local vitesse = 0.9
	local pause = 0
	local function tirer()
		if pause > 0 then
			return
		end
		essais += 1
		local centre = zoneVerte.Position.X.Scale
		if math.abs(pos - centre) < largeurZone / 2 then
			reussis += 1
			zoneVerte.BackgroundColor3 = C.Or
		else
			zoneVerte.BackgroundColor3 = C.Rouge
		end
		ctx.Compteur(`Réussis : {reussis} / {essais}`)
		pause = 0.5
	end
	local clic = Instance.new("TextButton")
	clic.BackgroundTransparency = 1
	clic.Text = ""
	clic.Size = UDim2.fromScale(1, 1)
	clic.ZIndex = 35
	clic.Parent = ctx.Zone
	clic.Activated:Connect(tirer)
	local connexion = UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and input.KeyCode == Enum.KeyCode.Space then
			tirer()
		end
	end)
	ctx.Compteur("Réussis : 0 / 0")
	boucle(ctx, function(_t, dt)
		if pause > 0 then
			pause -= dt
			if pause <= 0 then
				zoneVerte.BackgroundColor3 = C.Turquoise
				zoneVerte.Position = UDim2.fromScale(0.15 + math.random() * 0.7, 0.5)
				vitesse += 0.15
			end
			return
		end
		pos += sens * vitesse * dt
		if pos > 1 then
			pos, sens = 1, -1
		elseif pos < 0 then
			pos, sens = 0, 1
		end
		curseur.Position = UDim2.fromScale(pos, 0.5)
	end)
	connexion:Disconnect()
	return math.clamp(reussis / math.max(3, essais), 0, 1)
end

-- ---------------------------------------------------------------- 8. caisse (boulot de caissier)

local function texteEuros(centimes: number): string
	local e = centimes // 100
	local c = centimes % 100
	return if c == 0 then `{e} €` else string.format("%d,%02d €", e, c)
end

local function caisse(ctx: Contexte): number
	ctx.Aide("Le client paie : rends la monnaie exacte avec les pièces, puis « Rendre » !")
	local ticket = Instance.new("TextLabel")
	ticket.Size = UDim2.fromScale(0.8, 0.2)
	ticket.Position = UDim2.fromScale(0.5, 0.16)
	ticket.AnchorPoint = Vector2.new(0.5, 0.5)
	ticket.BackgroundColor3 = Color3.fromRGB(245, 242, 230)
	ticket.TextColor3 = Color3.fromRGB(30, 30, 30)
	ticket.Font = Enum.Font.Code
	ticket.TextScaled = true
	ticket.ZIndex = 33
	ticket.Parent = ctx.Zone
	Interface.Coins(ticket, 10)
	local rendu = Instance.new("TextLabel")
	rendu.Size = UDim2.fromScale(0.6, 0.1)
	rendu.Position = UDim2.fromScale(0.5, 0.34)
	rendu.AnchorPoint = Vector2.new(0.5, 0.5)
	rendu.BackgroundTransparency = 1
	rendu.TextColor3 = C.Or
	rendu.Font = Enum.Font.GothamBlack
	rendu.TextScaled = true
	rendu.ZIndex = 33
	rendu.Parent = ctx.Zone

	local pieces = { 500, 200, 100, 50, 20, 10 }
	local du, donne, mis = 0, 0, 0
	local servis, rates = 0, 0
	local function client()
		-- prix rond au dixième, le client tend un billet au-dessus
		local niveau = if ctx.Facilite > 0.5 then 1 else 0
		du = math.random(10, 95 - niveau * 30) * 10
		donne = if du < 500 then 500 elseif du < 1000 then 1000 else 2000
		mis = 0
		ticket.Text = `TOTAL : {texteEuros(du)}\nLe client donne {texteEuros(donne)}`
		rendu.Text = "Rendu : 0 €"
		pop(ticket)
	end
	for i, v in pieces do
		local col = (i - 1) % 3
		local lig = (i - 1) // 3
		local b = bouton(
			ctx.Zone,
			"+" .. texteEuros(v),
			if v >= 100 then C.Or else C.Turquoise,
			UDim2.fromScale(0.22, 0.14),
			UDim2.fromScale(0.27 + col * 0.23, 0.52 + lig * 0.17)
		)
		b.Activated:Connect(function()
			mis += v
			rendu.Text = `Rendu : {texteEuros(mis)}`
		end)
	end
	local effacer = bouton(ctx.Zone, "Effacer", C.Rouge, UDim2.fromScale(0.3, 0.11), UDim2.fromScale(0.3, 0.89))
	effacer.Activated:Connect(function()
		mis = 0
		rendu.Text = "Rendu : 0 €"
	end)
	local valider =
		bouton(ctx.Zone, "Rendre ✔", C.Turquoise, UDim2.fromScale(0.36, 0.11), UDim2.fromScale(0.68, 0.89))
	valider.Activated:Connect(function()
		if mis == donne - du then
			servis += 1
			ctx.Compteur(`Clients servis : {servis}  (erreurs : {rates})`)
		else
			rates += 1
			ctx.Compteur(`Erreur de caisse ! Il fallait {texteEuros(donne - du)}  (servis : {servis})`)
		end
		client()
	end)
	ctx.Compteur("Clients servis : 0")
	client()
	boucle(ctx, function() end)
	return math.clamp((servis - rates * 0.5) / 3, 0, 1)
end

-- ---------------------------------------------------------------- 9. commandes (boulot de serveur)

local MENU_CAFE = { "☕", "🥐", "🍪", "🥤", "🍰", "🥪", "🧃", "🍩" }

local function commandes(ctx: Contexte): number
	ctx.Aide("Retiens la commande de la table, puis sers exactement ces plats !")
	local bulle = Instance.new("TextLabel")
	bulle.Size = UDim2.fromScale(0.8, 0.2)
	bulle.Position = UDim2.fromScale(0.5, 0.16)
	bulle.AnchorPoint = Vector2.new(0.5, 0.5)
	bulle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	bulle.TextColor3 = Color3.fromRGB(30, 30, 30)
	bulle.Font = Enum.Font.GothamBold
	bulle.TextScaled = true
	bulle.ZIndex = 33
	bulle.Parent = ctx.Zone
	Interface.Coins(bulle, 16)
	local plateau = Instance.new("TextLabel")
	plateau.Size = UDim2.fromScale(0.8, 0.1)
	plateau.Position = UDim2.fromScale(0.5, 0.34)
	plateau.AnchorPoint = Vector2.new(0.5, 0.5)
	plateau.BackgroundTransparency = 1
	plateau.TextColor3 = C.Texte
	plateau.Font = Enum.Font.GothamBold
	plateau.TextScaled = true
	plateau.ZIndex = 33
	plateau.Parent = ctx.Zone

	local commande: { string } = {}
	local servi: { string } = {}
	local ecoute = false
	local reussies, ratees = 0, 0
	local table_ = 0
	local function nouvelle()
		ecoute = false
		table_ += 1
		commande = {}
		servi = {}
		local n = math.clamp(2 + reussies // 2, 2, 5)
		for _ = 1, n do
			table.insert(commande, MENU_CAFE[math.random(1, #MENU_CAFE)])
		end
		bulle.Text = `Table {table_} : {table.concat(commande, " ")}`
		plateau.Text = "Plateau : "
		pop(bulle)
		task.delay(1.6 + n * 0.35 + ctx.Facilite, function()
			bulle.Text = `Table {table_} : ❓ ({n} plats)`
			ecoute = true
		end)
	end
	for i, plat in MENU_CAFE do
		local col = (i - 1) % 4
		local lig = (i - 1) // 4
		local b = bouton(
			ctx.Zone,
			plat,
			C.Violet,
			UDim2.fromScale(0.17, 0.14),
			UDim2.fromScale(0.23 + col * 0.18, 0.52 + lig * 0.17)
		)
		b.TextSize = 30
		b.Activated:Connect(function()
			if not ecoute then
				return
			end
			table.insert(servi, plat)
			plateau.Text = "Plateau : " .. table.concat(servi, " ")
			if #servi >= #commande then
				-- on compare sans tenir compte de l'ordre
				local reste = table.clone(commande)
				local ok = true
				for _, x in servi do
					local k = table.find(reste, x)
					if k then
						table.remove(reste, k)
					else
						ok = false
					end
				end
				if ok then
					reussies += 1
					ctx.Compteur(`Tables servies : {reussies}  (erreurs : {ratees})`)
				else
					ratees += 1
					ctx.Compteur(`Mauvaise commande ! C'était {table.concat(commande, " ")}`)
				end
				nouvelle()
			end
		end)
	end
	ctx.Compteur("Tables servies : 0")
	nouvelle()
	boucle(ctx, function() end)
	return math.clamp((reussies - ratees * 0.5) / 3, 0, 1)
end

local JEUX: { [string]: (Contexte) -> number } = {
	bulles = bulles,
	chat = chat,
	cadrage = cadrage,
	memoire = memoire,
	esquive = esquive,
	rythme = rythme,
	timing = timing,
	caisse = caisse,
	commandes = commandes,
}

function MiniJeux.Jouer(id: string, ctx: Contexte): number
	local jeu = JEUX[id] or bulles
	local ok, score = pcall(jeu, ctx)
	ctx.Zone:ClearAllChildren()
	if not ok then
		warn("[MiniJeux]", score)
		return 0.5
	end
	return score :: number
end

return MiniJeux
