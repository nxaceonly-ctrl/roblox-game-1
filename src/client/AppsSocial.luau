--!strict
-- Lot 5 · social : l'appli Amis du téléphone (visites, likes, cadeaux, parrainage, défi mondial,
-- phrase de profil) et la carte de profil à partager (4 styles).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Telephone = require(script.Parent.Telephone)
local Interface = require(script.Parent.Interface)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local joueur = Players.LocalPlayer
local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local function action(nom: string, a: any?, b: any?): () -> ()
	return function()
		ActionTel:FireServer(nom, a, b)
	end
end

local function nombre(x: number): string
	return Grades.Nombre(x)
end

local function duree(s: number): string
	s = math.max(0, math.floor(s))
	local j = s // 86400
	local h = (s % 86400) // 3600
	return if j > 0 then `{j} j {h} h` else `{h} h {string.format("%02d", (s % 3600) // 60)}`
end

local function champ(carte: Frame, ordre: number, texte: string, indice: string, envoyer: (string) -> ())
	local ligne = Instance.new("Frame")
	ligne.BackgroundTransparency = 1
	ligne.Size = UDim2.new(1, 0, 0, 32)
	ligne.LayoutOrder = ordre
	ligne.Parent = carte
	local boite = Instance.new("TextBox")
	boite.Size = UDim2.new(1, -74, 1, 0)
	boite.BackgroundColor3 = C.Fond
	boite.TextColor3 = C.Texte
	boite.PlaceholderText = indice
	boite.PlaceholderColor3 = C.Doux
	boite.Text = texte
	boite.ClearTextOnFocus = false
	boite.Font = Enum.Font.GothamMedium
	boite.TextSize = 13
	boite.TextXAlignment = Enum.TextXAlignment.Left
	boite.Parent = ligne
	Interface.Coins(boite, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.Parent = boite
	local ok = Ui.Bouton(ligne, "OK", UDim2.fromOffset(66, 32), UDim2.new(1, -66, 0, 0), C.Rouge, 14)
	ok.Activated:Connect(function()
		envoyer(boite.Text)
	end)
end

-- ---------------------------------------------------------------- carte de profil (idée 42)

local STYLES = {
	{ Nom = "Classique", Haut = Color3.fromRGB(40, 30, 90), Bas = Color3.fromRGB(14, 11, 31), Bord = C.Violet },
	{
		Nom = "Néon",
		Haut = Color3.fromRGB(255, 40, 180),
		Bas = Color3.fromRGB(20, 200, 255),
		Bord = Color3.new(1, 1, 1),
	},
	{
		Nom = "Or",
		Haut = Color3.fromRGB(255, 214, 110),
		Bas = Color3.fromRGB(150, 95, 20),
		Bord = Color3.fromRGB(255, 240, 190),
	},
	{
		Nom = "ELYX",
		Haut = Color3.fromRGB(200, 20, 40),
		Bas = Color3.fromRGB(10, 6, 8),
		Bord = Color3.fromRGB(255, 59, 92),
	},
}
local styleCarte = 1
local carteOuverte: Frame? = nil

local function ouvrirCarte(e: any)
	if carteOuverte then
		carteOuverte:Destroy()
		carteOuverte = nil
	end
	local so = e.Social or {}
	local car = e.Carriere and e.Carriere.Profil
	local ecran = Interface.Ecran()
	local voile = Instance.new("Frame")
	voile.Name = "CarteProfil"
	voile.Size = UDim2.fromScale(1, 1)
	voile.BackgroundColor3 = Color3.new(0, 0, 0)
	voile.BackgroundTransparency = 0.35
	voile.ZIndex = 85
	voile.Parent = ecran
	carteOuverte = voile

	local function dessiner()
		for _, x in voile:GetChildren() do
			x:Destroy()
		end
		local st = STYLES[styleCarte]
		local carte = Ui.Boite(voile, UDim2.fromOffset(560, 320), UDim2.new(0.5, -280, 0.5, -190), st.Haut, 22)
		carte.ZIndex = 86
		Ui.Contour(carte, st.Bord, 3)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(st.Haut, st.Bas)
		g.Rotation = 120
		g.Parent = carte
		local function t(
			texte: string,
			x: number,
			y: number,
			w: number,
			taille: number,
			couleur: Color3,
			gras: boolean?
		)
			local l =
				Ui.Texte(carte, texte, UDim2.fromOffset(w, taille + 8), UDim2.fromOffset(x, y), taille, couleur, gras)
			l.ZIndex = 87
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.TextStrokeTransparency = 0.7
			return l
		end
		local photo = Instance.new("ImageLabel")
		photo.Size = UDim2.fromOffset(130, 130)
		photo.Position = UDim2.fromOffset(24, 24)
		photo.BackgroundColor3 = Color3.new(1, 1, 1)
		photo.BackgroundTransparency = 0.85
		photo.ZIndex = 87
		photo.Parent = carte
		Interface.Coins(photo, 65)
		Ui.Contour(photo, st.Bord, 3)
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(
					joueur.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size180x180
				)
			end)
			if ok then
				photo.Image = image
			end
		end)
		local abonnes = e.Abonnes or 0
		local grade = Grades.Pour(abonnes)
		local palier = Grades.Palier(grade)
		t(joueur.DisplayName, 176, 26, 360, 30, C.Texte, true).Font = Enum.Font.GothamBlack
		t(`{palier.Icone} {grade.Nom} · palier {palier.Nom}`, 176, 64, 360, 16, palier.Couleur, true)
		t(`👥 {nombre(abonnes)} abonnés`, 176, 92, 360, 18, C.Texte, true)
		t(
			`👁 {nombre(e.VuesTotales or 0)} vues · 🎬 {nombre(e.NombreVideos or 0)} vidéos`,
			176,
			118,
			360,
			15,
			C.Texte
		)
		if car then
			t(
				`⭐ Meilleure vidéo : {nombre(car.Meilleure or 0)} vues · {car.Format or ""}`,
				24,
				170,
				510,
				15,
				C.Texte
			)
		end
		t(`👍 {so.Likes or 0} likes d'amis · 🤝 {so.Filleuls or 0} filleul(s)`, 24, 196, 510, 15, C.Texte)
		if so.Phrase and so.Phrase ~= "" then
			local ph = t(`« {so.Phrase} »`, 24, 224, 510, 17, C.Texte, true)
			ph.Font = Enum.Font.GothamBold
		end
		t(`Mon code : {so.Code or ""}`, 24, 272, 260, 16, C.Or, true)
		local tampon = t("CREATOR LIFE · ELYX STUDIO", 300, 276, 236, 12, C.Texte, true)
		tampon.TextXAlignment = Enum.TextXAlignment.Right

		local barre = Ui.Boite(voile, UDim2.fromOffset(560, 50), UDim2.new(0.5, -280, 0.5, 144), C.Fond, 14)
		barre.ZIndex = 86
		local b1 =
			Ui.Bouton(barre, `🎨 Style : {st.Nom}`, UDim2.fromOffset(200, 38), UDim2.fromOffset(6, 6), C.Violet, 15)
		b1.ZIndex = 87
		b1.Activated:Connect(function()
			styleCarte = styleCarte % #STYLES + 1
			dessiner()
		end)
		local info = Ui.Texte(
			barre,
			"📸 Capture d'écran pour la partager !",
			UDim2.fromOffset(220, 38),
			UDim2.fromOffset(212, 6),
			13,
			C.Doux
		)
		info.ZIndex = 87
		local b2 = Ui.Bouton(barre, "Fermer", UDim2.fromOffset(110, 38), UDim2.new(1, -116, 0, 6), C.Rouge, 15)
		b2.ZIndex = 87
		b2.Activated:Connect(function()
			voile:Destroy()
			carteOuverte = nil
		end)
		carte.Position = UDim2.new(0.5, -280, 0.5, -150)
		TweenService:Create(carte, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
			Position = UDim2.new(0.5, -280, 0.5, -190),
		}):Play()
	end
	dessiner()
