--!strict
-- Le téléphone du joueur (touche P ou bouton 📱). Chaque appli est enregistrée avec Telephone.App,
-- ce qui permet d'en ajouter facilement (messages, carte, banque… dans les lots suivants).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Formats = require(ReplicatedStorage.Shared.Formats)
local Tendances = require(ReplicatedStorage.Shared.Tendances)
local Spots = require(ReplicatedStorage.Shared.Spots)
local Ui = require(script.Parent.Ui)
local Interface = require(script.Parent.Interface)

local C = Ui.C
local Telephone = {}

type App = {
	Id: string,
	Nom: string,
	Emoji: string,
	Couleur: Color3,
	Construire: (page: ScrollingFrame, etat: any) -> (),
	Groupe: string?, -- rangée dans une appli à onglets (ex. « moi ») au lieu de l'accueil
	Onglet: string?, -- nom de l'onglet dans cette appli
}
local apps: { App } = {}
local groupes: { [string]: { App } } = {}
local etat: any = nil
local edition = false
local perso: { Ordre: { string }, Caches: { string }, Fond: string }? = nil

-- fonds d'écran de l'accueil (dégradés)
local FONDS: { { Id: string, Nom: string, Haut: Color3, Bas: Color3 } } = {
	{ Id = "nuit", Nom = "Nuit", Haut = Color3.fromRGB(30, 22, 70), Bas = Color3.fromRGB(10, 8, 22) },
	{ Id = "aurore", Nom = "Aurore", Haut = Color3.fromRGB(255, 120, 90), Bas = Color3.fromRGB(90, 40, 140) },
	{ Id = "ocean", Nom = "Océan", Haut = Color3.fromRGB(40, 170, 210), Bas = Color3.fromRGB(10, 30, 80) },
	{ Id = "foret", Nom = "Forêt", Haut = Color3.fromRGB(70, 170, 100), Bas = Color3.fromRGB(10, 40, 30) },
	{ Id = "elyx", Nom = "ELYX", Haut = Color3.fromRGB(200, 20, 40), Bas = Color3.fromRGB(10, 6, 8) },
	{ Id = "neon", Nom = "Néon", Haut = Color3.fromRGB(255, 60, 200), Bas = Color3.fromRGB(40, 220, 255) },
}

local function preferences(): { Ordre: { string }, Caches: { string }, Fond: string }
	if not perso then
		local p = etat and etat.TelPerso
		perso = {
			Ordre = if p and p.Ordre then table.clone(p.Ordre) else {},
			Caches = if p and p.Caches then table.clone(p.Caches) else {},
			Fond = if p and p.Fond then p.Fond else "nuit",
		}
	end
	return perso :: any
end

-- les applis dans l'ordre choisi par le joueur (les nouvelles à la fin)
local function appsRangees(): { App }
	local pref = preferences()
	local res: { App } = {}
	for _, id in pref.Ordre do
		for _, a in apps do
			if a.Id == id and not table.find(res, a) then
				table.insert(res, a)
			end
		end
	end
	for _, a in apps do
		if not table.find(res, a) then
			table.insert(res, a)
		end
	end
	return res
end

local function sauverPreferences()
	local pref = preferences()
	pref.Ordre = {}
	for _, a in appsRangees() do
		table.insert(pref.Ordre, a.Id)
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local r = remotes and remotes:FindFirstChild("ActionTel") :: RemoteEvent?
	if r then
		r:FireServer("tel_perso", pref)
	end
end
local coque: Frame? = nil
local ecranTel: Frame? = nil
local appOuverte: App? = nil

function Telephone.App(app: App)
	if app.Groupe then
		local g = groupes[app.Groupe] or {}
		groupes[app.Groupe] = g
		table.insert(g, app)
		return
	end
	table.insert(apps, app)
end

