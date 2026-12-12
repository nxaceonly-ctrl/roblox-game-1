--!strict
-- Mini-jeu de tournage, vu à travers la caméra posée sur le bureau (viseur « REC »).
-- Le mini-jeu change selon la vidéo (voir MiniJeux) ; le même cadre sert à la borne d'arcade et au basket.
-- Le score (0 à 1) part au serveur, qui calcule les étoiles de la vidéo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Pseudos = require(ReplicatedStorage.Shared.Pseudos)
local Interface = require(script.Parent.Interface)
local MiniJeux = require(script.Parent.MiniJeux)

local C = Interface.Couleurs

local Tournage = {}

-- réactions des fans qui suivent le tournage en coulisses (idée 25)
local BONS = {
	"OUIII 🔥",
	"trop fort",
	"ça va faire un carton",
	"le passage est culte",
	"je clippe ça direct",
	"😂😂",
	"GG",
	"t'es chaud aujourd'hui",
	"on veut la suite !!",
	"propre",
}
local MAUVAIS = {
	"aïe 😬",
	"coupe au montage mdr",
	"on refait ?",
	"tkt ça arrive",
	"oups",
	"concentre-toi !!",
	"le bafouillage 💀",
}
local NEUTRES =
	{ "ça tourne !", "👀", "première !", "hâte de voir la vidéo", "le décor est stylé", "bonne prise" }

