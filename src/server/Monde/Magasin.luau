--!strict
-- Le magasin d'en face : « Électro Comptoir ».
-- Portes coulissantes, vitrines, rayons (gondoles) avec tous les objets du catalogue,
-- caisse avec Marco le vendeur, mur d'écrans, setup de démonstration en vitrine.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Objets = require(ReplicatedStorage.Shared.Objets)
local Ville = require(script.Parent.Ville)

local P = Outils.P
local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

local Magasin = {}

export type Etiquette = { Prompt: ProximityPrompt, Prix: TextLabel, Ruban: TextLabel }

local SOL = Lieux.SolMagasin
local PLAFOND = SOL + 14
local HAUT = 32
local BLEU = RGB(70, 190, 255)
local BLANC = RGB(244, 244, 246)
local GRIS = RGB(60, 62, 70)

local racine: Folder

local function b(
	nom: string,
	taille: Vector3,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?,
	parent: Instance?,
	rot: CFrame?
): Part
	return P({
		Nom = nom,
		Taille = taille,
		CF = CFrame.new(pos) * (rot or CFrame.identity),
		Couleur = couleur,
		Mat = mat,
		Parent = parent or racine,
	})
end

local function batiment()
	local d = Outils.Dossier("Batiment", racine)
	b("Dalle", V(44, SOL, 34), V(0, SOL / 2, 39), RGB(120, 120, 120), M.Concrete, d)
	b("Carrelage", V(42, 0.05, 32), V(0, SOL + 0.025, 39), RGB(226, 228, 232), M.CeramicTiles, d).Reflectance = 0.08
	b("Plafond", V(42, 0.6, 32), V(0, PLAFOND + 0.3, 39), BLANC, M.Plaster, d)

	local ouvertures = {
		{ De = -4, A = 4, Bas = SOL, Haut = SOL + 9 },
		{ De = -19, A = -6, Bas = SOL + 1.2, Haut = SOL + 10.5 },
		{ De = 6, A = 19, Bas = SOL + 1.2, Haut = SOL + 10.5 },
	}
	Outils.Mur(d, "Facade", "X", 22.5, -22, 22, 0, HAUT, 1, RGB(48, 50, 58), M.Concrete, ouvertures)
	Outils.Mur(d, "MurFond", "X", 55.5, -22, 22, 0, HAUT, 1, RGB(200, 198, 192), M.Concrete)
	Outils.Mur(d, "MurGauche", "Z", -21.5, 22, 56, 0, HAUT, 1, RGB(200, 198, 192), M.Concrete)
	Outils.Mur(d, "MurDroit", "Z", 21.5, 22, 56, 0, HAUT, 1, RGB(200, 198, 192), M.Concrete)
	b(
		"Remplissage",
		V(42, HAUT - PLAFOND - 0.6, 32),
		V(0, (PLAFOND + 0.6 + HAUT) / 2, 39),
		RGB(200, 198, 192),
		M.Concrete,
		d
	)
	b("Toit", V(45, 1, 35), V(0, HAUT + 0.5, 39), RGB(60, 60, 65), M.Slate, d)
	-- murs intérieurs blancs et mur du fond bleu
	b("MurInterieurG", V(0.1, PLAFOND - SOL, 32), V(-20.95, (SOL + PLAFOND) / 2, 39), BLANC, M.Plaster, d)
	b("MurInterieurD", V(0.1, PLAFOND - SOL, 32), V(20.95, (SOL + PLAFOND) / 2, 39), BLANC, M.Plaster, d)
	b("MurInterieurFond", V(42, PLAFOND - SOL, 0.1), V(0, (SOL + PLAFOND) / 2, 54.95), RGB(30, 60, 110), M.Plaster, d)

	-- vitrines
	for _, de in { -19, 6 } do
		local v = b("Vitrine", V(13, 9.3, 0.15), V(de + 6.5, SOL + 5.85, 22.5), RGB(200, 225, 240), M.Glass, d)
		v.Transparency = 0.8
		v.Reflectance = 0.08
		b("Profil", V(13.2, 0.3, 1.1), V(de + 6.5, SOL + 1.05, 22.5), GRIS, M.Metal, d)
		b("Profil", V(13.2, 0.3, 1.1), V(de + 6.5, SOL + 10.65, 22.5), GRIS, M.Metal, d)
		local vitrophanie = b("Vitrophanie", V(10, 1, 0.02), V(de + 6.5, SOL + 9.6, 22.4), BLEU, M.SmoothPlastic, d)
		Outils.Texte(
			vitrophanie,
			Enum.NormalId.Front,
			"Caméras · PC · Micros · Lumières · Écrans",
			RGB(255, 255, 255)
		)
	end

	-- enseigne lumineuse et bandeau LED
	local enseigne = b("Enseigne", V(24, 3.4, 0.6), V(0, SOL + 13.2, 21.7), RGB(20, 22, 30), M.SmoothPlastic, d)
	local texte = Outils.Texte(enseigne, Enum.NormalId.Front, "ÉLECTRO COMPTOIR", BLEU, Enum.Font.GothamBlack)
	texte.TextStrokeTransparency = 0.6
	texte.TextStrokeColor3 = RGB(200, 240, 255)
	local led = b("BandeauLED", V(44, 0.3, 0.3), V(0, SOL + 11.3, 21.85), BLEU, M.Neon, d)
	Outils.Lumiere(led, "Surface", BLEU, 10, 1.2, Enum.NormalId.Bottom, 120, false)
	local slogan = b("Slogan", V(14, 1.0, 0.2), V(0, SOL + 15.6, 21.85), RGB(20, 22, 30), M.SmoothPlastic, d)
	Outils.Texte(
		slogan,
		Enum.NormalId.Front,
		"Commandé aujourd'hui, devant ta porte demain",
		RGB(255, 210, 80),
		Enum.Font.GothamBold
	)
	-- étages (bureaux)
	local etages = Outils.Modele("Etages", d)
	local repere = CFrame.new(0, 0, 22) * CFrame.Angles(0, math.pi, 0)
	local hasard = Random.new(7)
	for etage = 0, 1 do
		for _, x in { -16, -9, -2, 5, 12, 18 } do
			Ville.Fenetre(etages, repere, x, PLAFOND + 3 + etage * 8 + 3, 4.5, 4.5, hasard:NextNumber() < 0.3)
		end
	end
	-- tapis d'entrée et portiques antivol
	b("TapisEntree", V(8, 0.06, 4), V(0, SOL + 0.05, 25), RGB(40, 40, 45), M.Fabric, d)
	for _, x in { -4.6, 4.6 } do
		b("Portique", V(0.4, 5.5, 2.2), V(x, SOL + 2.75, 26), RGB(230, 230, 235), M.SmoothPlastic, d).Transparency = 0.3
	end
