--!strict
-- Titres, classement mondial et boutique Robux, côté joueur :
--  · boutons 🏆 et 🛒 à gauche de l'écran (au-dessus du téléphone), touches L et B ;
--  · la fenêtre du classement (8 onglets dont « Amis », podium, top 50, ta place et l'écart avec le suivant) ;
--  · la boutique (packs d'argent, pass, boosts) ;
--  · la cinématique de promotion quand on gagne un nouveau titre.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Produits = require(ReplicatedStorage.Shared.Produits)
local Formats = require(ReplicatedStorage.Shared.Formats)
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
		if cle == "semaine" or cle == "videosem" then
			sous.Text ..= ` · remise à zéro dans {math.ceil(donnees.JoursSemaine)} j`
		elseif cle == "jour" then
			sous.Text ..= " · remise à zéro chaque nuit vers 1 h (heure de Paris)"
		elseif cle == "amis" then
			sous.Text = if donnees.AmisPrets
				then `Toi et tes amis Roblox qui jouent à Creator Life · {#lignes - 1} ami(s) trouvé(s)`
				else "Recherche de tes amis…"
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
		if cle == "amis" and donnees.AmisPrets and #lignes <= 1 then
			local info = Ui.Boite(liste, UDim2.new(1, -10, 0, 74), UDim2.new(), C.Carte, 12)
			local x = Ui.Texte(
				info,
				"👫 Aucun de tes amis Roblox n'a encore lancé Creator Life. Invite-les : dès qu'ils jouent, ils apparaissent ici et tu peux visiter leur appart.",
				UDim2.new(1, -24, 1, -12),
				UDim2.fromOffset(12, 6),
				14,
				C.Doux
			)
			x.TextYAlignment = Enum.TextYAlignment.Center
		elseif not donnees.Dispo then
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
			if cle == "abonnes" or cle == "amis" then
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
			`{t.Icone} {t.Court}`,
			UDim2.fromOffset(l, 38),
			UDim2.fromOffset((i - 1) * (l + 8), 0),
			C.Carte,
			13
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

local function prixReel(id: number, genre: Enum.InfoType, maj: (number) -> ())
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
		if ok and info and (info :: any).PriceInRobux then
			prix[cle] = (info :: any).PriceInRobux
			maj(prix[cle])
		end
	end)
end

local function duree(secondes: number): string
	secondes = math.max(0, math.floor(secondes))
	local j = secondes // 86400
	local h = (secondes % 86400) // 3600
	local m = (secondes % 3600) // 60
	if j > 0 then
		return `{j} j {h} h`
	elseif h > 0 then
		return `{h} h {string.format("%02d", m)}`
	end
	return `{m} min {string.format("%02d", secondes % 60)}`
end

local function ruban(carte: Frame, texte: string, couleur: Color3)
	local e = Ui.Boite(carte, UDim2.fromOffset(170, 24), UDim2.new(0.5, -85, 0, -12), couleur, 12)
	e.ZIndex = carte.ZIndex + 2
	local t = Ui.Texte(e, texte, UDim2.fromScale(1, 1), UDim2.new(), 13, C.Fond, true)
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.ZIndex = e.ZIndex
end

local function boutonAchat(carte: Frame, texte: string, actif: boolean, pos: UDim2?, taille: UDim2?): TextButton
	return Ui.Bouton(
		carte,
		texte,
		taille or UDim2.new(1, -24, 0, 40),
		pos or UDim2.new(0, 12, 1, -52),
		if actif then VERT else C.Fond,
		18
	)
end

local function acheterProduit(d: Produits.Developpeur)
	if d.Id == 0 then
		Interface.Notifier("Bientôt disponible !", "info")
		return
	end
	MarketplaceService:PromptProductPurchase(joueur, d.Id)
end

local function acheterPass(pass: Produits.Pass)
	if pass.Id == 0 then
		Interface.Notifier("Bientôt disponible !", "info")
		return
	end
	MarketplaceService:PromptGamePassPurchase(joueur, pass.Id)
end

local function boutique(): any
	return etat and etat.Boutique or {}
end

-- Carte d'un produit de développeur (argent, boost, coup de pouce, offre)
local function carteProduit(parent: Instance, taille: UDim2, pos: UDim2, d: Produits.Developpeur)
	local b = boutique()
	local deja = d.Unique and b.Packs and b.Packs[Produits.CleUnique(d)] == true
	local c = Ui.Boite(parent, taille, pos, C.Carte, 14)
	Ui.Contour(c, if d.Etiquette then OR else C.Violet, if d.Etiquette then 3 else 1)
	if d.Etiquette then
		ruban(c, d.Etiquette, OR)
	end
	if d.Bonus then
		local bb = Ui.Boite(c, UDim2.fromOffset(74, 26), UDim2.new(1, -82, 0, 16), C.Rouge, 13)
		local t = Ui.Texte(bb, `+{d.Bonus} %`, UDim2.fromScale(1, 1), UDim2.new(), 14, C.Texte, true)
		t.TextXAlignment = Enum.TextXAlignment.Center
	end
	local icone = Ui.Texte(c, d.Icone, UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 18), 50)
	icone.TextXAlignment = Enum.TextXAlignment.Center
	local nom = Ui.Texte(c, d.Nom, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 82), 17, C.Texte, true)
	nom.TextXAlignment = Enum.TextXAlignment.Center
	local y = 108
	if d.Argent and d.Onglet == "argent" or d.Onglet == "offre" and d.Argent and not d.Objets then
		local a = Ui.Texte(
			c,
			`+{Grades.Nombre(d.Argent or 0)} €`,
			UDim2.new(1, -20, 0, 30),
			UDim2.fromOffset(10, y),
			26,
			C.Turquoise,
			true
		)
		a.TextXAlignment = Enum.TextXAlignment.Center
		a.Font = Enum.Font.GothamBlack
		y += 34
	end
	local desc = Ui.Texte(c, d.Description, UDim2.new(1, -24, 0, 52), UDim2.fromOffset(12, y), 13, C.Doux)
	desc.TextXAlignment = Enum.TextXAlignment.Center
	desc.TextYAlignment = Enum.TextYAlignment.Top
	-- boost temporaire déjà actif
	if d.Temp and b.Temp then
		local actifs = {}
		for genre in d.Temp do
			local reste = b.Temp[genre] or 0
			if reste > 0 then
				table.insert(actifs, `{Produits.Temporaires[genre].Icone} {reste} nuit(s)`)
			end
		end
		if #actifs > 0 then
			local x = Ui.Texte(
				c,
				`Actif : {table.concat(actifs, " · ")} (ça s'ajoute)`,
				UDim2.new(1, -24, 0, 18),
				UDim2.new(0, 12, 1, -74),
				12,
				C.Or,
				true
			)
			x.TextXAlignment = Enum.TextXAlignment.Center
		end
	end
	local texte = if deja then "✓ Déjà acheté" elseif d.Id == 0 then "Bientôt" else `R$ {Grades.Nombre(d.Robux)}`
	local bouton = boutonAchat(c, texte, not deja and d.Id ~= 0)
	if not deja then
		prixReel(d.Id, Enum.InfoType.Product, function(p)
			bouton.Text = `R$ {Grades.Nombre(p)}`
		end)
		bouton.Activated:Connect(function()
			acheterProduit(d)
		end)
	end
	return c