-- colonne de chat à droite du viseur ; renvoie une fonction qui reçoit le texte du compteur
local function chatCoulisses(viseur: Frame): ((string) -> (), () -> ())
	local boite = Instance.new("Frame")
	boite.Name = "Coulisses"
	boite.BackgroundColor3 = Color3.new(0, 0, 0)
	boite.BackgroundTransparency = 0.45
	boite.BorderSizePixel = 0
	boite.Size = UDim2.new(0.2, 0, 0.62, 0)
	boite.Position = UDim2.fromScale(0.79, 0.17)
	boite.ZIndex = 31
	boite.ClipsDescendants = true
	boite.Parent = viseur
	Interface.Coins(boite, 10)
	local tete = Interface.Texte(
		"Tete",
		"💬 EN COULISSES",
		UDim2.new(1, -12, 0, 20),
		UDim2.fromOffset(8, 6),
		boite,
		13,
		C.Rouge
	)
	tete.Font = Enum.Font.GothamBlack
	tete.ZIndex = 32
	local spect =
		Interface.Texte("Spect", "👁 0", UDim2.new(1, -12, 0, 18), UDim2.fromOffset(8, 26), boite, 12, C.Doux)
	spect.ZIndex = 32
	local liste = Instance.new("Frame")
	liste.BackgroundTransparency = 1
	liste.Size = UDim2.new(1, -12, 1, -52)
	liste.Position = UDim2.fromOffset(6, 48)
	liste.ZIndex = 32
	liste.Parent = boite
	local ordre = Instance.new("UIListLayout")
	ordre.VerticalAlignment = Enum.VerticalAlignment.Bottom
	ordre.SortOrder = Enum.SortOrder.LayoutOrder
	ordre.Padding = UDim.new(0, 3)
	ordre.Parent = liste

	local rnd = Random.new()
	local n = 0
	local spectateurs = rnd:NextInteger(8, 40)
	local function dire(message: string, couleur: Color3)
		n += 1
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.RichText = true
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Font = Enum.Font.GothamMedium
		l.TextSize = 13
		l.TextColor3 = C.Texte
		l.Text = `<font color="#{couleur:ToHex()}"><b>{Pseudos.Au(rnd)}</b></font> {message}`
		l.LayoutOrder = n
		l.ZIndex = 33
		l.Parent = liste
		local enfants = liste:GetChildren()
		if #enfants > 12 then
			for _, e in enfants do
				if e:IsA("TextLabel") and e.LayoutOrder <= n - 11 then
					e:Destroy()
				end
			end
		end
	end

	local avant: { number } = {}
	local actif = true
	task.spawn(function()
		while actif and boite.Parent do
			task.wait(rnd:NextNumber(1.4, 2.6))
			if not actif then
				break
			end
			spectateurs += rnd:NextInteger(0, 6)
			spect.Text = `👁 {spectateurs} regardent`
			dire(NEUTRES[rnd:NextInteger(1, #NEUTRES)], C.Violet)
		end
	end)

	local function surCompteur(t: string)
		if t:find("%%") then
			return -- pourcentage continu : pas de réaction à chaque image
		end
		local nombres: { number } = {}
		for x in t:gmatch("%d+") do
			table.insert(nombres, tonumber(x) or 0)
		end
		local bon, mauvais = false, false
		if t:find("Raté") or t:find("Erreur") or t:find("Mauvaise") then
			mauvais = true
		elseif #avant > 0 and #nombres > 0 then
			if nombres[1] > (avant[1] or 0) then
				bon = true
			else
				for i = 2, #nombres do
					if nombres[i] > (avant[i] or 0) then
						mauvais = true
					end
				end
			end
		end
		avant = nombres
		if bon and rnd:NextNumber() < 0.75 then
			spectateurs += rnd:NextInteger(2, 9)
			dire(BONS[rnd:NextInteger(1, #BONS)], C.Turquoise)
		elseif mauvais and rnd:NextNumber() < 0.8 then
			dire(MAUVAIS[rnd:NextInteger(1, #MAUVAIS)], C.Orange)
		end
		spect.Text = `👁 {spectateurs} regardent`
	end
	return surCompteur, function()
		actif = false
	end
end

local function coinViseur(parent: Instance, ancre: Vector2)
	for i = 0, 1 do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.AnchorPoint = ancre
		f.Position = UDim2.fromScale(ancre.X, ancre.Y)
		f.Size = if i == 0 then UDim2.fromOffset(60, 4) else UDim2.fromOffset(4, 60)
		f.ZIndex = 31
		f.Parent = parent
	end
end

function Tournage.Jouer(titreJeu: string, jeu: string, facilite: number, avecRec: boolean): number
	local ecran = Interface.Ecran()

	-- viseur plein écran, transparent : on voit le joueur filmé derrière
	local viseur = Instance.new("Frame")
	viseur.Name = "Viseur"
	viseur.BackgroundTransparency = 1
	viseur.Size = UDim2.new(1, -80, 1, -80)
	viseur.Position = UDim2.fromOffset(40, 40)
	viseur.ZIndex = 30
	if not avecRec then
		-- écran de jeu (borne, basket) : fond sombre pour bien voir
		viseur.BackgroundColor3 = C.Fond
		viseur.BackgroundTransparency = 0.15
		Interface.Coins(viseur, 18)
	end
	viseur.Parent = ecran
	for _, a in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		coinViseur(viseur, a)
	end

	local rec = Interface.Texte(
		"Rec",
		if avecRec then "● REC" else "▶ JEU",
		UDim2.fromOffset(120, 34),
		UDim2.fromOffset(24, 18),
		viseur,
		26,
		C.Rouge
	)
	rec.Font = Enum.Font.GothamBlack
	rec.ZIndex = 31
	local titre = Interface.Texte(
		"Format",
		`{titreJeu:upper()} · {(MiniJeux.Noms[jeu] or ""):upper()}`,
		UDim2.fromOffset(600, 24),
		UDim2.fromOffset(24, 52),
		viseur,
		16,
		C.Texte
	)
	titre.ZIndex = 31
	local chrono =
		Interface.Texte("Chrono", "00:15", UDim2.fromOffset(160, 34), UDim2.new(1, -184, 0, 18), viseur, 26, C.Texte)
	chrono.TextXAlignment = Enum.TextXAlignment.Right
	chrono.Font = Enum.Font.Code
	chrono.ZIndex = 31
	local compteur =
		Interface.Texte("Compteur", "", UDim2.fromOffset(340, 24), UDim2.new(1, -364, 0, 52), viseur, 16, C.Turquoise)
	compteur.TextXAlignment = Enum.TextXAlignment.Right
	compteur.ZIndex = 31
	local aide = Interface.Texte(
		"Aide",
		"Clique les bonnes idées (vert), évite les bafouillages (rouge) !",
		UDim2.new(1, -48, 0, 26),
		UDim2.new(0, 24, 1, -44),
		viseur,
		18,
		C.Texte
	)
	aide.TextXAlignment = Enum.TextXAlignment.Center
	aide.ZIndex = 31

	local zone = Instance.new("Frame")
	zone.Name = "Zone"
	zone.BackgroundTransparency = 1
	zone.Size = if avecRec then UDim2.fromScale(0.72, 0.62) else UDim2.fromScale(0.8, 0.62)
	zone.Position = if avecRec then UDim2.fromScale(0.04, 0.17) else UDim2.fromScale(0.1, 0.17)
	zone.ZIndex = 31
	zone.Parent = viseur

	local surCompteur: ((string) -> ())?, couper: (() -> ())? = nil, nil
	if avecRec then
		surCompteur, couper = chatCoulisses(viseur)
	end

	-- le point REC clignote
	task.spawn(function()
		while viseur.Parent do
			rec.TextTransparency = if rec.TextTransparency == 0 then 0.7 else 0
			task.wait(0.5)
		end
	end)

	local score = MiniJeux.Jouer(jeu, {
		Zone = zone,
		Facilite = facilite,
		Duree = Config.Tournage.DureeSecondes,
		Aide = function(t: string)
			aide.Text = t
		end,
		Compteur = function(t: string)
			compteur.Text = t
			if surCompteur then
				surCompteur(t)
			end
		end,
		Chrono = function(reste: number)
			chrono.Text = string.format("00:%02d", math.ceil(reste))
		end,
	})
	chrono.Text = if avecRec then "COUPEZ !" else "FIN !"
	if couper then
		couper()
	end
	local resultat = Interface.Texte(
		"Resultat",
		`Prise terminée : {math.floor(score * 100)} %`,
		UDim2.new(1, 0, 0, 60),
		UDim2.new(0, 0, 0.5, -30),
		viseur,
		34,
		C.Texte
	)
	resultat.TextXAlignment = Enum.TextXAlignment.Center
	resultat.Font = Enum.Font.GothamBlack
	resultat.TextStrokeTransparency = 0.4
	resultat.ZIndex = 32
	task.wait(1.4)
	viseur:Destroy()
	return score
end

return Tournage
