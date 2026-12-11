--!strict
-- Titres, classement mondial et boutique Robux, côté joueur :
--  · boutons 🏆 et 🛒 à gauche de l'écran (au-dessus du téléphone), touches L et B ;
--  · la fenêtre du classement (5 onglets, podium, top 50, ta place et l'écart avec le suivant) ;
--  · la boutique (packs d'argent, pass, boosts) ;
--  · la cinématique de promotion quand on gagne un nouveau titre.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Produits = require(ReplicatedStorage.Shared.Produits)
local Anims = require(ReplicatedStorage.Shared.Anims)
local Interface = require(script.Parent.Interface)
local Ui = require(script.Parent.Ui)
local Cinematique = require(script.Parent.Cinematique)
local Telephone = require(script.Parent.Telephone)

local C = Ui.C
local V = Vector3.new
local RGB = Color3.fromRGB
local joueur = Players.LocalPlayer

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RemoteClassement = Remotes:WaitForChild("Classement") :: RemoteFunction
local Promotion = Remotes:WaitForChild("Promotion") :: RemoteEvent
local Merci = Remotes:WaitForChild("Merci") :: RemoteEvent

local OR = RGB(255, 205, 70)
local ARGENT = RGB(214, 224, 240)
local BRONZE = RGB(214, 140, 84)
local VERT = RGB(40, 190, 110)

local ClassementClient = {}

local etat: any = nil
local fenetreClassement: Frame? = nil
local fenetreBoutique: Frame? = nil
local redessinerBoutique: (() -> ())? = nil

-- ---------------------------------------------------------------- outils

local function tete(id: number): string
	return if id > 0 then `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150` else ""
end

local function formater(cle: string, v: number): string
	return Grades.Court(v) .. (if cle == "fortune" then " €" else "")
end

local function couleurRang(rang: number): Color3
	return if rang == 1 then OR elseif rang == 2 then ARGENT elseif rang == 3 then BRONZE else C.Doux
end

local function image(parent: Instance, taille: number, pos: UDim2, id: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Size = UDim2.fromOffset(taille, taille)
	i.Position = pos
	i.BackgroundColor3 = C.Fond
	i.Image = tete(id)
	i.Parent = parent
	Interface.Coins(i, taille)
	return i
end

local function boutonFermer(f: Frame, fermer: () -> ())
	local b = Ui.Bouton(f, "✕", UDim2.fromOffset(38, 38), UDim2.new(1, -52, 0, 12), C.Carte, 18)
	b.ZIndex = f.ZIndex + 1
	b.Activated:Connect(fermer)
end

-- ---------------------------------------------------------------- classement

function ClassementClient.OuvrirClassement()
	if fenetreClassement then
		fenetreClassement:Destroy()
		fenetreClassement = nil
		return
	end
	Telephone.Ouvrir(false)
	local f, contenu = Ui.Fenetre("🏆  CLASSEMENT MONDIAL", 860, 640, 80)
	fenetreClassement = f
	local function fermer()
		f:Destroy()
		if fenetreClassement == f then
			fenetreClassement = nil
		end
	end
	boutonFermer(f, fermer)
	Ui.Contour(f, OR, 2)

	local sous = Ui.Texte(contenu, "Chargement…", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, -6), 14, C.Doux)
	local onglets = Instance.new("Frame")
	onglets.BackgroundTransparency = 1
	onglets.Size = UDim2.new(1, 0, 0, 40)
	onglets.Position = UDim2.fromOffset(0, 18)
	onglets.Parent = contenu
	local podium = Instance.new("Frame")
	podium.BackgroundTransparency = 1
	podium.Size = UDim2.new(1, 0, 0, 152)
	podium.Position = UDim2.fromOffset(0, 68)
	podium.Parent = contenu
	local liste = Ui.Liste(contenu, UDim2.new(1, 0, 1, -322), UDim2.fromOffset(0, 230), 6)
	local moi = Ui.Boite(contenu, UDim2.new(1, 0, 0, 82), UDim2.new(0, 0, 1, -84), RGB(52, 18, 34), 14)
	Ui.Contour(moi, C.Rouge, 2)

	local donnees: any = nil
	local cle = "abonnes"
	local boutons: { [string]: TextButton } = {}

	local function dessiner()
		for c, b in boutons do
			b.BackgroundColor3 = if c == cle then C.Rouge else C.Carte
		end
		for _, enfant in podium:GetChildren() do
			enfant:Destroy()
		end
		for _, enfant in liste:GetChildren() do
			if enfant:IsA("GuiObject") then
				enfant:Destroy()
			end
		end
		for _, enfant in moi:GetChildren() do
			if not enfant:IsA("UIStroke") and not enfant:IsA("UICorner") then
				enfant:Destroy()
			end
		end
		if not donnees then
			return
		end
		local t: Grades.Tableau = Grades.Classements[1]
		for _, x in Grades.Classements do
			if x.Cle == cle then
				t = x
			end
		end
		local lignes: { any } = donnees.Tableaux[cle] or {}
		local maj = if donnees.Age < 60 then `il y a {donnees.Age} s` else `il y a {donnees.Age // 60} min`
		sous.Text = `Tous les créateurs de Creator Life · mis à jour {maj}`
		if cle == "semaine" then
			sous.Text ..= ` · remise à zéro dans {math.ceil(donnees.JoursSemaine)} j`
		end

		-- podium : 2e, 1er, 3e
		local largeur = 260
		for colonne, rang in { 2, 1, 3 } do
			local l = lignes[rang]
			local haut = if rang == 1 then 0 else 18
			local carte = Ui.Boite(
				podium,
				UDim2.fromOffset(largeur, 152 - haut),
				UDim2.fromOffset((colonne - 1) * (largeur + 20), haut),
				if l and l.Moi then RGB(70, 22, 40) else C.Carte,
				14
			)
			Ui.Contour(carte, couleurRang(rang), if rang == 1 then 3 else 2)
			local medaille = if rang == 1 then "🥇" elseif rang == 2 then "🥈" else "🥉"
			Ui.Texte(carte, medaille, UDim2.fromOffset(40, 40), UDim2.fromOffset(10, 6), 30)
			if l then
				image(carte, 64, UDim2.new(0.5, -32, 0, 10), l.Id)
				local nom = Ui.Texte(
					carte,
					(if l.Vip then "👑 " else "") .. l.Nom,
					UDim2.new(1, -20, 0, 22),
					UDim2.fromOffset(10, 80),
					17,
					if l.Vip then OR else C.Texte,
					true
				)
				nom.TextXAlignment = Enum.TextXAlignment.Center
				nom.TextTruncate = Enum.TextTruncate.AtEnd
				local v = Ui.Texte(
					carte,
					`{formater(cle, l.Valeur)} {if cle == "fortune" then "" else t.Unite}`,
					UDim2.new(1, -20, 0, 20),
					UDim2.fromOffset(10, 104),
					14,
					couleurRang(rang),
					true
				)
				v.TextXAlignment = Enum.TextXAlignment.Center
			else
				local vide =
					Ui.Texte(carte, "Place libre", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 60), 15, C.Doux)
				vide.TextXAlignment = Enum.TextXAlignment.Center
			end
		end

		-- la liste à partir du 4e
		if not donnees.Dispo then
			local info = Ui.Boite(liste, UDim2.new(1, -10, 0, 74), UDim2.new(), C.Carte, 12)
			local x = Ui.Texte(
				info,
				"🌍 Le classement mondial s'active quand le jeu est publié sur Roblox. Dans Studio, active « Autoriser l'accès Studio aux services API » pour le tester. En attendant, ta place est calculée avec tes scores.",
				UDim2.new(1, -24, 1, -12),
				UDim2.fromOffset(12, 6),
				14,
				C.Doux
			)
			x.TextYAlignment = Enum.TextYAlignment.Center
		end
		for rang = 4, #lignes do
			local l = lignes[rang]
			local r =
				Ui.Boite(liste, UDim2.new(1, -10, 0, 46), UDim2.new(), if l.Moi then RGB(70, 22, 40) else C.Carte, 10)
			r.LayoutOrder = rang
			if l.Moi then
				Ui.Contour(r, C.Rouge, 2)
			end
			Ui.Texte(r, `#{rang}`, UDim2.fromOffset(56, 46), UDim2.fromOffset(12, 0), 17, C.Doux, true)
			image(r, 34, UDim2.fromOffset(66, 6), l.Id)
			local nom = Ui.Texte(
				r,
				(if l.Vip then "👑 " else "") .. l.Nom,
				UDim2.new(0.5, -100, 0, 46),
				UDim2.fromOffset(110, 0),
				16,
				if l.Moi then C.Rouge elseif l.Vip then OR else C.Texte,
				true
			)
			nom.TextTruncate = Enum.TextTruncate.AtEnd
			if cle == "abonnes" then
				local g = Grades.Pour(l.Valeur)
				local p = Grades.Palier(g)
				Ui.Texte(
					r,
					`{p.Icone} {g.Nom}`,
					UDim2.new(0.25, 0, 0, 46),
					UDim2.new(0.5, 20, 0, 0),
					14,
					p.Couleur,
					true
				)
			end
			local v = Ui.Texte(
				r,
				formater(cle, l.Valeur),
				UDim2.new(0.25, -20, 0, 46),
				UDim2.new(0.75, 0, 0, 0),
				17,
				C.Turquoise,
				true
			)
			v.TextXAlignment = Enum.TextXAlignment.Right
		end

		-- ta place
		local m = donnees.Moi[cle]
		local rang: number? = m.Rang
		Ui.Texte(
			moi,
			if rang then `#{rang}` else "—",
			UDim2.fromOffset(110, 82),
			UDim2.fromOffset(16, 0),
			34,
			C.Texte,
			true
		).Font =
			Enum.Font.GothamBlack
		image(moi, 56, UDim2.fromOffset(128, 13), joueur.UserId)
		local grade = Grades.Pour(etat and etat.Abonnes or 0)
		local palier = Grades.Palier(grade)
		Ui.Texte(
			moi,
			`TOI · {joueur.DisplayName}`,
			UDim2.new(0.45, -200, 0, 26),
			UDim2.fromOffset(198, 14),
			18,
			C.Texte,
			true
		).TextTruncate =
			Enum.TextTruncate.AtEnd
		Ui.Texte(
			moi,
			`{palier.Icone} {grade.Nom}`,
			UDim2.new(0.45, -200, 0, 22),
			UDim2.fromOffset(198, 42),
			15,
			palier.Couleur,
			true
		)
		local v = Ui.Texte(
			moi,
			formater(cle, m.Valeur),
			UDim2.new(0.2, 0, 0, 30),
			UDim2.new(0.45, 0, 0, 12),
			24,
			C.Turquoise,
			true
		)
		v.Font = Enum.Font.GothamBlack
		-- l'écart avec celui juste devant
		local conseil: string
		if rang == 1 then
			conseil = "👑 Tu es n°1 mondial. Reste au sommet !"
		elseif rang then
			local devant = lignes[rang - 1]
			conseil = if devant
				then `Encore {formater(cle, devant.Valeur - m.Valeur + 1)} pour passer devant {devant.Nom} (#{rang - 1})`
				else "Continue comme ça pour grimper !"
		else
			local dernier = lignes[#lignes]
			conseil = if dernier
				then `Hors du top 100. Le #{#lignes} est à {formater(cle, dernier.Valeur)}.`
				else "Publie des vidéos pour entrer au classement !"
		end
		local x = Ui.Texte(moi, conseil, UDim2.new(0.35, -16, 1, -12), UDim2.new(0.65, 0, 0, 6), 14, C.Or, true)
		x.TextYAlignment = Enum.TextYAlignment.Center
		x.TextXAlignment = Enum.TextXAlignment.Right
	end

	local nb = #Grades.Classements
	local l = (820 - (nb - 1) * 8) / nb
	for i, t in Grades.Classements do
		local b = Ui.Bouton(
			onglets,
			`{t.Icone} {t.Nom}`,
			UDim2.fromOffset(l, 38),
			UDim2.fromOffset((i - 1) * (l + 8), 0),
			C.Carte,
			15
		)
		boutons[t.Cle] = b
		b.Activated:Connect(function()
			cle = t.Cle
			dessiner()
		end)
	end

	local function charger()
		local ok, d = pcall(function()
			return RemoteClassement:InvokeServer()
		end)
		if ok and d and f.Parent then
			donnees = d
			dessiner()
		end
	end
	dessiner()
	task.spawn(function()
		while f.Parent do
			charger()
			task.wait(30)
		end
	end)
end

-- ---------------------------------------------------------------- boutique

local prix: { [string]: number } = {}

local function prixReel(id: number, genre: Enum.InfoType, defaut: number, maj: (number) -> ())
	if id == 0 then
		return
	end
	local cle = `{genre.Name}{id}`
	if prix[cle] then
		maj(prix[cle])
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(id, genre)
		end)
		local p = if ok and info and (info :: any).PriceInRobux then (info :: any).PriceInRobux else defaut
		prix[cle] = p
		maj(p)
	end)
