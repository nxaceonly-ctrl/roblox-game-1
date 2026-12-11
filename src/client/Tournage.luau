--!strict
-- Mini-jeu de tournage, vu à travers la caméra posée sur le bureau (viseur « REC »).
-- Le mini-jeu change selon la vidéo (voir MiniJeux) ; le même cadre sert à la borne d'arcade et au basket.
-- Le score (0 à 1) part au serveur, qui calcule les étoiles de la vidéo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Interface = require(script.Parent.Interface)
local MiniJeux = require(script.Parent.MiniJeux)

local C = Interface.Couleurs

local Tournage = {}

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
	zone.Size = UDim2.fromScale(0.8, 0.62)
	zone.Position = UDim2.fromScale(0.1, 0.17)
	zone.ZIndex = 31
	zone.Parent = viseur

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
		end,
		Chrono = function(reste: number)
			chrono.Text = string.format("00:%02d", math.ceil(reste))
		end,
	})
	chrono.Text = if avecRec then "COUPEZ !" else "FIN !"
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
