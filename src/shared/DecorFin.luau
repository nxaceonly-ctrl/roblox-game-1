--!strict
-- Le décor de la fin : la fête des retrouvailles sur la plage, au coucher du soleil.
-- Construit côté client juste avant la scène (et par l'aperçu outils/apercu pour vérifier les plans).
--
-- Plan (la mer est vers +X, la promenade en bois vers -X) :
--   promenade (x 462) → allée de torches et de photos souvenirs → arche de ballons (x 577)
--   → ponton en bois (x 576 à 600) avec guirlandes, longue table, gâteau « 10M », écran géant
--   → sable → mer (x 622). Les feux d'artifice partent de la mer.

local DecorFin = {}

local V = Vector3.new
local RGB = Color3.fromRGB

export type Points = {
	Depart: Vector3,
	Entree: Vector3,
	Moi: Vector3,
	Mere: Vector3,
	Pere: Vector3,
	Gateau: Vector3,
	Table: Vector3,
	Ecran: Vector3,
	Amis: { Vector3 },
	Feux: { Vector3 },
	Photos: { CFrame },
	Bougies: { BasePart },
}

export type Souvenir = { Emoji: string, Titre: string, Sous: string }

local SOL = 0.5 -- dessus du sable
local PONT = 1.0 -- dessus du ponton

local ROUGE = RGB(225, 35, 60)
local OR = RGB(240, 190, 70)
local BLANC = RGB(250, 246, 238)
local BOIS = RGB(150, 105, 70)
local BOIS_SOMBRE = RGB(95, 65, 45)
local CHAUD = RGB(255, 200, 130)

local function P(
	parent: Instance,
	nom: string,
	taille: Vector3,
	cf: CFrame,
	couleur: Color3,
	mat: Enum.Material?,
	forme: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = true
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = mat or Enum.Material.SmoothPlastic
	if forme then
		p.Shape = forme
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function lumiere(p: BasePart, couleur: Color3, portee: number, force: number)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = force
	l.Shadows = false
	l.Parent = p
end

local function ecrire(
	p: BasePart,
	face: Enum.NormalId,
	lignes: { { Texte: string, Taille: number, Couleur: Color3, Gras: boolean? } },
	fond: Color3?
)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.2
	g.Parent = p
	local cadre = Instance.new("Frame")
	cadre.Size = UDim2.fromScale(1, 1)
	cadre.BackgroundColor3 = fond or Color3.new(0, 0, 0)
	cadre.BackgroundTransparency = if fond then 0 else 1
	cadre.BorderSizePixel = 0
	cadre.Parent = g
	local liste = Instance.new("UIListLayout")
	liste.FillDirection = Enum.FillDirection.Vertical
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	liste.VerticalAlignment = Enum.VerticalAlignment.Center
	liste.Padding = UDim.new(0, 6)
	liste.Parent = cadre
	for i, l in lignes do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -20, 0, l.Taille + 8)
		t.Text = l.Texte
		t.TextColor3 = l.Couleur
		t.TextSize = l.Taille
		t.Font = if l.Gras then Enum.Font.GothamBlack else Enum.Font.GothamMedium
		t.TextScaled = false
		t.LayoutOrder = i
		t.Parent = cadre
	end
end

-- guirlande entre deux points, avec un creux au milieu
local function guirlande(parent: Instance, a: Vector3, b: Vector3, creux: number, n: number, avecLumieres: boolean)
	local precedent = a
	for i = 1, n do
		local t = i / n
		local pos = a:Lerp(b, t) - V(0, math.sin(t * math.pi) * creux, 0)
		local milieu = (precedent + pos) / 2
		local longueur = (pos - precedent).Magnitude
		local fil = P(
			parent,
			"Fil",
			V(0.06, 0.06, longueur),
			CFrame.lookAt(milieu, pos),
			RGB(40, 35, 30),
			Enum.Material.SmoothPlastic
		)
		fil.CastShadow = false
		if i < n then
			local ampoule = P(
				parent,
				"Ampoule",
				V(0.45, 0.45, 0.45),
				CFrame.new(pos - V(0, 0.3, 0)),
				CHAUD,
				Enum.Material.Neon,
				Enum.PartType.Ball
			)
			ampoule.CastShadow = false
			if avecLumieres and i % 3 == 0 then
				lumiere(ampoule, CHAUD, 12, 0.9)
			end
		end
		precedent = pos
	end
end

local function torche(parent: Instance, pos: Vector3)
	P(parent, "Manche", V(0.35, 4.6, 0.35), CFrame.new(pos + V(0, 2.3, 0)), BOIS_SOMBRE, Enum.Material.Wood)
	local coupe = P(
		parent,
		"Coupe",
		V(0.9, 0.7, 0.9),
		CFrame.new(pos + V(0, 4.75, 0)),
		RGB(70, 50, 35),
		Enum.Material.WoodPlanks,
		Enum.PartType.Cylinder
	)
	coupe.CFrame = CFrame.new(pos + V(0, 4.75, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local flamme = P(
		parent,
		"Flamme",
		V(0.55, 0.9, 0.55),
		CFrame.new(pos + V(0, 5.4, 0)),
		RGB(255, 150, 50),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	flamme.CastShadow = false
	local feu = Instance.new("Fire")
	feu.Size = 2.2
	feu.Heat = 6
	feu.Color = RGB(255, 140, 40)
	feu.SecondaryColor = RGB(255, 220, 120)
	feu.Parent = flamme
	lumiere(flamme, RGB(255, 160, 80), 14, 1.2)
end

local function photo(parent: Instance, cf: CFrame, s: Souvenir, i: number)
	-- chevalet en bois + cadre doré + photo (une scène en couleur avec un emoji)
	local d = Instance.new("Model")
	d.Name = "Souvenir" .. i
	d.Parent = parent
	for _, x in { -1.1, 1.1 } do
		P(
			d,
			"Pied",
			V(0.25, 6.4, 0.25),
			cf * CFrame.new(x, 3.1, 0) * CFrame.Angles(math.rad(-8), 0, 0),
			BOIS,
			Enum.Material.Wood
		)
	end
	P(
		d,
		"PiedArriere",
		V(0.25, 6.2, 0.25),
		cf * CFrame.new(0, 3, -1.1) * CFrame.Angles(math.rad(18), 0, 0),
		BOIS,
		Enum.Material.Wood
	)
	P(d, "Tablette", V(3.4, 0.25, 0.6), cf * CFrame.new(0, 2.4, 0.3), BOIS, Enum.Material.Wood)
	P(
		d,
		"Cadre",
		V(3.6, 3.0, 0.22),
		cf * CFrame.new(0, 4.15, 0.25) * CFrame.Angles(math.rad(-8), 0, 0),
		OR,
		Enum.Material.Metal
	)
	local image = P(
		d,
		"Photo",
		V(3.1, 2.5, 0.1),
		cf * CFrame.new(0, 4.15, 0.38) * CFrame.Angles(math.rad(-8), 0, 0),
		RGB(30, 28, 40),
		Enum.Material.SmoothPlastic
	)
	ecrire(image, Enum.NormalId.Front, {
		{ Texte = s.Emoji, Taille = 40, Couleur = BLANC },
		{ Texte = s.Titre, Taille = 13, Couleur = BLANC, Gras = true },
		{ Texte = s.Sous, Taille = 10, Couleur = OR },
	}, RGB(30, 28, 40))
	local spot = P(d, "Spot", V(0.3, 0.3, 0.3), cf * CFrame.new(0, 6.6, 1.6), RGB(40, 40, 40))
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Back
	l.Angle = 70
	l.Range = 7
	l.Brightness = 3
	l.Color = CHAUD
	l.Parent = spot
end

local function ballons(parent: Instance, centre: Vector3, rayon: number, pseudo: string)
	-- arche de ballons rouge / blanc / or, en demi-cercle au-dessus de l'entrée du ponton (axe Z)
	local couleurs = { ROUGE, BLANC, OR, ROUGE, BLANC }
	local n = 30
	for i = 0, n do
		local a = math.pi * i / n
		local base = centre + V(0, math.sin(a) * rayon, math.cos(a) * rayon)
		for k = 0, 2 do
			local decalage = V((k - 1) * 0.55, ((k % 2) - 0.5) * 0.4, ((k * 37) % 5 - 2) * 0.12)
			local taille = 1.15 + ((i + k) % 3) * 0.18
			local b = P(
				parent,
				"Ballon",
				V(taille, taille, taille),
				CFrame.new(base + decalage),
				couleurs[(i + k) % #couleurs + 1],
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
			b.Reflectance = 0.12
		end
	end
	-- banderole sous l'arche
	local banniere = P(
		parent,
		"Banderole",
		V(0.15, 1.6, rayon * 1.5),
		CFrame.new(centre + V(0, rayon - 1.6, 0)),
		ROUGE,
		Enum.Material.Fabric
	)
	ecrire(banniere, Enum.NormalId.Left, {
		{ Texte = `BRAVO {string.upper(pseudo)} · 10 000 000`, Taille = 28, Couleur = BLANC, Gras = true },
	})
	ecrire(banniere, Enum.NormalId.Right, {
		{ Texte = `BRAVO {string.upper(pseudo)} · 10 000 000`, Taille = 28, Couleur = BLANC, Gras = true },
	})
end

local function gateau(parent: Instance, pos: Vector3): { BasePart }
	local bougies: { BasePart } = {}
	local etages: { { any } } = { { 3.2, 1.0, BLANC }, { 2.4, 0.9, RGB(250, 225, 230) }, { 1.6, 0.8, BLANC } }
	local y = pos.Y
	P(
		parent,
		"Plat",
		V(0.15, 4, 4),
		CFrame.new(pos + V(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		RGB(220, 220, 225),
		Enum.Material.Glass,
		Enum.PartType.Cylinder
	)
	for i, e in etages do
		local d, h, c = e[1] :: number, e[2] :: number, e[3] :: Color3
		P(
			parent,
			"Etage" .. i,
			V(h, d, d),
			CFrame.new(V(pos.X, y + h / 2 + 0.15, pos.Z)) * CFrame.Angles(0, 0, math.rad(90)),
			c,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		-- liseré rouge
		P(
			parent,
			"Liseré" .. i,
			V(0.14, d + 0.06, d + 0.06),
			CFrame.new(V(pos.X, y + 0.22, pos.Z)) * CFrame.Angles(0, 0, math.rad(90)),
			ROUGE,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		y += h
	end
	-- bougies sur le dernier étage
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local bp = V(pos.X + math.cos(a) * 0.5, y + 0.15, pos.Z + math.sin(a) * 0.5)
		P(parent, "Bougie", V(0.12, 0.5, 0.12), CFrame.new(bp + V(0, 0.25, 0)), RGB(255, 240, 200))
		local f = P(
			parent,
			"FlammeBougie",
			V(0.14, 0.22, 0.14),
			CFrame.new(bp + V(0, 0.62, 0)),
			RGB(255, 190, 80),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		f.CastShadow = false
		lumiere(f, RGB(255, 180, 90), 5, 0.8)
		table.insert(bougies, f)
	end
	-- « 10M » en or planté sur le gâteau
	local plaque = P(parent, "Topper", V(0.08, 0.9, 1.6), CFrame.new(V(pos.X, y + 1.2, pos.Z)), OR, Enum.Material.Metal)
	ecrire(plaque, Enum.NormalId.Left, { { Texte = "10M", Taille = 26, Couleur = RGB(60, 35, 10), Gras = true } })
	ecrire(plaque, Enum.NormalId.Right, { { Texte = "10M", Taille = 26, Couleur = RGB(60, 35, 10), Gras = true } })
	return bougies
end

function DecorFin.Construire(parent: Instance, pseudo: string, souvenirs: { Souvenir }): (Folder, Points)
	local d = Instance.new("Folder")
	d.Name = "DecorFin"
	d.Parent = parent

	-- ponton en lames de bois, avec un rebord sombre
	local cx, cz = 588, 30
	P(d, "Ponton", V(24, 0.5, 20), CFrame.new(cx, PONT - 0.25, cz), BOIS, Enum.Material.WoodPlanks)
	for _, z in { 20, 40 } do
		P(d, "Rebord", V(24.4, 0.3, 0.4), CFrame.new(cx, PONT + 0.05, z), BOIS_SOMBRE, Enum.Material.Wood)
	end
	for x = 577, 599, 5.5 do
		for _, z in { 20.4, 39.6 } do
			P(d, "Pilotis", V(0.6, 1.4, 0.6), CFrame.new(x, 0.2, z), BOIS_SOMBRE, Enum.Material.Wood)
		end
	end
	-- tapis rouge du bout de l'allée jusqu'à la table
	P(d, "TapisRouge", V(14, 0.06, 3.2), CFrame.new(584, PONT + 0.03, cz), RGB(160, 20, 40), Enum.Material.Fabric)

	-- poteaux et guirlandes lumineuses
	local poteaux = { V(577, PONT, 20.5), V(577, PONT, 39.5), V(599.5, PONT, 20.5), V(599.5, PONT, 39.5) }
	for _, p in poteaux do
		P(d, "Poteau", V(0.4, 10, 0.4), CFrame.new(p + V(0, 5, 0)), BOIS_SOMBRE, Enum.Material.Wood)
	end
	local haut = V(0, 9.6, 0)
	guirlande(d, poteaux[1] + haut, poteaux[2] + haut, 1.2, 16, true)
	guirlande(d, poteaux[3] + haut, poteaux[4] + haut, 1.2, 16, true)
	guirlande(d, poteaux[1] + haut, poteaux[3] + haut, 1.6, 18, true)
	guirlande(d, poteaux[2] + haut, poteaux[4] + haut, 1.6, 18, true)
	guirlande(d, poteaux[1] + haut, poteaux[4] + haut, 2.4, 24, false)
	guirlande(d, poteaux[2] + haut, poteaux[3] + haut, 2.4, 24, false)

	-- longue table nappée
	local tx = 592
	P(d, "Plateau", V(3.6, 0.25, 10), CFrame.new(tx, PONT + 3.0, cz), BOIS, Enum.Material.Wood)
	P(d, "Nappe", V(3.8, 0.06, 10.2), CFrame.new(tx, PONT + 3.15, cz), BLANC, Enum.Material.Fabric)
	P(d, "Chemin", V(1.2, 0.07, 10.25), CFrame.new(tx, PONT + 3.17, cz), ROUGE, Enum.Material.Fabric)
	for _, z in { cz - 4.4, cz + 4.4 } do
		for _, x in { tx - 1.4, tx + 1.4 } do
			P(d, "PiedTable", V(0.3, 3, 0.3), CFrame.new(x, PONT + 1.5, z), BOIS_SOMBRE, Enum.Material.Wood)
		end
	end
	local dessus = PONT + 3.2
	-- assiettes, verres, photophores
	for _, z in { cz - 3.6, cz - 1.8, cz + 1.8, cz + 3.6 } do
		P(
			d,
			"Assiette",
			V(0.06, 1.0, 1.0),
			CFrame.new(tx - 0.9, dessus + 0.03, z) * CFrame.Angles(0, 0, math.rad(90)),
			BLANC,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		local verre = P(
			d,
			"Verre",
			V(0.6, 0.28, 0.28),
			CFrame.new(tx - 0.3, dessus + 0.3, z + 0.5) * CFrame.Angles(0, 0, math.rad(90)),
			RGB(220, 240, 255),
			Enum.Material.Glass,
			Enum.PartType.Cylinder
		)
		verre.Transparency = 0.5
	end
	for _, z in { cz - 4.4, cz + 4.4 } do
		local photophore = P(
			d,
			"Photophore",
			V(0.5, 0.5, 0.5),
			CFrame.new(tx + 0.9, dessus + 0.25, z),
			RGB(255, 210, 150),
			Enum.Material.Neon
		)
		lumiere(photophore, RGB(255, 190, 120), 8, 1)
	end
	local bougies = gateau(d, V(tx, dessus, cz))

	-- cadeaux empilés au bout de la table
	local paquets: { { any } } = {
		{ V(1.4, 1.2, 1.4), ROUGE, V(595, PONT + 0.6, 37.5) },
		{ V(1.1, 0.9, 1.1), OR, V(596.2, PONT + 0.45, 36.2) },
		{ V(0.9, 0.8, 0.9), BLANC, V(595.2, PONT + 1.6, 37.4) },
	}
	for _, pk in paquets do
		local taille, couleur, pos = pk[1] :: Vector3, pk[2] :: Color3, pk[3] :: Vector3
		P(
			d,
			"Cadeau",
			taille,
			CFrame.new(pos) * CFrame.Angles(0, math.rad(20), 0),
			couleur,
			Enum.Material.SmoothPlastic
		)
		P(
			d,
			"Ruban",
			taille + V(0.04, 0.04, -taille.Z + 0.2),
			CFrame.new(pos) * CFrame.Angles(0, math.rad(20), 0),
			if couleur == OR then ROUGE else OR,
			Enum.Material.Fabric
		)
	end

	-- poufs et coussins
	local poufs: { { any } } = {
		{ V(582, PONT + 0.6, 23), ROUGE },
		{ V(584.5, PONT + 0.6, 22.6), BLANC },
		{ V(582.5, PONT + 0.6, 37), OR },
		{ V(585, PONT + 0.6, 37.4), ROUGE },
	}
	for _, pf in poufs do
		P(
			d,
			"Pouf",
			V(1.2, 2.2, 2.2),
			CFrame.new(pf[1] :: Vector3) * CFrame.Angles(0, 0, math.rad(90)),
			pf[2] :: Color3,
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
	end

	-- écran géant sur pied, côté sud : le compteur
	local ecranPos = V(588, PONT, 45)
	for _, x in { -4.5, 4.5 } do
		P(d, "PiedEcran", V(0.5, 7, 0.5), CFrame.new(ecranPos + V(x, 3.5, 0.4)), RGB(30, 30, 34), Enum.Material.Metal)
	end
	P(d, "CadreEcran", V(11, 6.4, 0.4), CFrame.new(ecranPos + V(0, 7.5, 0.4)), RGB(20, 20, 24), Enum.Material.Metal)
	local ecran =
		P(d, "Ecran", V(10.4, 5.8, 0.1), CFrame.new(ecranPos + V(0, 7.5, 0.15)), RGB(15, 10, 20), Enum.Material.Neon)
	ecran.Color = RGB(40, 12, 22)
	ecrire(ecran, Enum.NormalId.Front, {
		{ Texte = "● REC", Taille = 18, Couleur = ROUGE, Gras = true },
		{ Texte = "10 000 000", Taille = 54, Couleur = BLANC, Gras = true },
		{ Texte = "ABONNÉS · MERCI", Taille = 18, Couleur = OR, Gras = true },
	}, RGB(20, 8, 14))
	lumiere(ecran, RGB(255, 80, 110), 16, 1.2)

	-- arche de ballons à l'entrée du ponton
	ballons(d, V(576.5, PONT, cz), 6.2, pseudo)

	-- l'allée : torches et photos souvenirs, depuis la promenade
	local photos: { CFrame } = {}
	for x = 482, 570, 11 do
		torche(d, V(x, SOL, cz - 4.2))
		torche(d, V(x, SOL, cz + 4.2))
	end
	for i, s in souvenirs do
		if i > 6 then
			break
		end
		local x = 490 + (i - 1) * 14
		local cote = if i % 2 == 1 then -1 else 1
		-- face à l'allée, un peu tournée vers le joueur qui arrive
		local pos = V(x, SOL, cz + cote * 7.5)
		local cf = CFrame.lookAt(pos, V(x - 6, SOL, cz))
		photo(d, cf, s, i)
		table.insert(photos, cf)
	end
	-- petites lanternes posées dans le sable entre les torches
	for x = 487, 565, 11 do
		for _, z in { cz - 5.6, cz + 5.6 } do
			local l =
				P(d, "Lanterne", V(0.6, 0.8, 0.6), CFrame.new(x, SOL + 0.4, z), RGB(255, 215, 150), Enum.Material.Neon)
			l.CastShadow = false
		end
	end

	-- lanternes flottantes sur la mer, devant la fête
	local rng = Random.new(10)
	for _ = 1, 28 do
		local pos = V(rng:NextNumber(628, 690), 0.55, rng:NextNumber(4, 56))
		local l = P(
			d,
			"LanterneMer",
			V(0.8, 0.9, 0.8),
			CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			RGB(255, 190, 110),
			Enum.Material.Neon
		)
		l.CastShadow = false
	end
	-- deux faisceaux de lumière qui montent dans le ciel depuis l'arrière du ponton
	for _, z in { 21, 39 } do
		local base = V(600.5, PONT, z)
		P(d, "Projecteur", V(1.2, 1, 1.2), CFrame.new(base + V(0, 0.5, 0)), RGB(25, 25, 30), Enum.Material.Metal)
		local faisceau = P(
			d,
			"Faisceau",
			V(1.4, 1.4, 120),
			CFrame.lookAt(base + V(0, 1, 0), base + V(40, 110, if z < 30 then -25 else 25)) * CFrame.new(0, 0, -60),
			RGB(255, 120, 140),
			Enum.Material.Neon,
			Enum.PartType.Block
		)
		faisceau.Transparency = 0.82
		faisceau.CastShadow = false
	end
	-- braseros de part et d'autre de l'arche
	for _, z in { 22.5, 37.5 } do
		local b = V(574, SOL, z)
		P(
			d,
			"Brasero",
			V(1.6, 2.6, 2.6),
			CFrame.new(b + V(0, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			RGB(40, 35, 32),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		local braise = P(
			d,
			"Braise",
			V(2.0, 0.6, 2.0),
			CFrame.new(b + V(0, 2.7, 0)),
			RGB(255, 120, 40),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		local feu = Instance.new("Fire")
		feu.Size = 5
		feu.Heat = 9
		feu.Color = RGB(255, 120, 30)
		feu.SecondaryColor = RGB(255, 210, 100)
		feu.Parent = braise
		lumiere(braise, RGB(255, 150, 70), 18, 1.6)
	end

	local points: Points = {
		Depart = V(468, 0.7, cz),
		Entree = V(572, SOL, cz),
		Moi = V(587.5, PONT, cz),
		Mere = V(597.5, PONT, cz - 2.2),
		Pere = V(597.5, PONT, cz + 2.2),
		Gateau = V(tx, dessus + 1.5, cz),
		Table = V(tx, dessus, cz),
		Ecran = ecranPos + V(0, 7.5, 0),
		Amis = {
			V(583, PONT, 23.8),
			V(585.5, PONT, 22.4),
			V(583, PONT, 36.2),
			V(585.5, PONT, 37.6),
			V(589, PONT, 22),
			V(589, PONT, 38),
		},
		Feux = { V(648, 0, 6), V(660, 0, 30), V(648, 0, 54), V(668, 0, 16), V(668, 0, 44) },
		Photos = photos,
		Bougies = bougies,
	}
	return d, points
end

return DecorFin