end

-- Carte large d'un pack youtubeur (contenu détaillé)
local function cartePack(parent: Instance, taille: UDim2, pos: UDim2, d: Produits.Developpeur, grand: boolean?)
	local b = boutique()
	local deja = b.Packs and b.Packs[Produits.CleUnique(d)] == true
	local c = Ui.Boite(parent, taille, pos, if grand then RGB(48, 20, 40) else C.Carte, 14)
	Ui.Contour(c, if d.Etiquette then OR else C.Rouge, if grand then 3 else 2)
	if d.Etiquette then
		ruban(c, d.Etiquette, OR)
	end
	local tailleIcone = if grand then 72 else 52
	Ui.Texte(c, d.Icone, UDim2.fromOffset(tailleIcone + 10, tailleIcone + 10), UDim2.fromOffset(16, 14), tailleIcone)
	local x0 = tailleIcone + 34
	local nom = Ui.Texte(
		c,
		d.Nom,
		UDim2.new(1, -x0 - 16, 0, 28),
		UDim2.fromOffset(x0, 16),
		if grand then 26 else 20,
		C.Texte,
		true
	)
	nom.Font = Enum.Font.GothamBlack
	Ui.Texte(
		c,
		d.Description,
		UDim2.new(1, -x0 - 16, 0, 36),
		UDim2.fromOffset(x0, if grand then 48 else 42),
		13,
		C.Doux
	)
	local contenuPack: { string } = d.Contenu or {}
	for i, ligne in contenuPack do
		Ui.Texte(
			c,
			`✔ {ligne}`,
			UDim2.new(1, -40, 0, 20),
			UDim2.fromOffset(20, (if grand then 90 else 80) + i * 22),
			14,
			C.Texte
		)
	end
	local texte = if deja then "✓ Déjà acheté" elseif d.Id == 0 then "Bientôt" else `R$ {Grades.Nombre(d.Robux)}`
	local bouton = boutonAchat(
		c,
		texte,
		not deja and d.Id ~= 0,
		if grand then UDim2.new(1, -236, 1, -60) else nil,
		if grand then UDim2.fromOffset(220, 46) else nil
	)
	-- promo : l'ancien prix barré dans le bouton
	local barre = if d.PrixBarre and not deja
		then `<font transparency="0.45"><s>R$ {Grades.Nombre(d.PrixBarre)}</s></font>   `
		else ""
	bouton.Text = barre .. bouton.Text
	if not deja then
		prixReel(d.Id, Enum.InfoType.Product, function(p)
			bouton.Text = barre .. `R$ {Grades.Nombre(p)}`
		end)
		bouton.Activated:Connect(function()
			acheterProduit(d)
		end)
	end
	return c
