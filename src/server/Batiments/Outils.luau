--!strict
-- Outils communs pour construire les lieux de casse avec des blocs :
-- murs avec portes, plafonniers, gyrophares d'alarme, accès par le toit, objets à voler.
-- Chaque lieu (bijouterie, banque, musée, casino, train) renvoie un « Batiment ».

local Outils = {}

Outils.SOL = 0.5 -- hauteur du dessus des sols
Outils.HAUTEUR_MUR = 14
Outils.HAUTEUR_PORTE = 10

export type Laser = { A: Vector3, B: Vector3, Mobile: boolean }

export type Batiment = {
	Nom: string,
	Objectifs: { string }, -- sans la ligne du van, ajoutée par la partie
	Routes: { { Vector3 } }, -- rondes des gardes (au moins 9)
	RoutesCivils: { { Vector3 } },
	NbCivils: number, -- civils de base (un de plus à partir de 5 joueurs)
	Cameras: { { Position: Vector3, Cible: Vector3 } }, -- au moins 8
	Vitrines: { Model }, -- objets à voler (attributs Valeur, Action, Duree, Bruit, Lourd)
	PorteCoffre: BasePart,
	Clavier: BasePart,
	Terminal: BasePart,
	PilesOr: { BasePart }, -- dans le coffre (attribut Valeur)
	Lumieres: { PointLight },
	AlarmesMurales: { BasePart },
	Trappe: BasePart,
	Grille: BasePart,
	SortieTrappe: CFrame,
	SortieGrille: CFrame,
	Telephones: { BasePart },
	estDansLeBatiment: (position: Vector3) -> boolean,
	-- Mécaniques propres à certains lieux
	Lasers: { Laser },
	Disjoncteur: BasePart?, -- coupe les lasers (hacker)
	MachinesASous: { BasePart }, -- jackpot = diversion qui attire les gardes
	Perceuse: number?, -- secondes de perçage du coffre après le bon code
	DepartTrain: number?, -- secondes avant que le train reparte
	Train: Model?,
	Quai: CFrame?, -- où l'on descend quand le train repart
	GardesBonus: number, -- gardes en plus de la difficulté normale
	SansVoisins: boolean?, -- pas de bâtiments voisins dans la rue (les rails passent là)
}

export type L = (x: number, y: number, z: number) -> Vector3

