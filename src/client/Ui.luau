--!strict
-- Petits outils d'interface pour les fenêtres (menu de tournage, montage, miniature, téléphone…).
-- L'écran est en ZIndexBehavior « Sibling » : il suffit de régler le ZIndex de la fenêtre.

local Interface = require(script.Parent.Interface)

local C = Interface.Couleurs

local Ui = {}
Ui.C = C

function Ui.Texte(
	parent: Instance,
	contenu: string,
	taille: UDim2,
	pos: UDim2,
	police: number?,
	couleur: Color3?,
	gras: boolean?
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = taille
	t.Position = pos
	t.Text = contenu
	t.TextColor3 = couleur or C.Texte
	t.TextSize = police or 16
	t.Font = if gras then Enum.Font.GothamBold else Enum.Font.GothamMedium
	t.TextWrapped = true
	t.RichText = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

function Ui.Bouton(
	parent: Instance,
	contenu: string,
	taille: UDim2,
	pos: UDim2,
	couleur: Color3?,
	police: number?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = pos
	b.BackgroundColor3 = couleur or C.Carte
	b.BorderSizePixel = 0
	b.Text = contenu
	b.TextColor3 = C.Texte
	b.TextSize = police or 16
	b.Font = Enum.Font.GothamBold
	b.TextWrapped = true
	b.RichText = true
	b.AutoButtonColor = true
	b.Parent = parent
	Interface.Coins(b, 10)
	return b
end

function Ui.Boite(parent: Instance, taille: UDim2, pos: UDim2, couleur: Color3?, rayon: number?): Frame
	local f = Instance.new("Frame")
	f.Size = taille
	f.Position = pos
	f.BackgroundColor3 = couleur or C.Carte
	f.BorderSizePixel = 0
	f.Parent = parent
	if rayon ~= 0 then
		Interface.Coins(f, rayon or 10)
	end
	return f
end

function Ui.Contour(objet: GuiObject, couleur: Color3, epaisseur: number?): UIStroke
	local s = objet:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = couleur
	s.Thickness = epaisseur or 2
	s.Parent = objet
	return s
end

-- Liste verticale qui défile
function Ui.Liste(parent: Instance, taille: UDim2, pos: UDim2, ecart: number?): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Size = taille
	s.Position = pos
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 5
	s.ScrollBarImageColor3 = C.Doux
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.Parent = parent
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, ecart or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = s
	return s
end

-- Fenêtre centrée avec un titre. Renvoie la fenêtre et sa zone de contenu.
function Ui.Fenetre(titre: string, largeur: number, hauteur: number, zindex: number?): (Frame, Frame)
	local f = Instance.new("Frame")
	f.Name = "Fenetre"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(largeur, hauteur)
	f.BackgroundColor3 = C.Fond
	f.BackgroundTransparency = 0.04
	f.BorderSizePixel = 0
	f.ZIndex = zindex or 60
	f.Parent = Interface.Ecran()
	Interface.Coins(f, 18)
	Ui.Contour(f, C.Violet, 2)
	-- tient dans les petits écrans
	local echelle = Instance.new("UIScale")
	echelle.Parent = f
	local camera = workspace.CurrentCamera
	local vue = camera.ViewportSize
	echelle.Scale = math.min(1, (vue.X - 20) / largeur, (vue.Y - 20) / hauteur)
	local t = Ui.Texte(f, titre, UDim2.new(1, -40, 0, 40), UDim2.fromOffset(22, 10), 24, C.Texte, true)
	t.Name = "Titre"
	t.Font = Enum.Font.GothamBlack
	local contenu = Instance.new("Frame")
	contenu.Name = "Contenu"
	contenu.BackgroundTransparency = 1
	contenu.Size = UDim2.new(1, -40, 1, -66)
	contenu.Position = UDim2.fromOffset(20, 54)
	contenu.Parent = f
	return f, contenu
end

-- Étoiles en texte (3,5 → ★★★½)
function Ui.Etoiles(n: number): string
	local pleines = math.floor(n)
	local s = string.rep("★", pleines)
	if n - pleines >= 0.5 then
		s ..= "½"
	end
	return s
end

function Ui.Nombre(x: number): string
	return (string.format("%.1f", x):gsub("%.0$", ""):gsub("%.", ","))
end

-- Attend un signal de fin (le premier appel à fin(valeur) gagne)
function Ui.Attendre<T>(): ((T) -> (), () -> T)
	local evenement = Instance.new("BindableEvent")
	local valeur: T? = nil
	local fini = false
	local function fin(v: T)
		if not fini then
			fini = true
			valeur = v
			evenement:Fire()
		end
	end
	local function attendre(): T
		if not fini then
			evenement.Event:Wait()
		end
		evenement:Destroy()
		return valeur :: T
	end
	return fin, attendre
end

return Ui