end

-- ---------------------------------------------------------------- appli Amis

Telephone.App({
	Id = "amis",
	Nom = "Amis",
	Emoji = "👫",
	Couleur = Color3.fromRGB(46, 170, 140),
	Construire = function(page, e)
		local so = e.Social
		if not so then
			return
		end
		-- mon profil public
		local moi = Telephone.Carte(page, 0, "🪪 Mon profil public", {
			`👍 {so.Likes} likes reçus · 🏠 {so.Visites} visite(s) faite(s)`,
			"Ta phrase s'affiche au Hall of Fame (si tu es dans le top 3), sur ta carte et quand on visite ton appart.",
		}, Color3.fromRGB(20, 60, 55))
		champ(moi, 10, so.Phrase or "", "Ta phrase de profil (60 caractères)", function(texte)
			ActionTel:FireServer("social_phrase", texte)
		end)
		Telephone.Rangee(moi, 20, {
			{
				Texte = "🪪 Ma carte à partager",
				Couleur = C.Rouge,
				Action = function()
					Telephone.Ouvrir(false)
					ouvrirCarte(e)
				end,
			},
		})

		-- défi mondial
		local m = so.Monde
		if m then
			local pct = math.clamp(m.Total / math.max(1, m.But), 0, 1)
			local n = math.floor(pct * 10 + 0.5)
			local carte = Telephone.Carte(page, 1, `🌍 Défi mondial : {m.Emoji} {m.Texte}`, {
				`{string.rep("▰", n)}{string.rep("▱", 10 - n)}  {math.floor(pct * 100)} % · {nombre(m.Total)} / {nombre(
					m.But
				)}`,
				`Ta part : {nombre(m.Contrib)}{if m.Contrib < m.Seuil
					then `  (il faut {nombre(m.Seuil)} pour les récompenses)`
					else " ✓"}`,
				`⏳ Fin dans {duree(m.Fin)}`,
			}, Color3.fromRGB(20, 40, 70))
			local boutons = {}
			for i, pal in m.Paliers do
				table.insert(boutons, {
					Texte = if pal.Reclame
						then `{pal.Pct} % ✓`
						elseif pal.Atteint then `🎁 {pal.Pct} % : {nombre(pal.Recompense)} €`
						else `🔒 {pal.Pct} %`,
					Couleur = if pal.Atteint and not pal.Reclame then C.Turquoise else C.Fond,
					Action = action("social_monde", i),
				})
			end
			Telephone.Rangee(carte, 20, boutons)
		end

		-- parrainage
		local par = Telephone.Carte(page, 2, "🤝 Parrainage", {
			`Ton code : {so.Code}  ·  {so.Filleuls} filleul(s)`,
			"Donne-le à un ami qui commence : il gagne 1 500 € et 3 inspirations, toi 2 500 € par filleul.",
		})
		if so.CodeOuvert then
			champ(par, 10, "", "Le code d'un ami (CL-…)", function(texte)
				ActionTel:FireServer("social_code", texte)
			end)
		elseif so.Parrain then
			Ui.Texte(par, "✓ Tu as déjà un parrain.", UDim2.new(1, 0, 0, 18), UDim2.new(), 13, C.Turquoise).LayoutOrder =
				10
		end

		-- les amis
		if #so.Amis == 0 then
			Telephone.Carte(page, 3, "👫 Tes amis", {
				"Aucun ami Roblox ne joue encore à Creator Life (ou la liste charge…).",
				"Invite-les avec ton code : tu pourras visiter leur appart, liker leur chaîne et leur offrir des cadeaux.",
			})
		end
		for i, a in so.Amis do
			local lignes = { `{a.Titre} · {nombre(a.Abonnes)} abonnés · 👍 {a.Likes}` }
			if a.Phrase ~= "" then
				table.insert(lignes, `« {a.Phrase} »`)
			end
			local carte = Telephone.Carte(page, 10 + i, `👤 {a.Nom}`, lignes)
			Telephone.Rangee(carte, 20, {
				{
					Texte = "🏠 Visiter",
					Couleur = C.Violet,
					Action = function()
						Telephone.Ouvrir(false)
						ActionTel:FireServer("social_visiter", a.Id)
					end,
				},
				{
					Texte = if a.Aime then "👍 ✓" else "👍 Liker",
					Couleur = if a.Aime then C.Fond else C.Turquoise,
					Action = action("social_like", a.Id),
				},
				{
					Texte = if a.Cadeau then "🎁 ✓" else "🎁 500 €",
					Couleur = if a.Cadeau then C.Fond else C.Or,
					Action = action("social_cadeau", a.Id, 500),
				},
			})
		end
	end,
})

return {}