end

local function carteProduit(parent: Instance, taille: UDim2, pos: UDim2, d: Produits.Developpeur)
	local c = Ui.Boite(parent, taille, pos, C.Carte, 14)
	Ui.Contour(c, if d.Etiquette then OR else C.Violet, if d.Etiquette then 3 else 1)
	if d.Etiquette then
		local e = Ui.Boite(c, UDim2.fromOffset(150, 24), UDim2.new(0.5, -75, 0, -12), OR, 12)
		local t = Ui.Texte(e, d.Etiquette, UDim2.fromScale(1, 1), UDim2.new(), 13, C.Fond, true)
		t.TextXAlignment = Enum.TextXAlignment.Center
	end
	if d.Bonus then
		local b = Ui.Boite(c, UDim2.fromOffset(74, 26), UDim2.new(1, -82, 0, 16), C.Rouge, 13)
		local t = Ui.Texte(b, `+{d.Bonus} %`, UDim2.fromScale(1, 1), UDim2.new(), 14, C.Texte, true)
		t.TextXAlignment = Enum.TextXAlignment.Center
	end
	local icone = Ui.Texte(c, d.Icone, UDim2.new(1, 0, 0, 64), UDim2.fromOffset(0, 18), 52)
	icone.TextXAlignment = Enum.TextXAlignment.Center
	local nom = Ui.Texte(c, d.Nom, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 86), 17, C.Texte, true)
	nom.TextXAlignment = Enum.TextXAlignment.Center
	if d.Argent then
		local a = Ui.Texte(
			c,
			`+{Grades.Nombre(d.Argent)} €`,
			UDim2.new(1, -20, 0, 30),
			UDim2.fromOffset(10, 110),
			26,
			C.Turquoise,
			true
		)
		a.TextXAlignment = Enum.TextXAlignment.Center
		a.Font = Enum.Font.GothamBlack
	end
	local desc = Ui.Texte(
		c,
		d.Description,
		UDim2.new(1, -24, 0, 50),
		UDim2.fromOffset(12, if d.Argent then 142 else 114),
		13,
		C.Doux
	)
	desc.TextXAlignment = Enum.TextXAlignment.Center
	desc.TextYAlignment = Enum.TextYAlignment.Top
	local bouton = Ui.Bouton(
		c,
		if d.Id == 0 then "Bientôt" else `R$ {Grades.Court(d.Robux)}`,
		UDim2.new(1, -24, 0, 40),
		UDim2.new(0, 12, 1, -52),
		if d.Id == 0 then C.Fond else VERT,
		18
	)
	prixReel(d.Id, Enum.InfoType.Product, d.Robux, function(p)
		bouton.Text = `R$ {Grades.Court(p)}`
	end)
	bouton.Activated:Connect(function()
		if d.Id == 0 then
			Interface.Notifier("Bientôt disponible !", "info")
			return
		end
		MarketplaceService:PromptProductPurchase(joueur, d.Id)
	end)
