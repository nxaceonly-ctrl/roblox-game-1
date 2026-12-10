--!strict
-- Les gardes. Ils réagissent selon ce qu'ils voient et le niveau d'alarme :
--   Ronde     : ils suivent leur trajet, lampe torche devant eux.
--               En Calme, un garde qui aperçoit un suspect s'arrête et le fixe (« ? »).
--   Enquête   : en Suspicion, il vient voir, appelle des renforts par radio, puis fouille
--               la dernière position connue.
--   Poursuite : en Alerte, il te court après, te tase de loin et te frappe à la matraque (« ! »).
--   Retour    : il rejoint sa ronde quand il t'a perdu.
--   KO        : assommé par derrière. Le corps peut être porté (et caché).
--               Si un garde ou une caméra trouve un collègue assommé, l'alarme grimpe.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Alarme = require(script.Parent.Alarme)
local Aterre = require(script.Parent.Aterre)
local Butin = require(script.Parent.Butin)
local Deplacement = require(script.Parent.Deplacement)
local Reseau = require(script.Parent.Reseau)
local Vision = require(script.Parent.Vision)
local Vitesse = require(script.Parent.Vitesse)

type Etat = "Ronde" | "Enquete" | "Poursuite" | "Retour" | "KO"

type Garde = {
	Agent: Deplacement.Agent,
	Modele: Model,
	Corps: BasePart,
	Tete: BasePart,
	Bras: BasePart,
	Matraque: BasePart,
	JambeG: BasePart,
	JambeD: BasePart,
	Lampe: SpotLight,
	Foulee: number,
	Signe: TextLabel,
	Invite: ProximityPrompt,
	Route: { Vector3 },
	Index: number,
	Pause: number,
	JetonMarque: number,
	Etat: Etat,
	Cible: Player?,
	DernierePosition: Vector3?,
	SansVoir: number,
	Fouille: number,
	DernierCoup: number,
	DernierTaser: number,
	Porteur: Player?,
}

local Gardes = {}

local liste: { Garde } = {}
local connexions: { RBXScriptConnection } = {}
local dernierRenfort = -100

local POSITION_BRAS = CFrame.new(1.45, 3, 0)
local HANCHE_G = CFrame.new(-0.5, 2, 0)
local HANCHE_D = CFrame.new(0.5, 2, 0)
local DEMI_JAMBE = CFrame.new(0, -1, 0)
local POSITION_MATRAQUE = CFrame.new(0, -0.9, -0.9) -- par rapport au bras
local DUREE_COUP = 0.25

local aplatir = Deplacement.aplatir
local distancePlate = Deplacement.distancePlate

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