-- Ouvre directement une appli (ou un onglet de l'appli « Moi »)
local ongletMoi = "Profil"
local ouvrirApp: (string, string?) -> () = function() end
function Telephone.OuvrirApp(id: string, onglet: string?)
	ouvrirApp(id, onglet)
end

-- petite carte de liste (titre + lignes)
function Telephone.Carte(page: Instance, ordre: number, titre: string, lignes: { string }, couleur: Color3?): Frame
	local f = Ui.Boite(page, UDim2.new(1, -8, 0, 0), UDim2.new(), couleur or C.Carte, 10)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = ordre
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = f
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 2)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = f
	local t = Ui.Texte(f, titre, UDim2.new(1, 0, 0, 0), UDim2.new(), 15, C.Texte, true)
	t.AutomaticSize = Enum.AutomaticSize.Y
	for i, ligne in lignes do
		local x = Ui.Texte(f, ligne, UDim2.new(1, 0, 0, 0), UDim2.new(), 13, C.Doux)
		x.AutomaticSize = Enum.AutomaticSize.Y
		x.LayoutOrder = i
	end
	return f
end

local function afficher()
	local e = ecranTel
	if not e then
		return
	end
	for _, enfant in e:GetChildren() do
		if not enfant:IsA("UICorner") and not enfant:IsA("UIGradient") then
			enfant:Destroy()
		end
	end
	local app = appOuverte
	if not app then
		-- l'accueil : fond d'écran, puis la grille d'applis (ordre et applis cachées au choix du joueur)
		local pref = preferences()
		local fond = FONDS[1]
		for _, f in FONDS do
			if f.Id == pref.Fond then
				fond = f
			end
		end
		local degrade = e:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
		degrade.Color = ColorSequence.new(fond.Haut, fond.Bas)
		degrade.Rotation = 90
		degrade.Parent = e
		e.BackgroundColor3 = Color3.new(1, 1, 1)
		Ui.Texte(
			e,
			if edition then "Personnaliser" elseif etat then `Jour {etat.Jour}` else "",
			UDim2.new(1, -80, 0, 24),
			UDim2.fromOffset(10, 6),
			14,
			C.Texte,
			true
		)
		local crayon = Ui.Bouton(
			e,
			if edition then "Terminé" else "✏",
			UDim2.fromOffset(if edition then 78 else 34, 26),
			UDim2.new(1, if edition then -88 else -44, 0, 6),
			if edition then C.Violet else Color3.new(0, 0, 0),
			13
		)
		crayon.BackgroundTransparency = if edition then 0 else 0.6
		crayon.Activated:Connect(function()
			if edition then
				sauverPreferences()
			end
			edition = not edition
			afficher()
		end)
		local y0 = 40
		if edition then
			-- choix du fond d'écran
			for i, f in FONDS do
				local pastille =
					Ui.Bouton(e, "", UDim2.fromOffset(38, 38), UDim2.fromOffset(10 + (i - 1) * 44, 38), f.Haut, 12)
				local g = Instance.new("UIGradient")
				g.Color = ColorSequence.new(f.Haut, f.Bas)
				g.Rotation = 90
				g.Parent = pastille
				if f.Id == pref.Fond then
					Ui.Contour(pastille, Color3.new(1, 1, 1), 3)
				end
				pastille.Activated:Connect(function()
					pref.Fond = f.Id
					afficher()
				end)
			end
			local aide = Ui.Texte(
				e,
				"◀ ▶ pour déplacer · 👁 pour cacher ou montrer",
				UDim2.new(1, -20, 0, 18),
				UDim2.fromOffset(10, 80),
				11,
				C.Doux
			)
			aide.TextXAlignment = Enum.TextXAlignment.Center
			y0 = 102
		end
		local grille = Instance.new("ScrollingFrame")
		grille.BackgroundTransparency = 1
		grille.BorderSizePixel = 0
		grille.ScrollBarThickness = 4
		grille.CanvasSize = UDim2.new()
		grille.AutomaticCanvasSize = Enum.AutomaticSize.Y
		grille.ScrollingDirection = Enum.ScrollingDirection.Y
		grille.Size = UDim2.new(1, -20, 1, -(y0 + 10))
		grille.Position = UDim2.fromOffset(10, y0)
		grille.Parent = e
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.fromOffset(76, if edition then 104 else 84)
		g.CellPadding = UDim2.fromOffset(6, 6)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = grille
		local rangees = appsRangees()
		for i, a in rangees do
			local cachee = table.find(pref.Caches, a.Id) ~= nil
			if cachee and not edition then
				continue
			end
			local b = Ui.Bouton(grille, "", UDim2.new(), UDim2.new(), Color3.new(0, 0, 0))
			b.BackgroundTransparency = 1
			b.LayoutOrder = i
			local icone = Ui.Boite(b, UDim2.fromOffset(56, 56), UDim2.fromOffset(10, 0), a.Couleur, 14)
			icone.Active = false
			icone.BackgroundTransparency = if cachee then 0.7 else 0
			local t = Ui.Texte(icone, a.Emoji, UDim2.fromScale(1, 1), UDim2.new(), 28)
			t.TextXAlignment = Enum.TextXAlignment.Center
			t.TextTransparency = if cachee then 0.6 else 0
			local n = Ui.Texte(b, a.Nom, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 58), 11, C.Texte, true)
			n.TextXAlignment = Enum.TextXAlignment.Center
			if edition then
				local function bouger(delta: number)
					local j = i + delta
					if j < 1 or j > #rangees then
						return
					end
					rangees[i], rangees[j] = rangees[j], rangees[i]
					pref.Ordre = {}
					for _, x in rangees do
						table.insert(pref.Ordre, x.Id)
					end
					afficher()
				end
				local gauche = Ui.Bouton(b, "◀", UDim2.fromOffset(22, 20), UDim2.fromOffset(2, 82), C.Carte, 11)
				gauche.Activated:Connect(function()
					bouger(-1)
				end)
				local oeil = Ui.Bouton(
					b,
					if cachee then "🚫" else "👁",
					UDim2.fromOffset(24, 20),
					UDim2.fromOffset(26, 82),
					C.Carte,
					11
				)
				oeil.Activated:Connect(function()
					local k = table.find(pref.Caches, a.Id)
					if k then
						table.remove(pref.Caches, k)
					else
						table.insert(pref.Caches, a.Id)
					end
					afficher()
				end)
				local droite = Ui.Bouton(b, "▶", UDim2.fromOffset(22, 20), UDim2.fromOffset(52, 82), C.Carte, 11)
				droite.Activated:Connect(function()
					bouger(1)
				end)
			else
				b.Activated:Connect(function()
					appOuverte = a
					afficher()
				end)
			end
		end
		return
	end
	local degradeApp = e:FindFirstChildOfClass("UIGradient")
	if degradeApp then
		degradeApp:Destroy()
	end
	e.BackgroundColor3 = Color3.fromRGB(12, 10, 26)
	local haut = Ui.Boite(e, UDim2.new(1, 0, 0, 44), UDim2.new(), app.Couleur, 0)
	Ui.Texte(haut, `{app.Emoji}  {app.Nom}`, UDim2.new(1, -60, 1, 0), UDim2.fromOffset(52, 0), 17, C.Texte, true)
	Ui.Bouton(haut, "‹", UDim2.fromOffset(36, 32), UDim2.fromOffset(8, 6), Color3.new(0, 0, 0), 22).Activated
		:Connect(function()
			appOuverte = nil
			afficher()
		end)
	local page = Ui.Liste(e, UDim2.new(1, -16, 1, -54), UDim2.fromOffset(8, 50), 8)
	if etat then
		app.Construire(page, etat)
	end