end

local function cartePass(parent: Instance, taille: UDim2, pos: UDim2, pass: Produits.Pass)
	local possede = etat and etat.Boutique and etat.Boutique.Passes[pass.Cle] == true
	local c = Ui.Boite(parent, taille, pos, C.Carte, 14)
	Ui.Contour(c, pass.Couleur, if possede then 3 else 2)
	Ui.Texte(c, pass.Icone, UDim2.fromOffset(64, 64), UDim2.fromOffset(14, 10), 46)
	Ui.Texte(c, pass.Nom, UDim2.new(1, -96, 0, 26), UDim2.fromOffset(84, 14), 20, pass.Couleur, true).Font =
		Enum.Font.GothamBlack
	Ui.Texte(c, pass.Description, UDim2.new(1, -96, 0, 34), UDim2.fromOffset(84, 40), 13, C.Doux)
	for i, a in pass.Avantages do
		Ui.Texte(c, `✔ {a}`, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(16, 70 + i * 22), 14, C.Texte)
	end
	local texte = if possede
		then "✓ Possédé"
		elseif pass.Id == 0 then "Bientôt"
		else `R$ {Grades.Court(pass.Robux)}`
	local bouton = Ui.Bouton(
		c,
		texte,
		UDim2.new(1, -24, 0, 40),
		UDim2.new(0, 12, 1, -52),
		if possede or pass.Id == 0 then C.Fond else VERT,
		18
	)
	if not possede then
		prixReel(pass.Id, Enum.InfoType.GamePass, pass.Robux, function(p)
			bouton.Text = `R$ {Grades.Court(p)}`
		end)
	end
	bouton.Activated:Connect(function()
		if possede then
			return
		end
		if pass.Id == 0 then
			Interface.Notifier("Bientôt disponible !", "info")
			return
		end
		MarketplaceService:PromptGamePassPurchase(joueur, pass.Id)
	end)