local function construire(numero: number, route: { Vector3 }, parent: Instance): Garde
	local modele = Instance.new("Model")
	modele.Name = `Garde{numero}`

	local uniforme = Color3.fromRGB(38, 55, 105)
	local pantalon = Color3.fromRGB(28, 30, 45)
	local noir = Color3.fromRGB(15, 15, 18)

	local racine = piece(modele, "Racine", Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), Color3.new())
	racine.Transparency = 1
	racine.CanQuery = false
	-- Jambes séparées : elles se balancent quand il marche
	local jambeG = piece(modele, "JambeG", Vector3.new(0.95, 2, 1), HANCHE_G * DEMI_JAMBE, pantalon)
	local jambeD = piece(modele, "JambeD", Vector3.new(0.95, 2, 1), HANCHE_D * DEMI_JAMBE, pantalon)
	local corps = piece(modele, "Corps", Vector3.new(2.2, 2.2, 1.2), CFrame.new(0, 3.1, 0), uniforme)
	-- Ceinture, radio et antenne
	piece(modele, "Ceinture", Vector3.new(2.3, 0.35, 1.3), CFrame.new(0, 2.15, 0), noir)
	piece(modele, "Boucle", Vector3.new(0.4, 0.3, 0.1), CFrame.new(0, 2.15, -0.67), Color3.fromRGB(200, 180, 90))
	piece(modele, "Radio", Vector3.new(0.45, 0.7, 0.3), CFrame.new(-0.75, 3.7, -0.75), noir)
	piece(modele, "Antenne", Vector3.new(0.08, 0.6, 0.08), CFrame.new(-0.85, 4.3, -0.75), noir)
	local voyant = piece(
		modele,
		"Voyant",
		Vector3.new(0.12, 0.12, 0.05),
		CFrame.new(-0.65, 3.9, -0.92),
		Color3.fromRGB(60, 255, 90)
	)
	voyant.Material = Enum.Material.Neon
	-- Cravate, épaulettes, insigne
	piece(modele, "Cravate", Vector3.new(0.3, 1, 0.08), CFrame.new(0, 3.4, -0.63), noir)
	for _, x in { -1.05, 1.05 } do
		piece(modele, "Epaulette", Vector3.new(0.5, 0.15, 1.1), CFrame.new(x, 4.25, 0), noir)
	end
	local insigne =
		piece(modele, "Insigne", Vector3.new(0.5, 0.5, 0.1), CFrame.new(0.5, 3.6, -0.65), Color3.fromRGB(255, 210, 60))
	insigne.Material = Enum.Material.Neon
	-- Tête, casquette à visière
	local tete = piece(modele, "Tete", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 4.9, 0), Color3.fromRGB(230, 190, 150))
	piece(modele, "Casquette", Vector3.new(1.55, 0.45, 1.55), CFrame.new(0, 5.8, 0), uniforme)
	piece(modele, "Visiere", Vector3.new(1.3, 0.12, 0.7), CFrame.new(0, 5.6, -0.95), noir)
	piece(
		modele,
		"InsigneCasquette",
		Vector3.new(0.35, 0.3, 0.05),
		CFrame.new(0, 5.85, -0.8),
		Color3.fromRGB(255, 210, 60)
	)
	-- Bras gauche tendu avec la lampe torche
	local brasG = piece(
		modele,
		"BrasG",
		Vector3.new(0.6, 2, 0.6),
		CFrame.new(-1.45, 3.9, 0) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.new(0, -0.9, 0),
		uniforme
	)
	local torche = piece(
		modele,
		"Torche",
		Vector3.new(0.35, 0.35, 1.2),
		brasG.CFrame * CFrame.new(0, -1.1, -0.3) * CFrame.Angles(math.rad(-70), 0, 0),
		noir
	)
	local verre = piece(
		modele,
		"VerreTorche",
		Vector3.new(0.4, 0.4, 0.1),
		torche.CFrame * CFrame.new(0, 0, -0.62),
		Color3.fromRGB(255, 250, 210)
	)
	verre.Material = Enum.Material.Neon
	-- Bras droit et matraque (le bras se lève à chaque coup)
	local bras = piece(modele, "Bras", Vector3.new(0.6, 2, 0.6), POSITION_BRAS, uniforme)
	local matraque = piece(modele, "Matraque", Vector3.new(0.3, 0.3, 2.2), POSITION_BRAS * POSITION_MATRAQUE, noir)

	local lampe = Instance.new("SpotLight")
	lampe.Face = Enum.NormalId.Front
	lampe.Angle = Config.Garde.AngleVue * 0.7
	lampe.Range = Config.Garde.Portee
	lampe.Brightness = 4
	lampe.Color = Color3.fromRGB(255, 245, 200)
	lampe.Shadows = true
	lampe.Parent = verre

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

	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Assommer (par derrière)"
	invite:SetAttribute("Pose", "Frapper")
	invite.ObjectText = "Garde"
	invite.HoldDuration = 0.8
	invite.MaxActivationDistance = 6
	invite.RequiresLineOfSight = false
	invite.Parent = corps

	modele.PrimaryPart = racine
	modele.Parent = parent
	CollectionService:AddTag(modele, "Garde")

	local depart = route[1]
	local suivant = route[2] or depart + Vector3.new(0, 0, 1)
	return {
		Agent = Deplacement.nouvelAgent(depart, (suivant - depart).Unit),
		Modele = modele,
		Corps = corps,
		Tete = tete,
		Bras = bras,
		Matraque = matraque,
		JambeG = jambeG,
		JambeD = jambeD,
		Lampe = lampe,
		Foulee = 0,
		Signe = signe,
		Invite = invite,
		Route = route,
		Index = if #route > 1 then 2 else 1,
		Pause = 0,
		JetonMarque = 0,
		Etat = "Ronde",
		Cible = nil,
		DernierePosition = nil,
		SansVoir = 0,
		Fouille = 0,
		DernierCoup = -10,
		DernierTaser = -10,
		Porteur = nil,
	}
