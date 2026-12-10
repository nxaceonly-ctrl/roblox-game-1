--!strict
-- Calcule la vitesse et le saut d'un joueur selon son état (lu dans ses attributs) :
--   Sac        : valeur du sac porté (-30 %, -15 % pour le voleur, pas de saut)
--   SacLourd / Aide : un tableau se porte à deux ; seul, -65 %
--   PorteCorps : porte un garde assommé (-45 %, pas de saut)
--   ParalyseJusqua : touché par un taser (immobile)
--   ATerre / Arrete : à terre ou dans le fourgon (immobile)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)

local Vitesse = {}

function Vitesse.appliquer(joueur: Player)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not h then
		return
	end
	h.UseJumpPower = false

	local paralyse = joueur:GetAttribute("ParalyseJusqua")
	local immobile = joueur:GetAttribute("ATerre") == true
		or joueur:GetAttribute("Arrete") == true
		or (typeof(paralyse) == "number" and paralyse > Workspace:GetServerTimeNow())
	if immobile then
		h.WalkSpeed = 0
		h.JumpHeight = 0
		return
	end

	local vitesse = Config.VitesseNormale
	local saut = Config.SautNormal
	local sac = joueur:GetAttribute("Sac")
	if typeof(sac) == "number" and sac > 0 then
		local malus = if Roles.aLeRole(joueur, "Voleur") then Config.MalusSacVoleur else Config.MalusSac
		if joueur:GetAttribute("SacLourd") and not joueur:GetAttribute("Aide") then
			malus = Config.Lourd.MalusSeul -- objet lourd porté sans aide
		end
		vitesse *= 1 - malus
		saut = 0
	end
	if joueur:GetAttribute("PorteCorps") then
		vitesse *= 1 - Config.MalusCorps
		saut = 0
	end
	h.WalkSpeed = vitesse
	h.JumpHeight = saut
end

-- Paralyse un joueur quelques secondes (taser).
function Vitesse.paralyser(joueur: Player, duree: number)
	joueur:SetAttribute("ParalyseJusqua", Workspace:GetServerTimeNow() + duree)
	Vitesse.appliquer(joueur)
	task.delay(duree + 0.05, function()
		if joueur.Parent then
			Vitesse.appliquer(joueur)
		end
	end)
end

return Vitesse