end

local function portes()
	local m = Outils.Modele("PortesCoulissantes", racine)
	for _, cote in { -1, 1 } do
		local panneau = P({
			Nom = if cote < 0 then "Gauche" else "Droite",
			Taille = V(4, 8.8, 0.2),
			Pos = V(cote * 2, SOL + 4.4, 22.5),
			Couleur = RGB(210, 230, 240),
			Mat = M.Glass,
			Parent = m,
		})
		panneau.Transparency = 0.6
		panneau:SetAttribute("Sens", cote)
		P({
			Nom = "Chant",
			Taille = V(0.15, 8.8, 0.25),
			Pos = V(cote * 2 + cote * 1.95, SOL + 4.4, 22.5),
			Couleur = GRIS,
			Mat = M.Metal,
			Parent = panneau,
		})
	end
	b("Caisson", V(8.4, 0.8, 1), V(0, SOL + 9.3, 22.5), GRIS, M.Metal, m)
	CollectionService:AddTag(m, "PorteCoulissante")
end

local function eclairage()
	local d = Outils.Dossier("Eclairage", racine)
	for x = -15, 15, 10 do
		for z = 28, 52, 8 do
			local dalle = b("DalleLumineuse", V(4, 0.1, 4), V(x, PLAFOND - 0.05, z), RGB(250, 252, 255), M.Neon, d)
			Outils.Lumiere(
				dalle,
				"Surface",
				RGB(245, 248, 255),
				18,
				0.9,
				Enum.NormalId.Bottom,
				110,
				x == -5 and z == 36
			)
		end
	end