end

-------------------------------------------------------------------------------
-- Outils
-------------------------------------------------------------------------------

local function racineVivante(joueur: Player?): BasePart?
	if not joueur or not joueur.Parent or Aterre.horsCombat(joueur) then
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

local function changerEtat(g: Garde, etat: Etat)
	if g.Etat == etat or g.Etat == "KO" then
		return
	end
	g.Etat = etat
	Deplacement.oublierChemin(g.Agent)
	g.Fouille = 0
	if etat == "Ronde" or etat == "Retour" then
		g.Cible = nil
	end
end

local function lacherCorps(g: Garde)
	local porteur = g.Porteur
	if not porteur then
		return
	end
	g.Porteur = nil
	porteur:SetAttribute("PorteCorps", nil)
	Vitesse.appliquer(porteur)
	g.Invite.Enabled = true
end

local function assommer(g: Garde, joueur: Player)
	g.Etat = "KO"
	g.Cible = nil
	Deplacement.oublierChemin(g.Agent)
	g.Lampe.Enabled = false
	g.Signe.Text = "zZ"
	g.Signe.TextColor3 = Color3.fromRGB(180, 180, 255)
	g.Modele:SetAttribute("Assomme", true)
	g.Invite.ActionText = "Porter le corps"
	g.Invite.ObjectText = "Garde assommé"
	g.Invite.HoldDuration = 0.5
	g.Invite:SetAttribute("Pose", "Ramasser")
	Reseau.notifierTous(
		`{joueur.DisplayName} a assommé un garde. Cachez le corps (porter : E, poser : G) !`,
		Color3.fromRGB(180, 180, 255)
	)
end

local function appelerRenforts(source: Garde)
	local horloge = Deplacement.horloge()
	if horloge - dernierRenfort < Config.Renforts.Delai or not source.DernierePosition then
		return
	end
	local appeles = 0
	for _, g in liste do
		if
			g ~= source
			and g.Etat == "Ronde"
			and distancePlate(g.Agent.Position, source.Agent.Position) <= Config.Renforts.Rayon
		then
			g.DernierePosition = source.DernierePosition
			g.SansVoir = 0
			changerEtat(g, "Enquete")
			appeles += 1
		end
	end
	if appeles > 0 then
		dernierRenfort = horloge
		Reseau.notifierTous(
			`Radio des gardes : « Quelqu'un rôde, venez voir ! » ({appeles} renfort{if appeles > 1 then "s" else ""})`,
			Color3.fromRGB(255, 190, 60)
		)
	end
end

local function frapper(g: Garde, joueur: Player, racine: BasePart)
	local horloge = Deplacement.horloge()
	if horloge - g.DernierCoup < Config.Garde.DelaiCoup then
		return
	end
	g.DernierCoup = horloge
	Aterre.blesser(joueur, Config.Garde.Degats)
	if not Aterre.horsCombat(joueur) then
		racine.AssemblyLinearVelocity += aplatir(racine.Position - g.Agent.Position) * 35 + Vector3.new(0, 12, 0)
		Reseau.notifier(joueur, "Un garde te frappe ! Fuis ou cache-toi !", Color3.fromRGB(255, 70, 70))
	end
