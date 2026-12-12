--!strict
-- Les nouveaux quartiers, débloqués avec le niveau :
--  · le centre-ville (niveau 2) : Grande Place, mairie, supérette, coiffeur, boutique de vêtements,
--    refuge, salle de sport, garage, banque, scène de concert, étals du marché ;
--  · la plage (niveau 3) : promenade en bois, sable, mer, poste de secours, beach-volley, cabane de surf,
--    et la fête foraine l'été (grande roue, carrousel, stand de tir, barbe à papa) ;
--  · les villas (niveau 5) : allée privée, grandes maisons avec piscine, une villa à vendre.
-- Chaque quartier fermé a une barrière et un mur invisible, retirés quand le joueur a le niveau.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outils = require(ReplicatedStorage.Shared.Outils)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Ville = require(script.Parent.Ville)
local Quartiers = require(script.Parent.Quartiers)

local RGB = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material
local P = Outils.P
local T = Lieux.HauteurTrottoir

local function ry(d: number): CFrame
	return CFrame.Angles(0, math.rad(d), 0)
end

local Districts = {}

-- Positions utiles (bus, téléportations, carte du téléphone)
Districts.RepereVilla = CFrame.new(50, 0.5, -450) * ry(90)

Districts.Arrets = {
	rue = { Nom = "Arrêt Les Tilleuls", Pos = V(-42, T + 3, 16), Niveau = 1 },
	centre = { Nom = "Centre-ville", Pos = V(-430, T + 3, 24), Niveau = 2 },
	plage = { Nom = "La Plage", Pos = V(420, T + 3, 30), Niveau = 3 },
	villas = { Nom = "Les Villas", Pos = V(150, T + 3, -280), Niveau = 5 },
} :: { [string]: { Nom: string, Pos: Vector3, Niveau: number } }

Districts.Zones = {
	{ Id = "centre", Nom = "Centre-ville", Niveau = 2, Min = V(-660, 0, -110), Max = V(-392, 0, 110) },
	{ Id = "plage", Nom = "La Plage", Niveau = 3, Min = V(392, 0, -220), Max = V(700, 0, 220) },
	{ Id = "villas", Nom = "Les Villas", Niveau = 5, Min = V(-40, 0, -540), Max = V(260, 0, -292) },
}

local barrieres: { [string]: Folder } = {}

local function point(parent: Instance, pos: Vector3, activite: string, action: string, objet: string)
	Quartiers.Point(parent, pos, activite, action, objet, 0.3, 9)
end

local function lampe(parent: Instance, pos: Vector3)
	local m = Outils.Modele("Lampadaire", parent)
	local base = CFrame.new(pos)
	Outils.Cylindre(base, m, "Mat", 11, 0.35, V(0, 5.5, 0), RGB(35, 38, 42), M.Metal)
	local globe = Outils.Boule(base, m, "Globe", 1.4, V(0, 11.4, 0), RGB(255, 235, 190), M.SmoothPlastic)
	CollectionService:AddTag(globe, "NeonNocturne")
	local l = Outils.Lumiere(globe, "Point", RGB(255, 215, 160), 24, 1.6)
	Outils.Nocturne(l)
end

local function banc(parent: Instance, cf: CFrame)
	local m = Outils.Modele("Banc", parent)
	for i = 0, 2 do
		Outils.L(cf, m, "Latte", V(5, 0.15, 0.45), V(0, 1.6, -0.5 + i * 0.5), RGB(150, 105, 65), M.Wood)
	end
	Outils.L(cf, m, "Dossier", V(5, 1, 0.15), V(0, 2.5, -0.85), RGB(150, 105, 65), M.Wood)
	for _, x in { -2.1, 2.1 } do
		Outils.L(cf, m, "Pied", V(0.2, 1.6, 1.6), V(x, 0.8, -0.2), RGB(40, 40, 44), M.Metal)
	end
end

-- Barrière de quartier fermé : poteaux, ruban, panneau, et mur invisible
local function barriere(
	parent: Instance,
	id: string,
	niveau: number,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	panneauPos: Vector3,
	rot: number
)
	local d = Outils.Dossier("Barriere_" .. id, parent)
	barrieres[id] = d
	local longueur = a - de
	local centre = (de + a) / 2
	local taille = if axe == "X" then V(longueur, 60, 2) else V(2, 60, longueur)
	local pos = if axe == "X" then V(centre, 30, fixe) else V(fixe, 30, centre)
	local mur = P({ Nom = "MurInvisible", Taille = taille, Pos = pos, Parent = d, Transparence = 1 })
	mur.CanQuery = false
	-- barrière visible devant l'entrée
	local cf = CFrame.new(panneauPos) * ry(rot)
	for i = -2, 2 do
		Outils.L(cf, d, "Plot", V(1, 2.5, 1), V(i * 5, 1.25, 0), RGB(240, 120, 30), M.SmoothPlastic)
	end
	local ruban = Outils.L(cf, d, "Ruban", V(22, 0.5, 0.1), V(0, 2.2, 0), RGB(230, 40, 40), M.SmoothPlastic)
	Outils.Texte(ruban, Enum.NormalId.Front, "◤◢◤◢◤◢◤◢◤◢◤◢◤◢◤◢", RGB(255, 255, 255))
	local panneau = Outils.L(cf, d, "Panneau", V(9, 4, 0.3), V(0, 6, 0), RGB(255, 200, 40), M.SmoothPlastic)
	Outils.L(cf, d, "PiedPanneau", V(0.3, 4, 0.3), V(0, 2, 0.1), RGB(60, 60, 60), M.Metal)
	Outils.Texte(
		panneau,
		Enum.NormalId.Front,
		`🔒 {Niveaux.Liste[niveau].Titre}\nrequis`,
		RGB(30, 30, 30),
		Enum.Font.GothamBlack
	)
	Outils.Texte(
		panneau,
		Enum.NormalId.Back,
		`🔒 {Niveaux.Liste[niveau].Titre}\nrequis`,
		RGB(30, 30, 30),
		Enum.Font.GothamBlack
	)