end

local function cartePass(parent: Instance, taille: UDim2, pos: UDim2, pass: Produits.Pass)
	local b = boutique()
	local possede = b.Passes and b.Passes[pass.Cle] == true
	local inclus = pass.RangVip ~= nil and not possede and (b.Vip or 0) > pass.RangVip
	local c = Ui.Boite(parent, taille, pos, C.Carte, 14)
	Ui.Contour(c, pass.Couleur, if possede then 3 else 2)
	Ui.Texte(c, pass.Icone, UDim2.fromOffset(64, 64), UDim2.fromOffset(14, 10), 46)
	Ui.Texte(c, pass.Nom, UDim2.new(1, -96, 0, 26), UDim2.fromOffset(84, 14), 20, pass.Couleur, true).Font =
		Enum.Font.GothamBlack
	Ui.Texte(c, pass.Description, UDim2.new(1, -96, 0, 34), UDim2.fromOffset(84, 40), 13, C.Doux)
	for i, a in pass.Avantages do
		Ui.Texte(c, `✔ {a}`, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(16, 66 + i * 22), 14, C.Texte)
	end
	local texte = if possede
		then "✓ Possédé"
		elseif inclus then "✓ Inclus dans ton VIP"
		elseif pass.Id == 0 then "Bientôt"
		else `R$ {Grades.Nombre(pass.Robux)}`
	local bouton = boutonAchat(c, texte, not possede and not inclus and pass.Id ~= 0)
	if not possede and not inclus then
		prixReel(pass.Id, Enum.InfoType.GamePass, function(p)
			bouton.Text = `R$ {Grades.Nombre(p)}`
		end)
		bouton.Activated:Connect(function()
			acheterPass(pass)
		end)
	end
	return c
end

-- Colonne d'un niveau VIP
local function carteVip(parent: Instance, taille: UDim2, pos: UDim2, pass: Produits.Pass, recommande: boolean)
	local b = boutique()
	local niveau = b.Vip or 0
	local rang = pass.RangVip or 1
	local possede = niveau >= rang
	local c = Ui.Boite(parent, taille, pos, C.Carte, 16)
	Ui.Contour(c, pass.Couleur, if recommande then 4 else 2)
	local fond = Instance.new("UIGradient")
	fond.Color = ColorSequence.new(pass.Couleur:Lerp(C.Carte, 0.75), C.Carte)
	fond.Rotation = 90
	fond.Parent = c
	if recommande then
		ruban(c, "RECOMMANDÉ", pass.Couleur)
	end
	local icone = Ui.Texte(c, pass.Icone, UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 22), 58)
	icone.TextXAlignment = Enum.TextXAlignment.Center
	local nom = Ui.Texte(c, pass.Nom, UDim2.new(1, -20, 0, 34), UDim2.fromOffset(10, 96), 28, pass.Couleur, true)
	nom.TextXAlignment = Enum.TextXAlignment.Center
	nom.Font = Enum.Font.GothamBlack
	local desc = Ui.Texte(c, pass.Description, UDim2.new(1, -24, 0, 34), UDim2.fromOffset(12, 132), 13, C.Doux)
	desc.TextXAlignment = Enum.TextXAlignment.Center
	desc.TextYAlignment = Enum.TextYAlignment.Top
	local liste = Instance.new("Frame")
	liste.BackgroundTransparency = 1
	liste.Size = UDim2.new(1, -28, 0, 0)
	liste.AutomaticSize = Enum.AutomaticSize.Y
	liste.Position = UDim2.fromOffset(16, 172)
	liste.Parent = c
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = liste
	if rang > 1 then
		local inc =
			Ui.Texte(liste, "Tout le niveau d'avant, plus :", UDim2.new(1, 0, 0, 16), UDim2.new(), 12, C.Doux, true)
		inc.LayoutOrder = 0
	end
	for i, a in pass.Avantages do
		local x = Ui.Texte(liste, a, UDim2.new(1, 0, 0, 0), UDim2.new(), 14, C.Texte, true)
		x.AutomaticSize = Enum.AutomaticSize.Y
		x.LayoutOrder = i
	end
	local texte = if b.Passes and b.Passes[pass.Cle]
		then "✓ Ton niveau"
		elseif possede then "✓ Inclus"
		elseif pass.Id == 0 then "Bientôt"
		else `R$ {Grades.Nombre(pass.Robux)}`
	local bouton =
		boutonAchat(c, texte, not possede and pass.Id ~= 0, UDim2.new(0, 12, 1, -58), UDim2.new(1, -24, 0, 46))
	if not possede then
		prixReel(pass.Id, Enum.InfoType.GamePass, function(p)
			bouton.Text = `R$ {Grades.Nombre(p)}`
		end)
		bouton.Activated:Connect(function()
			acheterPass(pass)
		end)
	end
