--!strict
-- Les civils : agents d'entretien qui travaillent de nuit dans la bijouterie.
-- S'ils voient un suspect, ils paniquent et courent vers un téléphone d'urgence.
-- S'ils l'atteignent, l'alarme passe en Alerte. Pour l'éviter : les intimider (ils se rendent).
-- L'infiltré passe pour un collègue : ils ne se méfient pas de lui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Alarme = require(script.Parent.Alarme)
local Deplacement = require(script.Parent.Deplacement)
local Reseau = require(script.Parent.Reseau)
local Vision = require(script.Parent.Vision)

type Etat = "Travail" | "Panique" | "Cache" | "Rendu"

type Civil = {
	Agent: Deplacement.Agent,
	Modele: Model,
	Tete: BasePart,
	BrasG: BasePart,
	BrasD: BasePart,
	Signe: TextLabel,
	Invite: ProximityPrompt,
	Route: { Vector3 },
	Index: number,
	Pause: number,
	Etat: Etat,
	Telephone: BasePart?,
}

local Civils = {}

local liste: { Civil } = {}
local telephones: { BasePart } = {}

local POSITION_BRAS_G = CFrame.new(-1.45, 3, 0)
local POSITION_BRAS_D = CFrame.new(1.45, 3, 0)
local BRAS_LEVES = CFrame.new(0, 1.6, 0) * CFrame.Angles(math.rad(180), 0, 0)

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

local function construire(numero: number, route: { Vector3 }, parent: Instance): Civil
	local modele = Instance.new("Model")
	modele.Name = `Civil{numero}`
	local racine = piece(modele, "Racine", Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), Color3.new())
	racine.Transparency = 1
	racine.CanQuery = false
	piece(modele, "Jambes", Vector3.new(2, 2, 1), CFrame.new(0, 1, 0), Color3.fromRGB(40, 90, 60))
	local corps = piece(modele, "Corps", Vector3.new(2.2, 2.2, 1.2), CFrame.new(0, 3.1, 0), Color3.fromRGB(60, 140, 90))
	local tete = piece(modele, "Tete", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 4.9, 0), Color3.fromRGB(200, 150, 110))
	piece(modele, "Bonnet", Vector3.new(1.5, 0.5, 1.5), CFrame.new(0, 5.7, 0), Color3.fromRGB(230, 150, 40))
	local brasG = piece(modele, "BrasG", Vector3.new(0.6, 2, 0.6), POSITION_BRAS_G, Color3.fromRGB(60, 140, 90))
	local brasD = piece(modele, "BrasD", Vector3.new(0.6, 2, 0.6), POSITION_BRAS_D, Color3.fromRGB(60, 140, 90))
	-- Seau et balai pour qu'on les reconnaisse
	piece(modele, "Seau", Vector3.new(1, 1, 1), CFrame.new(-1.6, 0.5, -0.8), Color3.fromRGB(240, 200, 40))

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
	invite.ActionText = "Intimider"
	invite:SetAttribute("Pose", "Menacer")
	invite.ObjectText = "Agent d'entretien"
	invite.HoldDuration = 0.6
	invite.MaxActivationDistance = 10
	invite.RequiresLineOfSight = false
	invite.Parent = corps

	modele.PrimaryPart = racine
	modele.Parent = parent
	modele:AddTag("Civil")

	local depart = route[1]
	local suivant = route[2] or depart + Vector3.new(0, 0, 1)
	return {
		Agent = Deplacement.nouvelAgent(depart, (suivant - depart).Unit),
		Modele = modele,
		Tete = tete,
		BrasG = brasG,
		BrasD = brasD,
		Signe = signe,
		Invite = invite,
		Route = route,
		Index = if #route > 1 then 2 else 1,
		Pause = 0,
		Etat = "Travail",
		Telephone = nil,
	}
end

local function telephoneLePlusProche(position: Vector3): BasePart?
	local meilleur: BasePart? = nil
	local d = math.huge
	for _, t in telephones do
		local dist = Deplacement.distancePlate(t.Position, position)
		if dist < d then
			meilleur = t
			d = dist
		end
	end
	return meilleur