end

function Telephone.Ouvrir(ouvrir: boolean?)
	local veut = if ouvrir == nil then coque == nil else ouvrir
	if not veut then
		if edition then
			sauverPreferences()
			edition = false
		end
		if coque then
			coque:Destroy()
			coque = nil
			ecranTel = nil
		end
		return
	end
	if coque then
		return
	end
	local c = Ui.Boite(
		Interface.Ecran(),
		UDim2.fromOffset(340, 600),
		UDim2.new(1, -360, 0.5, -300),
		Color3.fromRGB(18, 18, 22),
		34
	)
	c.ZIndex = 55
	Ui.Contour(c, Color3.fromRGB(70, 70, 80), 3)
	local echelle = Instance.new("UIScale")
	echelle.Scale = math.min(1, (workspace.CurrentCamera.ViewportSize.Y - 40) / 600)
	echelle.Parent = c
	local e = Ui.Boite(c, UDim2.new(1, -20, 1, -50), UDim2.fromOffset(10, 22), Color3.fromRGB(12, 10, 26), 24)
	e.ClipsDescendants = true
	local encoche = Ui.Boite(c, UDim2.fromOffset(90, 10), UDim2.new(0.5, -45, 0, 6), Color3.new(0, 0, 0), 5)
	encoche.ZIndex = 2
	Ui.Bouton(c, "", UDim2.fromOffset(100, 6), UDim2.new(0.5, -50, 1, -18), Color3.fromRGB(90, 90, 100), 3).Activated
		:Connect(function()
			appOuverte = nil
			afficher()
		end)
	coque = c
	ecranTel = e
	afficher()
