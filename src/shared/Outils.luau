--!strict
-- Outils de construction (serveur et client) : pièces, murs avec ouvertures, lumières, textes.

local CollectionService = game:GetService("CollectionService")

local Outils = {}

export type Options = {
	Nom: string?,
	Taille: Vector3,
	CF: CFrame?,
	Pos: Vector3?,
	Couleur: Color3?,
	Mat: Enum.Material?,
	Parent: Instance?,
	Forme: Enum.PartType?,
	Transparence: number?,
	Collision: boolean?,
	Reflet: number?,
	Ombre: boolean?,
}

function Outils.P(o: Options): Part
	local p = Instance.new("Part")
	p.Name = o.Nom or "Piece"
	p.Anchored = true
	if o.Forme then
		p.Shape = o.Forme
	end
	p.Size = o.Taille
	if o.CF then
		p.CFrame = o.CF
	elseif o.Pos then
		p.Position = o.Pos
	end
	p.Color = o.Couleur or Color3.fromRGB(200, 200, 200)
	p.Material = o.Mat or Enum.Material.SmoothPlastic
	p.Transparency = o.Transparence or 0
	p.Reflectance = o.Reflet or 0
	if o.Collision == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	if o.Ombre == false then
		p.CastShadow = false
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = o.Parent
	return p
end

function Outils.Coin(o: Options): WedgePart
	local p = Instance.new("WedgePart")
	p.Name = o.Nom or "Biseau"
	p.Anchored = true
	p.Size = o.Taille
	if o.CF then
		p.CFrame = o.CF
	elseif o.Pos then
		p.Position = o.Pos
	end
	p.Color = o.Couleur or Color3.fromRGB(200, 200, 200)
	p.Material = o.Mat or Enum.Material.SmoothPlastic
	p.Parent = o.Parent
	return p
end

-- Pièce posée dans un repère local (cf) : pos = centre local
function Outils.L(
	repere: CFrame,
	parent: Instance,
	nom: string,
	taille: Vector3,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?,
	rot: CFrame?
): Part
	return Outils.P({
		Nom = nom,
		Taille = taille,
		CF = repere * CFrame.new(pos) * (rot or CFrame.identity),
		Couleur = couleur,
		Mat = mat,
		Parent = parent,
	})
end

function Outils.Cylindre(
	repere: CFrame,
	parent: Instance,
	nom: string,
	longueur: number,
	diametre: number,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?,
	vertical: boolean?
): Part
	-- Les cylindres Roblox ont leur axe selon X : on les tourne pour un axe vertical
	local rot = if vertical == false then CFrame.identity else CFrame.Angles(0, 0, math.rad(90))
	local p = Outils.P({
		Nom = nom,
		Taille = Vector3.new(longueur, diametre, diametre),
		CF = repere * CFrame.new(pos) * rot,
		Couleur = couleur,
		Mat = mat,
		Parent = parent,
		Forme = Enum.PartType.Cylinder,
	})
	return p
end

function Outils.Boule(
	repere: CFrame,
	parent: Instance,
	nom: string,
	diametre: number,
	pos: Vector3,
	couleur: Color3,
	mat: Enum.Material?
): Part
	return Outils.P({
		Nom = nom,
		Taille = Vector3.new(diametre, diametre, diametre),
		CF = repere * CFrame.new(pos),
		Couleur = couleur,
		Mat = mat,
		Parent = parent,
		Forme = Enum.PartType.Ball,
	})
end

export type Ouverture = { De: number, A: number, Bas: number, Haut: number }

-- Mur droit, de « de » à « a » le long d'un axe, avec des ouvertures (portes, fenêtres).
-- axe = "X" : le mur va le long de X, à la profondeur fixe z. axe = "Z" : le long de Z, à x fixe.
function Outils.Mur(
	parent: Instance,
	nom: string,
	axe: "X" | "Z",
	fixe: number,
	de: number,
	a: number,
	bas: number,
	haut: number,
	epaisseur: number,
	couleur: Color3,
	mat: Enum.Material?,
	ouvertures: { Ouverture }?
)
	local liste = table.clone(ouvertures or {})
	table.sort(liste, function(x: Ouverture, y: Ouverture)
		return x.De < y.De
	end)

	local function bloc(d: number, f: number, b: number, h: number)
		if f - d < 0.01 or h - b < 0.01 then
			return
		end
		local centre = (d + f) / 2
		local taille, pos
		if axe == "X" then
			taille = Vector3.new(f - d, h - b, epaisseur)
			pos = Vector3.new(centre, (b + h) / 2, fixe)
		else
			taille = Vector3.new(epaisseur, h - b, f - d)
			pos = Vector3.new(fixe, (b + h) / 2, centre)
		end
		Outils.P({ Nom = nom, Taille = taille, Pos = pos, Couleur = couleur, Mat = mat, Parent = parent })
	end

	local curseur = de
	for _, o in liste do
		bloc(curseur, o.De, bas, haut)
		bloc(o.De, o.A, bas, o.Bas)
		bloc(o.De, o.A, o.Haut, haut)
		curseur = o.A
	end
	bloc(curseur, a, bas, haut)
end

function Outils.Lumiere(
	parent: BasePart,
	genre: "Point" | "Spot" | "Surface",
	couleur: Color3,
	portee: number,
	intensite: number,
	face: Enum.NormalId?,
	angle: number?,
	ombres: boolean?
): Light
	local l: Light
	if genre == "Spot" then
		local s = Instance.new("SpotLight")
		s.Face = face or Enum.NormalId.Bottom
		s.Angle = angle or 70
		s.Range = portee
		l = s
	elseif genre == "Surface" then
		local s = Instance.new("SurfaceLight")
		s.Face = face or Enum.NormalId.Bottom
		s.Angle = angle or 90
		s.Range = portee
		l = s
	else
		local s = Instance.new("PointLight")
		s.Range = portee
		l = s
	end
	l.Color = couleur
	l.Brightness = intensite
	l.Shadows = if ombres == nil then true else ombres
	l.Parent = parent
	return l
end

-- Une lumière qui ne s'allume que la nuit (gérée par Ambiance)
function Outils.Nocturne(l: Light)
	CollectionService:AddTag(l, "LumiereNocturne")
	l.Enabled = false
end

function Outils.Texte(
	part: BasePart,
	face: Enum.NormalId,
	texte: string,
	couleur: Color3,
	police: Enum.Font?,
	fond: Color3?,
	pixels: number?
): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels or 50
	gui.LightInfluence = 0.2
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = fond or Color3.new(0, 0, 0)
	label.BackgroundTransparency = if fond then 0 else 1
	label.Text = texte
	label.TextColor3 = couleur
	label.TextScaled = true
	label.Font = police or Enum.Font.GothamBold
	label.Parent = gui
	return label
end

function Outils.Etiquette(parent: BasePart, texte: string, decalage: Vector3, distance: number?): BillboardGui
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(220, 40)
	b.StudsOffset = decalage
	b.MaxDistance = distance or 40
	b.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texte
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.4
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.Parent = b
	return b
end

function Outils.Dossier(nom: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = nom
	f.Parent = parent
	return f
end

function Outils.Modele(nom: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = nom
	m.Parent = parent
	return m
end

function Outils.Gris(v: number): Color3
	return Color3.fromRGB(v, v, v)
end

Outils.RGB = Color3.fromRGB

return Outils
