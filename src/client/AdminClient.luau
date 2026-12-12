--!strict
-- Panneau de test (F8) : visible seulement si le serveur a marqué le joueur « Admin »
-- (créateur du jeu, testeurs de Config.Admins, ou n'importe qui dans Roblox Studio).
-- Toutes les actions sont revérifiées par le serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Interface = require(script.Parent.Interface)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local RGB = Color3.fromRGB
local joueur = Players.LocalPlayer

local AdminClient = {}

local fenetre: Frame? = nil

local function remote(): RemoteFunction?
	local dossier = ReplicatedStorage:FindFirstChild("Remotes")
	return dossier and dossier:FindFirstChild("Admin") :: RemoteFunction?
end

local function demander(action: string, a: any?, b: any?): any
	local r = remote()
	if not r then
		return nil
	end
	local ok, res = pcall(function()
		return r:InvokeServer(action, a, b)
	end)
	return if ok then res else nil
end

local function titre(parent: Instance, texte: string, y: number): TextLabel
	local t = Ui.Texte(parent, texte, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, y), 15, C.Or, true)
	t.Font = Enum.Font.GothamBlack
	return t
end

function AdminClient.Ouvrir()
	if fenetre then
		fenetre:Destroy()
		fenetre = nil
		return
	end
	if not joueur:GetAttribute("Admin") then
		return
	end
	local f, contenu = Ui.Fenetre("🛠  PANNEAU DE TEST", 980, 640, 95)
	fenetre = f
	Ui.Contour(f, C.Turquoise, 2)
	local fermer = Ui.Bouton(f, "✕", UDim2.fromOffset(38, 38), UDim2.new(1, -52, 0, 12), C.Carte, 18)
	fermer.Activated:Connect(function()
		f:Destroy()
		if fenetre == f then
			fenetre = nil
		end
	end)

	local entete = Ui.Texte(contenu, "Chargement…", UDim2.new(1, -60, 0, 20), UDim2.fromOffset(0, -8), 13, C.Doux)
	local statut = Ui.Boite(contenu, UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 1, -40), RGB(14, 40, 40), 10)
	local statutTexte = Ui.Texte(
		statut,
		"Les actions s'appliquent tout de suite.",
		UDim2.new(1, -24, 1, 0),
		UDim2.fromOffset(12, 0),
		14
	)

	-- trois colonnes
	local largeur = (940 - 32) / 3
	local function colonne(i: number): Frame
		local c = Ui.Boite(
			contenu,
			UDim2.new(0, largeur, 1, -72),
			UDim2.fromOffset((i - 1) * (largeur + 16), 20),
			C.Carte,
			14
		)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 10)
		pad.Parent = c
		return c
	end
	local col1, col2, col3 = colonne(1), colonne(2), colonne(3)

	local infos: any = nil
	local dessiner: () -> () = function() end

	local function agir(action: string, a: any?, b: any?)
		statutTexte.Text = "…"
		local res = demander(action, a, b)
		if not res then
			statutTexte.Text = "Pas de réponse du serveur."
			statut.BackgroundColor3 = RGB(60, 20, 30)
			return
		end
		statutTexte.Text = (if res.Ok then "✓ " else "✕ ") .. tostring(res.Texte or "")
		statut.BackgroundColor3 = if res.Ok then RGB(14, 40, 40) else RGB(60, 20, 30)
		if res.Infos then
			infos = res.Infos
			dessiner()
		end
	end

	-- ---- colonne 1 : la partie
	titre(col1, "🎮 PARTIE", 0)
	local resume = Ui.Texte(col1, "", UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, 24), 13, C.Doux)
	local boutons1: { { any } } = {
		{ "💶 +1 000 €", "argent", 1000 },
		{ "💶 +100 000 €", "argent", 100000 },
		{ "👥 +1 000 abonnés", "abonnes", 1000 },
		{ "👥 +100 000 abonnés", "abonnes", 100000 },
		{ "🏅 Titre suivant", "titre" },
		{ "⚡ Énergie, faim, hygiène", "energie" },
		{ "🌙 Passer la nuit", "nuit" },
		{ "🔥 Buzz sur la prochaine vidéo", "buzz" },
		{ "🎁 Relancer l'offre Starter", "bienvenue" },
		{ "💾 Sauvegarder maintenant", "sauver" },
	}
	for i, b in boutons1 do
		local bt =
			Ui.Bouton(col1, b[1] :: string, UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, 84 + (i - 1) * 36), C.Fond, 14)
		bt.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.Parent = bt
		bt.Activated:Connect(function()
			agir(b[2] :: string, b[3])
		end)
	end
	local nouvelle =
		Ui.Bouton(col1, "🗑 Nouvelle partie", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 1, -40), RGB(70, 22, 34), 13)
	local confirmer = 0
	nouvelle.Activated:Connect(function()
		if os.clock() - confirmer < 4 then
			agir("nouvelle")
		else
			confirmer = os.clock()
			nouvelle.Text = "Sûr ? Re-clique (copie gardée)"
			task.delay(4, function()
				nouvelle.Text = "🗑 Nouvelle partie"
			end)
		end
	end)

	-- ---- colonne 2 : achats Robux simulés + journal
	titre(col2, "🛒 ACHATS SIMULÉS (gratuits)", 0)
	local listeProduits = Ui.Liste(col2, UDim2.new(1, 0, 0.55, -30), UDim2.fromOffset(0, 26), 4)
	titre(col2, "🧾 JOURNAL DES ACHATS", 0).Position = UDim2.new(0, 0, 0.55, 4)
	local listeJournal = Ui.Liste(col2, UDim2.new(0.98, 0, 0.45, -44), UDim2.new(0, 0, 0.55, 30), 2)

	-- ---- colonne 3 : sécurité, secours, classement
	titre(col3, "💾 COPIES DE SECOURS", 0)
	local zoneCopies = Instance.new("Frame")
	zoneCopies.BackgroundTransparency = 1
	zoneCopies.Size = UDim2.new(1, 0, 0, 150)
	zoneCopies.Position = UDim2.fromOffset(0, 26)
	zoneCopies.Parent = col3
	titre(col3, "🛡 ANTI-TRICHE", 182)
	local alertes = Ui.Texte(col3, "", UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 206), 12, C.Doux)
	alertes.TextYAlignment = Enum.TextYAlignment.Top
	local pardon = Ui.Bouton(col3, "Effacer mes alertes", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 280), C.Fond, 13)
	pardon.Activated:Connect(function()
		agir("pardonner")
	end)
	titre(col3, "🚫 RETIRER DU CLASSEMENT", 320)
	local saisie = Instance.new("TextBox")
	saisie.Size = UDim2.new(1, 0, 0, 32)
	saisie.Position = UDim2.fromOffset(0, 346)
	saisie.BackgroundColor3 = C.Fond
	saisie.TextColor3 = C.Texte
	saisie.PlaceholderText = "UserId du joueur"
	saisie.PlaceholderColor3 = C.Doux
	saisie.Font = Enum.Font.GothamMedium
	saisie.TextSize = 14
	saisie.Text = ""
	saisie.ClearTextOnFocus = false
	saisie.Parent = col3
	Interface.Coins(saisie, 8)
	local bannir = Ui.Bouton(col3, "Retirer", UDim2.new(0.5, -4, 0, 30), UDim2.fromOffset(0, 384), RGB(70, 22, 34), 13)
	local remettre = Ui.Bouton(col3, "Remettre", UDim2.new(0.5, -4, 0, 30), UDim2.new(0.5, 4, 0, 384), C.Fond, 13)
	bannir.Activated:Connect(function()
		agir("bannir", tonumber(saisie.Text), "triche")
	end)
	remettre.Activated:Connect(function()
		agir("debannir", tonumber(saisie.Text))
	end)
	local bannis = Ui.Texte(col3, "", UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 420), 12, C.Doux)
	bannis.TextYAlignment = Enum.TextYAlignment.Top

	dessiner = function()
		if not infos or not f.Parent then
			return
		end
		local pa = infos.Partie
		entete.Text =
			`v{infos.Version} · serveur {infos.Serveur}{if infos.Studio then " · Studio" else ""} · {infos.Joueur.Nom} ({infos.Joueur.Id})`
		resume.Text =
			`Jour {pa.Jour} · {Grades.Nombre(pa.Argent)} € · {Grades.Nombre(pa.Abonnes)} abonnés\n{pa.Titre} · {Grades.Court(
				pa.Vues
			)} vues · {Grades.Nombre(pa.Robux)} R$ dépensés`

		-- produits
		for _, e in listeProduits:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		for i, pr in infos.Produits do
			local texte = `{pr.Icone} {pr.Nom}`
			if pr.Pass then
				texte ..= if pr.Actif then "  · pass ✓" else "  · pass"
			end
			local bt = Ui.Bouton(listeProduits, texte, UDim2.new(1, -8, 0, 28), UDim2.new(), C.Fond, 12)
			bt.LayoutOrder = i
			bt.TextXAlignment = Enum.TextXAlignment.Left
			bt.TextTruncate = Enum.TextTruncate.AtEnd
			bt.TextWrapped = false
			if pr.Actif then
				bt.TextColor3 = C.Turquoise
			end
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 10)
			pad.Parent = bt
			bt.Activated:Connect(function()
				agir("produit", pr.Cle)
			end)
		end

		-- journal
		for _, e in listeJournal:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		if #infos.Journal == 0 then
			Ui.Texte(listeJournal, "Aucun achat.", UDim2.new(1, 0, 0, 18), UDim2.new(), 12, C.Doux)
		end
		for i, a in infos.Journal do
			local t = Ui.Texte(
				listeJournal,
				`{os.date("%d/%m %H:%M", a.Date)}  <b>{a.Nom}</b>  {if a.Robux > 0 then `R$ {a.Robux}` else "test"}`,
				UDim2.new(1, -8, 0, 18),
				UDim2.new(),
				12,
				C.Doux
			)
			t.LayoutOrder = i
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.TextWrapped = false
		end

		-- copies
		for _, e in zoneCopies:GetChildren() do
			e:Destroy()
		end
		local y = 0
		if #infos.Copies == 0 then
			Ui.Texte(
				zoneCopies,
				"Aucune copie (DataStore désactivé, ou partie toute neuve).",
				UDim2.new(1, 0, 0, 34),
				UDim2.fromOffset(0, 0),
				12,
				C.Doux
			)
			y = 38
		end
		for _, c in infos.Copies do
			local ligne = Ui.Boite(zoneCopies, UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, y), C.Fond, 8)
			Ui.Texte(
				ligne,
				`n°{c.Slot} · {os.date("%d/%m %H:%M", c.Date)} · J{c.Jour} · {Grades.Court(c.Abonnes)} ab.`,
				UDim2.new(1, -96, 1, 0),
				UDim2.fromOffset(8, 0),
				12
			)
			local bt = Ui.Bouton(ligne, "Remettre", UDim2.fromOffset(84, 26), UDim2.new(1, -88, 0, 4), C.Violet, 12)
			local slot = c.Slot
			local attente = 0
			bt.Activated:Connect(function()
				if os.clock() - attente < 4 then
					agir("restaurer", slot)
				else
					attente = os.clock()
					bt.Text = "Sûr ?"
				end
			end)
			y += 38
		end
		local faire = Ui.Bouton(
			zoneCopies,
			"Faire une copie maintenant",
			UDim2.new(1, 0, 0, 28),
			UDim2.fromOffset(0, y),
			C.Fond,
			13
		)
		faire.Activated:Connect(function()
			agir("copie")
		end)

		-- alertes
		local a = infos.Alertes
		local lignes = { `{a.Total} alerte(s){if a.Exclu then " · RETIRÉ DU CLASSEMENT" else ""}` }
		for i = 1, math.min(2, #a.Notes) do
			table.insert(lignes, a.Notes[i])
		end
		for i = 1, math.min(2, #infos.AlertesServeur) do
			table.insert(lignes, "serveur : " .. infos.AlertesServeur[i])
		end
		alertes.Text = table.concat(lignes, "\n")
		alertes.TextColor3 = if a.Exclu then C.Rouge elseif a.Total > 0 then C.Orange else C.Doux

		local noms = {}
		for _, bn in infos.Bannis do
			table.insert(noms, `{bn.Id} ({bn.Raison})`)
		end
		bannis.Text = if #noms > 0
			then "Retirés : " .. table.concat(noms, ", ")
			else "Personne n'est retiré du classement."
	end

	task.spawn(function()
		local res = demander("infos")
		if res and res.Infos then
			infos = res.Infos
			dessiner()
		else
			entete.Text = "Le serveur refuse : ce compte n'est pas admin."
		end
	end)
end

function AdminClient.Demarrer()
	UserInputService.InputBegan:Connect(function(input, traite)
		if traite then
			return
		end
		if input.KeyCode == Enum.KeyCode.F8 then
			AdminClient.Ouvrir()
		end
	end)
	local function annoncer()
		if joueur:GetAttribute("Admin") then
			task.delay(12, function()
				Interface.Notifier("🛠 Panneau de test : touche F8", "info")
			end)
		end
	end
	joueur:GetAttributeChangedSignal("Admin"):Connect(annoncer)
	annoncer()
end

return AdminClient
