--!strict
-- Les gardes. Ils réagissent selon ce qu'ils voient et le niveau d'alarme :
--   Ronde     : ils suivent leur trajet, lampe torche devant eux.
--               En Calme, un garde qui aperçoit un suspect s'arrête et le fixe (« ? »).
--   Enquête   : en Suspicion, il marche vers toi ou vers l'endroit où il t'a vu, puis fouille.
--   Poursuite : en Alerte, il te court après et te frappe à la matraque (« ! »).
--   Retour    : il rejoint sa ronde quand il t'a perdu.
-- Hors ronde, ils se déplacent avec PathfindingService pour contourner les murs.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Alarme = require(script.Parent.Alarme)
local Reseau = require(script.Parent.Reseau)
local Vision = require(script.Parent.Vision)

type Etat = "Ronde" | "Enquete" | "Poursuite" | "Retour"

type Garde = {
	Modele: Model,
	Tete: BasePart,
	Bras: BasePart,
	Matraque: BasePart,
	Signe: TextLabel,
	Route: { Vector3 },
	Index: number,
	Position: Vector3,
	Regard: Vector3,
	Pause: number,
	JetonMarque: number,
	Etat: Etat,
	Cible: Player?,
	DernierePosition: Vector3?,
	SansVoir: number,
	Fouille: number,
	Chemin: { Vector3 },
	IndexChemin: number,
	DestinationChemin: Vector3?,
	CalculEnCours: boolean,
	ProchainCalcul: number,
	DernierCoup: number,
}

local Gardes = {}

local liste: { Garde } = {}
local horloge = 0

local POSITION_BRAS = CFrame.new(1.45, 3, 0)
local POSITION_MATRAQUE = CFrame.new(0, -0.9, -0.9) -- par rapport au bras
local DUREE_COUP = 0.25

local function piece(modele: Model, nom: string, taille: Vector3, cf: CFrame, couleur: Color3): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = modele
	return p
end

type Pieces = { Modele: Model, Tete: BasePart, Bras: BasePart, Matraque: BasePart, Signe: TextLabel }

local function construireModele(numero: number, parent: Instance): Pieces
	local modele = Instance.new("Model")
	modele.Name = `Garde{numero}`

	local racine = piece(modele, "Racine", Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), Color3.new())
	racine.Transparency = 1
	racine.CanQuery = false
	piece(modele, "Jambes", Vector3.new(2, 2, 1), CFrame.new(0, 1, 0), Color3.fromRGB(30, 30, 45))
	piece(modele, "Corps", Vector3.new(2.2, 2.2, 1.2), CFrame.new(0, 3.1, 0), Color3.fromRGB(40, 60, 110))
	local tete = piece(modele, "Tete", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 4.9, 0), Color3.fromRGB(230, 190, 150))
	piece(modele, "Casquette", Vector3.new(1.6, 0.4, 1.6), CFrame.new(0, 5.8, 0), Color3.fromRGB(25, 35, 70))
	local insigne =
		piece(modele, "Insigne", Vector3.new(0.5, 0.5, 0.1), CFrame.new(0.5, 3.6, -0.65), Color3.fromRGB(255, 210, 60))
	insigne.Material = Enum.Material.Neon
	-- Bras droit et matraque (le bras se lève à chaque coup)
	local bras = piece(modele, "Bras", Vector3.new(0.6, 2, 0.6), POSITION_BRAS, Color3.fromRGB(40, 60, 110))
	local matraque = piece(
		modele,
		"Matraque",
		Vector3.new(0.3, 0.3, 2.2),
		POSITION_BRAS * POSITION_MATRAQUE,
		Color3.fromRGB(15, 15, 15)
	)

	local lampe = Instance.new("SpotLight")
	lampe.Face = Enum.NormalId.Front
	lampe.Angle = Config.Garde.AngleVue * 0.7
	lampe.Range = Config.Garde.Portee
	lampe.Brightness = 4
	lampe.Color = Color3.fromRGB(255, 245, 200)
	lampe.Shadows = true
	lampe.Parent = tete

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
	return { Modele = modele, Tete = tete, Bras = bras, Matraque = matraque, Signe = signe }