end

-- Ouvre les quartiers que le joueur a débloqués
function Districts.Ouvrir(niveau: number)
	for _, z in Districts.Zones do
		local b = barrieres[z.Id]
		if b and niveau >= z.Niveau then
			b:Destroy()
			barrieres[z.Id] = nil
		end
	end
end

-- ---------------------------------------------------------------- centre-ville

local function centreVille(racine: Instance)
	local d = Outils.Dossier("CentreVille", racine)
	-- prolongement de la route puis la Grande Place pavée
	P({
		Nom = "Route",
		Taille = V(50, 1, 24),
		Pos = V(-405, -0.5, 0),
		Couleur = RGB(52, 52, 56),
		Mat = M.Asphalt,
		Parent = d,
	})
	P({
		Nom = "Place",
		Taille = V(240, T, 200),
		Pos = V(-540, T / 2, 0),
		Couleur = RGB(170, 160, 150),
		Mat = M.Cobblestone,
		Parent = d,
	})
	for x = -650, -430, 20 do
		P({
			Nom = "Joint",
			Taille = V(0.3, 0.02, 200),
			Pos = V(x, T + 0.01, 0),
			Couleur = RGB(140, 130, 120),
			Mat = M.Concrete,
			Parent = d,
			Collision = false,
		})
	end

	-- fontaine et statue au centre
	local f = CFrame.new(-520, T, 0)
	Outils.Cylindre(f, d, "Bassin", 1.6, 26, V(0, 0.8, 0), RGB(200, 195, 185), M.Marble)
	local eau = Outils.Cylindre(f, d, "Eau", 0.2, 24, V(0, 1.55, 0), RGB(80, 160, 210), M.Glass)
	eau.Transparency = 0.3
	Outils.Cylindre(f, d, "Socle", 6, 4, V(0, 3, 0), RGB(190, 185, 175), M.Marble)
	local statue = Outils.Modele("Statue", d)
	Outils.L(f, statue, "Corps", V(2, 4, 1.4), V(0, 8, 0), RGB(90, 130, 110), M.Metal)
	Outils.Boule(f, statue, "Tete", 1.6, V(0, 10.8, 0), RGB(90, 130, 110), M.Metal)
	Outils.L(
		f,
		statue,
		"Bras",
		V(0.6, 3, 0.6),
		V(1.3, 10.5, 0),
		RGB(90, 130, 110),
		M.Metal,
		CFrame.Angles(0, 0, math.rad(-30))
	)
	Outils.L(f, statue, "Camera", V(1.2, 0.9, 1.4), V(2.2, 12, 0), RGB(90, 130, 110), M.Metal)
	local plaque = Outils.L(f, d, "Plaque", V(3.6, 1.2, 0.2), V(0, 2.6, 2.05), RGB(180, 150, 70), M.Metal)
	Outils.Texte(plaque, Enum.NormalId.Front, "Au premier créateur de la ville", RGB(40, 30, 10))
	local jet = Instance.new("ParticleEmitter")
	jet.Rate = 60
	jet.Speed = NumberRange.new(10, 14)
	jet.SpreadAngle = Vector2.new(8, 8)
	jet.Lifetime = NumberRange.new(0.8, 1.2)
	jet.Acceleration = V(0, -30, 0)
	jet.Color = ColorSequence.new(RGB(220, 240, 255))
	jet.Size = NumberSequence.new(0.4, 0.1)
	jet.Transparency = NumberSequence.new(0.2, 0.9)
	jet.Parent = eau

	-- arbres, bancs et lampadaires autour
	for _, x in { -600, -560, -480, -440 } do
		for _, z in { -45, 45 } do
			Quartiers.Arbre(d, V(x, T, z), 0.9)
			lampe(d, V(x + 10, T, z))
		end
	end
	for _, a in { 0, 90, 180, 270 } do
		banc(d, CFrame.new(-520, T, 0) * ry(a) * CFrame.new(0, 0, 19))
	end

	-- côté nord : supérette, coiffeur, boutique de vêtements, refuge (façades vers la place)
	local nord = {
		{
			X = -455,
			L = 30,
			Nom = "LE PETIT PANIER",
			C = RGB(40, 140, 70),
			Act = "boutique_superette",
			Txt = "Entrer à la supérette",
		},
		{
			X = -497,
			L = 26,
			Nom = "CISEAUX D'OR",
			C = RGB(200, 160, 40),
			Act = "boutique_coiffeur",
			Txt = "Se faire coiffer",
		},
		{
			X = -540,
			L = 30,
			Nom = "FIL & STYLE",
			C = RGB(170, 60, 120),
			Act = "boutique_vetements",
			Txt = "Regarder les vêtements",
		},
		{
			X = -588,
			L = 34,
			Nom = "REFUGE LES PATTES DOUCES",
			C = RGB(60, 120, 180),
			Act = "boutique_refuge",
			Txt = "Visiter le refuge",
		},
	}
	for _, b in nord do
		Ville.Immeuble(
			d,
			CFrame.new(b.X, T, -100 + 30),
			b.L,
			24,
			2,
			RGB(225, 210, 190),
			M.Plaster,
			{ b.Nom, b.C, RGB(255, 255, 255) } :: { any }
		)
		point(d, V(b.X + b.L / 2 - 2.5, T + 2.5, -66), b.Act, b.Txt, b.Nom)
	end
	-- côté sud : salle de sport, garage, banque (façades vers la place)
	local sud = {
		{
			X = -460,
			L = 40,
			Nom = "SALLE DE SPORT TONUS",
			C = RGB(220, 70, 40),
			Act = "boutique_sport",
			Txt = "Entrer à la salle de sport",
		},
		{
			X = -510,
			L = 30,
			Nom = "CYCLES & MOTEURS",
			C = RGB(60, 60, 70),
			Act = "boutique_garage",
			Txt = "Voir les véhicules",
		},
		{
			X = -560,
			L = 30,
			Nom = "BANQUE DU QUARTIER",
			C = RGB(30, 70, 140),
			Act = "boutique_banque",
			Txt = "Aller au guichet",
		},
	}
	for _, b in sud do
		Ville.Immeuble(
			d,
			CFrame.new(b.X, T, 70) * ry(180),
			b.L,
			24,
			3,
			RGB(205, 200, 195),
			M.Concrete,
			{ b.Nom, b.C, RGB(255, 255, 255) } :: { any }
		)
		point(d, V(b.X - b.L / 2 + 2.5, T + 2.5, 66), b.Act, b.Txt, b.Nom)
	end

	-- la mairie à l'ouest, face à la place
	local mairie = CFrame.new(-640, T, 0) * ry(90)
	local m = Outils.Modele("Mairie", d)
	Outils.L(mairie, m, "Corps", V(70, 34, 30), V(0, 17, -15), RGB(235, 225, 205), M.Limestone)
	Outils.L(mairie, m, "Toit", V(72, 4, 32), V(0, 36, -15), RGB(70, 80, 95), M.Slate)
	Outils.L(mairie, m, "Fronton", V(30, 8, 2), V(0, 38, 0), RGB(235, 225, 205), M.Limestone)
	local horloge =
		Outils.Cylindre(mairie, m, "Horloge", 0.4, 7, V(0, 38, 1.2), RGB(250, 250, 245), M.SmoothPlastic, false)
	horloge.CFrame = mairie * CFrame.new(0, 38, 1.2) * ry(90)
	for i = -3, 3 do
		Outils.Cylindre(mairie, m, "Colonne", 18, 2, V(i * 6, 9, 3), RGB(245, 240, 230), M.Marble)
	end
	Outils.L(mairie, m, "Marches", V(44, 1.2, 6), V(0, 0.6, 3), RGB(200, 195, 185), M.Marble)
	local enseigne = Outils.L(mairie, m, "Enseigne", V(24, 3, 0.4), V(0, 21, 0.4), RGB(235, 225, 205), M.Limestone)
	Outils.Texte(enseigne, Enum.NormalId.Front, "HÔTEL DE VILLE", RGB(60, 50, 40), Enum.Font.Garamond)
	Outils.L(mairie, m, "Porte", V(6, 12, 0.5), V(0, 6, 0.1), RGB(90, 60, 40), M.Wood)
	for _, x in { -14, 14 } do
		Outils.Cylindre(mairie, m, "MatDrapeau", 16, 0.3, V(x, 42, 0), RGB(200, 200, 200), M.Metal)
		Outils.L(
			mairie,
			m,
			"Drapeau",
			V(5, 3, 0.1),
			V(x + 2.6, 48, 0),
			if x < 0 then RGB(40, 80, 170) else RGB(230, 50, 60),
			M.Fabric
		)
	end

	-- scène de concert devant la mairie (tournée vers la place)
	local scene = CFrame.new(-605, T, 0) * ry(90)
	local sc = Outils.Modele("Scene", d)
	Outils.L(scene, sc, "Plateau", V(40, 4, 16), V(0, 2, 0), RGB(40, 40, 44), M.WoodPlanks)
	for _, x in { -19, 19 } do
		Outils.L(scene, sc, "Pylone", V(1.2, 22, 1.2), V(x, 13, -6), RGB(60, 60, 65), M.DiamondPlate)
		Outils.L(scene, sc, "Enceinte", V(4, 7, 3), V(x, 7.5, 5), RGB(20, 20, 22), M.SmoothPlastic)
	end
	Outils.L(scene, sc, "Portique", V(40, 1.2, 1.2), V(0, 24, -6), RGB(60, 60, 65), M.DiamondPlate)
	for i = -3, 3 do
		local spot = Outils.L(scene, sc, "SpotScene", V(1.2, 1.2, 1.2), V(i * 5, 23, -5), RGB(255, 255, 255), M.Neon)
		spot:SetAttribute("Couleur", i)
		CollectionService:AddTag(spot, "SpotConcert")
		local l = Outils.Lumiere(spot, "Spot", RGB(255, 80, 160), 50, 3, Enum.NormalId.Front, 50)
		l.Enabled = false
	end
	local banniere = Outils.L(scene, sc, "Banniere", V(26, 4, 0.2), V(0, 19, -6), RGB(20, 20, 30), M.SmoothPlastic)
	Outils.Texte(banniere, Enum.NormalId.Front, "CONCERT DE LA VILLE", RGB(255, 200, 60), Enum.Font.GothamBlack)
	point(d, V(-575, T + 2.5, 0), "concert", "Assister au concert", "Grande Place")
	point(d, V(-570, T + 2.5, 14), "vlog_concert", "Tourner une vidéo", "Concert")

	-- étals du marché (visibles seulement les jours de marché)
	local marche = Outils.Modele("Marche", d)
	local couleurs = { RGB(220, 60, 60), RGB(60, 140, 220), RGB(240, 180, 40), RGB(70, 170, 90) }
	local produits = { "LÉGUMES", "FROMAGES", "FRUITS", "FLEURS", "PAIN", "MIEL" }
	for i = 0, 5 do
		local e = CFrame.new(-480 + (i % 3) * 22, T, if i < 3 then -28 else 28) * ry(if i < 3 then 0 else 180)
		Outils.L(e, marche, "Etal", V(14, 3, 5), V(0, 1.5, 0), RGB(150, 110, 70), M.WoodPlanks)
		for k = 0, 4 do
			Outils.L(
				e,
				marche,
				"Cagette",
				V(2.4, 0.8, 2.4),
				V(-5.2 + k * 2.6, 3.4, 0),
				couleurs[(i + k) % 4 + 1],
				M.Fabric
			)
		end
		for _, x in { -6.8, 6.8 } do
			Outils.L(e, marche, "Montant", V(0.3, 8, 0.3), V(x, 4, -2.2), RGB(90, 70, 50), M.Wood)
		end
		local toile = Outils.L(
			e,
			marche,
			"Toile",
			V(15, 0.3, 6.5),
			V(0, 8.2, -0.5),
			couleurs[i % 4 + 1],
			M.Fabric,
			CFrame.Angles(math.rad(-10), 0, 0)
		)
		toile.Name = "Toile"
		local pancarte =
			Outils.L(e, marche, "Pancarte", V(5, 1.4, 0.2), V(0, 6.5, 2.4), RGB(250, 245, 230), M.SmoothPlastic)
		Outils.Texte(pancarte, Enum.NormalId.Front, produits[i + 1], RGB(60, 40, 20), Enum.Font.Garamond)
	end
	marche:SetAttribute("Evenement", "marche")
	CollectionService:AddTag(marche, "Evenement")
	point(marche, V(-458, T + 2.5, -22), "marche_produits", "Acheter des produits frais (6 €)", "Marché")
	point(marche, V(-480, T + 2.5, 22), "marche_degustation", "Goûter les spécialités (3 €)", "Marché")
	point(marche, V(-502, T + 2.5, -22), "vlog_marche", "Tourner une vidéo", "Marché")

	-- arrêt de bus et barrière
	local arret = CFrame.new(-430, T, 30)
	Outils.L(arret, d, "Abri", V(10, 0.3, 4), V(0, 8, 0), RGB(50, 55, 60), M.Metal)
	for _, x in { -4.9, 4.9 } do
		Outils.L(arret, d, "Poteau", V(0.25, 8, 0.25), V(x, 4, 1.9), RGB(50, 55, 60), M.Metal)
	end
	local pa = Outils.L(arret, d, "PanneauBus", V(3, 1, 0.2), V(-5.6, 7.6, -1.6), RGB(30, 90, 170), M.SmoothPlastic)
	Outils.Texte(pa, Enum.NormalId.Front, "Arrêt Centre-ville", RGB(255, 255, 255))
	point(d, V(-430, T + 2.5, 26), "bus", "Prendre le bus (2 €)", "Arrêt Centre-ville")
	barriere(racine, "centre", 2, "Z", -392, -400, 400, V(-388, 0, 0), 90)
