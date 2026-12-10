--!strict
-- Les caméras de sécurité : elles balaient la pièce de gauche à droite.
-- Elles voient tout le monde (même l'infiltré), sauf quand le hacker les a coupées.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Alarme = require(script.Parent.Alarme)
local Vision = require(script.Parent.Vision)

type Camera = {
	Modele: Model,
	Objectif: BasePart,
	Lumiere: SpotLight,
	Position: Vector3,
	Base: CFrame,
	Phase: number,
}

local Cameras = {}

local liste: { Camera } = {}
local coupees = false
local temps = 0

local COULEUR_ACTIVE = Color3.fromRGB(255, 40, 40)
local COULEUR_COUPEE = Color3.fromRGB(70, 70, 70)

local function construire(numero: number, position: Vector3, cible: Vector3, parent: Instance): Camera
	local modele = Instance.new("Model")
	modele.Name = `Camera{numero}`

	local base = CFrame.lookAt(position, cible)

	local boitier = Instance.new("Part")
	boitier.Name = "Boitier"
	boitier.Anchored = true
	boitier.CanCollide = false
	boitier.Size = Vector3.new(1, 1, 2)
	boitier.CFrame = base
	boitier.Color = Color3.fromRGB(230, 230, 230)
	boitier.Material = Enum.Material.SmoothPlastic
	boitier.Parent = modele

	local objectif = Instance.new("Part")
	objectif.Name = "Objectif"
	objectif.Anchored = true
	objectif.CanCollide = false
	objectif.Size = Vector3.new(0.6, 0.6, 0.2)
	objectif.CFrame = base * CFrame.new(0, 0, -1.1)
	objectif.Color = COULEUR_ACTIVE
	objectif.Material = Enum.Material.Neon
	objectif.Parent = modele

	-- Cône rouge : montre ce que la caméra voit
	local lumiere = Instance.new("SpotLight")
	lumiere.Face = Enum.NormalId.Front
	lumiere.Angle = Config.Camera.AngleVue
	lumiere.Range = Config.Camera.Portee
	lumiere.Brightness = 2.5
	lumiere.Color = Color3.fromRGB(255, 60, 60)
	lumiere.Parent = objectif

	modele.PrimaryPart = boitier
	modele.Parent = parent
	CollectionService:AddTag(modele, "CameraSecurite")

	return {
		Modele = modele,
		Objectif = objectif,
		Lumiere = lumiere,
		Position = position,
		Base = base,
		Phase = numero * 1.7,
	}
end

function Cameras.creer(emplacements: { { Position: Vector3, Cible: Vector3 } }, nombre: number, parent: Instance)
	Cameras.detruire()
	coupees = false
	for i = 1, math.min(nombre, #emplacements) do
		local e = emplacements[i]
		table.insert(liste, construire(i, e.Position, e.Cible, parent))
	end
end

function Cameras.detruire()
	for _, c in liste do
		c.Modele:Destroy()
	end
	table.clear(liste)
end

function Cameras.couper(etat: boolean)
	coupees = etat
	for _, c in liste do
		c.Objectif.Color = if etat then COULEUR_COUPEE else COULEUR_ACTIVE
		c.Lumiere.Enabled = not etat
		c.Modele:SetAttribute("Coupee", etat)
	end
end

function Cameras.mettreAJour(dt: number, cibles: { Vision.Cible }, corps: { BasePart })
	temps += dt
	for _, c in liste do
		-- Balayage gauche-droite autour de la direction de base
		local angle = math.rad(Config.Camera.Balayage) * math.sin(temps * Config.Camera.VitesseBalayage + c.Phase)
		local cf = CFrame.new(c.Position) * CFrame.Angles(0, angle, 0) * c.Base.Rotation
		c.Modele:PivotTo(cf)

		if coupees then
			continue
		end
		local origine = c.Objectif.Position
		for _, corpsGarde in corps do
			if
				Vision.voitPartie(
					origine,
					cf.LookVector,
					Config.Camera.AngleVue,
					Config.Camera.Portee,
					corpsGarde,
					{ c.Modele }
				)
			then
				Alarme.vu(Config.CorpsTrouveParSeconde, dt, "une caméra a filmé un garde assommé")
				break
			end
		end
		for _, cible in cibles do
			local vu, distance =
				Vision.voit(origine, cf.LookVector, Config.Camera.AngleVue, Config.Camera.Portee, cible, { c.Modele })
			if vu then
				local proximite = 1 - 0.5 * (distance / Config.Camera.Portee)
				local bonus = (if cible.PorteUnSac then Config.Alarme.BonusSac else 1)
					* (if cible.Joueur:GetAttribute("Equip_Brouilleur") then 0.7 else 1)
				Alarme.vu(
					Config.Alarme.HausseCameraParSeconde * proximite * bonus,
					dt,
					`une caméra a filmé {cible.Joueur.DisplayName}`
				)
			end
		end
	end
end

return Cameras