end

local function caisse(actions: { Travailler: (Player) -> () })
	local d = Outils.Dossier("Caisse", racine)
	local c = Lieux.Comptoir
	b("Comptoir", V(8, 3.4, 2.4), V(c.X, SOL + 1.7, c.Z), BLANC, M.SmoothPlastic, d)
	b("Plateau", V(8.4, 0.2, 2.8), V(c.X, SOL + 3.5, c.Z), RGB(40, 42, 48), M.Granite, d)
	local face = b("FaceAvant", V(7.6, 2.2, 0.05), V(c.X, SOL + 1.8, c.Z - 1.23), BLEU, M.SmoothPlastic, d)
	Outils.Texte(face, Enum.NormalId.Front, "CAISSE", RGB(255, 255, 255), Enum.Font.GothamBlack)
	b("RetourComptoir", V(2.4, 3.4, 4), V(c.X + 4.8, SOL + 1.7, c.Z + 0.8), BLANC, M.SmoothPlastic, d)
	-- caisse enregistreuse : écran, terminal de paiement
	b("PiedEcran", V(0.2, 1, 0.2), V(c.X - 1, SOL + 4.1, c.Z + 0.4), GRIS, M.Metal, d)
	local ecran = b(
		"EcranCaisse",
		V(1.6, 1.1, 0.1),
		V(c.X - 1, SOL + 4.9, c.Z + 0.4),
		RGB(20, 20, 25),
		M.SmoothPlastic,
		d,
		CFrame.Angles(0, math.pi, 0)
	)
	local affichage = b("Affichage", V(1.5, 1.0, 0.02), V(c.X - 1, SOL + 4.9, c.Z + 0.33), RGB(40, 120, 220), M.Neon, d)
	Outils.Texte(affichage, Enum.NormalId.Front, "Bienvenue !", RGB(255, 255, 255))
	ecran.Name = "EcranCaisse"
	b(
		"Terminal",
		V(0.5, 0.15, 0.8),
		V(c.X + 1, SOL + 3.7, c.Z - 0.6),
		RGB(30, 30, 35),
		M.SmoothPlastic,
		d,
		CFrame.Angles(math.rad(-15), 0, 0)
	)
	b("Sacs", V(1.4, 0.8, 0.6), V(c.X + 2.6, SOL + 4.0, c.Z + 0.6), RGB(70, 190, 255), M.Fabric, d)
	-- étagère derrière la caisse avec des cartons
	b("EtagereCaisse", V(9, 7, 1.4), V(c.X, SOL + 3.5, c.Z + 5.2), RGB(220, 220, 225), M.Metal, d)
	local couleurs = { RGB(190, 145, 95), RGB(60, 60, 70), RGB(70, 190, 255), RGB(240, 240, 240) }
	for etage = 0, 2 do
		for i = 0, 4 do
			b(
				"Boite",
				V(1.4, 1.4, 1.1),
				V(c.X - 3.4 + i * 1.7, SOL + 1.2 + etage * 2.2, c.Z + 4.6),
				couleurs[(i + etage) % 4 + 1],
				M.Cardboard,
				d
			)
		end
	end
	-- l'action « travailler » se fait à la caisse (côté client)
	local zone = b("ZoneTravail", V(3, 3, 1), V(c.X + 2.5, SOL + 1.5, c.Z - 1.8), BLANC, nil, d)
	zone.Transparency = 1
	zone.CanCollide = false
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Travailler 4 h (+60 €)"
	pp.ObjectText = "Petit boulot à la caisse  ·  ⚡ -35 · ⏱ 4 h"
	pp.HoldDuration = 0.5
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 8
	pp.Parent = zone
	pp.Triggered:Connect(actions.Travailler)