end

-- ---------------------------------------------------------------- plage

local function plage(racine: Instance)
	local d = Outils.Dossier("Plage", racine)
	P({
		Nom = "Route",
		Taille = V(50, 1, 24),
		Pos = V(405, -0.5, 0),
		Couleur = RGB(52, 52, 56),
		Mat = M.Asphalt,
		Parent = d,
	})
	P({
		Nom = "Parking",
		Taille = V(50, 1, 80),
		Pos = V(425, -0.5, 60),
		Couleur = RGB(60, 60, 64),
		Mat = M.Asphalt,
		Parent = d,
	})
	for z = 30, 95, 10 do
		P({
			Nom = "Marquage",
			Taille = V(12, 0.05, 0.3),
			Pos = V(425, 0.02, z),
			Couleur = RGB(230, 230, 230),
			Parent = d,
			Collision = false,
		})
	end
	-- promenade en bois
	P({
		Nom = "Promenade",
		Taille = V(22, 1, 420),
		Pos = V(462, 0.2, 0),
		Couleur = RGB(160, 120, 80),
		Mat = M.WoodPlanks,
		Parent = d,
	})
	for z = -205, 205, 15 do
		lampe(d, V(452, 0.7, z))
	end
	-- sable et mer
	P({
		Nom = "Sable",
		Taille = V(150, 1, 440),
		Pos = V(548, 0, 0),
		Couleur = RGB(235, 215, 165),
		Mat = M.Sand,
		Parent = d,
	})
	local mer = P({
		Nom = "Mer",
		Taille = V(800, 1, 1400),
		Pos = V(1020, -0.2, 0),
		Couleur = RGB(40, 130, 170),
		Mat = M.Glass,
		Parent = d,
	})
	mer.Transparency = 0.15
	mer.Reflectance = 0.2
	CollectionService:AddTag(mer, "Mer")
	local ecume = P({
		Nom = "Ecume",
		Taille = V(6, 0.2, 440),
		Pos = V(622, 0.35, 0),
		Couleur = RGB(245, 250, 255),
		Mat = M.SmoothPlastic,
		Parent = d,
		Collision = false,
	})
	ecume.Transparency = 0.3
	CollectionService:AddTag(ecume, "Ecume")

	-- parasols et serviettes
	local hasard = Random.new(77)
	local couleurs = { RGB(230, 60, 60), RGB(250, 200, 50), RGB(60, 150, 230), RGB(80, 190, 120), RGB(240, 130, 200) }
	for i = 1, 14 do
		local x = 500 + hasard:NextNumber() * 90
		local z = -190 + i * 27 + hasard:NextNumber() * 8
		local c = couleurs[i % #couleurs + 1]
		local base = CFrame.new(x, 0.5, z)
		local m = Outils.Modele("Parasol", d)
		Outils.Cylindre(base, m, "Mat", 9, 0.25, V(0, 4.5, 0), RGB(240, 240, 240), M.Metal)
		local toile = Outils.Cylindre(base, m, "Toile", 1, 9, V(0, 8.8, 0), c, M.Fabric)
		toile.Shape = Enum.PartType.Cylinder
		Outils.L(base, m, "Serviette", V(3, 0.1, 6), V(2.5, 0.05, 0), couleurs[(i + 2) % #couleurs + 1], M.Fabric)
	end
	-- palmiers
	for i = 0, 7 do
		local base = CFrame.new(478, 0.5, -180 + i * 52)
		local m = Outils.Modele("Palmier", d)
		for k = 0, 5 do
			Outils.Cylindre(
				base,
				m,
				"Tronc",
				3,
				1.2 - k * 0.08,
				V(k * 0.25, 1.5 + k * 2.8, 0),
				RGB(140, 105, 70),
				M.Wood
			)
		end
		for a = 0, 5 do
			Outils.L(
				base,
				m,
				"Palme",
				V(1.6, 0.2, 9),
				V(1.2, 17.5, 0),
				RGB(60, 150, 70),
				M.LeafyGrass,
				ry(a * 60) * CFrame.new(0, 0, 4) * CFrame.Angles(math.rad(-25), 0, 0)
			).Name =
				"Feuillage"
		end
	end
	-- poste de secours
	local ps = CFrame.new(560, 0.5, -60)
	local poste = Outils.Modele("PosteSecours", d)
	for _, x in { -2.5, 2.5 } do
		for _, z in { -2.5, 2.5 } do
			Outils.L(ps, poste, "Pilotis", V(0.5, 8, 0.5), V(x, 4, z), RGB(240, 240, 240), M.Wood)
		end
	end
	Outils.L(ps, poste, "Cabine", V(7, 5, 7), V(0, 10.5, 0), RGB(230, 60, 50), M.WoodPlanks)
	Outils.L(ps, poste, "Toit", V(8.5, 0.6, 8.5), V(0, 13.3, 0), RGB(245, 245, 245), M.WoodPlanks)
	Outils.L(
		ps,
		poste,
		"Echelle",
		V(2, 8.5, 0.3),
		V(0, 4, 4.2),
		RGB(240, 240, 240),
		M.Wood,
		CFrame.Angles(math.rad(20), 0, 0)
	)
	-- beach-volley
	local bv = CFrame.new(560, 0.5, 70)
	for _, z in { -9, 9 } do
		Outils.Cylindre(bv, d, "Poteau", 9, 0.4, V(0, 4.5, z), RGB(240, 240, 240), M.Metal)
	end
	local filet = Outils.L(bv, d, "Filet", V(0.1, 3, 18), V(0, 6.5, 0), RGB(250, 250, 250), M.Fabric)
	filet.Transparency = 0.4
	Outils.Boule(bv, d, "Ballon", 1.5, V(4, 0.75, 3), RGB(250, 230, 80), M.SmoothPlastic)
	-- cabane de surf
	local cs = CFrame.new(498, 0.5, -120) * ry(90)
	Ville.Immeuble(
		d,
		cs,
		18,
		12,
		0,
		RGB(110, 200, 210),
		M.WoodPlanks,
		{ "SURF SHACK" :: any, RGB(250, 140, 40), RGB(255, 255, 255) }
	)
	for i = 0, 3 do
		Outils.L(
			cs,
			d,
			"Planche",
			V(2, 9, 0.4),
			V(-8 + i * 2.6, 4.5, 1.2),
			couleurs[i + 1],
			M.SmoothPlastic,
			CFrame.Angles(math.rad(-10), 0, 0)
		)
	end

	point(d, V(590, 3, 10), "plage_baignade", "Se baigner", "La mer")
	point(d, V(540, 3, -20), "plage_bronzer", "Bronzer (1 h)", "Plage")
	point(d, V(556, 3, 60), "plage_volley", "Jouer au beach-volley", "Beach-volley")
	point(d, V(504, 3, -120), "plage_surf", "Louer une planche (5 €)", "Surf Shack")
	point(d, V(545, 3, 30), "vlog_plage", "Tourner une vidéo", "La Plage")
	point(d, V(420, T + 2.5, 26), "bus", "Prendre le bus (2 €)", "Arrêt La Plage")

	-- fête foraine (l'été) sur l'herbe au nord du parking
	local foire = Outils.Modele("FeteForaine", d)
	foire:SetAttribute("Evenement", "foire")
	CollectionService:AddTag(foire, "Evenement")
	P({
		Nom = "SolFoire",
		Taille = V(90, 0.3, 110),
		Pos = V(430, 0.15, -100),
		Couleur = RGB(190, 170, 140),
		Mat = M.Ground,
		Parent = foire,
	})
	-- grande roue (tourne côté client)
	local gr = CFrame.new(410, 0, -120) * ry(90)
	local roue = Outils.Modele("GrandeRoue", foire)
	for _, z in { -3, 3 } do
		Outils.L(
			gr,
			foire,
			"Pied",
			V(1.4, 34, 1.4),
			V(-8, 16, z),
			RGB(230, 230, 235),
			M.Metal,
			CFrame.Angles(0, 0, math.rad(-14))
		)
		Outils.L(
			gr,
			foire,
			"Pied",
			V(1.4, 34, 1.4),
			V(8, 16, z),
			RGB(230, 230, 235),
			M.Metal,
			CFrame.Angles(0, 0, math.rad(14))
		)
	end
	local axe = gr * CFrame.new(0, 32, 0)
	for k = 0, 11 do
		local a = math.rad(k * 30)
		local rayon = CFrame.Angles(0, 0, a)
		Outils.P({
			Nom = "Rayon",
			Taille = V(0.5, 26, 0.5),
			CF = axe * rayon * CFrame.new(0, 13, 0),
			Couleur = RGB(240, 240, 245),
			Mat = M.Metal,
			Parent = roue,
		})
		local nacelle = Outils.P({
			Nom = "Nacelle",
			Taille = V(3.2, 3, 3.2),
			CF = axe * rayon * CFrame.new(0, 26, 0) * CFrame.Angles(0, 0, -a),
			Couleur = couleurs[k % #couleurs + 1],
			Mat = M.SmoothPlastic,
			Parent = roue,
		})
		nacelle:SetAttribute("Angle", a)
		local ampoule = Outils.P({
			Nom = "Ampoule",
			Taille = V(0.6, 0.6, 0.6),
			CF = axe * rayon * CFrame.new(0, 26, 0),
			Couleur = RGB(255, 230, 120),
			Mat = M.Neon,
			Parent = roue,
			Collision = false,
		})
		ampoule.Shape = Enum.PartType.Ball
	end
	local cercle = Outils.P({
		Nom = "Moyeu",
		Taille = V(2, 3, 3),
		CF = axe * CFrame.Angles(0, math.rad(90), 0),
		Couleur = RGB(230, 60, 60),
		Mat = M.Metal,
		Parent = roue,
	})
	cercle.Shape = Enum.PartType.Cylinder
	roue.WorldPivot = axe
	CollectionService:AddTag(roue, "GrandeRoue")
	-- carrousel
	local ca = CFrame.new(440, 0.3, -70)
	local carrousel = Outils.Modele("Carrousel", foire)
	Outils.Cylindre(ca, carrousel, "Plateau", 1, 22, V(0, 0.5, 0), RGB(240, 220, 200), M.WoodPlanks)
	Outils.Cylindre(ca, carrousel, "Axe", 12, 1.5, V(0, 6, 0), RGB(230, 190, 60), M.Metal)
	local toit = Outils.Cylindre(ca, carrousel, "Toit", 2, 24, V(0, 12, 0), RGB(230, 60, 80), M.Fabric)
	toit.Name = "ToitCarrousel"
	for k = 0, 7 do
		local a = math.rad(k * 45)
		Outils.L(
			ca,
			carrousel,
			"Cheval",
			V(1.2, 2.4, 3.2),
			V(math.cos(a) * 8, 3, math.sin(a) * 8),
			couleurs[k % #couleurs + 1],
			M.SmoothPlastic,
			ry(-k * 45)
		)
		Outils.L(
			ca,
			carrousel,
			"Barre",
			V(0.3, 10, 0.3),
			V(math.cos(a) * 8, 6, math.sin(a) * 8),
			RGB(230, 190, 60),
			M.Metal
		)
	end
	carrousel.WorldPivot = ca
	CollectionService:AddTag(carrousel, "Carrousel")
	-- stands
	local stands = {
		{
			Z = -150,
			Nom = "TIR À LA CARABINE",
			C = RGB(200, 40, 40),
			Act = "foire_tir",
			Txt = "Jouer au stand de tir (3 €)",
		},
		{
			Z = -40,
			Nom = "BARBE À PAPA",
			C = RGB(240, 130, 200),
			Act = "foire_barbe",
			Txt = "Acheter une barbe à papa (2 €)",
		},
	}
	for _, s in stands do
		local st = CFrame.new(465, 0.3, s.Z) * ry(-90)
		Outils.L(st, foire, "Comptoir", V(12, 3.5, 4), V(0, 1.75, 0), RGB(250, 245, 235), M.WoodPlanks)
		for _, x in { -5.8, 5.8 } do
			Outils.L(st, foire, "Montant", V(0.4, 9, 0.4), V(x, 4.5, -1.5), RGB(250, 245, 235), M.Wood)
		end
		local toile = Outils.L(st, foire, "Toile", V(13, 0.4, 5), V(0, 9, -0.5), s.C, M.Fabric)
		toile.Name = "Toile"
		local e = Outils.L(st, foire, "Enseigne", V(10, 2, 0.3), V(0, 7.5, 1.8), RGB(255, 240, 200), M.SmoothPlastic)
		Outils.Texte(e, Enum.NormalId.Front, s.Nom, s.C, Enum.Font.FredokaOne)
		point(foire, (st * CFrame.new(0, 2.5, 4)).Position, s.Act, s.Txt, "Fête foraine")
	end
	point(foire, V(420, 3, -100), "foire_roue", "Faire un tour de grande roue (4 €)", "Grande roue")
	point(foire, V(440, 3, -55), "vlog_foire", "Tourner une vidéo", "Fête foraine")
	barriere(racine, "plage", 3, "Z", 392, -400, 400, V(388, 0, 0), -90)
end

-- ---------------------------------------------------------------- villas

local function villas(racine: Instance)
	local d = Outils.Dossier("Villas", racine)
	-- chemin depuis le bout de la rue des Lilas
	P({
		Nom = "Chemin",
		Taille = V(10, 0.4, 60),
		Pos = V(120, 0.2, -268),
		Couleur = RGB(200, 190, 170),
		Mat = M.Pavement,
		Parent = d,
	})
	P({
		Nom = "Chemin",
		Taille = V(50, 0.4, 10),
		Pos = V(100, 0.2, -240),
		Couleur = RGB(200, 190, 170),
		Mat = M.Pavement,
		Parent = d,
	})
	-- l'allée privée
	P({
		Nom = "Allee",
		Taille = V(16, 0.5, 240),
		Pos = V(120, 0.25, -415),
		Couleur = RGB(70, 70, 74),
		Mat = M.Asphalt,
		Parent = d,
	})
	for z = -300, -530, -24 do
		Quartiers.Arbre(d, V(108, 0.5, z), 1)
		Quartiers.Arbre(d, V(132, 0.5, z - 12), 1)
	end
	local styles = {
		{ RGB(245, 245, 240), RGB(60, 60, 64) },
		{ RGB(235, 215, 185), RGB(150, 70, 50) },
		{ RGB(220, 230, 235), RGB(40, 50, 60) },
		{ RGB(250, 235, 210), RGB(120, 90, 70) },
	}
	local i = 0
	for _, cote in { -1, 1 } do
		for z = -330, -500, -60 do
			i += 1
			local style = styles[i % #styles + 1]
			local x = 120 + cote * 70
			local repere = CFrame.new(x, 0.5, z) * ry(if cote < 0 then 90 else -90)
			local m = Outils.Modele("Villa", d)
			-- jardin, haies, piscine
			Outils.L(repere, m, "Jardin", V(60, 0.2, 54), V(0, 0.1, -20), RGB(90, 150, 70), M.Grass)
			if i == 3 then
				-- haie ouverte pour entrer dans la villa
				Outils.L(repere, m, "Haie", V(18, 4, 2), V(-21, 2, 7), RGB(50, 100, 50), M.LeafyGrass)
				Outils.L(repere, m, "Haie", V(36, 4, 2), V(12, 2, 7), RGB(50, 100, 50), M.LeafyGrass)
			else
				Outils.L(repere, m, "Haie", V(60, 4, 2), V(0, 2, 7), RGB(50, 100, 50), M.LeafyGrass)
			end
			if i == 3 then
				-- la villa à vendre est creuse : Monde/Maisons construit son intérieur
				Districts.RepereVilla = repere
				m.Name = "VillaAVendre"
				Outils.L(repere, m, "Allee", V(4, 0.25, 24), V(-8, 0.15, -4), RGB(220, 215, 205), M.Limestone)
			else
				Outils.L(repere, m, "Portail", V(10, 5, 0.6), V(0, 2.5, 7.2), RGB(30, 30, 34), M.Metal)
			end
			if i ~= 3 then
				Outils.L(repere, m, "RezDeChaussee", V(36, 12, 22), V(0, 6, -28), style[1], M.Plaster)
				Outils.L(repere, m, "Etage", V(26, 10, 20), V(-5, 17, -30), style[1], M.Plaster)
				Outils.L(repere, m, "Toit", V(38, 1, 24), V(0, 12.4, -28), style[2], M.Slate)
				Outils.L(repere, m, "Toit2", V(28, 1, 22), V(-5, 22.4, -30), style[2], M.Slate)
				local baie = Outils.L(repere, m, "Baie", V(26, 8, 0.3), V(0, 5, -16.9), RGB(150, 190, 210), M.Glass)
				baie.Transparency = 0.3
				local vitre = Outils.L(repere, m, "Vitre", V(18, 6, 0.3), V(-5, 17, -19.9), RGB(150, 190, 210), M.Glass)
				vitre.Transparency = 0.3
			end
			local eau = Outils.L(repere, m, "Piscine", V(20, 0.4, 9), V(8, 0.35, -6), RGB(60, 180, 230), M.Glass)
			eau.Transparency = 0.15
			Outils.L(repere, m, "Margelle", V(22, 0.3, 11), V(8, 0.2, -6), RGB(240, 235, 225), M.Limestone)
			for k = 0, 1 do
				Outils.L(repere, m, "Transat", V(2, 0.6, 5), V(-6 + k * 3, 0.6, -6), RGB(250, 250, 250), M.Fabric)
			end
			if i == 3 then
				local pancarte =
					Outils.L(repere, m, "AVendre", V(6, 3, 0.3), V(8, 5.5, 7.6), RGB(230, 40, 40), M.SmoothPlastic)
				Outils.Texte(pancarte, Enum.NormalId.Front, "À VENDRE", RGB(255, 255, 255), Enum.Font.GothamBlack)
				Outils.Texte(pancarte, Enum.NormalId.Back, "À VENDRE", RGB(255, 255, 255), Enum.Font.GothamBlack)
				point(
					d,
					(repere * CFrame.new(0, 2.5, 9.5)).Position,
					"villa_vente",
					"Visiter la villa à vendre",
					"Villa"
				)
			end
		end
	end
	point(d, V(120, 3, -340), "vlog_villas", "Tourner une vidéo", "Les Villas")
	point(d, V(132, 3, -300), "bus", "Prendre le bus (2 €)", "Arrêt Les Villas")
	-- enceinte des villas (4 murs) : barrière à l'entrée sud
	barriere(racine, "villas", 5, "X", -292, -40, 260, V(120, 0, -288), 0)
	local enceinte = barrieres.villas
	if enceinte then
		for _, mur in
			{
				{ V(2, 60, 250), V(-40, 30, -416) },
				{ V(2, 60, 250), V(260, 30, -416) },
				{ V(300, 60, 2), V(110, 30, -540) },
			}
		do
			P({ Nom = "MurInvisible", Taille = mur[1], Pos = mur[2], Parent = enceinte, Transparence = 1 })
		end
	end
end

-- l'arrêt de bus de la grande rue, près de chez toi
local function arretRue(racine: Instance)
	local d = Outils.Dossier("ArretTilleuls", racine)
	local arret = CFrame.new(-42, T, 20)
	Outils.L(arret, d, "Abri", V(10, 0.3, 4), V(0, 8, 0), RGB(50, 55, 60), M.Metal)
	for _, x in { -4.9, 4.9 } do
		Outils.L(arret, d, "Poteau", V(0.25, 8, 0.25), V(x, 4, 1.9), RGB(50, 55, 60), M.Metal)
	end
	local vitre = Outils.L(arret, d, "Vitre", V(10, 6, 0.1), V(0, 4, 1.95), RGB(200, 220, 230), M.Glass)
	vitre.Transparency = 0.7
	Outils.L(arret, d, "Banc", V(6, 0.4, 1.2), V(0, 1.6, 1.2), RGB(120, 90, 60), M.Wood)
	local pa = Outils.L(arret, d, "PanneauBus", V(3, 1, 0.2), V(-5.6, 7.6, -1.6), RGB(30, 90, 170), M.SmoothPlastic)
	Outils.Texte(pa, Enum.NormalId.Front, "Arrêt Les Tilleuls", RGB(255, 255, 255))
	point(d, V(-42, T + 2.5, 16), "bus", "Prendre le bus", "Arrêt Les Tilleuls")
end

function Districts.Construire(racine: Instance)
	arretRue(racine)
	centreVille(racine)
	plage(racine)
	villas(racine)
end

return Districts