end

function Telephone.MettreAJour(nouvelEtat: any)
	etat = nouvelEtat
	if coque then
		afficher()
	end
end

-- ---------------------------------------------------------------- applis du lot 1

local function nomFormat(id: string): string
	local f = Formats.Obtenir(id)
	return if f then `{f.Emoji} {f.Nom}` else id
end

Telephone.App({
	Id = "tendances",
	Nom = "Tendances",
	Emoji = "📈",
	Couleur = Color3.fromRGB(230, 60, 80),
	Construire = function(page, e)
		local t = Tendances.DuJour(e.Jour)
		Telephone.Carte(page, 1, "🔥 En hausse aujourd'hui", {
			`{nomFormat(t.Hausse[1])} · vues ×1,5`,
			`{nomFormat(t.Hausse[2])} · vues ×1,5`,
		}, Color3.fromRGB(40, 70, 60))
		Telephone.Carte(
			page,
			2,
			"📉 En baisse",
			{ `{nomFormat(t.Baisse)} · vues ×0,7` },
			Color3.fromRGB(80, 50, 40)
		)
		local compatibles = {}
		for _, f in t.Sujet.Formats do
			table.insert(compatibles, nomFormat(f))
		end
		Telephone.Carte(page, 3, `#️⃣ Sujet du jour : #{t.Sujet.Mot}`, {
			t.Sujet.Nom,
			"Coche-le dans le menu de tournage : vues ×1,35 (×1,7 en réaction).",
			"Formats compatibles : " .. table.concat(compatibles, ", "),
		})
		Telephone.Carte(page, 4, "💡 Astuce", {
			"Les tendances changent chaque matin. Un format en hausse + le sujet du jour, c'est le combo.",
		})
	end,
})

Telephone.App({
	Id = "videos",
	Nom = "Mes vidéos",
	Emoji = "🎬",
	Couleur = Color3.fromRGB(255, 59, 92),
	Construire = function(page, e)
		local studio = e.Studio
		if studio then
			Telephone.Carte(page, 0, `Confiance du public : {studio.Confiance} / 100`, {
				"Les titres honnêtes la font monter, les titres putaclic la font baisser.",
				"Plus elle est haute, plus les spectateurs s'abonnent.",
				if studio.Memes > 0 then `😂 Vidéos ratées devenues des mèmes : {studio.Memes}` else "",
			})
		end
		if #e.Videos == 0 then
			Telephone.Carte(page, 1, "Aucune vidéo en ligne", { "Va tourner ta première vidéo !" })
		end
		for i, v in e.Videos do
			local badges = {}
			if v.Buzz then
				table.insert(badges, "🔥 BUZZ")
			end
			if v.Fail then
				table.insert(badges, "😂 MÈME")
			end
			if v.Collab then
				table.insert(badges, "🤝 collab")
			end
			local ton = Formats.Tons[v.Ton or "honnete"]
			Telephone.Carte(page, i, v.Titre, {
				`{if v.Format then nomFormat(v.Format) else ""} · {Ui.Etoiles(v.Etoiles)} · {table.concat(
					badges,
					" "
				)}`,
				`👁 {Interface.FormatNombre(v.Vues)} vues · 👍 {Interface.FormatNombre(v.Likes or 0)} · 👎 {Interface.FormatNombre(
					v.Dislikes or 0
				)}`,
				`🖼 {Ui.Nombre(v.CTR or 4)} % de clics · titre {if ton then ton.Nom:lower() else "honnête"}{if v.Serie
					then " · 📺 " .. v.Serie
					else ""}`,
			})
		end
	end,
})