function Outils.bloc(
	parent: Instance,
	nom: string,
	taille: Vector3,
	cframe: CFrame,
	couleur: Color3,
	materiau: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Bloc purement décoratif : on passe au travers et les gardes voient à travers.
function Outils.deco(
	parent: Instance,
	nom: string,
	taille: Vector3,
	cframe: CFrame,
	couleur: Color3,
	materiau: Enum.Material?
): Part
	local p = Outils.bloc(parent, nom, taille, cframe, couleur, materiau)
	p.CanCollide = false
	p.CanQuery = false
	return p
end

function Outils.texteSurface(part: BasePart, face: Enum.NormalId, texte: string, couleur: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = couleur or Color3.new(1, 1, 1)
	label.Text = texte
	label.Parent = gui
	return label
end

-- Enseigne lumineuse (texte néon + lumière colorée).
function Outils.enseigne(parent: Instance, taille: Vector3, cframe: CFrame, texte: string, couleur: Color3): Part
	local p = Outils.bloc(parent, "EnseigneNeon", taille, cframe, Color3.fromRGB(15, 15, 20))
	p.CanCollide = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = texte
	t.Parent = gui
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = 20
	l.Brightness = 1.5
	l.Parent = p
	return p
end

-- Mur droit (aligné sur X ou sur Z), avec des ouvertures de porte et un linteau au-dessus.
function Outils.mur(
	parent: Instance,
	origine: Vector3,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	portes: { { number } }?,
	hauteur: number?,
	couleur: Color3?,
	materiau: Enum.Material?
)
	local SOL = Outils.SOL
	local h = hauteur or Outils.HAUTEUR_MUR
	local c = couleur or Color3.fromRGB(205, 200, 190)
	local surX = z1 == z2
	local debut = if surX then math.min(x1, x2) else math.min(z1, z2)
	local fin = if surX then math.max(x1, x2) else math.max(z1, z2)

	local function morceau(a: number, b: number, bas: number, haut: number)
		if b - a <= 0.01 then
			return
		end
		local milieu = (a + b) / 2
		local longueur = b - a + 1
		local pos = if surX
			then origine + Vector3.new(milieu, (bas + haut) / 2, z1)
			else origine + Vector3.new(x1, (bas + haut) / 2, milieu)
		local taille = if surX then Vector3.new(longueur, haut - bas, 1) else Vector3.new(1, haut - bas, longueur)
		local m = Outils.bloc(parent, "Mur", taille, CFrame.new(pos), c, materiau or Enum.Material.Concrete)
		m:AddTag("Obstacle")
	end

	local curseur = debut
	for _, porte in portes or ({} :: { { number } }) do
		morceau(curseur, porte[1] - 0.5, SOL, SOL + h)
		morceau(porte[1] - 0.5, porte[2] + 0.5, SOL + Outils.HAUTEUR_PORTE, SOL + h)
		curseur = porte[2] + 0.5
	end
	morceau(curseur, fin, SOL, SOL + h)
end

-- Plafonniers : renvoie leurs lumières (elles virent au rouge en Alerte).
function Outils.plafonniers(
	parent: Instance,
	L: L,
	points: { { number } },
	hauteur: number?,
	couleur: Color3?
): { PointLight }
	local h = hauteur or Outils.HAUTEUR_MUR
	local c = couleur or Color3.fromRGB(255, 240, 210)
	local lumieres: { PointLight } = {}
	for _, p in points do
		local plafonnier = Outils.deco(
			parent,
			"Plafonnier",
			Vector3.new(3, 0.3, 3),
			CFrame.new(L(p[1], Outils.SOL + h - 0.3, p[2])),
			c,
			Enum.Material.Neon
		)
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 26
		lumiere.Brightness = 1.2
		lumiere.Color = c
		lumiere.Parent = plafonnier
		table.insert(lumieres, lumiere)
	end
	return lumieres
end

-- Gyrophares d'alarme fixés au plafond (ils tournent et s'allument en Alerte).
function Outils.gyrophares(parent: Instance, L: L, points: { { number } }, hauteur: number?): { BasePart }
	local h = hauteur or Outils.HAUTEUR_MUR
	local alarmes: { BasePart } = {}
	for _, p in points do
		local socle = Outils.deco(
			parent,
			"SocleAlarme",
			Vector3.new(0.6, 0.6, 0.6),
			CFrame.new(L(p[1], Outils.SOL + h - 1.5, p[2])),
			Color3.fromRGB(40, 40, 40)
		)
		local gyro = Outils.deco(
			parent,
			"GyrophareAlarme",
			Vector3.new(0.9, 0.9, 0.9),
			socle.CFrame * CFrame.new(0, -0.7, 0),
			Color3.fromRGB(90, 10, 10),
			Enum.Material.Glass
		)
		local l = Instance.new("SpotLight")
		l.Color = Color3.fromRGB(255, 30, 30)
		l.Range = 30
		l.Angle = 40
		l.Brightness = 6
		l.Enabled = false
		l.Parent = gyro
		table.insert(alarmes, gyro)
	end
	return alarmes
end

export type Toit = { Trappe: BasePart, Grille: BasePart, SortieTrappe: CFrame, SortieGrille: CFrame }

-- Accès par le toit : échelle de secours, rebord, trappe d'aération et grille à l'intérieur.
--   largeur/profondeur : taille du toit (centré en x = 0, de z = 0 à profondeur)
--   echelle : {x, z} contre un mur extérieur
--   trappe  : {x, z} sur le toit ; on arrive dessous, à l'intérieur
--   grille  : CFrame de la grille murale intérieure (on la traverse pour remonter)
function Outils.toit(
	parent: Instance,
	L: L,
	largeur: number,
	profondeur: number,
	echelle: { number },
	trappe: { number },
	grille: CFrame,
	hauteur: number?
): Toit
	local SOL = Outils.SOL
	local h = hauteur or Outils.HAUTEUR_MUR
	local e = Instance.new("TrussPart")
	e.Name = "EchelleSecours"
	e.Anchored = true
	e.Size = Vector3.new(2, h + 4, 2)
	e.CFrame = CFrame.new(L(echelle[1], SOL + (h + 4) / 2, echelle[2]))
	e.Color = Color3.fromRGB(60, 60, 65)
	e.Parent = parent
	local toitY = SOL + h + 1
	for _, c in
		{
			{ 0, -0.2, largeur + 2, 1 },
			{ 0, profondeur + 0.2, largeur + 2, 1 },
			{ -largeur / 2 - 0.6, profondeur / 2, 1, profondeur + 2 },
			{ largeur / 2 + 0.6, profondeur / 2, 1, profondeur + 2 },
		}
	do
		Outils.bloc(
			parent,
			"Rebord",
			Vector3.new(c[3], 1.6, c[4]),
			CFrame.new(L(c[1], toitY + 0.8, c[2])),
			Color3.fromRGB(80, 80, 85),
			Enum.Material.Concrete
		)
	end
	local partieTrappe = Outils.bloc(
		parent,
		"TrappeAeration",
		Vector3.new(4, 0.6, 4),
		CFrame.new(L(trappe[1], toitY + 0.3, trappe[2])),
		Color3.fromRGB(120, 125, 130),
		Enum.Material.DiamondPlate
	)
	Outils.deco(
		parent,
		"GrilleTrappe",
		Vector3.new(3, 0.1, 3),
		CFrame.new(L(trappe[1], toitY + 0.65, trappe[2])),
		Color3.fromRGB(30, 30, 30),
		Enum.Material.Metal
	)
	Outils.deco(
		parent,
		"BoucheAeration",
		Vector3.new(3, 0.3, 3),
		CFrame.new(L(trappe[1], SOL + h - 0.2, trappe[2])),
		Color3.fromRGB(150, 150, 155),
		Enum.Material.Metal
	)
	local partieGrille = Outils.bloc(
		parent,
		"GrilleAeration",
		Vector3.new(0.4, 3, 4),
		grille,
		Color3.fromRGB(150, 150, 155),
		Enum.Material.Metal
	)
	for k = -1, 1 do
		Outils.deco(
			parent,
			"Lamelle",
			Vector3.new(0.5, 0.2, 3.6),
			grille * CFrame.new(0, k * 0.8, 0),
			Color3.fromRGB(30, 30, 30)
		)
	end
	return {
		Trappe = partieTrappe,
		Grille = partieGrille,
		SortieTrappe = CFrame.new(L(trappe[1], SOL + 3, trappe[2])),
		SortieGrille = CFrame.new(L(trappe[1], toitY + 3.5, trappe[2] + 4)),
	}
end

-- Téléphones d'urgence : un civil qui en atteint un appelle la police.
function Outils.telephones(parent: Instance, positions: { Vector3 }): { BasePart }
	local liste: { BasePart } = {}
	for _, p in positions do
		local tel = Outils.bloc(
			parent,
			"Telephone",
			Vector3.new(1.2, 1.2, 0.6),
			CFrame.new(p),
			Color3.fromRGB(200, 30, 30),
			Enum.Material.Neon
		)
		tel.CanCollide = false
		table.insert(liste, tel)
	end
	return liste
end

-- Un objet à voler. « socle » est la partie qui porte l'action (PrimaryPart du modèle).
-- Les enfants nommés « Verre » volent en éclats ; ceux qui ont l'attribut Disparait sont retirés.
export type OptionsButin = {
	Action: string?, -- texte de l'action (défaut : « Casser la vitrine »)
	Objet: string?, -- texte sous l'action
	Duree: number?, -- secondes à maintenir (défaut 2)
	Bruit: number?, -- alarme ajoutée (défaut : bruit de vitrine)
	Lourd: boolean?, -- se porte à deux
}

function Outils.butin(modele: Model, socle: BasePart, valeur: number, options: OptionsButin?): Model
	local o: OptionsButin = options or {} :: OptionsButin
	modele.PrimaryPart = socle
	modele:SetAttribute("Valeur", valeur)
	if o.Action then
		modele:SetAttribute("Action", o.Action)
	end
	if o.Objet then
		modele:SetAttribute("Objet", o.Objet)
	end
	if o.Duree then
		modele:SetAttribute("Duree", o.Duree)
	end
	if o.Bruit then
		modele:SetAttribute("Bruit", o.Bruit)
	end
	if o.Lourd then
		modele:SetAttribute("Lourd", true)
	end
	return modele
end

-- Vitrine en verre avec trois objets lumineux dedans.
function Outils.vitrine(parent: Instance, position: Vector3, valeur: number, couleurs: { Color3 }?): Model
	local SOL = Outils.SOL
	local m = Instance.new("Model")
	m.Name = "Vitrine"
	local socle = Outils.bloc(
		m,
		"Socle",
		Vector3.new(6, 3, 3),
		CFrame.new(position + Vector3.new(0, SOL + 1.5, 0)),
		Color3.fromRGB(60, 40, 30),
		Enum.Material.Wood
	)
	local verre = Outils.bloc(
		m,
		"Verre",
		Vector3.new(6, 2, 3),
		CFrame.new(position + Vector3.new(0, SOL + 4, 0)),
		Color3.fromRGB(200, 230, 255),
		Enum.Material.Glass
	)
	verre.Transparency = 0.6
	verre.CanQuery = false -- les gardes voient à travers
	local c = couleurs or { Color3.fromRGB(255, 215, 80), Color3.fromRGB(90, 220, 255), Color3.fromRGB(255, 215, 80) }
	for i = -1, 1 do
		local bijou = Outils.bloc(
			m,
			"Bijou",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(position + Vector3.new(i * 1.8, SOL + 3.5, 0)) * CFrame.Angles(0, math.rad(45), math.rad(45)),
			c[i + 2],
			Enum.Material.Neon
		)
		bijou.CanCollide = false
		bijou.CanQuery = false
	end
	m.Parent = parent
	return Outils.butin(m, socle, valeur)
end

-- Pile d'or (dans un coffre).
function Outils.pileOr(parent: Instance, position: Vector3, valeur: number, couleur: Color3?): BasePart
	local pile = Outils.bloc(
		parent,
		"PileOr",
		Vector3.new(3, 1.6, 2),
		CFrame.new(position + Vector3.new(0, Outils.SOL + 0.8, 0)),
		couleur or Color3.fromRGB(255, 200, 40),
		Enum.Material.Foil
	)
	pile:SetAttribute("Valeur", valeur)
	return pile
end

-- Route de garde ou de civil à partir de points {x, z}.
function Outils.route(L: L, points: { { number } }): { Vector3 }
	local r = {}
	for _, pt in points do
		table.insert(r, L(pt[1], Outils.SOL, pt[2]))
	end
	return r
end

-- Caméra : position au plafond et point visé au centre de son balayage.
function Outils.camera(L: L, x: number, z: number, cx: number, cz: number, hauteur: number?)
	return { Position = L(x, Outils.SOL + (hauteur or 12), z), Cible = L(cx, Outils.SOL + 1, cz) }
end

return Outils