end

local function murEcrans()
	local d = Outils.Dossier("MurEcrans", racine)
	local couleurs = {
		RGB(255, 70, 110),
		RGB(70, 190, 255),
		RGB(140, 100, 255),
		RGB(255, 200, 60),
		RGB(50, 210, 170),
		RGB(255, 140, 60),
	}
	for ligne = 0, 1 do
		for col = 0, 5 do
			local x = -12.5 + col * 5
			local y = SOL + 6 + ligne * 3.4
			b("CadreTele", V(4.8, 3.0, 0.3), V(x, y, 54.7), RGB(20, 20, 22), M.SmoothPlastic, d)
			local dalle = b(
				"DalleTele",
				V(4.6, 2.8, 0.05),
				V(x, y, 54.53),
				couleurs[(ligne * 6 + col) % #couleurs + 1],
				M.Neon,
				d
			)
			dalle.Name = "DalleTele"
			CollectionService:AddTag(dalle, "TeleMagasin")
		end
	end
	local titre = b("Titre", V(14, 1.6, 0.1), V(0, SOL + 12.3, 54.85), RGB(30, 60, 110), M.SmoothPlastic, d)
	Outils.Texte(titre, Enum.NormalId.Front, "TOUT POUR CRÉER", RGB(255, 255, 255), Enum.Font.GothamBlack)
end

local function vitrineDemo()
	-- Un setup complet en vitrine, visible depuis la rue et depuis l'appart
	local d = Outils.Dossier("VitrineDemo", racine)
	local repere = CFrame.new(-12.5, SOL, 27) * CFrame.Angles(0, math.pi, 0)
	b("Estrade", V(12, 0.6, 6), V(-12.5, SOL + 0.3, 26.5), RGB(30, 30, 36), M.SmoothPlastic, d)
	local led = b("LEDEstrade", V(12.2, 0.1, 0.1), V(-12.5, SOL + 0.6, 23.45), BLEU, M.Neon, d)
	led.Name = "LEDEstrade"
	Outils.L(repere, d, "BureauDemo", V(7.5, 0.25, 3), V(0, 0.6 + 3.2, 0.5), RGB(240, 240, 245), M.Wood)
	for _, x in { -3.4, 3.4 } do
		Outils.L(repere, d, "PiedDemo", V(0.3, 3.1, 2.6), V(x, 0.6 + 1.55, 0.5), RGB(240, 240, 245), M.Metal)
	end
	local function poser(id: string, cf: CFrame)
		local m = Objets.Construire(id)
		m:PivotTo(repere * cf)
		m.Parent = d
	end
	poser("trois_ecrans", CFrame.new(0, 3.9, -0.6))
	poser("micro_bras", CFrame.new(-2.2, 3.9, -0.9))
	poser("panneaux_acoustiques", CFrame.new(0, -1.2, -1.8))
	local pancarte = b("PancarteDemo", V(3, 1.4, 0.1), V(-17, SOL + 2, 23.6), RGB(255, 210, 80), M.SmoothPlastic, d)
	Outils.Texte(
		pancarte,
		Enum.NormalId.Front,
		`LE SETUP DES PROS\nDès « {Niveaux.Liste[7].Titre} »`,
		RGB(30, 30, 40),
		Enum.Font.GothamBlack
	)
end

-- ---------------------------------------------------------------- rayons

local GONDOLES = { -15, -7, 1 }
local EMPLACEMENTS = { 35.5, 38.8, 42.1, 45.4, 48.7 }

local function rayons(acheter: (Player, string) -> ()): { [string]: Etiquette }
	local d = Outils.Dossier("Rayons", racine)
	local etiquettes: { [string]: Etiquette } = {}

	-- ordre du catalogue, sans les objets de départ
	local aVendre = {}
	for _, objet in Catalogue.Liste do
		if not objet.Depart then
			table.insert(aVendre, objet)
		end
	end

	local index = 0
	for g, x in GONDOLES do
		local gondole = Outils.Modele("Gondole" .. g, d)
		local zc = (EMPLACEMENTS[1] + EMPLACEMENTS[#EMPLACEMENTS]) / 2
		local longueur = EMPLACEMENTS[#EMPLACEMENTS] - EMPLACEMENTS[1] + 3.4
		b("Socle", V(3.0, 0.6, longueur), V(x, SOL + 0.3, zc), RGB(40, 42, 48), M.Metal, gondole)
		b("Dos", V(0.3, 6.6, longueur), V(x, SOL + 3.3, zc), RGB(235, 236, 240), M.Metal, gondole)
		b("Tete", V(3.2, 0.4, longueur + 0.2), V(x, SOL + 6.8, zc), RGB(40, 42, 48), M.Metal, gondole)
		local categories: { string } = {}

		for _, cote in { -1, 1 } do
			b(
				"Tablette",
				V(1.4, 0.15, longueur),
				V(x + cote * 0.85, SOL + 2.4, zc),
				RGB(225, 226, 230),
				M.Metal,
				gondole
			)
			b(
				"TabletteHaute",
				V(1.1, 0.12, longueur),
				V(x + cote * 0.7, SOL + 5.2, zc),
				RGB(225, 226, 230),
				M.Metal,
				gondole
			)
			local bandeau = b(
				"PorteEtiquettes",
				V(0.05, 0.35, longueur),
				V(x + cote * 1.56, SOL + 2.3, zc),
				BLEU,
				M.SmoothPlastic,
				gondole
			)
			bandeau.Name = "PorteEtiquettes"
			-- petites boîtes décoratives sur la tablette haute
			for i = 0, 9 do
				b(
					"BoiteDeco",
					V(0.8, 0.9, 0.7),
					V(x + cote * 0.7, SOL + 5.72, zc - longueur / 2 + 0.9 + i * (longueur - 1.6) / 9),
					if i % 2 == 0 then RGB(60, 60, 70) else RGB(200, 200, 205),
					M.Cardboard,
					gondole
				)
			end

			for _, z in EMPLACEMENTS do
				index += 1
				local objet = aVendre[index]
				if not objet then
					continue
				end
				if not table.find(categories, Catalogue.NomsCategories[objet.Categorie]) then
					table.insert(categories, Catalogue.NomsCategories[objet.Categorie])
				end
				local yTablette = SOL + 2.475
				local regard = CFrame.Angles(0, if cote > 0 then math.rad(90) else math.rad(-90), 0)
				local base = CFrame.new(x + cote * 0.85, yTablette, z) * regard
				local mini = Objets.Miniature(objet.Id, 2.4)
				mini.Name = "Presentoir_" .. objet.Id
				mini:PivotTo(base)
				mini.Parent = gondole

				-- étiquette de prix sur le bord de la tablette
				local etiquette = b(
					"Etiquette",
					V(0.05, 0.32, 1.6),
					V(x + cote * 1.59, SOL + 2.3, z),
					RGB(255, 255, 255),
					M.SmoothPlastic,
					gondole
				)
				local face = if cote > 0 then Enum.NormalId.Right else Enum.NormalId.Left
				local prix = Outils.Texte(
					etiquette,
					face,
					`{objet.Prix} €`,
					RGB(20, 20, 30),
					Enum.Font.GothamBlack,
					RGB(255, 255, 255),
					80
				)
				-- ruban « Niveau N » au-dessus
				local ruban = b(
					"Ruban",
					V(0.05, 0.3, 1.6),
					V(x + cote * 1.59, SOL + 2.02, z),
					RGB(255, 210, 80),
					M.SmoothPlastic,
					gondole
				)
				local texteRuban =
					Outils.Texte(ruban, face, objet.Nom, RGB(20, 20, 30), Enum.Font.GothamBold, RGB(255, 210, 80), 80)

				local zone = b("ZoneAchat", V(1.2, 3, 2.8), V(x + cote * 2.0, SOL + 2.6, z), BLANC, nil, gondole)
				zone.Transparency = 1
				zone.CanCollide = false
				zone.CanQuery = false
				local pp = Instance.new("ProximityPrompt")
				pp.ActionText = `Acheter ({objet.Prix} €)`
				pp.ObjectText = objet.Nom
				pp.HoldDuration = 0.3
				pp.RequiresLineOfSight = false
				pp.MaxActivationDistance = 5
				pp.Parent = zone
				pp.Triggered:Connect(function(joueur)
					acheter(joueur, objet.Id)
				end)
				etiquettes[objet.Id] = { Prompt = pp, Prix = prix, Ruban = texteRuban }
			end
		end

		-- panneau suspendu avec les catégories du rayon
		local panneau = b("PanneauRayon", V(0.3, 1.6, 7), V(x, PLAFOND - 2.6, zc), BLEU, M.SmoothPlastic, gondole)
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			Outils.Texte(panneau, face, table.concat(categories, " · "), RGB(255, 255, 255), Enum.Font.GothamBlack)
		end
		b("Suspente", V(0.08, 1.6, 0.08), V(x, PLAFOND - 1, zc - 3), RGB(60, 60, 65), M.Metal, gondole)
		b("Suspente", V(0.08, 1.6, 0.08), V(x, PLAFOND - 1, zc + 3), RGB(60, 60, 65), M.Metal, gondole)
	end

	-- étagères murales décoratives (côté gauche)
	for i = 0, 3 do
		local z = 30 + i * 6
		b("EtagereMurale", V(1.6, 0.15, 5), V(-20.1, SOL + 3 + (i % 2) * 2, z), RGB(225, 226, 230), M.Metal, d)
		for j = 0, 2 do
			b(
				"Produit",
				V(1.0, 1.3, 1.2),
				V(-20.1, SOL + 3.75 + (i % 2) * 2, z - 1.6 + j * 1.6),
				if (i + j) % 2 == 0 then RGB(30, 30, 35) else RGB(70, 190, 255),
				M.Cardboard,
				d
			)
		end
	end
	-- affiches promo
	local promo = b("AffichePromo", V(0.1, 4, 3), V(20.9, SOL + 6, 40), RGB(255, 60, 100), M.SmoothPlastic, d)
	Outils.Texte(promo, Enum.NormalId.Left, "NOUVEAU\nCaméra 4K\n1 500 €", RGB(255, 255, 255), Enum.Font.GothamBlack)
	local promo2 = b("AffichePromo", V(0.1, 4, 3), V(20.9, SOL + 6, 47), RGB(255, 200, 60), M.SmoothPlastic, d)
	Outils.Texte(
		promo2,
		Enum.NormalId.Left,
		"Livraison\nofferte\ndevant ta porte",
		RGB(30, 30, 40),
		Enum.Font.GothamBlack
	)
	for _, p in { V(19.5, 0, 24.5), V(-19.5, 0, 53.5) } do
		local pot = b("Pot", V(1.6, 1.8, 1.6), V(p.X, SOL + 0.9, p.Z), RGB(240, 240, 240), M.SmoothPlastic, d)
		pot.Shape = Enum.PartType.Cylinder
		pot.CFrame = pot.CFrame * CFrame.Angles(0, 0, math.rad(90))
		for i = 0, 3 do
			b(
				"Feuilles",
				V(2.2, 2.2, 2.2),
				V(p.X + (i % 2 - 0.5), SOL + 2.6 + i * 0.6, p.Z + (i // 2 - 0.5)),
				RGB(60, 140, 70),
				M.LeafyGrass,
				d
			).Shape =
				Enum.PartType.Ball
		end
	end
	return etiquettes
end

function Magasin.Construire(
	parent: Instance,
	actions: { Acheter: (Player, string) -> (), Travailler: (Player) -> () }
): { [string]: Etiquette }
	racine = Outils.Dossier("Magasin", parent)
	batiment()
	portes()
	eclairage()
	caisse(actions)
	murEcrans()
	vitrineDemo()
	return rayons(actions.Acheter)
end

return Magasin