end

function ClassementClient.OuvrirBoutique(ongletDepart: string?)
	if fenetreBoutique then
		fenetreBoutique:Destroy()
		fenetreBoutique = nil
		redessinerBoutique = nil
		return
	end
	Telephone.Ouvrir(false)
	local f, contenu = Ui.Fenetre("🛒  BOUTIQUE", 900, 620, 80)
	fenetreBoutique = f
	Ui.Contour(f, C.Rouge, 2)
	local function fermer()
		f:Destroy()
		if fenetreBoutique == f then
			fenetreBoutique = nil
			redessinerBoutique = nil
		end
	end
	boutonFermer(f, fermer)

	local onglet = ongletDepart or "argent"
	local zone = Instance.new("Frame")
	zone.BackgroundTransparency = 1
	zone.Size = UDim2.new(1, -186, 1, 0)
	zone.Position = UDim2.fromOffset(186, 0)
	zone.Parent = contenu
	local boutons: { [string]: TextButton } = {}

	local function dessiner()
		for c, b in boutons do
			b.BackgroundColor3 = if c == onglet then C.Rouge else C.Carte
		end
		for _, e in zone:GetChildren() do
			e:Destroy()
		end
		local W = 674
		if onglet == "argent" then
			local packs = {}
			for _, d in Produits.Developpeur do
				if d.Onglet == "argent" then
					table.insert(packs, d)
				end
			end
			local w = (W - 28) / 3
			for i, d in packs do
				local col = (i - 1) % 3
				local lig = (i - 1) // 3
				carteProduit(zone, UDim2.fromOffset(w, 258), UDim2.fromOffset(col * (w + 14), 14 + lig * 278), d)
			end
		elseif onglet == "pass" then
			local w = (W - 14) / 2
			for i, pass in Produits.Pass do
				local col = (i - 1) % 2
				local lig = (i - 1) // 2
				cartePass(zone, UDim2.fromOffset(w, 258), UDim2.fromOffset(col * (w + 14), 4 + lig * 272), pass)
			end
		else
			local w = (W - 28) / 3
			local i = 0
			for _, d in Produits.Developpeur do
				if d.Onglet == "boost" then
					carteProduit(zone, UDim2.fromOffset(w, 258), UDim2.fromOffset(i * (w + 14), 14), d)
					i += 1
				end
			end
			if etat and etat.Boutique and etat.Boutique.Viral > 0 then
				Ui.Texte(
					zone,
					`🚀 Vidéos boostées qui t'attendent : {etat.Boutique.Viral}`,
					UDim2.new(1, 0, 0, 24),
					UDim2.fromOffset(0, 290),
					16,
					C.Or,
					true
				)
			end
		end
	end
	redessinerBoutique = dessiner

	for i, o in { { "argent", "💰 Argent" }, { "pass", "👑 Pass" }, { "boost", "🚀 Boosts" } } do
		local b =
			Ui.Bouton(contenu, o[2], UDim2.fromOffset(170, 50), UDim2.fromOffset(0, 14 + (i - 1) * 60), C.Carte, 18)
		boutons[o[1]] = b
		b.Activated:Connect(function()
			onglet = o[1]
			dessiner()
		end)
	end
	local note = Ui.Texte(
		contenu,
		"Achats en Robux. Tout le jeu peut se finir sans rien acheter : c'est juste un coup de pouce, et un soutien à ELYX Studio ❤",
		UDim2.fromOffset(170, 140),
		UDim2.new(0, 0, 1, -150),
		12,
		C.Doux
	)
	note.TextYAlignment = Enum.TextYAlignment.Bottom
	dessiner()
