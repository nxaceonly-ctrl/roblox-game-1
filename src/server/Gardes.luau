--!strict
-- Les gardes : ils font leur ronde, voient devant eux (cône de vision éclairé par leur lampe)
-- et font monter l'alarme quand ils voient un joueur suspect.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Alarme = require(script.Parent.Alarme)
local Vision = require(script.Parent.Vision)

type Garde = {
	Modele: Model,
	Tete: BasePart,
	Signe: TextLabel,
	Route: { Vector3 },
	Index: number,
	Position: Vector3,
	Regard: Vector3,
	Pause: number,
	JetonMarque: number,
}

local Gardes = {}

local liste: { Garde } = {}

local function piece(modele: Model, nom: string, taille: Vector3, hauteur: number, couleur: Color3): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.Size = taille
	p.CFrame = CFrame.new(0, hauteur, 0)
	p.Color = couleur
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = modele
	return p
end

local function construireModele(numero: number, parent: Instance): (Model, BasePart, TextLabel)
	local modele = Instance.new("Model")
	modele.Name = `Garde{numero}`

	local racine = piece(modele, "Racine", Vector3.new(1, 0.2, 1), 0.1, Color3.new())
	racine.Transparency = 1
	racine.CanQuery = false
	piece(modele, "Jambes", Vector3.new(2, 2, 1), 1, Color3.fromRGB(30, 30, 45))
	piece(modele, "Corps", Vector3.new(2.2, 2.2, 1.2), 3.1, Color3.fromRGB(40, 60, 110))
	local tete = piece(modele, "Tete", Vector3.new(1.4, 1.4, 1.4), 4.9, Color3.fromRGB(230, 190, 150))
	piece(modele, "Casquette", Vector3.new(1.6, 0.4, 1.6), 5.8, Color3.fromRGB(25, 35, 70))
	local insigne = piece(modele, "Insigne", Vector3.new(0.5, 0.5, 0.1), 3.6, Color3.fromRGB(255, 210, 60))
	insigne.CFrame = CFrame.new(0.5, 3.6, -0.65)
	insigne.Material = Enum.Material.Neon

	-- Lampe torche : montre la direction du regard
	local lampe = Instance.new("SpotLight")
	lampe.Face = Enum.NormalId.Front
	lampe.Angle = Config.Garde.AngleVue * 0.7
	lampe.Range = Config.Garde.Portee
	lampe.Brightness = 4
	lampe.Color = Color3.fromRGB(255, 245, 200)
	lampe.Shadows = true
	lampe.Parent = tete

	-- Signe au-dessus de la tête : « ? » quand il voit quelque chose, « ! » en alerte
	local panneau = Instance.new("BillboardGui")
	panneau.Size = UDim2.fromOffset(60, 60)
	panneau.StudsOffset = Vector3.new(0, 2.5, 0)
	panneau.AlwaysOnTop = true
	panneau.MaxDistance = 120
	panneau.Parent = tete
	local signe = Instance.new("TextLabel")
	signe.Size = UDim2.fromScale(1, 1)
	signe.BackgroundTransparency = 1
	signe.Font = Enum.Font.GothamBlack
	signe.TextScaled = true
	signe.TextStrokeTransparency = 0
	signe.Text = ""
	signe.Parent = panneau

	modele.PrimaryPart = racine
	modele.Parent = parent
	CollectionService:AddTag(modele, "Garde")
	return modele, tete, signe
end

function Gardes.creer(routes: { { Vector3 } }, nombre: number, parent: Instance)
	Gardes.detruire()
	for i = 1, math.min(nombre, #routes) do
		local route = routes[i]
		local modele, tete, signe = construireModele(i, parent)
		local depart = route[1]
		local suivant = route[2] or route[1] + Vector3.new(0, 0, 1)
		local garde: Garde = {
			Modele = modele,
			Tete = tete,
			Signe = signe,
			Route = route,
			Index = if #route > 1 then 2 else 1,
			Position = depart,
			Regard = (suivant - depart).Unit,
			Pause = 0,
			JetonMarque = 0,
		}
		modele:PivotTo(CFrame.lookAt(depart, depart + garde.Regard))
		table.insert(liste, garde)
	end
end

function Gardes.detruire()
	for _, g in liste do
		g.Modele:Destroy()
	end
	table.clear(liste)
end

-- Marque un garde : tout le monde le voit à travers les murs pendant quelques secondes.
function Gardes.marquer(modele: Model): boolean
	for _, g in liste do
		if g.Modele == modele then
			g.JetonMarque += 1
			local jeton = g.JetonMarque
			modele:SetAttribute("Marque", true)
			task.delay(Config.DureeMarquage, function()
				if g.JetonMarque == jeton and modele.Parent then
					modele:SetAttribute("Marque", false)
				end
			end)
			return true
		end
	end
	return false
end

local function aplatir(v: Vector3): Vector3
	local plat = Vector3.new(v.X, 0, v.Z)
	return if plat.Magnitude > 0.001 then plat.Unit else Vector3.new(0, 0, -1)
end

function Gardes.mettreAJour(dt: number, cibles: { Vision.Cible }, enAlerte: boolean)
	for _, g in liste do
		-- 1. Est-ce que le garde voit quelqu'un de suspect ?
		local oeil = g.Tete.Position
		local plusProche: Vision.Cible? = nil
		local distanceMin = math.huge
		for _, c in cibles do
			if c.Infiltre and not c.PorteUnSac then
				continue -- l'infiltré passe pour un employé
			end
			local vu, distance =
				Vision.voit(oeil, g.Regard, Config.Garde.AngleVue, Config.Garde.Portee, c, { g.Modele })
			if vu and distance < distanceMin then
				plusProche = c
				distanceMin = distance
			end
		end

		if plusProche then
			-- Il s'arrête et fixe le joueur
			local proximite = 1 - 0.6 * (distanceMin / Config.Garde.Portee)
			local bonus = if plusProche.PorteUnSac then Config.Alarme.BonusSac else 1
			Alarme.vu(
				Config.Alarme.HausseGardeParSeconde * proximite * bonus,
				dt,
				`un garde a vu {plusProche.Joueur.DisplayName}`
			)
			g.Regard = aplatir(g.Regard:Lerp(aplatir(plusProche.Racine.Position - g.Position), math.min(1, dt * 4)))
			g.Signe.Text = if enAlerte then "!" else "?"
			g.Signe.TextColor3 = if enAlerte then Color3.fromRGB(255, 60, 60) else Color3.fromRGB(255, 190, 60)
		else
			g.Signe.Text = if enAlerte then "!" else ""
			g.Signe.TextColor3 = Color3.fromRGB(255, 60, 60)

			-- 2. Sinon il continue sa ronde
			if g.Pause > 0 then
				g.Pause -= dt
			else
				local cible = g.Route[g.Index]
				local vers = Vector3.new(cible.X - g.Position.X, 0, cible.Z - g.Position.Z)
				local distance = vers.Magnitude
				if distance < 0.2 then
					g.Index = (g.Index % #g.Route) + 1
					g.Pause = if enAlerte then 0.3 else 1.5
				else
					local vitesse = Config.Garde.Vitesse * (if enAlerte then 1.6 else 1)
					g.Position += vers.Unit * math.min(vitesse * dt, distance)
					local regard = g.Regard:Lerp(vers.Unit, math.min(1, dt * 6))
					g.Regard = if regard.Magnitude < 0.01 then vers.Unit else aplatir(regard)
				end
			end
		end

		g.Modele:PivotTo(CFrame.lookAt(g.Position, g.Position + g.Regard))
	end
end

return Gardes