end

function Gardes.creer(routes: { { Vector3 } }, nombre: number, parent: Instance)
	Gardes.detruire()
	for i = 1, math.min(nombre, #routes) do
		local route = routes[i]
		local p = construireModele(i, parent)
		local depart = route[1]
		local suivant = route[2] or route[1] + Vector3.new(0, 0, 1)
		local garde: Garde = {
			Modele = p.Modele,
			Tete = p.Tete,
			Bras = p.Bras,
			Matraque = p.Matraque,
			Signe = p.Signe,
			Route = route,
			Index = if #route > 1 then 2 else 1,
			Position = depart,
			Regard = (suivant - depart).Unit,
			Pause = 0,
			JetonMarque = 0,
			Etat = "Ronde",
			Cible = nil,
			DernierePosition = nil,
			SansVoir = 0,
			Fouille = 0,
			Chemin = {},
			IndexChemin = 1,
			DestinationChemin = nil,
			CalculEnCours = false,
			ProchainCalcul = 0,
			DernierCoup = -10,
		}
		p.Modele:PivotTo(CFrame.lookAt(depart, depart + garde.Regard))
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

-------------------------------------------------------------------------------
-- Outils de déplacement
-------------------------------------------------------------------------------

local function aplatir(v: Vector3): Vector3
	local plat = Vector3.new(v.X, 0, v.Z)
	return if plat.Magnitude > 0.001 then plat.Unit else Vector3.new(0, 0, -1)
end

local function distancePlate(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function racineVivante(joueur: Player?): BasePart?
	if not joueur or not joueur.Parent then
		return nil
	end
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	if h and h.Health > 0 and r and r:IsA("BasePart") then
		return r
	end
	return nil
end

local function tourner(g: Garde, direction: Vector3, dt: number, vitesse: number)
	local voulu = aplatir(direction)
	local regard = g.Regard:Lerp(voulu, math.min(1, dt * vitesse))
	g.Regard = if regard.Magnitude < 0.01 then voulu else aplatir(regard)
end

-- Avance en ligne droite vers un point. Renvoie true une fois arrivé.
local function avancerVers(g: Garde, point: Vector3, vitesse: number, dt: number): boolean
	local vers = Vector3.new(point.X - g.Position.X, 0, point.Z - g.Position.Z)
	local distance = vers.Magnitude
	if distance < 0.3 then
		return true
	end
	g.Position += vers.Unit * math.min(vitesse * dt, distance)
	tourner(g, vers, dt, 8)
	return false
end

-- Demande un chemin qui contourne les murs (calculé en arrière-plan).
local function calculerChemin(g: Garde, destination: Vector3)
	if g.CalculEnCours or horloge < g.ProchainCalcul then
		return
	end
	g.CalculEnCours = true
	g.ProchainCalcul = horloge + 0.6
	local depart = g.Position
	task.spawn(function()
		local chemin = PathfindingService:CreatePath({
			AgentRadius = 1.5,
			AgentHeight = 6,
			AgentCanJump = false,
			WaypointSpacing = 4,
		})
		local ok = pcall(function()
			chemin:ComputeAsync(depart + Vector3.new(0, 2, 0), destination + Vector3.new(0, 2, 0))
		end)
		g.CalculEnCours = false
		if ok and chemin.Status == Enum.PathStatus.Success then
			local points = {}
			for _, w in chemin:GetWaypoints() do
				table.insert(points, Vector3.new(w.Position.X, g.Position.Y, w.Position.Z))
			end
			g.Chemin = points
			g.IndexChemin = math.min(2, #points)
			g.DestinationChemin = destination
		end
	end)
end

-- Se déplace vers une destination en suivant le chemin calculé. Renvoie true une fois arrivé.
local function allerVers(g: Garde, destination: Vector3, vitesse: number, dt: number): boolean
	if distancePlate(g.Position, destination) < 1.5 then
		return true
	end
	local dest = g.DestinationChemin
	if not dest or distancePlate(dest, destination) > 3 or g.IndexChemin > #g.Chemin then
		calculerChemin(g, destination)
	end
	local point = g.Chemin[g.IndexChemin]
	if point and g.DestinationChemin then
		if avancerVers(g, point, vitesse, dt) then
			g.IndexChemin += 1
		end
	end
	return false
end

local function changerEtat(g: Garde, etat: Etat)
	if g.Etat == etat then
		return
	end
	g.Etat = etat
	g.Chemin = {}
	g.IndexChemin = 1
	g.DestinationChemin = nil
	g.ProchainCalcul = 0
	g.Fouille = 0
	if etat == "Ronde" or etat == "Retour" then
		g.Cible = nil
	end
end

local function frapper(g: Garde, joueur: Player, racine: BasePart)
	if horloge - g.DernierCoup < Config.Garde.DelaiCoup then
		return
	end
	g.DernierCoup = horloge
	local perso = racine.Parent
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not h then
		return
	end
	h:TakeDamage(Config.Garde.Degats)
	-- Petit recul pour sentir le coup
	racine.AssemblyLinearVelocity += aplatir(racine.Position - g.Position) * 35 + Vector3.new(0, 12, 0)
	Reseau.notifier(joueur, "Un garde te frappe ! Fuis ou cache-toi !", Color3.fromRGB(255, 70, 70))
end

-------------------------------------------------------------------------------
-- Mise à jour, chaque frame
-------------------------------------------------------------------------------

function Gardes.mettreAJour(dt: number, cibles: { Vision.Cible })
	horloge += dt

	for _, g in liste do
		-- 1. Qui le garde voit-il ?
		local oeil = g.Tete.Position
		local vuCible: Vision.Cible? = nil
		local distanceMin = math.huge
		for _, c in cibles do
			if c.Infiltre and not c.PorteUnSac then
				continue -- l'infiltré passe pour un employé
			end
			local vu, distance =
				Vision.voit(oeil, g.Regard, Config.Garde.AngleVue, Config.Garde.Portee, c, { g.Modele })
			if vu then
				-- Celui qu'il poursuit déjà reste prioritaire
				local score = if g.Cible == c.Joueur then -1 else distance
				if score < distanceMin then
					vuCible = c
					distanceMin = score
				end
			end
		end

		local distanceVue = math.huge
		if vuCible then
			distanceVue = (vuCible.Racine.Position - oeil).Magnitude
			local proximite = 1 - 0.6 * math.min(1, distanceVue / Config.Garde.Portee)
			local bonus = if vuCible.PorteUnSac then Config.Alarme.BonusSac else 1
			Alarme.vu(
				Config.Alarme.HausseGardeParSeconde * proximite * bonus,
				dt,
				`un garde a vu {vuCible.Joueur.DisplayName}`
			)
			g.Cible = vuCible.Joueur
			g.DernierePosition = vuCible.Racine.Position
			g.SansVoir = 0
		else
			g.SansVoir += dt
		end

		-- 2. Choix de l'état selon l'alarme
		local niveau = Alarme.niveau()
		local enAlerte = niveau == "Alerte"
		if enAlerte then
			if not racineVivante(g.Cible) then
				-- En Alerte, il fonce sur le suspect le plus proche
				g.Cible = nil
				local meilleur: Player? = nil
				local meilleureDistance = Config.Garde.RayonAlerte
				for _, c in cibles do
					if not (c.Infiltre and not c.PorteUnSac) then
						local d = distancePlate(c.Racine.Position, g.Position)
						if d < meilleureDistance then
							meilleur = c.Joueur
							meilleureDistance = d
						end
					end
				end
				if meilleur then
					g.Cible = meilleur
					g.SansVoir = 0
				end
			end
			if g.Cible and g.SansVoir < Config.Garde.OubliPoursuite then
				changerEtat(g, "Poursuite")
			elseif g.Etat == "Poursuite" then
				changerEtat(g, "Retour")
			end
		elseif vuCible and niveau == "Suspicion" then
			changerEtat(g, "Enquete")
		end

		-- 3. Action
		if g.Etat == "Poursuite" then
			local racineCible = racineVivante(g.Cible)
			if not racineCible or not g.Cible then
				changerEtat(g, "Retour")
			else
				local distance = distancePlate(racineCible.Position, g.Position)
				if distance <= Config.Garde.PorteeCoup and math.abs(racineCible.Position.Y - g.Position.Y) < 7 then
					tourner(g, racineCible.Position - g.Position, dt, 12)
					frapper(g, g.Cible, racineCible)
				elseif vuCible and vuCible.Joueur == g.Cible and distance < 10 then
					-- Tout près et en vue : il fonce droit dessus
					avancerVers(g, racineCible.Position, Config.Garde.VitessePoursuite, dt)
				else
					allerVers(g, racineCible.Position, Config.Garde.VitessePoursuite, dt)
				end
			end
		elseif g.Etat == "Enquete" then
			local cible = g.DernierePosition
			if vuCible then
				-- Il s'approche en gardant le suspect à l'œil
				tourner(g, vuCible.Racine.Position - g.Position, dt, 6)
				if distanceVue > 7 then
					allerVers(g, vuCible.Racine.Position, Config.Garde.VitesseEnquete * 0.6, dt)
				end
			elseif not cible or g.SansVoir > 12 then
				changerEtat(g, "Retour")
			elseif allerVers(g, cible, Config.Garde.VitesseEnquete, dt) then
				-- Arrivé là où il t'a vu : il fouille du regard
				g.Fouille += dt
				g.Regard = aplatir(CFrame.Angles(0, dt * 1.5, 0):VectorToWorldSpace(g.Regard))
				if g.Fouille > 3 then
					changerEtat(g, "Retour")
				end
			end
		elseif g.Etat == "Retour" then
			local vitesse = if enAlerte then Config.Garde.VitesseEnquete else Config.Garde.Vitesse
			if allerVers(g, g.Route[g.Index], vitesse, dt) then
				changerEtat(g, "Ronde")
			end
		else -- Ronde
			if vuCible then
				-- En Calme : il s'arrête et fixe le suspect
				tourner(g, vuCible.Racine.Position - g.Position, dt, 4)
			elseif g.Pause > 0 then
				g.Pause -= dt
			else
				local vitesse = if enAlerte then Config.Garde.VitesseEnquete else Config.Garde.Vitesse
				if avancerVers(g, g.Route[g.Index], vitesse, dt) then
					g.Index = (g.Index % #g.Route) + 1
					g.Pause = if enAlerte then 0.3 else 1.5
				end
			end
		end

		-- 4. Signe au-dessus de la tête
		if g.Etat == "Poursuite" then
			g.Signe.Text = "!"
			g.Signe.TextColor3 = Color3.fromRGB(255, 60, 60)
		elseif vuCible or g.Etat == "Enquete" then
			g.Signe.Text = "?"
			g.Signe.TextColor3 = Color3.fromRGB(255, 190, 60)
		else
			g.Signe.Text = ""
		end

		-- 5. Placement du modèle, bras levé juste après un coup
		local pivot = CFrame.lookAt(g.Position, g.Position + g.Regard)
		g.Modele:PivotTo(pivot)
		local bras = pivot * POSITION_BRAS
		if horloge - g.DernierCoup < DUREE_COUP then
			bras *= CFrame.new(0, 0.6, 0) * CFrame.Angles(math.rad(-80), 0, 0)
		end
		g.Bras.CFrame = bras
		g.Matraque.CFrame = bras * POSITION_MATRAQUE
	end
end

return Gardes