Telephone.App({
	Id = "createurs",
	Nom = "Créateurs",
	Emoji = "🤝",
	Couleur = Color3.fromRGB(46, 160, 140),
	Construire = function(page, e)
		local studio = e.Studio
		if not studio then
			return
		end
		Telephone.Carte(page, 0, "Comment faire une collab ?", {
			"1. Parle-leur chaque jour (+1 amitié).",
			"2. Rends-leur le service demandé (+2 amitié).",
			"3. Amitié 4 et assez d'abonnés : ils acceptent !",
		})
		for i, c in studio.Createurs do
			local coeurs = string.rep("♥", math.min(c.Affinite, 10)) .. string.rep("♡", math.max(0, 4 - c.Affinite))
			local etatCollab
			if studio.Collab == c.Id then
				etatCollab = "✅ Collab prête : coche-la au prochain tournage !"
			elseif c.Affinite < 4 or not c.Service then
				etatCollab = "Pas encore assez proches pour une collab"
			elseif e.Abonnes < c.Besoin then
				etatCollab = `Il te faut {Interface.FormatNombre(c.Besoin)} abonnés`
			else
				etatCollab = "Va lui parler pour proposer une collab !"
			end
			Telephone.Carte(page, i, `{c.Nom} · {c.Chaine}`, {
				`{nomFormat(c.Niche)} · {Interface.FormatNombre(c.Abonnes)} abonnés`,
				`Amitié : {coeurs}`,
				(if c.Service
					then "✓ Service rendu"
					elseif c.ServicePret then "➜ Service fait : va le lui dire !"
					else "✗ Service : " .. c.ServiceTexte),
				`📍 {c.Ou}`,
				etatCollab,
			})
		end
	end,
})

Telephone.App({
	Id = "series",
	Nom = "Séries",
	Emoji = "📺",
	Couleur = Color3.fromRGB(139, 108, 255),
	Construire = function(page, e)
		local studio = e.Studio
		Telephone.Carte(page, 0, "Les séries fidélisent", {
			"Chaque épisode ramène les fans du précédent (s'il était bon).",
			"Plus de 3 jours sans épisode : la moitié des fans s'en va.",
			"Dès l'épisode 4, tu peux sortir un épisode final (vues ×1,5).",
		})
		if not studio or #studio.Series == 0 then
			Telephone.Carte(page, 1, "Aucune série", { "Lance-en une depuis le menu de tournage." })
			return
		end
		for i, s in studio.Series do
			Telephone.Carte(page, i, `📺 {s.Nom}`, {
				`{nomFormat(s.Format)} · {s.Episodes} épisode(s)`,
				if s.Finie then "🏁 Terminée" else `{s.Fideles} fans attendent la suite`,
				if not s.Finie and s.Attente > 2 then `⚠ Dernier épisode il y a {s.Attente} jours` else "",
			})
		end
	end,
})

Telephone.App({
	Id = "lieux",
	Nom = "Repérages",
	Emoji = "📍",
	Couleur = Color3.fromRGB(255, 160, 50),
	Construire = function(page, e)
		local studio = e.Studio
		local lieux = if studio then studio.Lieux else {}
		Telephone.Carte(page, 0, "Lieux de tournage", {
			"Nouveau décor : +0,5 ★. Même décor deux fois de suite dehors : -0,25 ★.",
			"Dehors entre 17 h et 20 h : heure dorée, +0,25 ★.",
		})
		for i, s in Spots.Liste do
			local fois = lieux[s.Id] or 0
			local ideal = {}
			for _, f in s.Ideal do
				table.insert(ideal, nomFormat(f))
			end
			Telephone.Carte(page, i, `{s.Emoji} {s.Nom}{if fois > 0 then "  ✓" else ""}`, {
				if fois > 0 then `Filmé {fois} fois` else `Pas encore filmé · {s.Indice}`,
				"Idéal pour : " .. table.concat(ideal, ", "),
			})
		end
	end,
})

-- ---------------------------------------------------------------- applis du lot 2 (communauté)

local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

-- une rangée de boutons dans une carte
local function rangee(carte: Frame, ordre: number, boutons: { { Texte: string, Couleur: Color3?, Action: () -> () } })
	local r = Instance.new("Frame")
	r.BackgroundTransparency = 1
	r.Size = UDim2.new(1, 0, 0, 30)
	r.LayoutOrder = ordre
	r.Parent = carte
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 6)
	l.Parent = r
	for _, b in boutons do
		local bouton = Ui.Bouton(r, b.Texte, UDim2.fromOffset(0, 28), UDim2.new(), b.Couleur or C.Fond, 13)
		bouton.AutomaticSize = Enum.AutomaticSize.X
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = bouton
		bouton.Activated:Connect(b.Action)
	end
end
Telephone.Rangee = rangee

local reponseOuverte: number? = nil

