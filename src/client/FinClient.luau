--!strict
-- La fin de l'histoire (10 millions d'abonnés) :
--   1. les retrouvailles avec les parents, sur la plage, au coucher du soleil, dans un vrai décor de fête
--      (allée de torches et de photos souvenirs, arche de ballons, ponton, guirlandes, gâteau, amis du quartier,
--      vœu, feu d'artifice sur la mer) ;
--   2. le générique ELYX Studio : 7 plans à travers la ville, un rôle et le nom du créateur sur chacun ;
--   3. l'écran END ;
--   4. le choix : retourner à l'appart et continuer, ou rester sur la plage.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Anims = require(ReplicatedStorage.Shared.Anims)
local Config = require(ReplicatedStorage.Shared.Config)
local DecorFin = require(ReplicatedStorage.Shared.DecorFin)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Cinematique = require(script.Parent.Cinematique)
local Interface = require(script.Parent.Interface)

local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local V = Vector3.new
local RGB = Color3.fromRGB
local joueur = Players.LocalPlayer

local ROUGE = RGB(225, 35, 60)
local ROUGE_SOMBRE = RGB(120, 10, 25)
local OR = RGB(240, 190, 70)
local BLANC = RGB(250, 246, 238)
local GRIS = RGB(170, 165, 180)

local FinClient = {}

-- ---------------------------------------------------------------- outils

local function nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function espace(s: string): string
	-- « RÉALISATION » → « R É A L I S A T I O N » (lettres espacées, façon générique de film)
	local lettres = {}
	for _, c in utf8.codes(string.upper(s)) do
		table.insert(lettres, utf8.char(c))
	end
	return table.concat(lettres, " ")
end

local function tween(
	objet: Instance,
	duree: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local t = TweenService:Create(
		objet,
		TweenInfo.new(duree, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function copierPnj(nom: string): Model?
	local dossier = ReplicatedStorage:FindFirstChild("Modeles")
	local modele = dossier and dossier:FindFirstChild(nom)
	if not modele then
		return nil
	end
	local m = (modele :: Model):Clone()
	m.Parent = workspace
	return m
end

local function humanoide(m: Model?): Humanoid?
	return if m then m:FindFirstChildOfClass("Humanoid") else nil
end

local function poser(m: Model?, pos: Vector3, regard: Vector3)
	if not m then
		return
	end
	m:PivotTo(CFrame.lookAt(pos + V(0, 2.95, 0), V(regard.X, pos.Y + 2.95, regard.Z)))
	local h = humanoide(m)
	if h then
		Anims.Jouer(h, "idle", true)
	end
end

local function marcher(m: Model?, de: Vector3, a: Vector3, vitesse: number)
	if not m then
		return
	end
	local h = humanoide(m)
	local piste = h and Anims.Jouer(h, if vitesse > 12 then "run" else "walk", true, vitesse / 14)
	local direction = (a - de) * V(1, 0, 1)
	local duree = math.max(0.1, direction.Magnitude / vitesse)
	local t0 = os.clock()
	while os.clock() - t0 < duree do
		local pos = de:Lerp(a, (os.clock() - t0) / duree)
		m:PivotTo(CFrame.lookAt(pos + V(0, 2.95, 0), pos + V(0, 2.95, 0) + direction))
		RunService.RenderStepped:Wait()
	end
	m:PivotTo(CFrame.lookAt(a + V(0, 2.95, 0), a + V(0, 2.95, 0) + direction))
	if piste then
		piste:Stop(0.25)
	end
	if h then
		Anims.Jouer(h, "idle", true)
	end
end

-- se retourne doucement vers un point
local function tourner(m: Model?, regard: Vector3, duree: number)
	if not m then
		return
	end
	local depart = m:GetPivot()
	local pos = depart.Position
	local arrivee = CFrame.lookAt(pos, V(regard.X, pos.Y, regard.Z))
	local t0 = os.clock()
	while os.clock() - t0 < duree do
		local k = TweenService:GetValue((os.clock() - t0) / duree, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		m:PivotTo(depart:Lerp(arrivee, k))
		RunService.RenderStepped:Wait()
	end
	m:PivotTo(arrivee)
end

local function geste(m: Model?, nom: string, boucle: boolean?)
	local h = humanoide(m)
	if h then
		local piste = Anims.Jouer(h, nom, boucle == true)
		if piste then
			piste.Priority = Enum.AnimationPriority.Action
		end
	end
end

local function sousTitre(texte: string, duree: number)
	task.spawn(Interface.SousTitre, texte, duree)
end

local function charger(pos: Vector3)
	if workspace.StreamingEnabled then
		pcall(function()
			joueur:RequestStreamAroundAsync(pos, 4)
		end)
	end
end

-- ---------------------------------------------------------------- feu d'artifice

local COULEURS_FEU = { ROUGE, OR, BLANC, RGB(255, 90, 160), RGB(90, 200, 255), RGB(150, 255, 120) }

local function fusee(depart: Vector3, hauteur: number, couleur: Color3, dossier: Instance)
	local f = Instance.new("Part")
	f.Name = "Fusee"
	f.Anchored = true
	f.CanCollide = false
	f.CanQuery = false
	f.CastShadow = false
	f.Material = Enum.Material.Neon
	f.Color = RGB(255, 220, 160)
	f.Shape = Enum.PartType.Ball
	f.Size = V(0.7, 0.7, 0.7)
	f.Position = depart
	f.Parent = dossier
	local a = Instance.new("Attachment")
	a.Parent = f
	local trainee = Instance.new("ParticleEmitter")
	trainee.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	trainee.Rate = 90
	trainee.Lifetime = NumberRange.new(0.4, 0.8)
	trainee.Speed = NumberRange.new(1, 3)
	trainee.SpreadAngle = Vector2.new(15, 15)
	trainee.EmissionDirection = Enum.NormalId.Bottom
	trainee.Size = NumberSequence.new(0.6, 0)
	trainee.LightEmission = 1
	trainee.Color = ColorSequence.new(RGB(255, 200, 120))
	trainee.Parent = a
	local sommet = depart + V(math.random(-6, 6), hauteur, math.random(-6, 6))
	tween(f, 1.3, { Position = sommet }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out).Completed:Wait()
	trainee.Enabled = false
	f.Transparency = 1
	-- explosion : gerbe d'étincelles + éclair de lumière
	local gerbe = Instance.new("ParticleEmitter")
	gerbe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	gerbe.Rate = 0
	gerbe.Lifetime = NumberRange.new(1.3, 2.1)
	gerbe.Speed = NumberRange.new(26, 40)
	gerbe.SpreadAngle = Vector2.new(180, 180)
	gerbe.Drag = 1.6
	gerbe.Acceleration = V(0, -9, 0)
	gerbe.LightEmission = 1
	gerbe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
	gerbe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	local second = COULEURS_FEU[math.random(1, #COULEURS_FEU)]
	gerbe.Color = ColorSequence.new(couleur, second)
	gerbe.Parent = a
	gerbe:Emit(160)
	local eclat = Instance.new("PointLight")
	eclat.Color = couleur
	eclat.Range = 60
	eclat.Brightness = 8
	eclat.Shadows = false
	eclat.Parent = f
	tween(eclat, 1.6, { Brightness = 0 })
	task.delay(3, function()
		f:Destroy()
	end)
end

local function bouquet(points: { Vector3 }, nombreFusees: number, duree: number, dossier: Instance)
	for i = 1, nombreFusees do
		local p = points[(i - 1) % #points + 1]
		task.spawn(fusee, p, 38 + math.random() * 26, COULEURS_FEU[math.random(1, #COULEURS_FEU)], dossier)
		task.wait(duree / nombreFusees * (0.6 + math.random() * 0.8))
	end
end

-- ---------------------------------------------------------------- interface de la fin

local ecranFin: ScreenGui? = nil

local function gui(): ScreenGui
	if ecranFin and ecranFin.Parent then
		return ecranFin
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Fin"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 60
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = joueur:WaitForChild("PlayerGui")
	ecranFin = g
	return g
end

local function cadre(parent: Instance, taille: UDim2, pos: UDim2, couleur: Color3, transparence: number?): Frame
	local f = Instance.new("Frame")
	f.Size = taille
	f.Position = pos
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function texte(
	parent: Instance,
	t: string,
	taille: number,
	couleur: Color3,
	police: Enum.Font,
	pos: UDim2,
	dims: UDim2
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = t
	l.TextSize = taille
	l.TextColor3 = couleur
	l.Font = police
	l.Position = pos
	l.Size = dims
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

-- l'emblème ELYX (losange rouge + E en trois barres), comme dans l'intro
local function embleme(parent: Instance, taille: number, pos: UDim2): Frame
	local e = cadre(parent, UDim2.fromOffset(taille, taille), pos, Color3.new(), 1)
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	local l = cadre(e, UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.5, 0.5), RGB(10, 6, 8))
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Rotation = 45
	local trait = Instance.new("UIStroke")
	trait.Color = ROUGE
	trait.Thickness = math.max(2, taille / 20)
	trait.Parent = l
	for i, largeur in { 0.36, 0.25, 0.36 } do
		local b = cadre(e, UDim2.fromScale(largeur, 0.065), UDim2.new(0.33, 0, 0.5 + (i - 2) * 0.13, 0), BLANC)
		b.AnchorPoint = Vector2.new(0, 0.5)
	end
	return e
end

-- titre de chapitre posé sur l'image (pas d'écran noir)
local function titreChapitre(petit: string, grand: string, duree: number)
	local g = gui()
	local bloc = cadre(g, UDim2.fromOffset(700, 120), UDim2.new(0.06, 0, 0.6, 0), Color3.new(), 1)
	local p =
		texte(bloc, espace(petit), 16, ROUGE, Enum.Font.GothamBold, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 22))
	local masque = cadre(bloc, UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 26), Color3.new(), 1)
	masque.ClipsDescendants = true
	local t = texte(masque, grand, 58, BLANC, Enum.Font.GothamBlack, UDim2.fromOffset(0, 80), UDim2.fromScale(1, 1))
	local barre = cadre(bloc, UDim2.fromOffset(0, 4), UDim2.fromOffset(2, 102), ROUGE)
	p.TextTransparency = 1
	tween(p, 0.6, { TextTransparency = 0 })
	tween(t, 0.8, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
	tween(barre, 1.2, { Size = UDim2.fromOffset(220, 4) }, Enum.EasingStyle.Quint)
	task.delay(duree, function()
		tween(p, 0.5, { TextTransparency = 1 })
		tween(t, 0.5, { TextTransparency = 1 })
		tween(barre, 0.5, { BackgroundTransparency = 1 })
		task.wait(0.6)
		bloc:Destroy()
	end)
end

-- carte de générique : rôle + nom, numéro du plan, lieu
local function carteCredit(index: number, total: number, role: string, nom: string, lieu: string, duree: number)
	local g = gui()
	local bloc = cadre(g, UDim2.fromOffset(760, 170), UDim2.new(0.06, 0, 0.58, 0), Color3.new(), 1)
	-- voile sombre en dégradé derrière le texte, pour qu'il se lise sur tous les décors
	local groupe = Instance.new("CanvasGroup")
	groupe.Size = UDim2.fromOffset(980, 300)
	groupe.Position = UDim2.fromOffset(-120, -70)
	groupe.BackgroundTransparency = 1
	groupe.GroupTransparency = 1
	groupe.ZIndex = 0
	groupe.Parent = bloc
	local haut = Instance.new("UIGradient")
	haut.Rotation = 90
	haut.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	haut.Parent = groupe
	local voile = cadre(groupe, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(), 0)
	local fondu = Instance.new("UIGradient")
	fondu.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.55, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	fondu.Parent = voile
	tween(groupe, 0.8, { GroupTransparency = 0 })
	-- numéro
	local num = texte(
		bloc,
		string.format("%02d / %02d", index, total),
		15,
		ROUGE,
		Enum.Font.Code,
		UDim2.fromOffset(0, 0),
		UDim2.new(1, 0, 0, 18)
	)
	-- rôle (lettres espacées)
	local r =
		texte(bloc, espace(role), 18, GRIS, Enum.Font.GothamBold, UDim2.fromOffset(-30, 24), UDim2.new(1, 0, 0, 24))
	-- nom : sort d'un masque, avec un reflet qui passe
	local masque = cadre(bloc, UDim2.new(1, 0, 0, 84), UDim2.fromOffset(0, 50), Color3.new(), 1)
	masque.ClipsDescendants = true
	local n = texte(
		masque,
		string.upper(nom),
		76,
		BLANC,
		Enum.Font.GothamBlack,
		UDim2.fromOffset(0, 90),
		UDim2.fromScale(1, 1)
	)
	local contour = Instance.new("UIStroke")
	contour.Color = ROUGE_SOMBRE
	contour.Thickness = 2
	contour.Transparency = 0.4
	contour.Parent = n
	local reflet = Instance.new("UIGradient")
	reflet.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, BLANC),
		ColorSequenceKeypoint.new(0.45, BLANC),
		ColorSequenceKeypoint.new(0.5, RGB(255, 150, 165)),
		ColorSequenceKeypoint.new(0.55, BLANC),
		ColorSequenceKeypoint.new(1, BLANC),
	})
	reflet.Offset = Vector2.new(-1, 0)
	reflet.Parent = n
	-- barre rouge + losange
	local barre = cadre(bloc, UDim2.fromOffset(0, 5), UDim2.fromOffset(2, 140), ROUGE)
	local losange = cadre(bloc, UDim2.fromOffset(12, 12), UDim2.fromOffset(0, 135), ROUGE)
	losange.Rotation = 45
	losange.BackgroundTransparency = 1
	local l = texte(
		bloc,
		"📍 " .. lieu,
		16,
		BLANC,
		Enum.Font.GothamMedium,
		UDim2.fromOffset(22, 150),
		UDim2.new(1, 0, 0, 20)
	)
	l.TextTransparency = 1
	num.TextTransparency = 1
	r.TextTransparency = 1
	-- entrée
	tween(num, 0.5, { TextTransparency = 0 })
	tween(r, 0.9, { TextTransparency = 0, Position = UDim2.fromOffset(0, 24) }, Enum.EasingStyle.Quint)
	task.delay(0.25, function()
		tween(n, 0.9, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
		tween(barre, 1.3, { Size = UDim2.fromOffset(260, 5) }, Enum.EasingStyle.Quint)
		tween(
			losange,
			0.6,
			{ BackgroundTransparency = 0, Position = UDim2.fromOffset(264, 135) },
			Enum.EasingStyle.Quint
		)
		tween(l, 0.8, { TextTransparency = 0.25 })
		task.wait(0.9)
		tween(reflet, 1.1, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
	end)
	task.delay(duree - 0.7, function()
		tween(bloc, 0.6, { Position = UDim2.new(0.06, -40, 0.58, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, o in { num, r, n, l } do
			tween(o, 0.5, { TextTransparency = 1 })
		end
		tween(contour, 0.5, { Transparency = 1 })
		tween(barre, 0.5, { BackgroundTransparency = 1 })
		tween(losange, 0.5, { BackgroundTransparency = 1 })
		tween(groupe, 0.6, { GroupTransparency = 1 })
		task.wait(0.7)
		bloc:Destroy()
	end)
end

-- filigrane ELYX STUDIO en haut à gauche pendant le générique
local function filigrane(): Frame
	local g = gui()
	local f = cadre(g, UDim2.fromOffset(260, 40), UDim2.new(0, 34, 0.13, 0), Color3.new(), 1)
	embleme(f, 34, UDim2.fromOffset(17, 20))
	local t =
		texte(f, "ELYX STUDIO", 18, BLANC, Enum.Font.GothamBlack, UDim2.fromOffset(44, 0), UDim2.new(1, -44, 1, 0))
	t.TextTransparency = 1
	tween(t, 1, { TextTransparency = 0.15 })
	return f
end

-- ---------------------------------------------------------------- éclairage du coucher de soleil

type Ambiance = { Restaurer: () -> () }

local function ambianceCoucher(): Ambiance
	local avant = {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		ExposureCompensation = Lighting.ExposureCompensation,
	}
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "FinCouleurs"
	cc.TintColor = RGB(255, 228, 205)
	cc.Saturation = 0.18
	cc.Contrast = 0.08
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "FinHalo"
	bloom.Intensity = 0.7
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local rayons = Instance.new("SunRaysEffect")
	rayons.Name = "FinRayons"
	rayons.Intensity = 0.12
	rayons.Spread = 0.6
	rayons.Parent = Lighting
	Lighting.ClockTime = 18.15
	Lighting.ExposureCompensation = 0.15
	return {
		Restaurer = function()
			cc:Destroy()
			bloom:Destroy()
			rayons:Destroy()
			Lighting.ClockTime = avant.ClockTime
			Lighting.Brightness = avant.Brightness
			Lighting.ExposureCompensation = avant.ExposureCompensation
		end,
	}
end

-- ---------------------------------------------------------------- 1. les retrouvailles

type Scene = {
	Decor: Folder,
	Points: DecorFin.Points,
	Mere: Model?,
	Pere: Model?,
	Amis: { Model },
	Feux: Folder,
	Ambiance: Ambiance,
	Moi: Model?,
}

local function souvenirs(d: any): { DecorFin.Souvenir }
	local liste: { DecorFin.Souvenir } = {
		{ Emoji = "📦", Titre = "JOUR 1", Sous = "Un appart et une lettre" },
		{ Emoji = "🎬", Titre = "TA 1re VIDÉO", Sous = "0 abonné. Et alors ?" },
	}
	if (d.Sponsors or 0) > 0 then
		table.insert(liste, { Emoji = "🤝", Titre = "1er SPONSOR", Sous = `{d.Sponsors} contrat(s) réussi(s)` })
	else
		table.insert(liste, { Emoji = "🔴", Titre = "LE 1er LIVE", Sous = "Papa a tout écrit en majuscules" })
	end
	if d.Marque then
		table.insert(liste, { Emoji = "👕", Titre = "TA MARQUE", Sous = `« {d.Marque} »` })
	elseif d.Villa then
		table.insert(liste, { Emoji = "🏝️", Titre = "LA VILLA", Sous = "Avec piscine, s'il vous plaît" })
	else
		table.insert(liste, { Emoji = "🛋️", Titre = "LE LOFT REFAIT", Sous = "Ton studio de rêve" })
	end
	table.insert(liste, { Emoji = "🥇", Titre = "1 MILLION", Sous = "Le bouton d'or" })
	table.insert(liste, { Emoji = "💎", Titre = "10 MILLIONS", Sous = `Jour {d.Jours}` })
	return liste
end

local function retrouvailles(d: any, s: Scene)
	local pts = s.Points
	local moi = s.Moi
	local mere, pere = s.Mere, s.Pere
	local depart = V(522, 0.5, 30)

	-- les parents regardent la mer, de dos
	poser(mere, pts.Mere, pts.Mere + V(20, 0, 0))
	poser(pere, pts.Pere, pts.Pere + V(20, 0, 0))
	if moi then
		poser(moi, depart, pts.Entree)
	end
	-- les amis attendent cachés derrière l'écran géant, côté sud
	for i, a in s.Amis do
		poser(a, V(582 + i * 2, 1, 50 + (i % 2) * 2), pts.Moi)
	end

	-- plan 1 : drone au-dessus de la mer, la fête apparaît
	charger(pts.Moi)
	Cinematique.Placer({ V(690, 46, -40), V(588, 3, 30) }, 50)
	Interface.Fondu(false, 2)
	titreChapitre("Chapitre final", "Les retrouvailles", 5)
	Cinematique.Mouvement({ V(690, 46, -40), V(588, 3, 30) }, { V(626, 16, 6), V(582, 3, 30) }, 6.5, 50, 46)

	-- plan 2 : travelling latéral, le joueur remonte l'allée des souvenirs
	local fil = task.spawn(marcher, moi, depart, pts.Entree, 7.5)
	sousTitre("Sur le chemin, chaque photo raconte un bout de ton histoire.", 4.5)
	local duree = (pts.Entree - depart).Magnitude / 7.5
	Cinematique.Suivre(math.min(duree, 7), function(t: number)
		local x = depart.X + t * 7.5
		return V(x + 8, 4.6, 27.6), V(x, 3.4, 30)
	end)
	-- plan 3 : gros plan sur les deux dernières photos (1 million, 10 millions)
	local photos = pts.Photos
	for i = 5, 6 do
		local cf = photos[i]
		if cf then
			local cible = (cf * CFrame.new(0, 4.15, 0.4)).Position
			local devant = (cf * CFrame.new(0, 4.3, 4.2)).Position
			local plusPres = (cf * CFrame.new(0, 4.2, 2.9)).Position
			Cinematique.Mouvement({ devant, cible }, { plusPres, cible }, 2.2, 40, 36)
		end
	end
	if coroutine.status(fil) ~= "dead" then
		task.cancel(fil)
	end
	poser(moi, pts.Entree, pts.Moi)

	-- plan 4 : sous l'arche, de derrière les parents
	Cinematique.Placer({ V(600, 6.5, 21.5), V(574, 3.5, 27) }, 42)
	sousTitre(`{d.Pseudo} : « Maman ? Papa ? »`, 2.6)
	task.wait(1.2)
	task.spawn(tourner, pere, pts.Entree, 1.2)
	tourner(mere, pts.Entree, 1.2)
	geste(mere, "wave")
	sousTitre("Maman : « Te voilà enfin… »", 2.8)
	task.wait(2.4)

	-- plan 5 : ils se rejoignent (caméra latérale qui glisse)
	local rejoindreMere = pts.Moi + V(1.6, 0, -1.3)
	local rejoindrePere = pts.Moi + V(1.6, 0, 1.3)
	task.spawn(marcher, mere, pts.Mere, rejoindreMere, 5)
	task.spawn(marcher, pere, pts.Pere, rejoindrePere, 5)
	task.spawn(marcher, moi, pts.Entree, pts.Moi - V(1.2, 0, 0), 9)
	Cinematique.Mouvement({ V(582, 4.5, 17), V(584, 3.5, 30) }, { V(588, 4.2, 19), V(588.5, 3.6, 30) }, 2.6, 40, 38)
	poser(mere, rejoindreMere, pts.Moi)
	poser(pere, rejoindrePere, pts.Moi)
	poser(moi, pts.Moi - V(1.2, 0, 0), pts.Moi + V(2, 0, 0))

	-- plan 6 : l'étreinte, la caméra tourne lentement autour d'eux
	local centre = pts.Moi + V(0.4, 3.4, 0)
	geste(moi, "cheer")
	Interface.Confettis()
	task.spawn(function()
		sousTitre("Maman : « On t'a regardé tous les jours. Chaque vidéo. »", 3.4)
		task.wait(3.6)
		sousTitre("Papa : « Même les ratées. Surtout les ratées. »", 3)
		geste(pere, "laugh")
		task.wait(3.2)
		sousTitre("Maman : « Tu as commencé avec zéro abonné… »", 3)
		task.wait(3.2)
		sousTitre("Papa : « …et regarde-toi. On est tellement fiers. »", 3.2)
	end)
	Cinematique.Suivre(13.2, function(t: number)
		local a = math.rad(250 + t * 9)
		local r = 9 - t * 0.25
		return centre + V(math.cos(a) * r, 1.2 + t * 0.08, math.sin(a) * r), centre
	end)

	-- plan 7 : les amis du quartier débarquent
	sousTitre(`{d.Pseudo} : « Vous m'avez manqué. »`, 2.6)
	Cinematique.Placer({ pts.Moi + V(14, 5.5, 0), pts.Moi + V(0, 3, 0) }, 48)
	task.wait(2.4)
	sousTitre("Papa : « Et on n'est pas venus seuls ! »", 2.6)
	for i, a in s.Amis do
		local cible = pts.Amis[i] or pts.Moi
		task.spawn(function()
			task.wait(i * 0.15)
			marcher(a, a:GetPivot().Position - V(0, 2.95, 0), cible, 9)
			poser(a, cible, pts.Moi)
			geste(a, if i % 2 == 0 then "cheer" else "wave")
		end)
	end
	Cinematique.Mouvement(
		{ pts.Moi + V(14, 5.5, 0), pts.Moi + V(0, 3, 0) },
		{ pts.Moi + V(13, 9, 14), pts.Moi + V(-1, 2.5, 2) },
		3.6,
		48,
		55
	)
	Interface.Confettis()
	task.wait(0.6)

	-- plan 8 : le gâteau, le vœu, les bougies s'éteignent
	local gateau = pts.Gateau
	Cinematique.Placer({ gateau + V(-3.2, 1.2, -2.2), gateau + V(0, -0.4, 0) }, 40)
	sousTitre("Maman : « Fais un vœu… »", 2.6)
	task.wait(1.6)
	Cinematique.Mouvement(
		{ gateau + V(-3.2, 1.2, -2.2), gateau + V(0, -0.4, 0) },
		{ gateau + V(-2.1, 0.6, -1.2), gateau + V(0, -0.2, 0) },
		1.8,
		40,
		34
	)
	for _, b in pts.Bougies do
		local lum = b:FindFirstChildOfClass("PointLight")
		tween(b, 0.25, { Transparency = 1, Size = V(0.02, 0.02, 0.02) })
		if lum then
			tween(lum, 0.25, { Brightness = 0 })
		end
		task.wait(0.12)
	end
	Interface.Confettis()
	sousTitre("Tout le monde : « 🎉 BRAVO ! »", 2)
	for _, a in s.Amis do
		geste(a, "cheer")
	end
	task.wait(1.6)

	-- plan 9 : face à la mer, le feu d'artifice (ombres chinoises au premier plan)
	sousTitre("Papa : « Et maintenant… regarde la mer. »", 2.8)
	tween(Lighting, 10, { ClockTime = 19.1 }, Enum.EasingStyle.Linear)
	for _, m in { moi, mere, pere } do
		task.spawn(tourner, m, V(700, 0, 30), 1)
	end
	Cinematique.Placer({ pts.Moi + V(-7, 4.2, -1), V(660, 34, 30) }, 58)
	task.spawn(bouquet, pts.Feux, 22, 10, s.Feux)
	Cinematique.Mouvement(
		{ pts.Moi + V(-7, 4.2, -1), V(660, 34, 30) },
		{ pts.Moi + V(-5, 3.4, 4), V(660, 40, 24) },
		5,
		58,
		52
	)
	-- plan 10 : la grue monte, tout le monde en contrebas, le ciel explose
	task.spawn(bouquet, pts.Feux, 18, 8, s.Feux)
	Cinematique.Mouvement({ V(566, 6, 22), V(640, 26, 30) }, { V(552, 18, 40), V(640, 32, 30) }, 7, 50, 62)
	Interface.Fondu(true, 1.2)
end

-- ---------------------------------------------------------------- 2. le générique

type Plan = { Lieu: string, De: { Vector3 }, A: { Vector3 }, Heure: number? }

local function plansGenerique(pts: DecorFin.Points): { Plan }
	local hall = Lieux.HallOfFame
	local place = V(-525, Lieux.HauteurTrottoir, 42)
	local cam = Lieux.Cameras
	return {
		{
			Lieu = "Le loft hérité",
			De = { Lieux.A(16, 9.5, 13), Lieux.A(-12, 3.5, -8) },
			A = { Lieux.A(2, 8.5, 14.5), Lieux.A(-17, 3, -10) },
		},
		{
			Lieu = "Ton coin setup",
			De = { Lieux.B(1.6, 6.6, 6), Lieux.B(0, 4.6, 0) },
			A = { Lieux.B(-1.4, 6, 4.8), Lieux.B(0.4, 5, 0) },
		},
		{
			Lieu = "La rue des Lilas",
			De = { V(-40, 7, 8), V(0, 6, -24) },
			A = { V(-18, 12, 4), V(14, 5, -24) },
		},
		{
			Lieu = "Électro Comptoir, en face",
			De = cam.Magasin,
			A = { V(-2, 6.5, 26), V(12, 3.5, 34) },
		},
		{
			Lieu = "Le Hall of Fame du parc",
			De = { (hall * CFrame.new(-10, 7, -34)).Position, (hall * CFrame.new(0, 7, 0)).Position },
			A = { (hall * CFrame.new(8, 9, -24)).Position, (hall * CFrame.new(0, 8, 0)).Position },
		},
		{
			Lieu = "La Grande Place",
			De = { place + V(40, 44, -42), place },
			A = { place + V(30, 30, -36), place + V(-2, 2, 6) },
		},
		{
			Lieu = "La plage, ce soir",
			De = { pts.Moi + V(-48, 30, -40), pts.Moi + V(12, 5, 0) },
			A = { pts.Moi + V(-58, 20, 30), pts.Moi + V(22, 14, 0) },
			Heure = 19.2,
		},
	}
end

local function generique(d: any, s: Scene)
	local credits = (Config :: any).Credits or {}
	local nom = credits.Nom or "Seven"
	local roles: { string } = credits.Roles or { "Réalisation" }
	local plans = plansGenerique(s.Points)
	local total = math.min(#roles, #plans)
	local g = gui()
	local marque = filigrane()
	-- carton d'ouverture : « ELYX STUDIO présente » sur fond rouge sombre animé
	local fond = cadre(g, UDim2.fromScale(1, 1), UDim2.new(), RGB(8, 4, 6))
	local halo = cadre(fond, UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.5, 0.5), ROUGE, 0.75)
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(1, 0)
	coin.Parent = halo
	local degrade = Instance.new("UIGradient")
	degrade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	degrade.Parent = halo
	tween(degrade, 4, { Rotation = 180 }, Enum.EasingStyle.Linear)
	local em = embleme(fond, 90, UDim2.fromScale(0.5, 0.42))
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.3
	echelle.Parent = em
	tween(echelle, 0.9, { Scale = 1 }, Enum.EasingStyle.Back)
	local pres = texte(
		fond,
		"ELYX STUDIO  PRÉSENTE",
		22,
		BLANC,
		Enum.Font.GothamBlack,
		UDim2.new(0, 0, 0.52, 0),
		UDim2.new(1, 0, 0, 30)
	)
	pres.TextXAlignment = Enum.TextXAlignment.Center
	pres.TextTransparency = 1
	tween(pres, 1, { TextTransparency = 0 })
	Interface.Fondu(false, 0.1)
	task.wait(2.8)
	-- premier plan pendant que le carton s'efface
	Lighting.ClockTime = 18.3
	for i = 1, total do
		local plan = plans[i]
		charger(plan.De[2])
		if plan.Heure then
			tween(Lighting, 1.5, { ClockTime = plan.Heure })
			task.spawn(bouquet, s.Points.Feux, 14, 7, s.Feux)
		end
		Cinematique.Placer({ plan.De[1], plan.De[2] }, 50)
		if i == 1 then
			tween(fond, 0.9, { BackgroundTransparency = 1 })
			tween(halo, 0.9, { BackgroundTransparency = 1 })
			tween(pres, 0.6, { TextTransparency = 1 })
			tween(echelle, 0.9, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		else
			Interface.Fondu(false, 0.5)
		end
		carteCredit(i, total, roles[i], nom, plan.Lieu, 6.2)
		Cinematique.Mouvement({ plan.De[1], plan.De[2] }, { plan.A[1], plan.A[2] }, 6.4, 50, 46)
		if i < total then
			Interface.Fondu(true, 0.35)
		end
	end
	fond:Destroy()
	-- « avec … dans le rôle principal » + le bilan, sur la plage en orbite
	local centre = s.Points.Moi + V(0, 4, 0)
	local bloc = cadre(g, UDim2.fromOffset(900, 260), UDim2.new(0.5, -450, 0.3, 0), Color3.new(), 1)
	local avec = texte(
		bloc,
		espace("Avec dans le rôle principal"),
		16,
		GRIS,
		Enum.Font.GothamBold,
		UDim2.new(),
		UDim2.new(1, 0, 0, 22)
	)
	avec.TextXAlignment = Enum.TextXAlignment.Center
	local p = texte(
		bloc,
		string.upper(d.Pseudo),
		70,
		BLANC,
		Enum.Font.GothamBlack,
		UDim2.fromOffset(0, 28),
		UDim2.new(1, 0, 0, 80)
	)
	p.TextXAlignment = Enum.TextXAlignment.Center
	local stats = texte(
		bloc,
		`{nombre(d.Jours)} jours  ·  {nombre(d.Videos)} vidéos  ·  {nombre(d.Vues)} vues  ·  {nombre(d.Abonnes)} abonnés`,
		20,
		OR,
		Enum.Font.GothamBold,
		UDim2.fromOffset(0, 116),
		UDim2.new(1, 0, 0, 26)
	)
	stats.TextXAlignment = Enum.TextXAlignment.Center
	local merci = texte(
		bloc,
		"Merci à Maman et Papa, à Marco, Inès, Sami et tout le quartier,\nà Kévin Buzz (oui, lui aussi), et à chaque abonné.",
		18,
		BLANC,
		Enum.Font.GothamMedium,
		UDim2.fromOffset(0, 160),
		UDim2.new(1, 0, 0, 50)
	)
	merci.TextXAlignment = Enum.TextXAlignment.Center
	for _, o in { avec, p, stats, merci } do
		o.TextTransparency = 1
	end
	tween(avec, 0.8, { TextTransparency = 0 })
	task.delay(0.4, function()
		tween(p, 1, { TextTransparency = 0 })
	end)
	task.delay(1.2, function()
		tween(stats, 1, { TextTransparency = 0 })
	end)
	task.delay(2.2, function()
		tween(merci, 1, { TextTransparency = 0.1 })
	end)
	task.spawn(bouquet, s.Points.Feux, 16, 8, s.Feux)
	Cinematique.Suivre(8, function(t: number)
		local a = math.rad(160 + t * 6)
		return centre + V(math.cos(a) * 26, 10 + t * 0.5, math.sin(a) * 26), centre + V(10, 4, 0)
	end)
	for _, o in { avec, p, stats, merci } do
		tween(o, 0.6, { TextTransparency = 1 })
	end
	tween(marque, 0.6, { BackgroundTransparency = 1 })
	task.wait(0.7)
	bloc:Destroy()
	marque:Destroy()
end

-- ---------------------------------------------------------------- 3. l'écran END

local function ecranEnd(d: any, s: Scene): number
	local g = gui()
	local centre = s.Points.Moi + V(0, 4, 0)
	-- l'image continue derrière : la fête de nuit, le feu d'artifice, caméra lente
	local camera = workspace.CurrentCamera
	local t0 = os.clock()
	local orbite = RunService.RenderStepped:Connect(function()
		local a = math.rad(200 + (os.clock() - t0) * 3)
		camera.CFrame = CFrame.lookAt(centre + V(math.cos(a) * 34, 16, math.sin(a) * 34), centre + V(30, 18, 0))
	end)
	local feuxActifs = true
	task.spawn(function()
		while feuxActifs do
			bouquet(s.Points.Feux, 6, 4, s.Feux)
		end
	end)
	local voile = cadre(g, UDim2.fromScale(1, 1), UDim2.new(), RGB(6, 3, 5), 1)
	tween(voile, 1.2, { BackgroundTransparency = 0.35 })
	-- lueur rouge derrière les lettres
	local lueur = cadre(voile, UDim2.fromOffset(900, 360), UDim2.fromScale(0.5, 0.4), ROUGE, 1)
	lueur.AnchorPoint = Vector2.new(0.5, 0.5)
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(1, 0)
	coin.Parent = lueur
	local deg = Instance.new("UIGradient")
	deg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	deg.Parent = lueur
	task.wait(1)
	-- E, N, D : chaque lettre tombe et claque
	local lettres = cadre(voile, UDim2.fromOffset(720, 230), UDim2.fromScale(0.5, 0.4), Color3.new(), 1)
	lettres.AnchorPoint = Vector2.new(0.5, 0.5)
	for i, c in { "E", "N", "D" } do
		local l = texte(
			lettres,
			c,
			220,
			BLANC,
			Enum.Font.GothamBlack,
			UDim2.new((i - 1) / 3, 0, 0, 0),
			UDim2.new(1 / 3, 0, 1, 0)
		)
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.TextTransparency = 1
		local trait = Instance.new("UIStroke")
		trait.Color = ROUGE
		trait.Thickness = 5
		trait.Transparency = 1
		trait.Parent = l
		local e = Instance.new("UIScale")
		e.Scale = 2.6
		e.Parent = l
		tween(l, 0.28, { TextTransparency = 0 })
		tween(trait, 0.28, { Transparency = 0 })
		tween(e, 0.42, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(0.32)
		-- petite secousse de l'écran à chaque lettre
		task.spawn(function()
			for k = 1, 6 do
				lettres.Position =
					UDim2.new(0.5, math.random(-6, 6) * (7 - k) / 6, 0.4, math.random(-4, 4) * (7 - k) / 6)
				task.wait(0.03)
			end
			lettres.Position = UDim2.fromScale(0.5, 0.4)
		end)
		task.wait(0.18)
	end
	tween(lueur, 0.6, { BackgroundTransparency = 0.2 })
	-- le trait de lumière qui traverse sous les lettres
	local ligne = cadre(voile, UDim2.fromOffset(0, 4), UDim2.new(0.5, 0, 0.4, 132), ROUGE)
	ligne.AnchorPoint = Vector2.new(0.5, 0.5)
	tween(ligne, 0.9, { Size = UDim2.fromOffset(640, 4) }, Enum.EasingStyle.Quint)
	local eclat = cadre(ligne, UDim2.fromOffset(90, 4), UDim2.fromOffset(-90, 0), BLANC)
	tween(eclat, 1.1, { Position = UDim2.fromOffset(640, 0) }, Enum.EasingStyle.Sine)
	task.wait(0.8)
	local cl = texte(
		voile,
		espace("Creator Life"),
		22,
		BLANC,
		Enum.Font.GothamBlack,
		UDim2.new(0, 0, 0.4, 150),
		UDim2.new(1, 0, 0, 28)
	)
	cl.TextXAlignment = Enum.TextXAlignment.Center
	local em = embleme(voile, 46, UDim2.new(0.5, -110, 0.4, 210))
	local studio = texte(
		voile,
		"Un jeu ELYX Studio",
		20,
		GRIS,
		Enum.Font.GothamBold,
		UDim2.new(0.5, -80, 0.4, 198),
		UDim2.fromOffset(300, 26)
	)
	local merci = texte(
		voile,
		`Merci d'avoir joué, {d.Pseudo}.`,
		20,
		OR,
		Enum.Font.GothamMedium,
		UDim2.new(0, 0, 0.4, 244),
		UDim2.new(1, 0, 0, 26)
	)
	merci.TextXAlignment = Enum.TextXAlignment.Center
	for _, o in { cl, studio, merci } do
		o.TextTransparency = 1
		tween(o, 1, { TextTransparency = 0 })
	end
	local ech = Instance.new("UIScale")
	ech.Scale = 0
	ech.Parent = em
	tween(ech, 0.7, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(1.6)
	-- le choix
	local choix = 0
	local boutons = cadre(voile, UDim2.fromOffset(640, 56), UDim2.new(0.5, -320, 0.4, 300), Color3.new(), 1)
	local function bouton(t: string, x: number, largeur: number, principal: boolean, valeur: number)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(largeur, 56)
		b.Position = UDim2.fromOffset(x, 20)
		b.BackgroundColor3 = if principal then ROUGE else RGB(20, 14, 18)
		b.BackgroundTransparency = 1
		b.Text = t
		b.TextSize = 19
		b.Font = Enum.Font.GothamBlack
		b.TextColor3 = BLANC
		b.TextTransparency = 1
		b.AutoButtonColor = true
		b.Parent = boutons
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 14)
		c.Parent = b
		local st = Instance.new("UIStroke")
		st.Color = if principal then RGB(255, 120, 135) else GRIS
		st.Thickness = 2
		st.Transparency = 1
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = b
		tween(b, 0.6, {
			BackgroundTransparency = if principal then 0 else 0.2,
			TextTransparency = 0,
			Position = UDim2.fromOffset(x, 0),
		})
		tween(st, 0.6, { Transparency = 0 })
		b.Activated:Connect(function()
			if choix == 0 then
				choix = valeur
			end
		end)
	end
	bouton("🏠  Retourner à l'appart et continuer", 0, 390, true, 1)
	bouton("🌅  Rester sur la plage", 404, 236, false, 2)
	while choix == 0 do
		task.wait(0.1)
	end
	ActionTel:FireServer("fin_retour", choix)
	feuxActifs = false
	Interface.Fondu(true, 0.8)
	orbite:Disconnect()
	voile:Destroy()
	return choix
end

-- ---------------------------------------------------------------- tout enchaîner

function FinClient.Jouer(d: any)
	Cinematique.Debut()
	Interface.Fondu(true, 0.8)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if racine then
		racine.Anchored = true
	end
	local ambiance = ambianceCoucher()
	local decor, points = DecorFin.Construire(workspace, d.Pseudo or joueur.DisplayName, souvenirs(d))
	local feux = Instance.new("Folder")
	feux.Name = "FeuxFin"
	feux.Parent = workspace
	local amis: { Model } = {}
	for i = 1, 6 do
		local a = copierPnj("Ami" .. i)
		if a then
			table.insert(amis, a)
		end
	end
	local s: Scene = {
		Decor = decor,
		Points = points,
		Mere = copierPnj("Mere"),
		Pere = copierPnj("Pere"),
		Amis = amis,
		Feux = feux,
		Ambiance = ambiance,
		Moi = perso,
	}
	local ok, err = pcall(retrouvailles :: any, d, s)
	if not ok then
		warn("[Fin] retrouvailles :", err)
		Interface.Fondu(true, 0.5)
	end
	-- la position du joueur pour la suite : sur le ponton
	if perso then
		perso:PivotTo(CFrame.lookAt(points.Moi + V(-1.2, 3, 0), points.Moi + V(10, 3, 0)))
	end
	local ok2, err2 = pcall(generique :: any, d, s)
	if not ok2 then
		warn("[Fin] générique :", err2)
	end
	local choix = 1
	local ok3, res = pcall(ecranEnd, d, s)
	if ok3 then
		choix = res :: number
	else
		warn("[Fin] END :", res)
		ActionTel:FireServer("fin_retour", 1)
	end
	-- nettoyage
	for _, m in { s.Mere, s.Pere } do
		if m then
			m:Destroy()
		end
	end
	for _, a in amis do
		a:Destroy()
	end
	feux:Destroy()
	if choix == 1 then
		decor:Destroy()
		ambiance.Restaurer()
	else
		-- on garde la fête allumée pour profiter de la plage, la nuit tombe
		Lighting.ClockTime = 19.4
		task.delay(600, function()
			if decor.Parent then
				decor:Destroy()
				ambiance.Restaurer()
			end
		end)
	end
	task.wait(1)
	if racine then
		racine.Anchored = false
	end
	if ecranFin then
		ecranFin:Destroy()
		ecranFin = nil
	end
	Cinematique.Fin()
	Interface.Fondu(false, 1.2)
end

return FinClient