end

local function taser(g: Garde, joueur: Player, racine: BasePart)
	local horloge = Deplacement.horloge()
	if horloge - g.DernierTaser < Config.Taser.Recharge then
		return
	end
	g.DernierTaser = horloge
	-- Arc électrique entre le garde et le joueur
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0, -0.8)
	a0.Parent = g.Corps
	local a1 = Instance.new("Attachment")
	a1.Parent = racine
	local arc = Instance.new("Beam")
	arc.Attachment0 = a0
	arc.Attachment1 = a1
	arc.Color = ColorSequence.new(Color3.fromRGB(255, 255, 120))
	arc.LightEmission = 1
	arc.Width0 = 0.25
	arc.Width1 = 0.25
	arc.CurveSize0 = 1.5
	arc.CurveSize1 = -1.5
	arc.Segments = 12
	arc.Parent = a0
	Debris:AddItem(a0, 0.35)
	Debris:AddItem(a1, 0.35)

	Vitesse.paralyser(joueur, Config.Taser.Paralysie)
	Aterre.blesser(joueur, Config.Taser.Degats)
	Reseau.notifier(joueur, "Tasé ! Tu ne peux plus bouger...", Color3.fromRGB(255, 255, 120))
end

-------------------------------------------------------------------------------
-- Création
-------------------------------------------------------------------------------