Telephone.App({
	Id = "commentaires",
	Nom = "Commentaires",
	Emoji = "💬",
	Couleur = Color3.fromRGB(60, 120, 230),
	Construire = function(page, e)
		local com = e.Communaute
		Telephone.Carte(page, 0, "Ta communauté te parle", {
			"❤ et réponses gentilles : plus d'engagement = plus de vues.",
			"🗑 les trolls et spams. Mais supprimer une critique juste, ça se voit…",
			"📌 épingle le meilleur commentaire.",
		})
		if not com or #com.Commentaires == 0 then
			Telephone.Carte(page, 1, "Pas encore de commentaires", { "Ils arrivent la nuit après une vidéo." })
			return
		end
		local ordre = 1
		for _, v in com.Commentaires do
			ordre += 1
			Telephone.Carte(
				page,
				ordre,
				`🎬 {v.Titre}`,
				{ `Engagement : {v.Engagement}` },
				Color3.fromRGB(40, 34, 80)
			)
			for _, c in v.Liste do
				if c.Statut == "supprime" then
					continue
				end
				ordre += 1
				local carte = Telephone.Carte(
					page,
					ordre,
					`{if c.Epingle then "📌 " else ""}{c.Auteur}`,
					{ c.Texte .. (if c.Statut == "repondu" then '  <font color="#2ED3B7">✓ répondu</font>' else "") }
				)
				local boutons = {}
				if not c.Like then
					table.insert(boutons, {
						Texte = "❤",
						Action = function()
							ActionTel:FireServer("like", c.Id)
						end,
					})
				end
				if c.Statut == "" then
					table.insert(boutons, {
						Texte = "💬 Répondre",
						Action = function()
							reponseOuverte = if reponseOuverte == c.Id then nil else c.Id
							Telephone.MettreAJour(e)
						end,
					})
				end
				if not c.Epingle then
					table.insert(boutons, {
						Texte = "📌",
						Action = function()
							ActionTel:FireServer("epingler", c.Id)
						end,
					})
				end
				table.insert(boutons, {
					Texte = "🗑",
					Couleur = Color3.fromRGB(110, 30, 40),
					Action = function()
						ActionTel:FireServer("supprimer", c.Id)
					end,
				})
				rangee(carte, 50, boutons)
				if reponseOuverte == c.Id then
					for k, rep in c.Reponses do
						rangee(carte, 50 + k, {
							{
								Texte = rep,
								Couleur = C.Violet,
								Action = function()
									reponseOuverte = nil
									ActionTel:FireServer("repondre", c.Id, k)
								end,
							},
						})
					end
				end
			end
		end
	end,
})

Telephone.App({
	Id = "classement_ville",
	Nom = "Classement",
	Emoji = "🏆",
	Couleur = Color3.fromRGB(230, 170, 30),
	Groupe = "moi",
	Onglet = "Classement",
	Construire = function(page, e)
		local com = e.Communaute
		if not com then
			return
		end
		Telephone.Carte(page, 0, `Tu es {com.Rang}e de la ville`, {
			`Meilleur classement : {if com.MeilleurRang < 99 then com.MeilleurRang .. "e" else "—"}`,
			`Vues cette semaine : {Interface.FormatNombre(com.VuesSemaine)}`,
			"Primes de la mairie : top 10, top 5, podium et n°1 !",
		}, Color3.fromRGB(80, 60, 20))
		for i, ligne in com.Classement do
			local medaille = if i == 1 then "🥇" elseif i == 2 then "🥈" elseif i == 3 then "🥉" else `{i}.`
			local carte = Telephone.Carte(
				page,
				i,
				`{medaille} {ligne.Nom}{if ligne.Joueur then "  (toi)" else ""}`,
				{ `{Interface.FormatNombre(ligne.Abonnes)} abonnés` },
				if ligne.Joueur then Color3.fromRGB(120, 40, 60) else nil
			)
			if ligne.Joueur then
				Ui.Contour(carte, C.Rouge, 2)
			end
		end
	end,
})

Telephone.App({
	Id = "messages",
	Nom = "Messages",
	Emoji = "✉",
	Couleur = Color3.fromRGB(70, 190, 90),
	Construire = function(page, e)
		local com = e.Communaute
		if not com or #com.Messages == 0 then
			Telephone.Carte(page, 0, "Aucun message", { "Tu es encore un inconnu… pour l'instant." })
			return
		end
		for i, m in com.Messages do
			Telephone.Carte(page, i, `{m.De} · jour {m.Jour}`, { m.Texte })
		end
	end,
})