end

-- ---------------------------------------------------------------- promotion

local function carteTitre(grade: Grades.Grade, nouveauPalier: boolean, duree: number)
	local palier = Grades.Palier(grade)
	local ecran = Interface.Ecran()
	local voile = Instance.new("Frame")
	voile.Name = "Promotion"
	voile.Size = UDim2.fromScale(1, 1)
	voile.BackgroundColor3 = RGB(0, 0, 0)
	voile.BackgroundTransparency = 1
	voile.ZIndex = 90
	voile.Parent = ecran
	TweenService:Create(voile, TweenInfo.new(0.4), { BackgroundTransparency = 0.45 }):Play()

	-- rayons de lumière qui tournent derrière le titre
	local rayons = Instance.new("Frame")
	rayons.BackgroundTransparency = 1
	rayons.AnchorPoint = Vector2.new(0.5, 0.5)
	rayons.Position = UDim2.fromScale(0.5, 0.46)
	rayons.Size = UDim2.fromOffset(10, 10)
	rayons.ZIndex = 91
	rayons.Parent = voile
	for i = 0, 7 do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromOffset(1400, 26)
		r.Rotation = i * 22.5
		r.BackgroundColor3 = palier.Couleur
		r.BackgroundTransparency = 1
		r.BorderSizePixel = 0
		r.ZIndex = 91
		r.Parent = rayons
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = r
		TweenService:Create(r, TweenInfo.new(0.6), { BackgroundTransparency = 0.5 }):Play()
	end
	TweenService:Create(rayons, TweenInfo.new(duree, Enum.EasingStyle.Linear), { Rotation = 40 }):Play()

	local function texte(s: string, taille: number, y: number, couleur: Color3, police: Enum.Font): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, y)
		t.Size = UDim2.new(1, 0, 0, taille + 10)
		t.Text = s
		t.TextSize = taille
		t.Font = police
		t.TextColor3 = couleur
		t.TextTransparency = 1
		t.TextStrokeTransparency = 1
		t.ZIndex = 93
		t.Parent = voile
		return t
	end
	local haut = texte("NOUVEAU TITRE", 22, 0.3, palier.Couleur, Enum.Font.GothamBlack)
	local icone = texte(palier.Icone, 70, 0.4, C.Texte, Enum.Font.GothamBlack)
	local nom = texte(string.upper(grade.Nom), 78, 0.52, C.Texte, Enum.Font.GothamBlack)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(palier.Couleur:Lerp(Color3.new(1, 1, 1), 0.35), palier.Couleur2)
	degrade.Rotation = 90
	degrade.Parent = nom
	local echelle = Instance.new("UIScale")
	echelle.Scale = 2.2
	echelle.Parent = nom
	local phrase = texte(grade.Phrase, 22, 0.61, C.Texte, Enum.Font.GothamMedium)
	local suivant = Grades.Suivant(grade.Numero)
	local bas = texte(
		if suivant
			then `Prochain titre : {suivant.Nom} à {Grades.Court(suivant.Abonnes)} abonnés`
			else "Tu as atteint le titre le plus haut.",
		16,
		0.66,
		C.Doux,
		Enum.Font.GothamMedium
	)
	local badge: TextLabel? = nil
	if nouveauPalier then
		badge = texte(
			`✦ NOUVEAU PALIER : {string.upper(palier.Nom)} ✦`,
			20,
			0.72,
			palier.Couleur,
			Enum.Font.GothamBlack
		)
	end

	local function montrer(t: TextLabel, delai: number)
		task.delay(delai, function()
			TweenService:Create(t, TweenInfo.new(0.35), { TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
		end)
	end
	montrer(haut, 0.2)
	montrer(icone, 0.35)
	task.delay(0.5, function()
		TweenService:Create(nom, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
		TweenService
			:Create(echelle, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
		-- éclair blanc au moment où le titre se pose
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 0.35
		flash.ZIndex = 94
		flash.Parent = voile
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		Interface.Confettis()
		Cinematique.Secousse(0.25, 0.3)
	end)
	montrer(phrase, 1.1)
	montrer(bas, 1.5)
	if badge then
		montrer(badge, 1.8)
	end
	task.wait(duree)
	for _, d in voile:GetDescendants() do
		if d:IsA("TextLabel") then
			TweenService:Create(d, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		elseif d:IsA("Frame") then
			TweenService:Create(d, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		end
	end
	TweenService:Create(voile, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	task.wait(0.55)
	voile:Destroy()
end

local function promotion(numero: number, ancien: number)
	local grade = Grades.Liste[numero]
	if not grade then
		return
	end
	local avant = Grades.Liste[ancien]
	local nouveauPalier = avant ~= nil and avant.Palier ~= grade.Palier
	-- on attend la fin d'une autre cinématique
	local t0 = os.clock()
	while Cinematique.Active() and os.clock() - t0 < 30 do
		task.wait(0.3)
	end
	if fenetreClassement then
		ClassementClient.OuvrirClassement()
	end
	Telephone.Ouvrir(false)
	Cinematique.Debut(true)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if humanoide then
		local piste = Anims.Jouer(humanoide, "cheer", false)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
	local duree = if nouveauPalier then 5.4 else 4.6
	task.spawn(carteTitre, grade, nouveauPalier, duree)
	if racine then
		local cf = racine.CFrame
		local cible = cf.Position + V(0, 1.3, 0)
		Cinematique.Suivre(duree + 0.6, function(t)
			local k = t / (duree + 0.6)
			local angle = math.rad(-35 + k * 70)
			local distance = 9 - k * 2.5
			local pos = (cf * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.6 + k * 0.8, -distance)).Position
			return pos, cible
		end)
	else
		task.wait(duree + 0.6)
	end
	Cinematique.Fin()
end

-- ---------------------------------------------------------------- démarrage

function ClassementClient.MettreAJour(nouvelEtat: any)
	etat = nouvelEtat
end

function ClassementClient.Demarrer()
	local ecran = Interface.Ecran()
	local bTrophee = Ui.Bouton(ecran, "🏆", UDim2.fromOffset(56, 56), UDim2.new(0, 16, 1, -140), C.Carte, 28)
	bTrophee.Name = "BoutonClassement"
	Ui.Contour(bTrophee, OR, 2)
	bTrophee.Activated:Connect(function()
		ClassementClient.OuvrirClassement()
	end)
	local bBoutique = Ui.Bouton(ecran, "🛒", UDim2.fromOffset(56, 56), UDim2.new(0, 16, 1, -204), C.Rouge, 28)
	bBoutique.Name = "BoutonBoutique"
	Ui.Contour(bBoutique, RGB(255, 255, 255), 2)
	bBoutique.Activated:Connect(function()
		ClassementClient.OuvrirBoutique()
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, traite: boolean)
		if traite or Cinematique.Active() then
			return
		end
		if input.KeyCode == Enum.KeyCode.L then
			ClassementClient.OuvrirClassement()
		elseif input.KeyCode == Enum.KeyCode.B then
			ClassementClient.OuvrirBoutique()
		end
	end)

	Promotion.OnClientEvent:Connect(function(numero: number, ancien: number)
		task.spawn(promotion, numero, ancien)
	end)
	Merci.OnClientEvent:Connect(function()
		Interface.Confettis()
		task.delay(0.6, function()
			if redessinerBoutique then
				redessinerBoutique()
			end
		end)
	end)

	-- applis du téléphone
	Telephone.App({
		Id = "classement",
		Nom = "Classement",
		Emoji = "🏆",
		Couleur = RGB(200, 150, 30),
		Construire = function(page, e)
			local g = e.Grade
			if not g then
				return
			end
			local palier = Grades.Paliers[g.Palier]
			local barre = string.rep("▰", math.floor(g.Progression * 10))
				.. string.rep("▱", 10 - math.floor(g.Progression * 10))
			local carte = Telephone.Carte(page, 0, `{palier.Icone} {g.Nom} · palier {palier.Nom}`, {
				if g.Suivant
					then `{barre}  prochain : {g.Suivant} à {Grades.Court(g.SuivantAbonnes)}`
					else "Titre maximum atteint 👑",
				`Titre {g.Numero} sur {Grades.Max}`,
			}, RGB(40, 30, 20))
			Telephone.Rangee(carte, 10, {
				{
					Texte = "🌍 Classement mondial",
					Couleur = C.Rouge,
					Action = function()
						ClassementClient.OuvrirClassement()
					end,
				},
			})
			local lignes = {}
			for _, x in Grades.Liste do
				local p = Grades.Paliers[x.Palier]
				local fait = (e.Abonnes or 0) >= x.Abonnes
				table.insert(
					lignes,
					`{if fait then "✔" else "·"} {p.Icone} {x.Nom} — {Grades.Court(x.Abonnes)} abonnés`
				)
			end
			Telephone.Carte(page, 1, "Tous les titres", lignes)
		end,
	})
	Telephone.App({
		Id = "boutique",
		Nom = "Boutique",
		Emoji = "🛒",
		Couleur = RGB(200, 40, 60),
		Construire = function(page, e)
			local b = e.Boutique
			local passes = {}
			for _, p in Produits.Pass do
				if b and b.Passes[p.Cle] then
					table.insert(passes, `{p.Icone} {p.Nom}`)
				end
			end
			local carte = Telephone.Carte(page, 0, "🛒 Boutique ELYX", {
				if #passes > 0 then `Tes pass : {table.concat(passes, ", ")}` else "Aucun pass pour l'instant.",
				if b and b.Viral > 0
					then `🚀 {b.Viral} vidéo(s) boostée(s) en réserve`
					else "Packs d'argent, pass et boosts.",
			})
			Telephone.Rangee(carte, 10, {
				{
					Texte = "💰 Argent",
					Couleur = C.Rouge,
					Action = function()
						ClassementClient.OuvrirBoutique("argent")
					end,
				},
				{
					Texte = "👑 Pass",
					Couleur = C.Fond,
					Action = function()
						ClassementClient.OuvrirBoutique("pass")
					end,
				},
				{
					Texte = "🚀 Boosts",
					Couleur = C.Fond,
					Action = function()
						ClassementClient.OuvrirBoutique("boost")
					end,
				},
			})
		end,
	})
end

return ClassementClient