end

local function changerEtat(c: Civil, etat: Etat)
	if c.Etat == etat or c.Etat == "Rendu" then
		return
	end
	c.Etat = etat
	Deplacement.oublierChemin(c.Agent)
	if etat == "Rendu" then
		c.Invite.Enabled = false
		c.Signe.Text = "..."
		c.Signe.TextColor3 = Color3.fromRGB(200, 200, 200)
	elseif etat == "Panique" then
		c.Telephone = telephoneLePlusProche(c.Agent.Position)
		c.Signe.Text = "!"
		c.Signe.TextColor3 = Color3.fromRGB(255, 220, 60)
	elseif etat == "Cache" then
		c.Signe.Text = ""
	end
end

function Civils.creer(routes: { { Vector3 } }, nombre: number, tels: { BasePart }, parent: Instance)
	Civils.detruire()
	telephones = tels
	for i = 1, math.min(nombre, #routes) do
		local c = construire(i, routes[i], parent)
		c.Invite.Triggered:Connect(function(joueur)
			if c.Etat ~= "Rendu" then
				changerEtat(c, "Rendu")
				Reseau.notifierTous(
					`{joueur.DisplayName} a intimidé un agent d'entretien : il ne bougera plus.`,
					Color3.fromRGB(200, 200, 255)
				)
			end
		end)
		table.insert(liste, c)
	end
end

function Civils.detruire()
	for _, c in liste do
		c.Modele:Destroy()
	end
	table.clear(liste)
end

function Civils.mettreAJour(dt: number, cibles: { Vision.Cible })
	local enAlerte = Alarme.enAlerte()
	for _, c in liste do
		local a = c.Agent

		if c.Etat == "Travail" then
			-- Voit-il un suspect ?
			for _, cible in cibles do
				if
					not cible.Infiltre
					and Vision.voit(
						c.Tete.Position,
						a.Regard,
						Config.Civil.AngleVue,
						Config.Civil.Portee,
						cible,
						{ c.Modele }
					)
				then
					changerEtat(c, "Panique")
					Reseau.notifierTous(
						"Un agent d'entretien vous a vus ! Il court vers un téléphone : intimidez-le (E) !",
						Color3.fromRGB(255, 220, 60)
					)
					break
				end
			end
			if enAlerte then
				changerEtat(c, "Cache")
			end
		end

		if c.Etat == "Travail" then
			if c.Pause > 0 then
				c.Pause -= dt
			elseif Deplacement.avancerVers(a, c.Route[c.Index], Config.Civil.Vitesse, dt) then
				c.Index = (c.Index % #c.Route) + 1
				c.Pause = 3 -- il fait le ménage
			end
		elseif c.Etat == "Panique" then
			local tel = c.Telephone
			if enAlerte or not tel then
				changerEtat(c, "Cache")
			elseif Deplacement.distancePlate(a.Position, tel.Position) < 3.5 then
				Alarme.declencher("un civil a appelé la police")
				changerEtat(c, "Cache")
			else
				Deplacement.allerVers(a, tel.Position, Config.Civil.VitesseFuite, dt)
			end
		end

		-- Placement : accroupi les mains en l'air s'il s'est rendu ou caché
		local baisse = if c.Etat == "Rendu" or c.Etat == "Cache" then -1.2 else 0
		local pivot = CFrame.lookAt(a.Position, a.Position + a.Regard) + Vector3.new(0, baisse, 0)
		c.Modele:PivotTo(pivot)
		if c.Etat == "Rendu" or c.Etat == "Cache" then
			c.BrasG.CFrame = pivot * POSITION_BRAS_G * BRAS_LEVES
			c.BrasD.CFrame = pivot * POSITION_BRAS_D * BRAS_LEVES
		else
			c.BrasG.CFrame = pivot * POSITION_BRAS_G
			c.BrasD.CFrame = pivot * POSITION_BRAS_D
		end
	end
end

return Civils
