--!strict
-- L'interface du joueur : jauge d'alarme, carte de rôle, objectifs, notifications, résultats.
-- Tout est lu depuis les attributs de ReplicatedStorage.EtatPartie (mis à jour par le serveur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Roles = require(ReplicatedStorage.Shared.Roles)

local joueur = Players.LocalPlayer
local etat = ReplicatedStorage:WaitForChild("EtatPartie")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local Interface = {}

-- Affiche un message en bas de l'écran (remplacée au démarrage de l'interface).
function Interface.notifier(_message: string, _couleur: Color3?) end

local COULEURS_ALARME = {
	Calme = Color3.fromRGB(70, 210, 110),
	Suspicion = Color3.fromRGB(255, 180, 50),
	Alerte = Color3.fromRGB(255, 60, 60),
}

local function cadre(parent: Instance, taille: UDim2, position: UDim2, ancre: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Size = taille
	f.Position = position
	f.AnchorPoint = ancre or Vector2.zero
	f.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
	f.BackgroundTransparency = 0.25
	f.BorderSizePixel = 0
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 8)
	coin.Parent = f
	f.Parent = parent
	return f
end

local function texte(parent: Instance, taille: UDim2, position: UDim2, contenu: string, police: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = taille
	t.Position = position
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Gotham
	t.TextSize = police or 16
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.RichText = true
	t.Text = contenu
	t.Parent = parent
	return t
end

local function marge(f: Frame, px: number)
	local m = Instance.new("UIPadding")
	m.PaddingLeft = UDim.new(0, px)
	m.PaddingRight = UDim.new(0, px)
	m.PaddingTop = UDim.new(0, px)
	m.PaddingBottom = UDim.new(0, px)
	m.Parent = f
end

local function formatArgent(n: number): string
	local s = tostring(math.floor(n))
	local res = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (res:gsub("^ ", "")) .. " $"
end

function Interface.demarrer()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = joueur:WaitForChild("PlayerGui")

	-- Message central (QG / décompte)
	local central = texte(gui, UDim2.new(0, 700, 0, 90), UDim2.new(0.5, -350, 0, 70), "", 30)
	central.Font = Enum.Font.GothamBold
	central.TextXAlignment = Enum.TextXAlignment.Center
	central.TextStrokeTransparency = 0.4

	-- Jauge d'alarme
	local alarme = cadre(gui, UDim2.new(0, 400, 0, 70), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	marge(alarme, 8)
	local titreAlarme = texte(alarme, UDim2.new(1, 0, 0, 20), UDim2.new(), "ALARME : CALME", 18)
	titreAlarme.Font = Enum.Font.GothamBold
	titreAlarme.TextXAlignment = Enum.TextXAlignment.Center
	local fond = Instance.new("Frame")
	fond.Size = UDim2.new(1, 0, 0, 14)
	fond.Position = UDim2.new(0, 0, 0, 24)
	fond.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
	fond.BorderSizePixel = 0
	fond.Parent = alarme
	local remplissage = Instance.new("Frame")
	remplissage.Size = UDim2.fromScale(0, 1)
	remplissage.BackgroundColor3 = COULEURS_ALARME.Calme
	remplissage.BorderSizePixel = 0
	remplissage.Parent = fond
	-- Repère du seuil de suspicion
	local repere = Instance.new("Frame")
	repere.Size = UDim2.new(0, 2, 1, 0)
	repere.Position = UDim2.fromScale(0.35, 0)
	repere.BackgroundColor3 = Color3.new(1, 1, 1)
	repere.BorderSizePixel = 0
	repere.Parent = fond
	local police = texte(alarme, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 42), "", 16)
	police.Font = Enum.Font.GothamBold
	police.TextXAlignment = Enum.TextXAlignment.Center
	police.TextColor3 = Color3.fromRGB(255, 110, 110)

	-- Carte de rôle (à gauche)
	local carteRole = cadre(gui, UDim2.new(0, 330, 0, 230), UDim2.new(0, 12, 0, 90))
	marge(carteRole, 10)
	local nomRole = texte(carteRole, UDim2.new(1, 0, 0, 28), UDim2.new(), "", 24)
	nomRole.Font = Enum.Font.GothamBlack
	local detailsRole = texte(carteRole, UDim2.new(1, 0, 1, -32), UDim2.new(0, 0, 0, 32), "", 14)

	-- Objectifs et butin (à droite)
	local objectifs = cadre(gui, UDim2.new(0, 360, 0, 200), UDim2.new(1, -12, 0, 90), Vector2.new(1, 0))
	marge(objectifs, 10)
	local butin = texte(objectifs, UDim2.new(1, 0, 0, 22), UDim2.new(), "", 18)
	butin.Font = Enum.Font.GothamBold
	butin.TextColor3 = Color3.fromRGB(120, 255, 140)
	local statut = texte(objectifs, UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 24), "", 14)
	local listeObjectifs = texte(objectifs, UDim2.new(1, 0, 1, -68), UDim2.new(0, 0, 0, 68), "", 14)

	-- État du van pendant la fuite
	local panneauVan = cadre(gui, UDim2.new(0, 400, 0, 64), UDim2.new(0.5, 0, 0, 84), Vector2.new(0.5, 0))
	marge(panneauVan, 8)
	local titreVan = texte(panneauVan, UDim2.new(1, 0, 0, 20), UDim2.new(), "VAN", 18)
	titreVan.Font = Enum.Font.GothamBold
	titreVan.TextXAlignment = Enum.TextXAlignment.Center
	local fondVan = Instance.new("Frame")
	fondVan.Size = UDim2.new(1, 0, 0, 12)
	fondVan.Position = UDim2.new(0, 0, 0, 24)
	fondVan.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
	fondVan.BorderSizePixel = 0
	fondVan.Parent = panneauVan
	local barreVan = Instance.new("Frame")
	barreVan.Size = UDim2.fromScale(1, 1)
	barreVan.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
	barreVan.BorderSizePixel = 0
	barreVan.Parent = fondVan
	local distanceVan = texte(panneauVan, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 40), "", 15)
	distanceVan.TextXAlignment = Enum.TextXAlignment.Center

	-- Résultats
	local resultats = cadre(gui, UDim2.new(0, 560, 0, 220), UDim2.fromScale(0.5, 0.45), Vector2.new(0.5, 0.5))
	marge(resultats, 16)
	local texteResultats = texte(resultats, UDim2.fromScale(1, 1), UDim2.new(), "", 22)
	texteResultats.TextXAlignment = Enum.TextXAlignment.Center
	texteResultats.Font = Enum.Font.GothamBold

	-- Notifications (en bas)
	local pile = Instance.new("Frame")
	pile.Size = UDim2.new(0, 620, 0, 200)
	pile.Position = UDim2.new(0.5, 0, 1, -110)
	pile.AnchorPoint = Vector2.new(0.5, 1)
	pile.BackgroundTransparency = 1
	pile.Parent = gui
	local ordre = Instance.new("UIListLayout")
	ordre.VerticalAlignment = Enum.VerticalAlignment.Bottom
	ordre.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ordre.Padding = UDim.new(0, 4)
	ordre.SortOrder = Enum.SortOrder.LayoutOrder
	ordre.Parent = pile
	local compteur = 0

	local function notifier(message: string, couleur: Color3?)
		compteur += 1
		local f = cadre(pile, UDim2.new(1, 0, 0, 30), UDim2.new())
		f.LayoutOrder = compteur
		local t = texte(f, UDim2.fromScale(1, 1), UDim2.new(), message, 17)
		t.TextXAlignment = Enum.TextXAlignment.Center
		t.TextYAlignment = Enum.TextYAlignment.Center
		t.Font = Enum.Font.GothamMedium
		t.TextColor3 = couleur or Color3.new(1, 1, 1)
		task.delay(5, function()
			local info = TweenInfo.new(0.6)
			TweenService:Create(f, info, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, info, { TextTransparency = 1 }):Play()
			task.wait(0.6)
			f:Destroy()
		end)
		local enfants = {}
		for _, c in pile:GetChildren() do
			if c:IsA("Frame") then
				table.insert(enfants, c)
			end
		end
		if #enfants > 5 then
			table.sort(enfants, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)
			enfants[1]:Destroy()
		end
	end
	Interface.notifier = notifier

	local codeConnu: string? = nil

	local function majRole()
		local roles = Roles.duJoueur(joueur)
		if #roles == 0 then
			nomRole.Text = ""
			detailsRole.Text = ""
			return
		end
		local nom = joueur:GetAttribute("NomRole")
		nomRole.Text = if typeof(nom) == "string" then nom else ""
		local premier = Roles.Infos[roles[1]]
		nomRole.TextColor3 = if premier then premier.Couleur else Color3.new(1, 1, 1)
		local lignes = {}
		for _, r in roles do
			local info = Roles.Infos[r]
			if info then
				if #roles > 1 then
					table.insert(lignes, `<b>{info.Nom}</b>`)
				end
				table.insert(lignes, `<b>Mission :</b> {info.Mission}`)
				table.insert(lignes, `<b>Atout :</b> {info.Capacite}`)
				if #roles == 1 then
					table.insert(lignes, `<b>Limite :</b> {info.Limite}`)
				end
				if info.Touche then
					table.insert(lignes, `<font color="#ffe680"><b>{info.Touche}</b></font>`)
				end
			end
		end
		table.insert(lignes, `<font color="#aaaaaa">G : lâcher ton sac ou le corps porté</font>`)
		table.insert(lignes, `<font color="#aaaaaa">1 Par ici · 2 Attends · 3 Garde ! · 4 Bien joué</font>`)
		if codeConnu then
			table.insert(lignes, `<font color="#50c8ff"><b>Code du coffre : {codeConnu}</b></font>`)
		end
		detailsRole.Text = table.concat(lignes, "\n")
	end

	local function maj()
		local phase = etat:GetAttribute("Phase")
		local enCasse = phase == "Casse" or phase == "Fuite"

		-- Centre
		if phase == "Lobby" then
			local sur = etat:GetAttribute("SurZone") or 0
			local requis = etat:GetAttribute("Requis") or 3
			central.Text = `Montez sur la zone verte pour partir en mission ({sur}/{requis})`
			codeConnu = nil
		elseif phase == "Decompte" then
			central.Text = `Départ dans {etat:GetAttribute("Decompte")} s...`
		elseif #Roles.duJoueur(joueur) == 0 and (phase == "Casse" or phase == "Fuite" or phase == "Arrivee") then
			central.Text = "Une équipe est en mission. Attends son retour au QG pour la prochaine."
		else
			central.Text = ""
		end

		alarme.Visible = enCasse and #Roles.duJoueur(joueur) > 0
		carteRole.Visible = phase == "Casse" and #Roles.duJoueur(joueur) > 0
		panneauVan.Visible = phase == "Fuite" and #Roles.duJoueur(joueur) > 0
		local resistance = etat:GetAttribute("ResistanceVan") or 0
		local distance = etat:GetAttribute("DistanceSortie") or 0
		titreVan.Text = if joueur:GetAttribute("Conducteur")
			then `VAN {resistance} %  -  TU CONDUIS (Z/Q/S/D ou W/A/S/D)`
			else `VAN {resistance} %`
		barreVan.Size = UDim2.fromScale(math.clamp(resistance / 100, 0, 1), 1)
		barreVan.BackgroundColor3 = if resistance > 50
			then Color3.fromRGB(120, 200, 255)
			elseif resistance > 25 then Color3.fromRGB(255, 180, 50)
			else Color3.fromRGB(255, 60, 60)
		distanceVan.Text = `Sortie de la ville dans {distance} m`
		objectifs.Visible = enCasse and #Roles.duJoueur(joueur) > 0
		resultats.Visible = phase == "Resultats"

		-- Alarme
		local valeur = etat:GetAttribute("Alarme") or 0
		local niveau = etat:GetAttribute("NiveauAlarme") or "Calme"
		local couleur = COULEURS_ALARME[niveau] or COULEURS_ALARME.Calme
		titreAlarme.Text = `ALARME : {string.upper(if niveau == "Alerte" then "ALERTE !" else niveau)}`
		titreAlarme.TextColor3 = couleur
		remplissage.BackgroundColor3 = couleur
		TweenService:Create(remplissage, TweenInfo.new(0.15), { Size = UDim2.fromScale(valeur / 100, 1) }):Play()
		local tp = etat:GetAttribute("TempsPolice") or -1
		police.Text = if tp >= 0 then string.format("Police dans %d:%02d", tp // 60, tp % 60) else ""

		-- Butin et statut
		butin.Text = `Butin dans le camion : {formatArgent(etat:GetAttribute("Butin") or 0)}`
		local lignes = {}
		local sac = joueur:GetAttribute("Sac")
		if typeof(sac) == "number" and sac > 0 then
			table.insert(lignes, `Tu portes un sac : {formatArgent(sac)}`)
		end
		if etat:GetAttribute("CamerasCoupees") then
			table.insert(lignes, `<font color="#50c8ff">Caméras coupées</font>`)
		end
		statut.Text = table.concat(lignes, "\n")
		local objectif = etat:GetAttribute("Objectif")
		listeObjectifs.Text = if typeof(objectif) == "string" then objectif else ""

		-- Résultats
		local resultat = etat:GetAttribute("Resultat")
		texteResultats.Text = if typeof(resultat) == "string" then resultat else ""
		texteResultats.TextColor3 = if etat:GetAttribute("Reussi")
			then Color3.fromRGB(140, 255, 160)
			else Color3.fromRGB(255, 120, 120)
	end

	etat.AttributeChanged:Connect(maj)
	joueur.AttributeChanged:Connect(function(nom)
		if nom == "Roles" or nom == "NomRole" then
			majRole()
		end
		maj()
	end)

	local notif = remotes:WaitForChild("Notification") :: RemoteEvent
	notif.OnClientEvent:Connect(notifier)

	local code = remotes:WaitForChild("CodeCoffre") :: RemoteEvent
	code.OnClientEvent:Connect(function(c: string)
		codeConnu = c
		majRole()
	end)

	maj()
	majRole()
end

return Interface