end

-- largeur utile de la zone de la boutique (744 sur ordinateur, moins sur téléphone)
local LZ = 744

-- nombre de colonnes qui tiennent, avec une largeur minimale par carte
local function colonnesPour(voulues: number, minimum: number): number
	return math.max(1, math.min(voulues, math.floor((LZ + 14) / (minimum + 14))))
end

local function grille(
	zone: Instance,
	elements: { any },
	colonnes: number,
	hauteur: number,
	y0: number,
	dessin: (Instance, UDim2, UDim2, any) -> ()
): number
	colonnes = colonnesPour(colonnes, 228)
	local W = LZ
	local w = (W - (colonnes - 1) * 14) / colonnes
	for i, e in elements do
		local col = (i - 1) % colonnes
		local lig = (i - 1) // colonnes
		dessin(zone, UDim2.fromOffset(w, hauteur), UDim2.fromOffset(col * (w + 14), y0 + lig * (hauteur + 20)), e)
	end
	local lignes = math.ceil(#elements / colonnes)
	return y0 + lignes * (hauteur + 20)
end

local function titreSection(zone: Instance, texte: string, y: number): TextLabel
	local t = Ui.Texte(zone, texte, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, y), 17, C.Or, true)
	t.Font = Enum.Font.GothamBlack
	return t
end

