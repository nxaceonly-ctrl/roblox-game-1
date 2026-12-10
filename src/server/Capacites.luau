--!strict
-- Capacités actives des rôles côté serveur :
--   Hacker   : pirate le terminal -> caméras coupées + code du coffre.
--   Guetteur / Tireur d'élite : marquent un garde pour toute l'équipe.
-- (Les capacités « passives », comme voir à travers les murs, sont gérées côté joueur.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Cameras = require(script.Parent.Cameras)
local Gardes = require(script.Parent.Gardes)
local Reseau = require(script.Parent.Reseau)

local Capacites = {}

local connexions: { RBXScriptConnection } = {}
local jeton = 0

function Capacites.demarrer(terminal: BasePart, code: string)
	Capacites.arreter()
	jeton += 1
	local monJeton = jeton

	-- Terminal de la salle de sécurité
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Pirater le système"
	invite.ObjectText = "Terminal de sécurité"
	invite.HoldDuration = 4
	invite.MaxActivationDistance = 8
	invite.RequiresLineOfSight = false
	invite:SetAttribute("RoleRequis", "Hacker")
	invite:SetAttribute("Pose", "Pirater")
	invite.Parent = terminal

	invite.Triggered:Connect(function(joueur)
		if not Roles.aLeRole(joueur, "Hacker") then
			return
		end
		Reseau.CodeCoffre:FireClient(joueur, code)
		if Reseau.lire("CamerasCoupees") then
			Reseau.notifier(joueur, "Les caméras sont déjà coupées.")
			return
		end
		Cameras.couper(true)
		Reseau.definir("CamerasCoupees", true)
		Reseau.notifierTous(
			`{joueur.DisplayName} a coupé les caméras pendant {Config.DureeCoupureCameras} s !`,
			Color3.fromRGB(80, 200, 255)
		)
		Reseau.notifier(joueur, `Code du coffre : {code}. Dis-le au voleur !`, Color3.fromRGB(80, 200, 255))
		task.delay(Config.DureeCoupureCameras, function()
			if jeton == monJeton then
				Cameras.couper(false)
				Reseau.definir("CamerasCoupees", false)
				Reseau.notifierTous("Les caméras se rallument !", Color3.fromRGB(255, 120, 80))
			end
		end)
	end)

	-- Marquage des gardes
	local dernierMarquage: { [Player]: number } = {}
	table.insert(
		connexions,
		Reseau.MarquerGarde.OnServerEvent:Connect(function(joueur, modele)
			if not (Roles.aLeRole(joueur, "Guetteur") or Roles.aLeRole(joueur, "TireurElite")) then
				return
			end
			if typeof(modele) ~= "Instance" or not modele:IsA("Model") or not modele:HasTag("Garde") then
				return
			end
			if os.clock() - (dernierMarquage[joueur] or 0) < 1.5 then
				return
			end
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if not racine or not racine:IsA("BasePart") then
				return
			end
			if (racine.Position - modele:GetPivot().Position).Magnitude > Config.PorteeMarquage then
				return
			end
			dernierMarquage[joueur] = os.clock()
			if Gardes.marquer(modele) then
				Reseau.notifierTous(`{joueur.DisplayName} a marqué un garde`, Color3.fromRGB(255, 110, 90))
			end
		end)
	)
end

function Capacites.arreter()
	jeton += 1
	for _, c in connexions do
		c:Disconnect()
	end
	table.clear(connexions)
end

return Capacites