Telephone.App({
	Id = "communaute",
	Nom = "Communauté",
	Emoji = "👥",
	Couleur = Color3.fromRGB(200, 80, 160),
	Construire = function(page, e)
		local com = e.Communaute
		if not com then
			return
		end
		Telephone.Carte(page, 0, "📊 Tes fans", {
			`📸 Selfies avec des fans : {com.Selfies}`,
			`🔴 Lives : {com.Lives.Nombre} · record {com.Lives.Record} viewers`,
			`🎤 Meet-ups organisés : {com.MeetUps}`,
			"Plus tu es connu, plus on te reconnaît dans la rue !",
		})
		local m = com.MeetUp
		local carte = Telephone.Carte(page, 1, "🎤 Meet-up au parc", {
			if m.Jour == e.Jour and not m.Fait
				then "C'est aujourd'hui ! Va à la fontaine du parc entre 14 h et 20 h."
				elseif m.Jour > e.Jour then "Prévu demain, de 14 h à 20 h, à la fontaine."
				else "Rassemble tes fans au parc : abonnés, confiance et idées en plus. Ne les fais pas attendre !",
			if com.Niveau < 3 then "🔒 Niveau 3 requis" else "",
		})
		if com.Niveau >= 3 and m.Jour < e.Jour then
			rangee(carte, 50, {
				{
					Texte = "📢 Annoncer un meet-up demain",
					Couleur = C.Rouge,
					Action = function()
						ActionTel:FireServer("meetup")
					end,
				},
			})
		end
		if com.Drama ~= "" and com.Drama ~= "fini" then
			Telephone.Carte(page, 2, "🔥 Drama en cours avec Kévin Buzz", {
				if com.Drama == "reponse"
					then "Publie une vidéo pour répondre calmement."
					else "Ça chauffe sur les réseaux…",
			}, Color3.fromRGB(110, 40, 30))
		end
	end,
})

-- ---------------------------------------------------------------- « Moi » : profil, classements, succès, histoire

local ONGLETS_MOI = { "Profil", "Classement", "Succès", "Histoire" }

Telephone.App({
	Id = "moi",
	Nom = "Moi",
	Emoji = "🙂",
	Couleur = Color3.fromRGB(255, 90, 120),
	Construire = function(page, e)
		local barre = Instance.new("Frame")
		barre.BackgroundTransparency = 1
		barre.Size = UDim2.new(1, -8, 0, 32)
		barre.LayoutOrder = -100
		barre.Parent = page
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.Padding = UDim.new(0, 4)
		l.Parent = barre
		for _, nom in ONGLETS_MOI do
			local b = Ui.Bouton(
				barre,
				nom,
				UDim2.new(0.25, -3, 1, 0),
				UDim2.new(),
				if nom == ongletMoi then Color3.fromRGB(255, 90, 120) else C.Carte,
				12
			)
			b.TextScaled = true
			local limite = Instance.new("UITextSizeConstraint")
			limite.MaxTextSize = 12
			limite.Parent = b
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 3)
			pad.PaddingRight = UDim.new(0, 3)
			pad.Parent = b
			b.Activated:Connect(function()
				ongletMoi = nom
				afficher()
			end)
		end
		local liste: { App } = groupes.moi or {}
		for _, a in liste do
			if a.Onglet == ongletMoi then
				a.Construire(page, e)
			end
		end
	end,
})

ouvrirApp = function(id: string, onglet: string?)
	for _, a in apps do
		if a.Id == id then
			appOuverte = a
		end
	end
	if onglet then
		ongletMoi = onglet
	end
	if not coque then
		Telephone.Ouvrir(true)
	else
		afficher()
	end
end

function Telephone.Demarrer()
	local b = Ui.Bouton(Interface.Ecran(), "📱", UDim2.fromOffset(56, 56), UDim2.new(0, 16, 1, -76), C.Carte, 28)
	b.Name = "BoutonTel"
	Ui.Contour(b, C.Violet, 2)
	b.Activated:Connect(function()
		Telephone.Ouvrir()
	end)
	UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and input.KeyCode == Enum.KeyCode.P then
			Telephone.Ouvrir()
		end
	end)
end

return Telephone