function ClassementClient.OuvrirBoutique(ongletDepart: string?)
	if fenetreBoutique then
		fenetreBoutique:Destroy()
		fenetreBoutique = nil
		redessinerBoutique = nil
		return
	end
	Telephone.Ouvrir(false)
	-- sur téléphone (ou petit écran) : onglets en haut et cartes en liste verticale
	local vue = workspace.CurrentCamera.ViewportSize
	local mobile = vue.X < 1000 or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	local largeurF, hauteurF = 1000, 680
	if mobile then
		local echelle = if vue.X < 700 then 0.8 else 0.85
		largeurF = math.floor((vue.X - 20) / echelle)
		hauteurF = math.floor((vue.Y - 20) / echelle)
	end
	local f, contenu = Ui.Fenetre("🛒  BOUTIQUE ELYX", largeurF, hauteurF, 80)
	fenetreBoutique = f
	LZ = if mobile then largeurF - 40 - 10 else 744
	Ui.Contour(f, C.Rouge, 2)
	local function fermer()
		f:Destroy()
		if fenetreBoutique == f then
			fenetreBoutique = nil
			redessinerBoutique = nil
		end
	end
	boutonFermer(f, fermer)

	-- bandeau d'état : VIP et boosts actifs
	local bandeau = Ui.Texte(contenu, "", UDim2.new(1, -300, 0, 20), UDim2.fromOffset(240, -38), 14, C.Doux, true)
	bandeau.TextXAlignment = Enum.TextXAlignment.Right

	if mobile and LZ < 760 then
		bandeau.Visible = false
	end
	local onglet = ongletDepart or "une"
	local zone = if mobile
		then Ui.Liste(contenu, UDim2.new(1, 0, 1, -54), UDim2.fromOffset(0, 54), 0)
		else Ui.Liste(contenu, UDim2.new(1, -206, 1, 0), UDim2.fromOffset(206, 0), 0)
	-- barre d'onglets horizontale (téléphone)
	local barre: ScrollingFrame? = nil
	if mobile then
		local sf = Instance.new("ScrollingFrame")
		sf.Size = UDim2.new(1, 0, 0, 46)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 0
		sf.ScrollingDirection = Enum.ScrollingDirection.X
		sf.AutomaticCanvasSize = Enum.AutomaticSize.X
		sf.CanvasSize = UDim2.new()
		sf.Parent = contenu
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.Padding = UDim.new(0, 8)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = sf
		barre = sf
	end
	local layout = zone:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout:Destroy() -- placement à la main
	end
	zone.AutomaticCanvasSize = Enum.AutomaticSize.None
	local boutons: { [string]: TextButton } = {}
	local minuteurs: { { Label: TextLabel, Fin: number, Avant: string } } = {}

	local function minuteur(label: TextLabel, secondes: number, avant: string)
		table.insert(minuteurs, { Label = label, Fin = os.clock() + secondes, Avant = avant })
		label.Text = avant .. duree(secondes)
	end

	-- filtres de prix (onglets en liste)
	local filtre = "tout"
	local FILTRES = {
		{ Cle = "tout", Nom = "Tout" },
		{ Cle = "petit", Nom = "Moins de 200 R$" },
		{ Cle = "moyen", Nom = "200 à 800 R$" },
		{ Cle = "gros", Nom = "Plus de 800 R$" },
	}
	local dessiner: () -> ()
	local function filtrer(liste: { any }): { any }
		if filtre == "tout" then
			return liste
		end
		local res = {}
		for _, d in liste do
			local r = d.Robux
			if
				(filtre == "petit" and r < 200)
				or (filtre == "moyen" and r >= 200 and r <= 800)
				or (filtre == "gros" and r > 800)
			then
				table.insert(res, d)
			end
		end
		return res
	end
	local function filtres(y: number): number
		local x = 0
		for _, f in FILTRES do
			local largeur = 24 + utf8.len(f.Nom) :: number * 8
			if x > 0 and x + largeur > LZ then
				x = 0
				y += 38
			end
			local b = Ui.Bouton(
				zone,
				f.Nom,
				UDim2.fromOffset(largeur, 30),
				UDim2.fromOffset(x, y),
				if f.Cle == filtre then C.Violet else C.Carte,
				13
			)
			b.Activated:Connect(function()
				filtre = f.Cle
				dessiner()
			end)
			x += largeur + 8
		end
		return y + 44
	end

	dessiner = function()
		local b = boutique()
		for c, bt in boutons do
			bt.BackgroundColor3 = if c == onglet then C.Rouge else C.Carte
		end
		for _, e in zone:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		table.clear(minuteurs)
		zone.CanvasPosition = Vector2.zero
		-- bandeau
		local morceaux = {}
		local niveauVip = b.Vip or 0
		if niveauVip > 0 then
			table.insert(morceaux, ({ "👑 VIP", "💜 VIP+", "🔥 VIP Légende" })[niveauVip])
		end
		for genre, info in Produits.Temporaires do
			local reste = b.Temp and b.Temp[genre] or 0
			if reste > 0 then
				table.insert(morceaux, `{info.Icone} {info.Nom} : {reste} nuit(s)`)
			end
		end
		if (b.Viral or 0) > 0 then
			table.insert(morceaux, `🚀 {b.Viral} vidéo(s) boostée(s)`)
		end
		if (b.Idees or 0) > 0 then
			table.insert(morceaux, `💡 {b.Idees} vidéo(s) inspirée(s)`)
		end
		bandeau.Text = table.concat(morceaux, "   ·   ")

		local y = 16
		if onglet == "une" then
			-- offre de bienvenue
			local debut = Produits.ParCle("pack_debut")
			local starter = Produits.ParCle("starter_promo")
			if starter and (b.Starter or 0) > 0 then
				cartePack(zone, UDim2.fromOffset(LZ, 200), UDim2.fromOffset(0, y), starter, true)
				local t = Ui.Texte(
					zone,
					"",
					UDim2.fromOffset(300, 22),
					UDim2.fromOffset(LZ - 314, y + 200 - 46 - 42),
					15,
					C.Rouge,
					true
				)
				t.TextXAlignment = Enum.TextXAlignment.Right
				minuteur(t, b.Starter, "⏳ Prix fou encore ")
				y += 224
			end
			if debut and (b.Debut or 0) > 0 then
				cartePack(zone, UDim2.fromOffset(LZ, 200), UDim2.fromOffset(0, y), debut, true)
				local t = Ui.Texte(
					zone,
					"",
					UDim2.fromOffset(300, 22),
					UDim2.fromOffset(LZ - 314, y + 200 - 46 - 42),
					15,
					C.Rouge,
					true
				)
				t.TextXAlignment = Enum.TextXAlignment.Right
				minuteur(t, b.Debut, "⏳ Se termine dans ")
				y += 224
			end
			-- pack de saison (idée 44)
			local packSaison = if b.Saison and b.Saison ~= "" then Produits.ParCle("pack_" .. b.Saison) else nil
			if packSaison then
				cartePack(zone, UDim2.fromOffset(LZ, 200), UDim2.fromOffset(0, y), packSaison, true)
				local t = Ui.Texte(
					zone,
					"",
					UDim2.fromOffset(320, 22),
					UDim2.fromOffset(LZ - 334, y + 200 - 46 - 42),
					15,
					C.Or,
					true
				)
				t.TextXAlignment = Enum.TextXAlignment.Right
				minuteur(t, b.FinSaison or 0, "⏳ Fin de l'événement dans ")
				y += 224
			end
			-- offres du jour : bannière animée (idée 46)
			local banniere = Ui.Boite(zone, UDim2.fromOffset(LZ, 64), UDim2.fromOffset(0, y), C.Rouge, 14)
			banniere.ClipsDescendants = true
			local fondAnime = Instance.new("UIGradient")
			fondAnime.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 59, 92)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(139, 108, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 59, 92)),
			})
			fondAnime.Parent = banniere
			local reflet = Instance.new("Frame")
			reflet.BorderSizePixel = 0
			reflet.BackgroundColor3 = Color3.new(1, 1, 1)
			reflet.BackgroundTransparency = 0.75
			reflet.Size = UDim2.new(0, 60, 2, 0)
			reflet.AnchorPoint = Vector2.new(0.5, 0.5)
			reflet.Rotation = 20
			reflet.Position = UDim2.new(-0.1, 0, 0.5, 0)
			reflet.Parent = banniere
			local grandTitre = Ui.Texte(
				banniere,
				"🎯 OFFRES DU JOUR",
				UDim2.new(0.6, 0, 0, 36),
				UDim2.fromOffset(18, 6),
				24,
				C.Texte,
				true
			)
			grandTitre.Font = Enum.Font.GothamBlack
			local titre = Ui.Texte(
				banniere,
				"",
				UDim2.new(0.6, 0, 0, 18),
				UDim2.fromOffset(18, 40),
				14,
				Color3.fromRGB(255, 235, 240),
				true
			)
			minuteur(titre, b.FinOffres or 0, "Nouvelles offres dans ")
			local horloge = Ui.Texte(banniere, "⏰", UDim2.fromOffset(60, 64), UDim2.new(1, -74, 0, 0), 38)
			horloge.TextXAlignment = Enum.TextXAlignment.Center
			task.spawn(function()
				local t0 = os.clock()
				while banniere.Parent do
					local t = os.clock() - t0
					fondAnime.Offset = Vector2.new(math.sin(t * 0.8) * 0.5, 0)
					reflet.Position = UDim2.new(((t * 0.45) % 1.6) - 0.2, 0, 0.5, 0)
					horloge.Rotation = math.sin(t * 6) * (if (b.FinOffres or 99999) - t < 3600 then 18 else 6)
					task.wait()
				end
			end)
			-- les cartes du jour arrivent en glissant
			local avantCartes: { [Instance]: boolean } = {}
			for _, e in zone:GetChildren() do
				avantCartes[e] = true
			end
			task.defer(function()
				local n = 0
				for _, e in zone:GetChildren() do
					if not avantCartes[e] and e:IsA("GuiObject") and e.Position.Y.Offset > y then
						n += 1
						if n > 6 then
							break
						end
						local fin = e.Position
						e.Position = fin + UDim2.fromOffset(0, 40)
						TweenService:Create(
							e,
							TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, n * 0.06),
							{ Position = fin }
						):Play()
					end
				end
			end)
			y += 76
			if b.Palier then
				Ui.Texte(
					zone,
					`Choisies pour ton titre « {b.Palier} »`,
					UDim2.new(1, 0, 0, 18),
					UDim2.fromOffset(0, y),
					13,
					C.Doux
				)
				y += 24
			end
			local offres = {}
			for _, cle in b.Offres or {} do
				local d = Produits.ParCle(cle)
				if d then
					table.insert(offres, d)
				end
			end
			y = grille(zone, offres, 2, 250, y, carteProduit)
			-- recommandés pour ton format
			local recos = {}
			for _, cle in b.Recommandes or {} do
				local d = Produits.ParCle(cle)
				if d then
					table.insert(recos, d)
				end
			end
			if #recos > 0 then
				local nomFormat = if b.Format == "live"
					then "Lives"
					elseif b.Format and Formats.Obtenir(b.Format) then string.lower(
						(Formats.Obtenir(b.Format) :: any).Nom
					)
					else nil
				titreSection(
					zone,
					if nomFormat
						then `⭐ RECOMMANDÉS POUR TOI · ton format : {nomFormat}`
						else "⭐ RECOMMANDÉS POUR TOI",
					y
				)
				y += 34
				y = grille(zone, recos, 3, 258, y, function(z, t, p, d)
					if d.Onglet == "pack" then
						cartePack(z, t, p, d)
					else
						carteProduit(z, t, p, d)
					end
				end)
			end
			-- VIP mis en avant
			titreSection(zone, "👑 DEVIENS VIP", y)
			y += 34
			local vips = {}
			for _, p in Produits.Pass do
				if p.RangVip then
					table.insert(vips, p)
				end
			end
			local nc = colonnesPour(3, 200)
			local w = (LZ - (nc - 1) * 14) / nc
			for i, p in vips do
				local col, lig = (i - 1) % nc, (i - 1) // nc
				local c = Ui.Bouton(
					zone,
					"",
					UDim2.fromOffset(w, 74),
					UDim2.fromOffset(col * (w + 14), y + lig * 88),
					C.Carte,
					16
				)
				Ui.Contour(c, p.Couleur, 2)
				Ui.Texte(
					c,
					`{p.Icone} {p.Nom}`,
					UDim2.new(1, -20, 0, 26),
					UDim2.fromOffset(12, 10),
					18,
					p.Couleur,
					true
				).Font =
					Enum.Font.GothamBlack
				Ui.Texte(c, p.Avantages[2] or "", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 40), 13, C.Doux)
				c.Activated:Connect(function()
					onglet = "vip"
					dessiner()
				end)
			end
			y += 94 + (math.ceil(#vips / nc) - 1) * 88
		elseif onglet == "argent" or onglet == "temp" or onglet == "conso" then
			local liste = {}
			for _, d in Produits.Developpeur do
				if d.Onglet == onglet then
					table.insert(liste, d)
				end
			end
			local intro = if onglet == "argent"
				then "💰 De l'argent du jeu, tout de suite. Plus le pack est gros, plus il y a de bonus."
				elseif onglet == "temp" then "⏳ Des boosts de quelques nuits. En racheter un ajoute des nuits."
				else "⚡ Des coups de pouce à usage unique, pour quand ça presse."
			titreSection(zone, intro, y).TextColor3 = C.Doux
			y += 34
			y = filtres(y)
			y = grille(zone, filtrer(liste), if onglet == "temp" then 2 else 3, 258, y, carteProduit)
		elseif onglet == "pack" then
			titreSection(zone, "🎒 Des setups complets livrés tout de suite. Un seul achat par pack.", y).TextColor3 =
				C.Doux
			y += 34
			local liste = {}
			for _, d in Produits.Developpeur do
				local visible = if d.Limite == "debut"
					then (b.Debut or 0) > 0
					elseif d.Limite == "starter" then (b.Starter or 0) > 0
					elseif d.Limite == "apres_starter" then (b.Starter or 0) == 0
					elseif d.Limite and d.Limite:sub(1, 7) == "saison_" then d.Limite == "saison_" .. (b.Saison or "")
					else true
				if d.Onglet == "pack" and visible then
					table.insert(liste, d)
				end
			end
			y = grille(zone, liste, 2, 230, y, function(z, t, p, d)
				cartePack(z, t, p, d)
			end)
			local note = Ui.Texte(
				zone,
				"Si tu as déjà un objet du pack (ou mieux), on te rembourse son prix en argent du jeu.",
				UDim2.new(1, 0, 0, 20),
				UDim2.fromOffset(0, y),
				13,
				C.Doux
			)
			note.TextXAlignment = Enum.TextXAlignment.Center
			y += 30
		elseif onglet == "achats" then
			local journal = b.Journal or {}
			titreSection(
				zone,
				`🧾 Tes {#journal} derniers achats · {Grades.Nombre(b.Depense or 0)} R$ au total. Merci ❤`,
				y
			).TextColor3 =
				C.Doux
			y += 34
			if #journal == 0 then
				local vide = Ui.Texte(
					zone,
					"Aucun achat pour l'instant. Tout ce que tu achètes apparaît ici, avec la date et ce que tu as reçu.",
					UDim2.fromOffset(LZ, 60),
					UDim2.fromOffset(0, y),
					15,
					C.Doux
				)
				vide.TextXAlignment = Enum.TextXAlignment.Center
				y += 70
			end
			for _, a in journal do
				local ligne = Ui.Boite(zone, UDim2.fromOffset(LZ, 62), UDim2.fromOffset(0, y), C.Carte, 12)
				local test = string.sub(a.Details or "", 1, 4) == "TEST"
				Ui.Texte(
					ligne,
					`<b>{a.Nom}</b>`,
					UDim2.new(1, -260, 0, 22),
					UDim2.fromOffset(16, 8),
					16,
					if test then C.Doux else C.Texte
				)
				local d =
					Ui.Texte(ligne, a.Details or "", UDim2.new(1, -260, 0, 22), UDim2.fromOffset(16, 32), 13, C.Doux)
				d.TextTruncate = Enum.TextTruncate.AtEnd
				d.TextWrapped = false
				local quand = Ui.Texte(
					ligne,
					os.date("%d/%m/%Y  %H:%M", a.Date or 0),
					UDim2.fromOffset(160, 22),
					UDim2.new(1, -244, 0, 20),
					13,
					C.Doux
				)
				quand.TextXAlignment = Enum.TextXAlignment.Right
				local prix = Ui.Texte(
					ligne,
					if (a.Robux or 0) > 0 then `R$ {Grades.Nombre(a.Robux)}` else "test",
					UDim2.fromOffset(70, 22),
					UDim2.new(1, -82, 0, 20),
					15,
					C.Or,
					true
				)
				prix.TextXAlignment = Enum.TextXAlignment.Right
				y += 70
			end
		elseif onglet == "vip" then
			titreSection(zone, "👑 Trois niveaux de VIP, pour toujours. Chaque niveau inclut celui d'avant.", y).TextColor3 =
				C.Doux
			y += 34
			local vips = {}
			for _, p in Produits.Pass do
				if p.RangVip then
					table.insert(vips, p)
				end
			end
			local nc = colonnesPour(3, 220)
			local w = (LZ - (nc - 1) * 14) / nc
			for i, p in vips do
				local col, lig = (i - 1) % nc, (i - 1) // nc
				carteVip(
					zone,
					UDim2.fromOffset(w, 470),
					UDim2.fromOffset(col * (w + 14), y + 12 + lig * 490),
					p,
					i == 2
				)
			end
			y += 500 + (math.ceil(#vips / nc) - 1) * 490
		else -- style, pass
			local liste = {}
			for _, p in Produits.Pass do
				if p.Onglet == onglet then
					table.insert(liste, p)
				end
			end
			local intro = if onglet == "style"
				then "✨ Pour qu'on te reconnaisse de loin. Pour toujours."
				else "🔓 Des avantages permanents pour ta chaîne."
			titreSection(zone, intro, y).TextColor3 = C.Doux
			y += 34
			y = filtres(y)
			y = grille(zone, filtrer(liste), 2, 236, y, cartePass)
		end
		zone.CanvasSize = UDim2.fromOffset(0, y + 16)
	end
	redessinerBoutique = dessiner

	for i, o in Produits.Onglets do
		local b = Ui.Bouton(
			barre or contenu,
			`{o.Icone} {o.Nom}`,
			if barre then UDim2.fromOffset(0, 44) else UDim2.fromOffset(190, 50),
			UDim2.fromOffset(0, (i - 1) * 58),
			C.Carte,
			16
		)
		b.LayoutOrder = i
		if barre then
			b.AutomaticSize = Enum.AutomaticSize.X
			b.TextWrapped = false
			local padD = Instance.new("UIPadding")
			padD.PaddingRight = UDim.new(0, 16)
			padD.Parent = b
		end
		b.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 16)
		pad.Parent = b
		boutons[o.Cle] = b
		b.Activated:Connect(function()
			onglet = o.Cle
			filtre = "tout"
			dessiner()
		end)
	end
	do
		local b = Ui.Bouton(
			barre or contenu,
			"🧾 Mes achats",
			if barre then UDim2.fromOffset(0, 44) else UDim2.fromOffset(190, 40),
			UDim2.fromOffset(0, #Produits.Onglets * 58 + 6),
			C.Fond,
			14
		)
		b.LayoutOrder = 99
		if barre then
			b.AutomaticSize = Enum.AutomaticSize.X
			b.TextWrapped = false
			local padD = Instance.new("UIPadding")
			padD.PaddingRight = UDim.new(0, 16)
			padD.Parent = b
		end
		b.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 16)
		pad.Parent = b
		boutons.achats = b
		b.Activated:Connect(function()
			onglet = "achats"
			dessiner()
		end)
	end
	local note = Ui.Texte(
		contenu,
		"Tout le jeu peut se finir sans rien acheter. Chaque achat soutient ELYX Studio ❤",
		UDim2.fromOffset(190, 56),
		UDim2.new(0, 0, 1, -56),
		11,
		C.Doux
	)
	note.TextYAlignment = Enum.TextYAlignment.Bottom
	note.Visible = not mobile
	dessiner()
	task.spawn(function()
		while f.Parent do
			for _, m in minuteurs do
				if m.Label.Parent then
					m.Label.Text = m.Avant .. duree(m.Fin - os.clock())
				end
			end
			task.wait(1)
		end
	end)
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

	-- nom animé (arc-en-ciel, VIP Légende) au-dessus de la tête
	task.spawn(function()
		local t = 0
		while true do
			t += task.wait(0.05)
			local perso = joueur.Character
			local tete = perso and perso:FindFirstChild("Head")
			local bb = tete and tete:FindFirstChild("TitreCreateur")
			local anime = bb and bb:GetAttribute("Anime")
			if bb and anime then
				local nom = bb:FindFirstChild("Nom")
				local g = nom and nom:FindFirstChild("Degrade") :: UIGradient?
				if g then
					g.Offset = if anime == "arc"
						then Vector2.new(math.sin(t * 1.3) * 0.5, 0)
						else Vector2.new((t * 0.7) % 2 - 1, 0)
				end
			end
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
		Groupe = "moi",
		Onglet = "Classement",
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
