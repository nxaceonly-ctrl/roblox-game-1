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
}
local apps: { App } = {}
local etat: any = nil
local coque: Frame? = nil
local ecranTel: Frame? = nil
local appOuverte: App? = nil

function Telephone.App(app: App)
	table.insert(apps, app)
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
		enfant:Destroy()
	end
	local app = appOuverte
	if not app then
		-- l'accueil : la grille d'applis
		Ui.Texte(
			e,
			if etat then `Jour {etat.Jour}` else "",
			UDim2.new(1, -20, 0, 24),
			UDim2.fromOffset(10, 6),
			14,
			C.Doux,
			true
		)
		local grille = Instance.new("Frame")
		grille.BackgroundTransparency = 1
		grille.Size = UDim2.new(1, -20, 1, -50)
		grille.Position = UDim2.fromOffset(10, 40)
		grille.Parent = e
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.fromOffset(84, 96)
		g.CellPadding = UDim2.fromOffset(10, 10)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = grille
		for i, a in apps do
			local b = Ui.Bouton(grille, "", UDim2.new(), UDim2.new(), Color3.new(0, 0, 0))
			b.BackgroundTransparency = 1
			b.LayoutOrder = i
			local icone = Ui.Boite(b, UDim2.fromOffset(64, 64), UDim2.fromOffset(10, 0), a.Couleur, 16)
			icone.Active = false
			local t = Ui.Texte(icone, a.Emoji, UDim2.fromScale(1, 1), UDim2.new(), 32)
			t.TextXAlignment = Enum.TextXAlignment.Center
			local n = Ui.Texte(b, a.Nom, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 68), 12, C.Texte, true)
			n.TextXAlignment = Enum.TextXAlignment.Center
			b.Activated:Connect(function()
				appOuverte = a
				afficher()
			end)
		end
		return
	end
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