function Gardes.creer(routes: { { Vector3 } }, nombre: number, parent: Instance)
	Gardes.detruire()
	dernierRenfort = -100
	for i = 1, math.min(nombre, #routes) do
		local g = construire(i, routes[i], parent)
		g.Modele:PivotTo(CFrame.lookAt(g.Agent.Position, g.Agent.Position + g.Agent.Regard))

		g.Invite.Triggered:Connect(function(joueur)
			if Aterre.horsCombat(joueur) then
				return
			end
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if not racine or not racine:IsA("BasePart") then
				return
			end
			if g.Etat == "KO" then
				-- Porter le corps
				if g.Porteur then
					return
				end
				if Butin.porteUnSac(joueur) or joueur:GetAttribute("PorteCorps") then
					Reseau.notifier(joueur, "Tu as déjà les mains prises. Lâche d'abord ce que tu portes (G).")
					return
				end
				g.Porteur = joueur
				g.Invite.Enabled = false
				joueur:SetAttribute("PorteCorps", true)
				Vitesse.appliquer(joueur)
				return
			end
			-- Assommer : il faut être derrière lui et qu'il ne te poursuive pas
			local versJoueur = aplatir(racine.Position - g.Agent.Position)
			if g.Etat == "Poursuite" or g.Agent.Regard:Dot(versJoueur) > -0.2 then
				Reseau.notifier(joueur, "Raté ! Il faut l'approcher par derrière.", Color3.fromRGB(255, 120, 80))
				Alarme.ajouter(20, `un garde a repéré {joueur.DisplayName}`)
				g.Cible = joueur
				g.DernierePosition = racine.Position
				return
			end
			assommer(g, joueur)
		end)
		table.insert(liste, g)
	end

	-- Touche G : poser le corps porté
	table.insert(
		connexions,
		Reseau.LacherSac.OnServerEvent:Connect(function(joueur)
			for _, g in liste do
				if g.Porteur == joueur then
					lacherCorps(g)
				end
			end
		end)
	)
end

-- Diversion (jackpot d'une machine à sous...) : les gardes en ronde dans le rayon viennent voir.
-- Renvoie le nombre de gardes attirés.
function Gardes.attirer(position: Vector3, rayon: number): number
	local n = 0
	for _, g in liste do
		if (g.Etat == "Ronde" or g.Etat == "Retour") and distancePlate(g.Agent.Position, position) <= rayon then
			g.DernierePosition = position
			g.SansVoir = 0
			changerEtat(g, "Enquete")
			n += 1
		end
	end
	return n
end

function Gardes.detruire()
	for _, g in liste do
		lacherCorps(g)
		g.Modele:Destroy()
	end
	table.clear(liste)
	for _, c in connexions do
		c:Disconnect()
	end
	table.clear(connexions)
end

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

-- Corps des gardes assommés (pour que les caméras puissent les repérer).
function Gardes.corps(): { BasePart }
	local resultat = {}
	for _, g in liste do
		if g.Etat == "KO" then
			table.insert(resultat, g.Corps)
		end
	end
	return resultat
end

-------------------------------------------------------------------------------
-- Mise à jour, chaque frame
-------------------------------------------------------------------------------

local function majKO(g: Garde)
	local porteur = g.Porteur
	if porteur then
		local racine = racineVivante(porteur)
		if racine then
			-- Le corps est porté derrière le joueur
			g.Agent.Position = (racine.CFrame * CFrame.new(0, -2.5, 2.2)).Position
			g.Agent.Regard = racine.CFrame.LookVector
			g.Modele:PivotTo(
				CFrame.lookAt(g.Agent.Position, g.Agent.Position + g.Agent.Regard)
					* CFrame.new(0, 3.5, 0)
					* CFrame.Angles(math.rad(90), 0, 0)
			)
			return
		end
		lacherCorps(g)
	end
	-- Allongé par terre
	g.Modele:PivotTo(
		CFrame.lookAt(g.Agent.Position, g.Agent.Position + g.Agent.Regard)
			* CFrame.new(0, 0.6, 0)
			* CFrame.Angles(math.rad(-90), 0, 0)
	)
end

function Gardes.mettreAJour(dt: number, cibles: { Vision.Cible })
	local horloge = Deplacement.horloge()
	local corpsAuSol = Gardes.corps()

	for _, g in liste do
		local a = g.Agent
		if g.Etat == "KO" then
			majKO(g)
			continue
		end

		-- 1. Qui le garde voit-il ?
		local oeil = g.Tete.Position
		local vuCible: Vision.Cible? = nil
		local distanceMin = math.huge
		for _, c in cibles do
			if c.Infiltre and not c.PorteUnSac then
				continue -- l'infiltré passe pour un employé
			end
			local vu, distance =
				Vision.voit(oeil, a.Regard, Config.Garde.AngleVue, Config.Garde.Portee, c, { g.Modele })
			if vu then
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
			local bonus = (if vuCible.PorteUnSac then Config.Alarme.BonusSac else 1)
				* (if vuCible.Joueur:GetAttribute("Equip_Chaussures") then 0.8 else 1)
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

		-- Un collègue assommé en vue ?
		for _, corps in corpsAuSol do
			if Vision.voitPartie(oeil, a.Regard, Config.Garde.AngleVue, Config.Garde.Portee, corps, { g.Modele }) then
				Alarme.vu(Config.CorpsTrouveParSeconde, dt, "un garde a trouvé un collègue assommé")
				if g.Etat == "Ronde" then
					g.DernierePosition = corps.Position
					changerEtat(g, "Enquete")
				end
				break
			end
		end

		-- 2. Choix de l'état selon l'alarme
		local enAlerte = Alarme.enAlerte()
		if enAlerte then
			if not racineVivante(g.Cible) then
				g.Cible = nil
				local meilleur: Player? = nil
				local meilleureDistance = Config.Garde.RayonAlerte
				for _, c in cibles do
					if not (c.Infiltre and not c.PorteUnSac) then
						local d = distancePlate(c.Racine.Position, a.Position)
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
				-- Perdu de vue : il fouille là où il l'a vu en dernier
				changerEtat(g, if g.DernierePosition then "Enquete" else "Retour")
			end
		elseif vuCible and Alarme.niveau() == "Suspicion" and g.Etat ~= "Enquete" then
			changerEtat(g, "Enquete")
			appelerRenforts(g)
		end

		-- 3. Action
		if g.Etat == "Poursuite" then
			local cible = g.Cible
			local racineCible = racineVivante(cible)
			if not racineCible or not cible then
				changerEtat(g, "Retour")
			else
				local distance = distancePlate(racineCible.Position, a.Position)
				local enVue = vuCible ~= nil and vuCible.Joueur == cible
				if distance <= Config.Garde.PorteeCoup and math.abs(racineCible.Position.Y - a.Position.Y) < 7 then
					Deplacement.tourner(a, racineCible.Position - a.Position, dt, 12)
					frapper(g, cible, racineCible)
				else
					if enVue and distance >= Config.Taser.PorteeMin and distance <= Config.Taser.PorteeMax then
						taser(g, cible, racineCible)
					end
					if enVue and distance < 10 then
						Deplacement.avancerVers(a, racineCible.Position, Config.Garde.VitessePoursuite, dt)
					else
						Deplacement.allerVers(a, racineCible.Position, Config.Garde.VitessePoursuite, dt)
					end
				end
			end
		elseif g.Etat == "Enquete" then
			local cible = g.DernierePosition
			if vuCible then
				Deplacement.tourner(a, vuCible.Racine.Position - a.Position, dt, 6)
				if distanceVue > 7 then
					Deplacement.allerVers(a, vuCible.Racine.Position, Config.Garde.VitesseEnquete * 0.6, dt)
				end
			elseif not cible or g.SansVoir > 15 then
				changerEtat(g, "Retour")
			elseif Deplacement.allerVers(a, cible, Config.Garde.VitesseEnquete, dt) then
				-- Arrivé à la dernière position connue : il fouille du regard
				g.Fouille += dt
				a.Regard = aplatir(CFrame.Angles(0, dt * 1.8, 0):VectorToWorldSpace(a.Regard))
				if g.Fouille > 4 then
					changerEtat(g, "Retour")
				end
			end
		elseif g.Etat == "Retour" then
			local vitesse = if enAlerte then Config.Garde.VitesseEnquete else Config.Garde.Vitesse
			if Deplacement.allerVers(a, g.Route[g.Index], vitesse, dt) then
				changerEtat(g, "Ronde")
			end
		else -- Ronde
			if vuCible then
				Deplacement.tourner(a, vuCible.Racine.Position - a.Position, dt, 4)
			elseif g.Pause > 0 then
				g.Pause -= dt
			else
				local vitesse = if enAlerte then Config.Garde.VitesseEnquete else Config.Garde.Vitesse
				if Deplacement.avancerVers(a, g.Route[g.Index], vitesse, dt) then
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
		local avant = g.Modele:GetPivot().Position
		local pivot = CFrame.lookAt(a.Position, a.Position + a.Regard)
		g.Modele:PivotTo(pivot)
		-- Marche : les jambes se balancent selon la distance parcourue
		local parcouru = distancePlate(avant, a.Position)
		g.Foulee = if parcouru > 0.001 then g.Foulee + parcouru * 0.9 else g.Foulee * 0.85
		local balancement = math.sin(g.Foulee) * math.min(1, parcouru / (dt * 4 + 1e-3)) * math.rad(35)
		g.JambeG.CFrame = pivot * HANCHE_G * CFrame.Angles(balancement, 0, 0) * DEMI_JAMBE
		g.JambeD.CFrame = pivot * HANCHE_D * CFrame.Angles(-balancement, 0, 0) * DEMI_JAMBE
		local bras = pivot * POSITION_BRAS
		if horloge - g.DernierCoup < DUREE_COUP then
			bras *= CFrame.new(0, 0.6, 0) * CFrame.Angles(math.rad(-80), 0, 0)
		end
		g.Bras.CFrame = bras
		g.Matraque.CFrame = bras * POSITION_MATRAQUE
	end
end

return Gardes
